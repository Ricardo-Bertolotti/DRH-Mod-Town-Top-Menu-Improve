package mods.town_top_menu_improve;

import facade.DBFacade;
import mods.api.Context;
import mods.api.settings.Flag;
import openfl.display.Stage;
import openfl.events.KeyboardEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import stateMachine.mainStateMachine.TownState;
import town.TownStateMachine;

/**
 * In town, the game's own move keys switch between the town's screens, in the order of the buildings
 * around the town: Tavern, Training, Shop, Coliseum (only once the game has opened it), Storage, and
 * around again. Right or up goes to the next one, left or down to the previous one. On the World Map they
 * turn the map's pages instead, as a controller's page buttons do.
 *
 * The keys are the player's Move bindings (CONTROLS: the arrows and WASD by default), read when pressed,
 * so nothing is fixed by the mod and the dungeons are untouched: the mod listens only while the town's
 * top bar is on screen (Main starts and stops it). A press does nothing while typing (chat) or over a
 * pop-up, and calls the same function as the building's button, so the game opens the screen as usual.
 */
class ScreenKeys {
	/** The game's menu codes for a screen's previous and next page (a controller's page buttons). */
	static inline final PREVIOUS_PAGE = 81;

	static inline final NEXT_PAGE = 69;

	/** The game's names of the screens, in the cycle's order. */
	var cycle = ["TavernTownSubState", "TrainTownSubState", "ShopTownSubState", "SkillsTownSubState", "InventoryTownSubState"];

	var ctx:Context;

	var on:Flag;

	var stage:Null<Stage>;

	/** The key being held, so a held key switches once and does not repeat. */
	var held = 0;

	/** When the last switch happened: two keys pressed together (Left and Down) switch only once. */
	var lastSwitch = 0.0;

	var onDownListener:KeyboardEvent->Void;

	var onUpListener:KeyboardEvent->Void;

	public function new(ctx:Context) {
		this.ctx = ctx;
		on = ctx.settings.flag("screen_keys", "Screen keys", "In town, move keys switch screens.", true);
		onDownListener = onDown;
		onUpListener = function(event) if (event.keyCode == held) held = 0;
	}

	public function start(target:Null<Stage>):Void {
		stop();
		stage = target;
		if (stage == null)
			return;
		stage.addEventListener(KeyboardEvent.KEY_DOWN, onDownListener);
		stage.addEventListener(KeyboardEvent.KEY_UP, onUpListener);
	}

	public function stop():Void {
		if (stage != null) {
			stage.removeEventListener(KeyboardEvent.KEY_DOWN, onDownListener);
			stage.removeEventListener(KeyboardEvent.KEY_UP, onUpListener);
		}
		stage = null;
		held = 0;
	}

	public function dispose():Void {
		stop();
	}

	function onDown(event:KeyboardEvent):Void {
		if (event.keyCode == held)
			return;
		held = event.keyCode;
		var game:DBFacade = ctx.core.facade;
		if (!on.value || game == null || game.keyBindings == null)
			return;
		var step = switch (game.keyBindings.actionForKey(event.keyCode)) {
			case "moveRight" | "moveUp": 1;
			case "moveLeft" | "moveDown": -1;
			default: 0;
		}
		if (step == 0 || typing() || game.dbAccountInfo == null || game.sceneGraphManager.popupCurtainShown)
			return;
		var now = haxe.Timer.stamp();
		if (now - lastSwitch < 0.15)
			return;
		lastSwitch = now;
		go(game, step);
	}

	/** A text box (the chat, a search) has the keyboard. */
	function typing():Bool {
		var field = Std.downcast(stage.focus, TextField);
		return field != null && field.type == TextFieldType.INPUT;
	}

	/** The town's screens while in town, else null. */
	public static function townScreens(game:DBFacade):Null<TownStateMachine> {
		var town = Std.downcast(game.mainStateMachine.currentState, TownState);
		var screens = town == null ? null : town.townStateMachine;
		return screens == null || screens.currentState == null ? null : screens;
	}

	function go(game:DBFacade, step:Int):Void {
		var screens = townScreens(game);
		if (screens == null)
			return;
		if (screens.currentStateName == "MapTownSubState") {
			ctx.log("map page: " + (step > 0 ? "next" : "previous"));
			game.menuNavigationController.onKeyPressed(step > 0 ? NEXT_PAGE : PREVIOUS_PAGE);
			return;
		}
		// From a screen out of the cycle (the town screen, friends...), start at its first or last one.
		var at = cycle.indexOf(screens.currentStateName);
		var next = at == -1 ? (step > 0 ? -1 : cycle.length) : at;
		next = (next + step + cycle.length) % cycle.length;
		// The game opens the Coliseum once a hero reached level 100; until then it is skipped.
		if (cycle[next] == "SkillsTownSubState" && !game.dbAccountInfo.hasAttribute("hasReachedLevel100"))
			next = (next + step + cycle.length) % cycle.length;
		ctx.log("screen key: " + cycle[next]);
		switch (cycle[next]) {
			case "TavernTownSubState":
				screens.enterTavernState();
			case "TrainTownSubState":
				screens.enterTrainState();
			case "ShopTownSubState":
				screens.enterShopState();
			case "SkillsTownSubState":
				screens.enterSkillsState();
			default:
				screens.enterInventoryState();
		}
	}
}
