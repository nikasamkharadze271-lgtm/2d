extends Control
## Shop screen, test-mode ad / purchase dialogs and toast messages.
## Lives in the StoreUI autoload (a CanvasLayer above every scene), so the menu
## and the arena can both open it. Swallows all input while something is open.

const Cfg = preload("res://scripts/store/store_config.gd")
const Trails = preload("res://scripts/store/trails.gd")

const ACCENT := Color(0.34, 1.0, 0.78)        # the game's HUD teal
const GOLD := Color(0.95, 0.96, 0.68)
const INK := Color(0.86, 0.9, 0.96)
const DIM := Color(0.6, 0.67, 0.78)
const PREVIEW_COLORS := [Color("#5ba8ff"), Color("#f0546b"), Color("#f6e86b"), Color("#57ffd2"), Color("#b86cff"), Color.WHITE]

var is_open := false
var t := 0.0
var btns := {}               # id -> Rect2, rebuilt every draw
var box: StyleBoxFlat
var toasts: Array = []       # [text, color, age]
var font: Font

# Test ad state.
var ad_kind := ""
var ad_t := 0.0
var ad_cb: Callable
# Test purchase state.
var buy_product := {}
var buy_price := ""
var buy_cb: Callable

const AD_REWARD_TIME := 5.0
const AD_SKIP_TIME := 2.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font = ThemeDB.fallback_font
	box = StyleBoxFlat.new()
	box.set_corner_radius_all(8)
	box.set_border_width_all(1)
	Shop.message.connect(func(text: String, col: Color) -> void:
		toasts.append([text, col, 0.0]))
	Shop.test_ad_requested.connect(_on_test_ad)
	Shop.test_purchase_requested.connect(_on_test_purchase)
	Shop.changed.connect(queue_redraw)


func open() -> void:
	is_open = true
	t = 0.0


func close() -> void:
	is_open = false


func modal_active() -> bool:
	return ad_kind != "" or not buy_product.is_empty()


func blocking() -> bool:
	return is_open or modal_active()


func _process(delta: float) -> void:
	t += delta
	if ad_kind != "":
		ad_t += delta
	for m in toasts:
		m[2] += delta
	toasts = toasts.filter(func(m): return m[2] < 2.8)
	queue_redraw()


# ------------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if not blocking():
		return
	var pos := Vector2.INF
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed \
			and not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true):
		pos = event.position
	if pos != Vector2.INF:
		for id in btns:
			if btns[id].has_point(pos):
				btns.clear()  # one press per click, even if touch also sends a mouse event
				_press(id)
				break
	elif event.is_action_pressed("ui_cancel"):
		if not buy_product.is_empty():
			_press("buy_cancel")
		elif ad_kind == "" and is_open:
			close()
	get_viewport().set_input_as_handled()


func _press(id: String) -> void:
	if id == "buy_ok" or id == "buy_cancel":
		var cb := buy_cb
		buy_product = {}
		buy_cb = Callable()
		if cb.is_valid():
			cb.call(id == "buy_ok")
		return
	if id.begins_with("ad_close"):
		var earned := ad_kind == "rewarded" and ad_t >= AD_REWARD_TIME
		var cb := ad_cb
		ad_kind = ""
		ad_cb = Callable()
		if cb.is_valid():
			cb.call(earned)
		return
	if modal_active():
		return
	if id == "close":
		close()
	elif id == "restore":
		Shop.restore_purchases()
	elif id == "free_gems":
		Shop.watch_ad_for_gems()
	elif id.begins_with("p:"):
		Shop.buy(id.substr(2))
	elif id.begins_with("t:"):
		var tid := id.substr(2)
		if Shop.has_trail(tid):
			Shop.equip_trail(tid)
		elif not Shop.buy_trail(tid):
			Shop.notify("Not enough shards - survive longer or grab some free ones.", Color("ff8a95"))


func _on_test_ad(kind: String, cb: Callable) -> void:
	ad_kind = kind
	ad_t = 0.0
	ad_cb = cb


func _on_test_purchase(p: Dictionary, price: String, cb: Callable) -> void:
	buy_product = p
	buy_price = price
	buy_cb = cb


# ------------------------------------------------------------------ helpers

func txt(s: String, pos: Vector2, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT,
		width: float = -1.0, outline_col := Color(0.0, 0.0, 0.0, 0.6), outline := 4) -> void:
	if align == HORIZONTAL_ALIGNMENT_CENTER and width < 0.0:
		pos.x -= 600.0
		width = 1200.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT and width < 0.0:
		pos.x -= 1200.0
		width = 1200.0
	if outline > 0:
		draw_string_outline(font, pos, s, align, width, size, outline, outline_col)
	draw_string(font, pos, s, align, width, size, col)


func ctxt(s: String, cx: float, y: float, size: int, col: Color) -> void:
	txt(s, Vector2(cx, y), size, col, HORIZONTAL_ALIGNMENT_CENTER)


## Small hexagonal crystal: the "shard" currency icon. Static so HUDs can reuse it.
static func shard_icon(ci: CanvasItem, c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 6:
		pts.append(c + Vector2.from_angle(-PI / 2.0 + i * TAU / 6.0) * Vector2(r * 0.82, r))
	ci.draw_colored_polygon(pts, Color("#1fae8c"))
	ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c, pts[5]]), Color("#9dffe6"))
	ci.draw_colored_polygon(PackedVector2Array([c, pts[2], pts[3], pts[4]]), Color("#13705c"))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color("#06241e"), maxf(1.2, r * 0.14), true)


func _card(r: Rect2, fill: Color, border: Color) -> void:
	box.bg_color = fill
	box.border_color = border
	box.draw(get_canvas_item(), r)


func _btn(id: String, r: Rect2, label: String, fill: Color, enabled := true, size := 16, ink := Color.WHITE) -> void:
	var f := fill if enabled else Color(0.12, 0.14, 0.19)
	_card(r, f, f.lightened(0.25) if enabled else Color(0.22, 0.26, 0.34))
	var c := r.get_center()
	txt(label, Vector2(c.x, c.y + size * 0.36), size, ink if enabled else Color(0.48, 0.53, 0.62),
		HORIZONTAL_ALIGNMENT_CENTER, -1.0, Color(0, 0, 0, 0.5), 3)
	if enabled:
		btns[id] = r


func _shard_amount(c: Vector2, n: int, size: int) -> void:
	var s := str(n)
	var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := c.x - (w + size * 1.1) * 0.5
	shard_icon(self, Vector2(x + size * 0.4, c.y - size * 0.33), size * 0.45)
	txt(s, Vector2(x + size * 1.0, c.y), size, Color.WHITE)


# --------------------------------------------------------------------- draw

func _draw() -> void:
	btns.clear()
	if is_open:
		_draw_shop()
	if not buy_product.is_empty():
		btns.clear()
		_draw_buy_dialog()
	if ad_kind != "":
		btns.clear()
		_draw_test_ad()
	_draw_toasts()


func _draw_shop() -> void:
	var sz := get_viewport_rect().size
	var cx := sz.x * 0.5
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.012, 0.016, 0.03, 0.95))
	for i in 10:
		var y := fmod(t * 14.0 + i * 70.0, sz.y + 120.0) - 60.0
		draw_line(Vector2(-100, y), Vector2(sz.x + 100, y + 110), Color(ACCENT, 0.035), 2.0)
	ctxt("SHOP", cx, 50, 40, ACCENT)
	if Shop.is_test_mode():
		ctxt("TEST MODE  -  ads and purchases are simulated, no real money is charged",
			cx, 76, 13, Color("6fe3ff"))

	# Shard wallet + close button (top right).
	var wallet := Rect2(sz.x - 222, 14, 146, 44)
	_card(wallet, Color(0.045, 0.05, 0.075), Color(ACCENT, 0.4))
	shard_icon(self, wallet.position + Vector2(24, 22), 12)
	txt(str(Shop.gems), wallet.position + Vector2(44, 30), 22, Color.WHITE)
	_btn("close", Rect2(sz.x - 64, 12, 48, 48), "X", Color(0.16, 0.19, 0.26), true, 22)

	var col_w := minf(440.0, (sz.x - 60.0) * 0.5)
	var lx := cx - col_w - 10
	var rx := cx + 10
	var top := 104.0

	# --- Left: real-money products.
	txt("SUPPORT THE GAME", Vector2(lx, top), 14, DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Color(0, 0, 0, 0), 0)
	var y := top + 20
	var small: Array = []
	for p in Cfg.PRODUCTS:
		if p.get("featured", false):
			_product_card(p, Rect2(lx, y, col_w, 96), true)
			y += 106
		else:
			small.append(p)
	var cw := (col_w - 10) / 2.0
	for i in small.size():
		var r := Rect2(lx + (i % 2) * (cw + 10), y + (i / 2) * 100, cw, 90)
		_product_card(small[i], r, false)
	y += ceili(small.size() / 2.0) * 100
	_btn("restore", Rect2(lx, y + 2, 170, 32), "Restore purchases", Color(0.13, 0.16, 0.22), true, 13)
	txt("Shards and trails are cosmetic - no pay-to-win.", Vector2(lx + 180, y + 23), 12, Color(0.45, 0.5, 0.6),
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, Color(0, 0, 0, 0), 0)

	# --- Right: trails for shards.
	txt("TRAILS", Vector2(rx, top), 14, DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Color(0, 0, 0, 0), 0)
	var tw := (col_w - 20) / 3.0
	var th := 140.0
	for i in Cfg.TRAILS.size():
		var tr: Dictionary = Cfg.TRAILS[i]
		var r := Rect2(rx + (i % 3) * (tw + 10), top + 20 + (i / 3) * (th + 10), tw, th)
		_trail_card(tr, r)
	var fr := Rect2(rx, top + 20 + 2 * (th + 10), col_w, 64)
	_card(fr, Color(0.03, 0.09, 0.09), Color(ACCENT, 0.45))
	shard_icon(self, fr.position + Vector2(28, 32), 15)
	txt("FREE SHARDS", fr.position + Vector2(52, 27), 17, ACCENT)
	var left: int = Shop.free_gem_ads_left()
	txt("Watch a short ad: +%d  (%d left today)" % [Cfg.FREE_GEMS_PER_AD, left],
		fr.position + Vector2(52, 48), 12, DIM)
	var can_ad: bool = left > 0 and Shop.rewarded_ready()
	_btn("free_gems", Rect2(fr.end.x - 128, fr.position.y + 14, 116, 36),
		"WATCH AD" if left > 0 else "COME BACK", Color(0.07, 0.42, 0.36), can_ad, 15)


func _product_card(p: Dictionary, r: Rect2, featured: bool) -> void:
	var owned: bool = Shop.is_owned_product(p["id"])
	var border := Color(GOLD, 0.85) if featured else Color(0.22, 0.26, 0.34)
	_card(r, Color(0.07, 0.07, 0.1, 0.97) if featured else Color(0.045, 0.05, 0.075, 0.97), border)
	var x := r.position.x + 14
	var buy_col := Color(0.09, 0.45, 0.32)
	if featured:
		_card(Rect2(r.position.x + 12, r.position.y - 9, 96, 20), GOLD, Color(0.5, 0.45, 0.1))
		txt("BEST VALUE", Vector2(r.position.x + 60, r.position.y + 6), 12, Color(0.16, 0.13, 0.02),
			HORIZONTAL_ALIGNMENT_CENTER, -1.0, Color(0, 0, 0, 0), 0)
		txt(p["title"], Vector2(x, r.position.y + 36), 24, GOLD)
		txt(p["desc"], Vector2(x, r.position.y + 58), 13, INK)
		var head := Vector2(x + 140, r.position.y + 78)
		Trails.draw(self, "prism", Trails.preview_points(head, t, 130.0), Color.WHITE, t)
		draw_circle(head, 5, Color.WHITE)
		_btn("p:" + p["id"], Rect2(r.end.x - 136, r.position.y + 24, 122, 46),
			"OWNED" if owned else Shop.price_of(p["id"]), buy_col, not owned and not Shop.busy, 20)
		return
	if p["gems"] > 0 and p["kind"] == "consumable":
		shard_icon(self, Vector2(x + 9, r.position.y + 20), 9)
		txt(p["title"], Vector2(x + 24, r.position.y + 26), 16, Color.WHITE)
	else:
		txt(p["title"], Vector2(x, r.position.y + 26), 16, Color.WHITE)
	txt(p["desc"], Vector2(x, r.position.y + 44), 12, DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Color(0, 0, 0, 0), 0)
	_btn("p:" + p["id"], Rect2(r.position.x + 12, r.end.y - 38, r.size.x - 24, 30),
		"OWNED" if owned else Shop.price_of(p["id"]), buy_col, not owned and not Shop.busy, 15)


func _trail_card(tr: Dictionary, r: Rect2) -> void:
	var id: String = tr["id"]
	var has: bool = Shop.has_trail(id)
	var equipped: bool = Shop.equipped_trail == id
	_card(r, Color(0.045, 0.05, 0.075, 0.97), GOLD if equipped else Color(0.22, 0.26, 0.34))
	var head := Vector2(r.position.x + r.size.x * 0.74, r.position.y + 46)
	var pts := Trails.preview_points(head, t + r.position.x * 0.01, r.size.x * 0.58)
	var body: Color = PREVIEW_COLORS[(int(t / 1.5) + int(r.position.x / 10.0)) % PREVIEW_COLORS.size()]
	Trails.draw(self, id, pts, body, t)
	draw_circle(head, 8, body)
	draw_arc(head, 8, 0, TAU, 20, Color(0.02, 0.025, 0.04), 2.0, true)
	ctxt(tr["name"], r.get_center().x, r.position.y + 88, 15, Color.WHITE)
	var br := Rect2(r.position.x + 10, r.end.y - 40, r.size.x - 20, 30)
	if equipped:
		_btn("t:" + id, br, "EQUIPPED", Color(0.55, 0.52, 0.2), false, 13)
	elif has:
		_btn("t:" + id, br, "EQUIP", Color(0.16, 0.28, 0.44), true, 14)
	elif tr["cost"] < 0:
		_btn("t:" + id, br, "STARTER PACK", Color(0.16, 0.28, 0.44), false, 11)
	else:
		var afford: bool = Shop.gems >= tr["cost"]
		_btn("t:" + id, br, "", Color(0.07, 0.42, 0.36) if afford else Color(0.14, 0.16, 0.21), true, 14)
		_shard_amount(br.get_center() + Vector2(0, 6), tr["cost"], 15)


func _draw_buy_dialog() -> void:
	var sz := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.6))
	var r := Rect2(sz.x * 0.5 - 240, sz.y * 0.5 - 145, 480, 290)
	_card(r, Color(0.045, 0.05, 0.075), Color("6fe3ff"))
	var cx := sz.x * 0.5
	ctxt("TEST PURCHASE", cx, r.position.y + 42, 24, Color("6fe3ff"))
	ctxt(buy_product.get("title", ""), cx, r.position.y + 88, 28, Color.WHITE)
	ctxt(buy_product.get("desc", ""), cx, r.position.y + 116, 15, INK)
	ctxt(buy_price, cx, r.position.y + 156, 26, Color("7be08f"))
	ctxt("No real money is charged. On Google Play the real payment sheet opens here.",
		cx, r.position.y + 186, 12, DIM)
	_btn("buy_cancel", Rect2(cx - 190, r.end.y - 66, 170, 48), "CANCEL", Color(0.32, 0.14, 0.2), true, 18)
	_btn("buy_ok", Rect2(cx + 20, r.end.y - 66, 170, 48), "BUY", Color(0.09, 0.45, 0.32), true, 20)


func _draw_test_ad() -> void:
	var sz := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.01, 0.01, 0.02, 0.97))
	var cx := sz.x * 0.5
	var r := Rect2(cx - 300, sz.y * 0.5 - 170, 600, 340)
	_card(r, Color(0.08, 0.05, 0.14), Color("b86cff"))
	ctxt("TEST AD", cx, r.position.y + 80, 54, Color("b86cff"))
	var kind := "Rewarded video" if ad_kind == "rewarded" else "Interstitial"
	ctxt(kind + " - a real AdMob ad plays here on a phone.", cx, r.position.y + 122, 16, INK)
	# Fake progress bar.
	var total := AD_REWARD_TIME if ad_kind == "rewarded" else AD_SKIP_TIME
	var frac := clampf(ad_t / total, 0.0, 1.0)
	var bar := Rect2(r.position.x + 70, r.position.y + 170, r.size.x - 140, 14)
	draw_rect(bar, Color(0.17, 0.13, 0.25))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color("b86cff"))
	if ad_kind == "rewarded":
		if frac < 1.0:
			ctxt("Reward in %d..." % ceili(AD_REWARD_TIME - ad_t), cx, r.position.y + 228, 20, Color.WHITE)
		else:
			ctxt("Reward earned!", cx, r.position.y + 228, 22, Color("7be08f"))
		# Can close any time; closing early forfeits the reward (like real ads).
		_btn("ad_close_x", Rect2(r.end.x - 52, r.position.y + 10, 40, 40), "X", Color(0.22, 0.16, 0.34), true, 18)
		if frac >= 1.0:
			_btn("ad_close", Rect2(cx - 100, r.end.y - 70, 200, 50), "CLOSE", Color(0.09, 0.45, 0.32), true, 20)
	else:
		if frac < 1.0:
			ctxt("You can close in %d..." % ceili(AD_SKIP_TIME - ad_t), cx, r.position.y + 228, 18, DIM)
		else:
			_btn("ad_close", Rect2(cx - 100, r.end.y - 70, 200, 50), "CLOSE AD", Color(0.16, 0.28, 0.44), true, 20)
		ctxt("Buy Remove Ads in the shop to skip these.", cx, r.end.y - 84, 13, DIM)


func _draw_toasts() -> void:
	if toasts.is_empty():
		return
	var sz := get_viewport_rect().size
	var m = toasts[toasts.size() - 1]
	var age: float = m[2]
	var a := minf(1.0, minf(age / 0.15, (2.8 - age) / 0.4))
	var w: float = font.get_string_size(m[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 40
	var r := Rect2(sz.x * 0.5 - w * 0.5, sz.y - 70 + (1.0 - a) * 20.0, w, 42)
	var col: Color = m[1]
	_card(r, Color(0.02, 0.025, 0.045, 0.95 * a), Color(col.r, col.g, col.b, a))
	ctxt(m[0], sz.x * 0.5, r.position.y + 27, 17, Color(col.r, col.g, col.b, a))
