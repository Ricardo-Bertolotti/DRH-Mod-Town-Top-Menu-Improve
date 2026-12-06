package mods.town_top_menu_improve;

import brain.assetRepository.SwfAsset;
import brain.utils.TextUtil;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import mods.api.Context;
import mods.api.Mod;
import mods.api.settings.Choice;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;
import stateMachine.mainStateMachine.TownState;
import uI.dailyRewards.UIDailyRewards;

/**
 * Widens the town's top bar (the wooden scroll with the title, coins and gems), so big amounts keep
 * their full size, writes coins and gems in full (2,345,789) or short (23.6k) with the marks set,
 * centered, and adds a daily reward button next to the coins.
 *
 * The scroll and the coin and gem boxes are the game's own vector art: each is split in the middle, the
 * halves move apart and a thin slice of its plain middle is stretched between them, so the rounded ends
 * keep their drawing. It uses copies of the game's shapes made at run time (no art in the mod). Titles, coins, gems, boosters and the close button move with their side. The title
 * ends before the daily button, so the game's own fitting shrinks a long one (WORLD MAP) to fit.
 *
 * Everything happens when the bar is added to its scene layer, when coins or gems change (the game's
 * CurrencyUpdatedAccountEvent, after the game's own handler) and when a town screen opens. When the bar
 * leaves the screen (leaving town) or the mod stops, every change is undone and every copy let go.
 *
 * The daily button opens the game's daily reward window the way its hidden Home key does on the town
 * screen, and never over another pop-up.
 */
class Main extends Mod {
	/** Scene layers: the town's top bar, and the town screens below it. */
	static inline final BAR_LAYER = 75;

	static inline final SCREEN_LAYER = 50;

	/** How far each end of the scroll moves out, in the bar's units. */
	static inline final GROW = 60.0;

	/** The thin slice of a shape's plain middle stretched over the new room, half its width. */
	static inline final STRIP = 2.0;

	/** Margin kept around a shape's drawing when it is split, so its outline is never cut. */
	static inline final PAD = 10.0;

	/**
	 * Extra width of the coin box (room for 4.294.967.295, the game's top) and of the gem box (a little,
	 * gems rarely pass 999.999), and where the coin and gem groups move, in the bar's units: the gems end
	 * where the boosters moved to (GEM_SHIFT = GROW - GEM_EXTRA), the coins end where the gems start
	 * (COIN_SHIFT = GEM_SHIFT - COIN_EXTRA).
	 */
	static inline final COIN_EXTRA = 72.0;

	static inline final GEM_EXTRA = 24.0;

	static inline final GEM_SHIFT = 36.0;

	static inline final COIN_SHIFT = -36.0;

	/** The numbers' font size as the game's art sets it (the game shrinks it to fit, never back). */
	static inline final NUMBER_SIZE = 13;

	static inline final ICONS = "Resources/Art2D/Icons/Items/db_icons_items.swf";

	static inline final DAILY_BOX = "db_items_box_mystery";

	static inline final DAILY_GEM = "db_items_gems_small";

	/** The daily box's height, per unit of the coin group's (its coin icon), and its gem's, per unit of the box's. */
	static inline final DAILY_SIZE = 0.8;

	static inline final DAILY_GEM_SIZE = 0.6;

	static inline final DAILY_GAP = 6.0;

	/** Width kept for the daily button, per unit of the coin group's height (the box, the gem on its right). */
	static inline final DAILY_WIDTH = 1.1;

	/** The Coliseum screen sets no title of its own (it keeps the last one), and the game has none for it. */
	static inline final COLISEUM_TITLE = "COLISEUM";

	var ctx:Context;

	var game:Null<DBFacade>;

	var coins:Choice;

	var gems:Choice;

	var separator:Choice;

	var decimal:Choice;

	var unitSpace:Choice;

	var barLayer:Null<DisplayObjectContainer>;

	var screens:Null<DisplayObjectContainer>;

	/** The bar while it is on screen and changed by the mod, else null. */
	var bar:Null<DisplayObjectContainer>;

	var title:Null<TextField>;

	var coinClip:Null<DisplayObjectContainer>;

	var coinField:Null<TextField>;

	var gemField:Null<TextField>;

	/** Moved pieces of the bar with their x before the mod, to give back. */
	var moved:Array<{piece:DisplayObject, x:Float}> = [];

	/** The game's shapes the mod hid behind its stretched copies (the scroll, the coin and gem boxes). */
	var hidden:Array<DisplayObject> = [];

	/** The coin and gem fields with their width before the mod, to give back. */
	var fields:Array<{field:TextField, width:Float}> = [];

	/** What the mod added to the bar (shape copies, daily button). */
	var added:Array<DisplayObject> = [];

	/** The stretched middles' small pictures, freed with the bar. */
	var pictures:Array<BitmapData> = [];

	var daily:Null<Sprite>;

	/** The daily button's tooltip, made with the button and let go with the bar. */
	var tip:Null<DailyTip>;

	var checkPending = false;

	/** The title's width and font size as the game's art sets them, to fit each title anew and give back. */
	var titleWidth:Float = 0;

	var titleSize:Null<Int>;

	/** The title the Coliseum kept from the screen before, to give back if the mod stops there. */
	var titleBefore:Null<String>;

	/** The numbers' alignment as the game's art sets it, to give back. */
	var coinAlign:Null<TextFormatAlign>;

	var gemAlign:Null<TextFormatAlign>;

	var onBarAddedListener:Event->Void;

	var onScreenAddedListener:Event->Void;

	var onCurrencyListener:Event->Void;

	var onBarGoneListener:Event->Void;

	var onCheckListener:Event->Void;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		onBarAddedListener = onBarAdded;
		onScreenAddedListener = onScreenAdded;
		onCurrencyListener = function(_) refresh();
		onBarGoneListener = function(_) giveBack();
		onCheckListener = onCheck;
		var forms = [{value: "full", label: "Full"}, {value: "short", label: "Short"}];
		coins = ctx.settings.choice("coins", "Coins", "Full: every digit. Short: 3 digits + k, m or b.", forms, "full");
		gems = ctx.settings.choice("gems", "Gems", "Full: every digit. Short: 3 digits + k, m or b.", forms, "full");
		var marks = [
			{value: "comma", label: "Comma"},
			{value: "dot", label: "Dot"},
			{value: "space", label: "Space"}
		];
		// "separator" was this setting's id before Decimal came: kept, so saved choices stay.
		separator = ctx.settings.choice("separator", "Thousands", "Full form: 2,456,789 · 2.456.789 · 2 456 789", marks, "comma");
		var decimals = [
			{value: "dot", label: "Dot"},
			{value: "comma", label: "Comma"},
			{value: "space", label: "Space"}
		];
		decimal = ctx.settings.choice("decimal", "Decimal", "Short form: 45.6k · 45,6k · 45 6k", decimals, "dot");
		var gaps = [
			{value: "off", label: "Off"},
			{value: "round", label: "Round"},
			{value: "decimals", label: "Decimals"},
			{value: "both", label: "Both"}
		];
		unitSpace = ctx.settings.choice("unitspace", "Unit space", "Space before k/m/b: Round 100 k · Decimals 10,5 k", gaps, "off");
		coins.onChange(function(_) numbersChanged());
		gems.onChange(function(_) numbersChanged());
		separator.onChange(function(_) numbersChanged());
		decimal.onChange(function(_) numbersChanged());
		unitSpace.onChange(function(_) numbersChanged());
	}

	function numbersChanged():Void {
		ctx.log("coins " + coins.value + ", gems " + gems.value + ", thousands " + separator.value + ", decimal " + decimal.value + ", unit space " + unitSpace.value);
		refresh();
	}

	override public function ready(ctx:Context):Void {
		game = ctx.core.facade;
		barLayer = cast game.sceneGraphManager.getLayer(BAR_LAYER);
		screens = cast game.sceneGraphManager.getLayer(SCREEN_LAYER);
		if (barLayer == null) {
			ctx.log("scene layer " + BAR_LAYER + " not found: the town top bar stays as it is");
			return;
		}
		barLayer.addEventListener(Event.ADDED, onBarAddedListener);
	}

	override public function dispose():Void {
		giveBack();
		if (barLayer != null)
			barLayer.removeEventListener(Event.ADDED, onBarAddedListener);
		barLayer = null;
		screens = null;
	}

	/** Something joined the bar's layer: the town's top bar is the one with a title and currencies. */
	function onBarAdded(event:Event):Void {
		var node = Std.downcast(event.target, DisplayObjectContainer);
		if (node == null || node == bar)
			return;
		var parent = node.parent;
		if (parent != barLayer && (parent == null || parent.parent != barLayer))
			return;
		if (node.getChildByName("currency") == null || node.getChildByName("page_title") == null)
			return;
		giveBack();
		take(node);
	}

	function take(root:DisplayObjectContainer):Void {
		var currency = Std.downcast(root.getChildByName("currency"), DisplayObjectContainer);
		var close = root.getChildByName("UI_town_home_button_instance");
		var cash = currency == null ? null : Std.downcast(currency.getChildByName("cash"), DisplayObjectContainer);
		coinClip = currency == null ? null : Std.downcast(currency.getChildByName("coin"), DisplayObjectContainer);
		title = Std.downcast(root.getChildByName("page_title"), TextField);
		coinField = coinClip == null ? null : Std.downcast(coinClip.getChildByName("coin"), TextField);
		gemField = cash == null ? null : Std.downcast(cash.getChildByName("cash"), TextField);
		var scroll = root.numChildren > 0 ? Std.downcast(root.getChildAt(0), Shape) : null;
		if (title == null || close == null || coinField == null || gemField == null || scroll == null || !hasBox(coinClip)
			|| !hasBox(cash)) {
			ctx.log("the town top bar's layout is not the expected one: left as it is");
			title = null;
			coinClip = null;
			coinField = null;
			gemField = null;
			return;
		}
		bar = root;
		// The scroll is drawn around its middle (x 0): both ends move out by GROW.
		stretchShape(scroll, 0, GROW * 2, -GROW);

		// Each side moves out with its end of the scroll; the coins and gems move left for their wider boxes.
		var scale = currency.scaleX;
		shift(title, -GROW);
		shift(close, GROW);
		for (i in 0...currency.numChildren) {
			var child = currency.getChildAt(i);
			if (child == coinClip)
				shift(child, COIN_SHIFT / scale);
			else if (child == cash)
				shift(child, GEM_SHIFT / scale);
			else
				shift(child, GROW / scale);
		}
		// Where the coin group sits (its icon's height), before its box grows: the daily button goes left of it.
		var coinArea = coinClip.getBounds(root);
		widenBox(coinClip, coinField, COIN_EXTRA / scale / coinClip.scaleX);
		widenBox(cash, gemField, GEM_EXTRA / scale / cash.scaleX);

		coinAlign = coinField.getTextFormat().align;
		gemAlign = gemField.getTextFormat().align;
		refresh();

		// The title ends before the daily button's room, left of the coins.
		titleWidth = title.width;
		titleSize = title.getTextFormat().size;
		var room = coinArea.height * DAILY_WIDTH + DAILY_GAP * 2;
		title.width = Math.max(0, coinArea.x - room - title.x);
		makeDaily(coinArea);

		root.addEventListener(Event.REMOVED_FROM_STAGE, onBarGoneListener);
		game.eventManager.addEventListener("CurrencyUpdatedAccountEvent", onCurrencyListener, false, -100);
		if (screens != null)
			screens.addEventListener(Event.ADDED, onScreenAddedListener);
		checkSoon();
		ctx.log("widened the town top bar");
	}

	/**
	 * Makes a shape of the game's art (the scroll, a coin or gem box) `extra` wider without bending its
	 * ends: it is split at `cut` (its own x), the right part moves by `extra` and a thin slice of its plain
	 * middle is stretched between them, all moved by `dx`. Copies of its drawing are shown; it is hidden.
	 *
	 * The two ends reach a strip past the cut, under the stretched slice: on screens where the game is
	 * scaled, the pieces' edges round to different pixels, and without that overlap a thin gap shows.
	 */
	function stretchShape(shape:Shape, cut:Float, extra:Float, dx:Float):Void {
		var parent = shape.parent;
		var b = shape.getBounds(shape);
		var top = b.y - PAD;
		var height = b.height + PAD * 2;
		var left = piece(shape, new Rectangle(b.x - PAD, top, cut + STRIP - (b.x - PAD), height), shape.scaleX);
		left.x = shape.x + (b.x - PAD) * shape.scaleX + dx;
		var middle = slice(shape, new Rectangle(cut - STRIP, top, STRIP * 2, height), extra);
		middle.x = shape.x + cut * shape.scaleX + dx;
		var right = piece(shape, new Rectangle(cut - STRIP, top, b.right + PAD - (cut - STRIP), height), shape.scaleX);
		right.x = middle.x + extra - STRIP * shape.scaleX;
		var index = parent.getChildIndex(shape);
		// Each is added below the one before, so the stretched slice ends up on top, over the ends' overlap.
		for (p in [middle, left, right]) {
			p.scaleY = shape.scaleY;
			p.y = shape.y + top * shape.scaleY;
			parent.addChildAt(p, index);
			added.push(p);
		}
		shape.visible = false;
		hidden.push(shape);
	}

	/**
	 * The stretched middle: its thin slice drawn once into a small picture, as sharp as the shape shows
	 * on screen, stretched sideways to `extra`. A copy of the whole drawing stretched that far would be
	 * drawn wider than graphics cards allow (over 32,767 pixels for the scroll) and show a gap.
	 */
	function slice(shape:Shape, area:Rectangle, extra:Float):Sprite {
		var m = shape.transform.concatenatedMatrix;
		var scale = Math.max(1, Math.sqrt(m.c * m.c + m.d * m.d));
		var picture = new BitmapData(Math.ceil(area.width * scale), Math.ceil(area.height * scale), true, 0);
		picture.draw(shape, new Matrix(scale, 0, 0, scale, -area.x * scale, -area.y * scale), null, null, null, true);
		pictures.push(picture);
		var image = new Bitmap(picture);
		image.smoothing = true;
		image.scaleX = area.width / picture.width;
		image.scaleY = area.height / picture.height;
		var holder = new Sprite();
		holder.addChild(image);
		holder.scaleX = extra / area.width;
		holder.mouseEnabled = false;
		holder.mouseChildren = false;
		return holder;
	}

	/** A copy of a shape's drawing showing only `area`, at `stretch` sideways. */
	function piece(shape:Shape, area:Rectangle, stretch:Float):Sprite {
		var copy = new Shape();
		copy.graphics.copyFrom(shape.graphics);
		var holder = new Sprite();
		holder.addChild(copy);
		holder.scrollRect = area;
		holder.scaleX = stretch;
		holder.mouseEnabled = false;
		holder.mouseChildren = false;
		return holder;
	}

	function shift(target:DisplayObject, dx:Float):Void {
		moved.push({piece: target, x: target.x});
		target.x += dx;
	}

	/** The coin and gem groups draw their box first (a plain shape), then the number and the HOW button. */
	static function hasBox(clip:Null<DisplayObjectContainer>):Bool {
		return clip != null && clip.numChildren > 0 && Std.isOfType(clip.getChildAt(0), Shape);
	}

	/** The box and its number grow to the right; what sits right of the number (HOW, sale label) moves with them. */
	function widenBox(clip:DisplayObjectContainer, field:TextField, extra:Float):Void {
		var end = field.x + field.width;
		for (i in 0...clip.numChildren) {
			var child = clip.getChildAt(i);
			if (child.x >= end)
				shift(child, extra);
		}
		fields.push({field: field, width: field.width});
		field.width += extra;
		var box:Shape = cast clip.getChildAt(0);
		var b = box.getBounds(box);
		stretchShape(box, b.x + b.width / 2, extra, 0);
	}

	/**
	 * Writes coins and gems as set, centered in their boxes. Runs only when the bar is taken, a setting
	 * changes or the currencies change; the game rewrites both numbers then, so both are written again.
	 */
	function refresh():Void {
		if (bar == null || game == null || game.dbAccountInfo == null)
			return;
		var thousands = mark(separator.value);
		var point = mark(decimal.value);
		write(coinField, number(unsigned(game.dbAccountInfo.basicCurrency), coins.value, thousands, point, unitSpace.value), TextFormatAlign.CENTER);
		write(gemField, number(unsigned(game.dbAccountInfo.premiumCurrency), gems.value, thousands, point, unitSpace.value), TextFormatAlign.CENTER);
	}

	/** Sets the text at the art's size, then lets the game shrink it if it still does not fit. */
	static function write(field:TextField, text:String, align:Null<TextFormatAlign>):Void {
		field.text = text;
		var format = field.getTextFormat();
		format.size = NUMBER_SIZE;
		format.align = align;
		field.setTextFormat(format);
		TextUtil.fitToField(field);
	}

	/** The game keeps currencies as unsigned 32-bit numbers (up to 4.294.967.295). */
	static function unsigned(value:Float):Float {
		return value < 0 ? value + 4294967296.0 : value;
	}

	/** A setting's mark: "comma" ",", "dot" ".", "space" " ". */
	static function mark(value:String):String {
		return value == "dot" ? "." : (value == "space" ? " " : ",");
	}

	/**
	 * The amount in the form set: "full" groups thousands with the Thousands mark (467 566), "short"
	 * writes decimals with the Decimal mark (28.4k, 28,4k, 28 4k) and a space before the letter as Unit space
	 * says: "round" for numbers with no decimals (100 k), "decimals" for the others (10,5 k), "both", "off".
	 */
	static function number(value:Float, form:String, thousands:String, point:String, gap:String):String {
		return form == "short" ? short(value, point, gap) : group(value, thousands);
	}

	/** 2345789 -> "2,345,789" with "," as the mark. */
	static function group(value:Float, mark:String):String {
		var n = Math.ffloor(value);
		if (n < 1000)
			return Std.string(Std.int(n));
		var text = "";
		var digits = 0;
		while (n >= 1) {
			if (digits > 0 && digits % 3 == 0)
				text = mark + text;
			var digit = Std.int(n % 10);
			text = digit + text;
			n = Math.ffloor(n / 10);
			digits++;
		}
		return text;
	}

	/** Three digits at most, cut and never rounded up: 23600 -> "23.6k", 2345789 -> "2.34m" (with "." as decimal). */
	static function short(value:Float, decimal:String, gap:String):String {
		if (value < 1000)
			return group(value, "");
		var unit = 1000.0;
		var letter = "k";
		if (value >= 1000000000) {
			unit = 1000000000.0;
			letter = "b";
		} else if (value >= 1000000) {
			unit = 1000000.0;
			letter = "m";
		}
		var whole = Math.ffloor(value / unit);
		var decimals = whole >= 100 ? 0 : (whole >= 10 ? 1 : 2);
		var fraction = "";
		if (decimals > 0) {
			var step = decimals == 1 ? 10.0 : 100.0;
			var cut = Std.int(Math.ffloor(value / (unit / step)) - whole * step);
			fraction = decimals == 2 && cut < 10 ? "0" + cut : Std.string(cut);
			while (fraction.length > 0 && fraction.charAt(fraction.length - 1) == "0")
				fraction = fraction.substr(0, fraction.length - 1);
		}
		var spaced = gap == "both" || gap == (fraction.length > 0 ? "decimals" : "round");
		return Std.int(whole) + (fraction.length > 0 ? decimal + fraction : "") + (spaced ? " " : "") + letter;
	}

	/** A town screen opened: the game sets its title right after, so fit it on the next frame. */
	function onScreenAdded(event:Event):Void {
		var screen:DisplayObject = cast event.target;
		if (screen.parent == screens)
			checkSoon();
	}

	function checkSoon():Void {
		if (checkPending || bar == null)
			return;
		checkPending = true;
		bar.addEventListener(Event.ENTER_FRAME, onCheckListener);
	}

	function onCheck(_:Event):Void {
		if (bar != null)
			bar.removeEventListener(Event.ENTER_FRAME, onCheckListener);
		checkPending = false;
		if (title == null)
			return;
		var town = game == null ? null : Std.downcast(game.mainStateMachine.currentState, TownState);
		var screens = town == null ? null : town.townStateMachine;
		if (screens != null && screens.currentState != null && screens.currentStateName == "SkillsTownSubState"
			&& title.text != COLISEUM_TITLE) {
			titleBefore = title.text;
			title.text = COLISEUM_TITLE;
		}
		fitTitle();
	}

	/** The game's fitting only shrinks a title: start each one at the art's size, then let it shrink to fit. */
	function fitTitle():Void {
		var format = title.getTextFormat();
		format.size = titleSize;
		title.setTextFormat(format);
		TextUtil.fitToField(title);
	}

	/** The daily button: the game's mystery box with a gem badge, as tall as the coin group, left of it. */
	function makeDaily(coin:Rectangle):Void {
		var button = new Sprite();
		button.buttonMode = true;
		button.useHandCursor = true;
		button.mouseChildren = false;
		button.addEventListener(MouseEvent.CLICK, onDailyClick);
		button.addEventListener(MouseEvent.ROLL_OVER, onDailyOver);
		button.addEventListener(MouseEvent.ROLL_OUT, onDailyOut);
		daily = button;
		tip = new DailyTip(game);
		bar.addChild(button);
		added.push(button);
		game.assetLoadingComponent.getSwfAsset(DBFacade.buildFullDownloadPath(ICONS), function(asset:SwfAsset) {
			// The bar may have left while the art loaded.
			if (daily != button)
				return;
			var box = icon(asset, DAILY_BOX, coin.height * DAILY_SIZE);
			var gem = icon(asset, DAILY_GEM, coin.height * DAILY_SIZE * DAILY_GEM_SIZE);
			if (box == null) {
				ctx.log("daily box art not found: no daily button");
				return;
			}
			place(button, box, 0, 0);
			// The gem sits over the box's right side, half on it, a little low.
			if (gem != null) {
				var b = box.getBounds(button);
				place(button, gem, b.right - gem.width * 0.5, b.y + (b.height - gem.height) * 0.7);
			}
			button.x = coin.x - DAILY_GAP - button.width;
			button.y = coin.y + (coin.height - button.height) / 2;
		});
	}

	/** One of the game's item icons, still, at `height`. */
	static function icon(asset:SwfAsset, name:String, height:Float):Null<DisplayObject> {
		// The game's own way to build a symbol of its art (most are pre-converted, not plain classes).
		var clip = Std.downcast(asset.instantiateRuntimeSymbol(name, []), DisplayObject);
		if (clip == null)
			return null;
		var movie = Std.downcast(clip, MovieClip);
		if (movie != null)
			movie.stop();
		if (clip.height > 0)
			clip.scaleX = clip.scaleY = height / clip.height;
		return clip;
	}

	/** Adds `clip` to `button` with its top-left corner at (x, y). */
	static function place(button:Sprite, clip:DisplayObject, x:Float, y:Float):Void {
		button.addChild(clip);
		var b = clip.getBounds(button);
		clip.x += x - b.x;
		clip.y += y - b.y;
	}

	/** Opens the daily reward window as the game's Home key does (forced open, so it shows today's reward). */
	function onDailyClick(_:MouseEvent):Void {
		if (bar == null || game == null || game.sceneGraphManager.popupCurtainShown)
			return;
		ctx.log("daily button pressed");
		if (tip != null)
			tip.hide();
		new UIDailyRewards(game, null, true);
	}

	/** The game's own button glow and tooltip on hover. */
	function onDailyOver(_:MouseEvent):Void {
		if (daily == null)
			return;
		daily.filters = [DBGlobal.UI_ROLLOVER_FILTER];
		if (tip != null)
			tip.show(daily);
	}

	function onDailyOut(_:MouseEvent):Void {
		if (daily != null)
			daily.filters = [];
		if (tip != null)
			tip.hide();
	}

	/** Undoes every change to the bar and lets go of it, its pieces and the listeners. */
	function giveBack():Void {
		if (bar == null)
			return;
		var root = bar;
		bar = null;
		root.removeEventListener(Event.REMOVED_FROM_STAGE, onBarGoneListener);
		root.removeEventListener(Event.ENTER_FRAME, onCheckListener);
		checkPending = false;
		if (game != null)
			game.eventManager.removeEventListener("CurrencyUpdatedAccountEvent", onCurrencyListener);
		if (screens != null)
			screens.removeEventListener(Event.ADDED, onScreenAddedListener);
		if (daily != null) {
			daily.removeEventListener(MouseEvent.CLICK, onDailyClick);
			daily.removeEventListener(MouseEvent.ROLL_OVER, onDailyOver);
			daily.removeEventListener(MouseEvent.ROLL_OUT, onDailyOut);
		}
		daily = null;
		if (tip != null)
			tip.dispose();
		tip = null;
		for (p in added)
			if (p.parent != null)
				p.parent.removeChild(p);
		added = [];
		for (picture in pictures)
			picture.dispose();
		pictures = [];
		for (m in moved)
			m.piece.x = m.x;
		moved = [];
		for (shape in hidden)
			shape.visible = true;
		hidden = [];
		for (f in fields)
			f.field.width = f.width;
		fields = [];
		if (game != null && game.dbAccountInfo != null) {
			write(coinField, group(unsigned(game.dbAccountInfo.basicCurrency), ""), coinAlign);
			write(gemField, group(unsigned(game.dbAccountInfo.premiumCurrency), ""), gemAlign);
		}
		if (title.text == COLISEUM_TITLE && titleBefore != null)
			title.text = titleBefore;
		titleBefore = null;
		title.width = titleWidth;
		fitTitle();
		title = null;
		coinClip = null;
		coinField = null;
		gemField = null;
		ctx.log("gave the town top bar back");
	}
}
