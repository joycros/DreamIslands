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
	var f := FileAccess.open("res://levels/level_%02d.json" % n, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}


## Can varsa giriş penceresini, yoksa "can kalmadı" penceresini açar.
## on_play(), Oyna'ya basılınca (seçilen güçlendiriciler Progress.start_boosters'a yazıldıktan sonra) çağrılır.
static func open(parent: Node, n: int, on_play: Callable) -> UiPopup:
	Progress.refresh_lives()
	if Progress.lives <= 0:
		return no_lives(parent)
	var p := UiPopup.open(parent, tr_("LEVEL_BTN") % n)
	var data := level_data(n)

	# Hedefler
	var goal_panel := PanelContainer.new()
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color("ead8b8")
	gsb.set_corner_radius_all(36)
	gsb.content_margin_top = 18
	gsb.content_margin_bottom = 18
	gsb.content_margin_left = 20
	gsb.content_margin_right = 20
	goal_panel.add_theme_stylebox_override("panel", gsb)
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
	p.body.add_child(UiKit.label(tr_("BOOSTERS_PICK"), 44, Color("9a4a1e"), 0))
	var chosen := {}
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 40)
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
	var disc := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("6a3fcf")
	sb.border_color = Color("f3c35b")
	sb.set_border_width_all(7)
	sb.set_corner_radius_all(int(size / 2))
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 5)
	disc.add_theme_stylebox_override("panel", sb)
	disc.set_anchors_preset(Control.PRESET_FULL_RECT)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(disc)
	var icon := TextureRect.new()
	icon.texture = load(BOOSTER_TEX[k])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 26
	icon.offset_top = 26
	icon.offset_right = -26
	icon.offset_bottom = -26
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
		sb.bg_color = Color("4a3a7a")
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
		var ll := UiKit.label(tr_("SLOT_LEVEL") % Progress.BOOSTER_UNLOCK, 40, Color("7a3a08"), 0)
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
		sb.border_color = Color("7dff5a") if on else Color("f3c35b"))
	return c


## Can kalmadığında: kırık kalp, kalan süre.
static func no_lives(parent: Node) -> UiPopup:
	var p := UiPopup.open(parent, tr_("NO_LIVES_TITLE"))
	p.body.add_child(_heart(260.0))
	var l := UiPopup.text("", 44)
	p.body.add_child(l)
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
	refill.custom_minimum_size = Vector2(480, 160)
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


## Bölümden çıkma onayı. on_quit, "Vazgeç"e basılınca çağrılır; X pencereyi kapatır.
static func quit_confirm(parent: Node, on_quit: Callable) -> UiPopup:
	var p := UiPopup.open(parent, tr_("QUIT_TITLE"))
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("ead8b8")
	sb.set_corner_radius_all(36)
	sb.content_margin_top = 24
	sb.content_margin_bottom = 30
	box.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	v.add_child(UiPopup.centered(_heart(240.0)))
	v.add_child(UiKit.label(tr_("QUIT_TEXT"), 48, Color("a43a2a"), 0))
	p.body.add_child(box)
	var give := UiKit.button(tr_("BTN_GIVE_UP"), "red", Vector2(560, 150), 64)
	give.pressed.connect(func():
		p.close()
		on_quit.call())
	p.body.add_child(UiPopup.centered(give))
	return p
