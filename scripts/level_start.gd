class_name LevelStart
extends RefCounted
## Bölüm giriş penceresi (hedefler + bölüm başı güçlendiricileri + Oyna) ve "can kalmadı" penceresi.

const COLOR_TEX := {
	"yildiz": "res://assets/tiles/yildiz.png",
	"kristal": "res://assets/tiles/kristal.png",
	"yaprak": "res://assets/tiles/yaprak.png",
	"ay": "res://assets/tiles/ay.png",
	"alev": "res://assets/tiles/alev.png",
	"box": "res://assets/obstacles/sandik1.png",
	"chain": "res://assets/obstacles/zincir.png",
	"shadow": "res://assets/obstacles/golge.png",
	"jar": "res://assets/obstacles/kavanoz.png",
	"gold": "res://assets/ui/altin.png",
}
const BOOSTER_TEX := {
	"globe": "res://assets/specials/kure.png",
	"bomb": "res://assets/specials/bomba.png",
	"rocket": "res://assets/specials/roket.png",
}


static func level_data(n: int) -> Dictionary:
	var d := Levels.load_level(n)
	return {} if d.has("error") else d


## Can varsa giriş penceresini, yoksa "can kalmadı" penceresini açar.
## on_play(), Oyna'ya basılınca (seçilen güçlendiriciler Progress.start_boosters'a yazıldıktan sonra) çağrılır.
static func open(parent: Node, n: int, on_play: Callable) -> UiPopup:
	Progress.refresh_lives()
	if Progress.lives <= 0:
		return no_lives(parent)
	var p := UiPopup.open(parent, tr_("LEVEL_BTN") % n)
	var data := level_data(n)

	# Hedefler
	var goal_panel := UiPopup.box()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 46)
	goal_panel.add_child(row)
	var goals: Dictionary = data.get("goals", {})
	for k in goals.keys():
		row.add_child(goal_icon(k, int(goals[k]), 120.0))
	p.body.add_child(goal_panel)

	# Güçlendiriciler
	var unlocked := n >= Progress.BOOSTER_UNLOCK
	var pick_l := UiKit.label(tr_("BOOSTERS_PICK"), 44, UiKit.CREAM, 9)
	p.body.add_child(pick_l)
	var chosen := {}
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 34)
	for k in Progress.BOOSTER_KEYS:
		brow.add_child(_booster_slot(k, unlocked, chosen, func():
			Shop.buy_booster(parent, k, false, func():
				p.queue_free()
				open(parent, n, on_play))))
	p.body.add_child(brow)
	if unlocked and n == Progress.BOOSTER_UNLOCK and not Progress.was_seen("start_boosters"):
		Progress.mark_seen("start_boosters")
		_booster_tutorial(p, brow)
	if not unlocked:
		p.body.add_child(UiPopup.text(tr_("BOOSTERS_LOCKED") % Progress.BOOSTER_UNLOCK, 34))

	var play := UiKit.button(tr_("BTN_PLAY"), "green", Vector2(520, 150), 64)
	play.pressed.connect(func():
		var keys := []
		for k in Progress.BOOSTER_KEYS:
			if chosen.get(k, false):
				keys.append(k)
		Progress.use_boosters(keys)
		Progress.start_boosters = keys
		p.close()
		on_play.call())
	p.body.add_child(UiPopup.centered(play))
	return p


static func tr_(key: String) -> String:
	return TranslationServer.translate(key)


## Hedef simgesi: sağ altında beyaz, dış çizgili sayı.
static func goal_icon(k: String, count: int, size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new()
	t.texture = load(COLOR_TEX.get(k, COLOR_TEX["yildiz"]))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(t)
	var l := UiKit.label(str(count), maxi(int(size * 0.5), 30), Color.WHITE, maxi(int(size * 0.1), 8))
	l.name = "Count"
	if k == "gold":
		l.text = ""
	l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l.offset_left = -size * 0.9
	l.offset_top = -size * 0.5
	l.offset_right = size * 0.22
	l.offset_bottom = size * 0.14
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	c.add_child(l)
	return c


static func _booster_tutorial(p: UiPopup, brow: Control) -> void:
	await p.get_tree().create_timer(0.55).timeout
	if not is_instance_valid(brow):
		return
	var spot: Control
	spot = Tutor.spotlight(p, brow.get_global_rect().grow(16), tr_("TUT_START_BOOSTERS"), func(): spot.queue_free())
	for c in brow.get_children():
		if c is Control:
			c.gui_input.connect(func(e: InputEvent):
				if e is InputEventMouseButton and not e.pressed and is_instance_valid(spot):
					spot.queue_free())


static func _booster_slot(k: String, unlocked: bool, chosen: Dictionary, on_buy: Callable) -> Control:
	var size := 190.0
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	# Turkuaz kare yuva (alt menüdeki seçili sekme karesiyle aynı aile)
	var disc := TextureRect.new()
	disc.texture = UiKit.SQUARE
	disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	disc.stretch_mode = TextureRect.STRETCH_SCALE
	disc.set_anchors_preset(Control.PRESET_FULL_RECT)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(disc)
	var icon := TextureRect.new()
	icon.texture = load(BOOSTER_TEX[k])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 32
	icon.offset_top = 30
	icon.offset_right = -32
	icon.offset_bottom = -34
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(icon)
	var have: int = Progress.boosters.get(k, 0)
	# Kırmızı sayı rozeti
	var badge := Panel.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color("e0362c")
	bsb.border_color = Color.WHITE
	bsb.set_border_width_all(5)
	bsb.set_corner_radius_all(40)
	badge.add_theme_stylebox_override("panel", bsb)
	badge.position = Vector2(size - 72, size - 72)
	badge.size = Vector2(78, 78)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(badge)
	var bl := UiKit.label(str(have), 42, Color.WHITE, 8, Color("6e0a0a"))
	bl.set_anchors_preset(Control.PRESET_FULL_RECT)
	badge.add_child(bl)
	# Seçilince yeşil tik
	var tick := TextureRect.new()
	tick.texture = load("res://assets/ui/tamam.png")
	tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tick.position = Vector2(size - 80, size - 84)
	tick.size = Vector2(92, 92)
	tick.visible = false
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(tick)
	if not unlocked:
		icon.modulate = Color(0.45, 0.45, 0.55)
		disc.modulate = Color(0.6, 0.62, 0.66)
		badge.visible = false
		var lock := TextureRect.new()
		lock.texture = load("res://assets/ui/kilit_yuva.png")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock.offset_left = 30
		lock.offset_top = 22
		lock.offset_right = -30
		lock.offset_bottom = -38
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(lock)
		var ll := UiKit.label(tr_("SLOT_LEVEL") % Progress.BOOSTER_UNLOCK, 40, UiKit.CREAM, 9)
		ll.set_anchors_preset(Control.PRESET_FULL_RECT)
		ll.offset_top = size * 0.42
		ll.offset_bottom = -size * 0.2
		c.add_child(ll)
		UiKit.tactile_area(c, func(): pass)
		return c
	if have <= 0:
		bsb.bg_color = Color("3fbf2c")
		bl.text = "+"
		UiKit.tactile_area(c, on_buy)
		return c
	UiKit.tactile_area(c, func():
		var on: bool = not chosen.get(k, false)
		chosen[k] = on
		tick.visible = on
		badge.visible = not on
		disc.modulate = Color(0.62, 1.0, 0.5) if on else Color.WHITE)
	return c


## Can kalmadığında: kırık kalp, kalan süre.
static func no_lives(parent: Node) -> UiPopup:
	var p := UiPopup.open(parent, tr_("NO_LIVES_TITLE"))
	var bx := UiPopup.box()
	bx.get_node("Items").add_child(UiPopup.centered(_heart(220.0)))
	var l := UiPopup.box_text("", 44)
	bx.get_node("Items").add_child(l)
	p.body.add_child(bx)
	var upd := func():
		l.text = tr_("NEXT_LIFE") % UiKit.clock(Progress.seconds_to_next_life())
	upd.call()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(upd)
	p.add_child(timer)
	p.body.add_child(UiPopup.centered(Shop.coin_balance()))
	var refill := Shop.price_button(tr_("REFILL_LIVES"), Progress.REFILL_LIVES_PRICE, func():
		Shop.refill_lives(parent, func(): p.close()))
	refill.custom_minimum_size = Vector2(600, 150)
	p.body.add_child(UiPopup.centered(refill))
	return p


static func _heart(size: float) -> Control:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/kirik_kalp.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Bölümden çıkma onayı. on_quit, kırmızı "Çık"a basılınca çağrılır; vazgeçmek için X.
static func quit_confirm(parent: Node, on_quit: Callable) -> UiPopup:
	var p := UiPopup.open(parent, tr_("QUIT_TITLE"), 820)
	var bx := UiPopup.box()
	var v: VBoxContainer = bx.get_node("Items")
	v.add_child(UiPopup.centered(_heart(200.0)))
	v.add_child(UiPopup.box_text(tr_("QUIT_TEXT"), 46))
	p.body.add_child(bx)
	var give := UiKit.button(tr_("BTN_QUIT"), "red", Vector2(560, 150), 64)
	give.pressed.connect(func():
		p.close()
		on_quit.call())
	p.body.add_child(UiPopup.centered(give))
	return p


## Oyundan çıkma onayı (ana menüde geri tuşu).
static func exit_game_confirm(parent: Node) -> UiPopup:
	var p := UiPopup.open(parent, tr_("EXIT_TITLE"), 820)
	var bx := UiPopup.box()
	bx.get_node("Items").add_child(UiPopup.box_text(tr_("EXIT_TEXT"), 46))
	bx.custom_minimum_size = Vector2(0, 200)
	p.body.add_child(bx)
	var q := UiKit.button(tr_("BTN_QUIT"), "red", Vector2(560, 150), 64)
	q.pressed.connect(func(): p.get_tree().quit())
	p.body.add_child(UiPopup.centered(q))
	return p
