package mods.town_top_menu_improve;

import brain.assetRepository.SwfAsset;
import brain.utils.TextUtil;
import facade.DBFacade;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.geom.Point;
import openfl.text.TextField;

/**
 * The daily button's tooltip, in the game's own tooltip art: the one the top bar's Crew Bonus shows on
 * hover. That art has no name of its own, so a fresh copy of the top bar's art is made on the first hover
 * and only its tooltip is kept. It is shown where the game shows its tooltips (scene layer 107), under the
 * button, and let go with the bar.
 */
class DailyTip {
	static inline final TOWN_ART = "Resources/Art2D/UI/db_UI_town.swf";

	static inline final TOOLTIP_LAYER = 107;

	static inline final TITLE = "DAILY REWARD";

	static inline final TEXT = "Your daily reward and its gem reroll. You can also press the Home key on the town screen to quickly access this menu.";

	static inline final GAP = 4.0;

	var game:DBFacade;

	/** Built on the first hover, else null. */
	var tip:Null<MovieClip>;

	/** The button while the mouse is over it. */
	var target:Null<DisplayObject>;

	var loading = false;

	var disposed = false;

	public function new(game:DBFacade) {
		this.game = game;
	}

	public function show(button:DisplayObject):Void {
		target = button;
		if (tip != null) {
			place();
			return;
		}
		if (loading)
			return;
		loading = true;
		game.assetLoadingComponent.getSwfAsset(DBFacade.buildFullDownloadPath(TOWN_ART), function(asset:SwfAsset) {
			loading = false;
			if (disposed)
				return;
			tip = build(asset);
			if (tip != null && target != null)
				place();
		});
	}

	public function hide():Void {
		target = null;
		if (tip != null && tip.parent != null)
			tip.parent.removeChild(tip);
	}

	public function dispose():Void {
		hide();
		tip = null;
		disposed = true;
	}

	/** The Crew Bonus tooltip out of a fresh copy of the top bar's art, with the daily texts. */
	static function build(asset:SwfAsset):Null<MovieClip> {
		var header = Std.downcast(asset.instantiateRuntimeSymbol("UI_header", []), DisplayObjectContainer);
		var currency = header == null ? null : Std.downcast(header.getChildByName("currency"), DisplayObjectContainer);
		var crew = currency == null ? null : Std.downcast(currency.getChildByName("crewbonus"), DisplayObjectContainer);
		var tip = crew == null ? null : Std.downcast(crew.getChildByName("tooltip"), MovieClip);
		var title = tip == null ? null : Std.downcast(tip.getChildByName("title_label"), TextField);
		var text = tip == null ? null : Std.downcast(tip.getChildByName("description_label"), TextField);
		if (title == null || text == null)
			return null;
		crew.removeChild(tip);
		TextUtil.setText(title, TITLE);
		TextUtil.setText(text, TEXT);
		tip.mouseEnabled = false;
		tip.mouseChildren = false;
		return tip;
	}

	/** Under the button, centered, as the game places the Crew Bonus one (its art is drawn from its top middle). */
	function place():Void {
		var b = target.getBounds(target);
		var at = game.designLocalToGlobal(target, new Point(b.x + b.width / 2, b.bottom + GAP));
		tip.x = at.x;
		tip.y = at.y;
		game.sceneGraphManager.addChild(tip, TOOLTIP_LAYER);
	}
}
