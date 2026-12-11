extends Node2D
## Ana menü: oyun adı, Oyna düğmesi, bölüm seçme.

const GOLD := Color("f3c35b")

var stars: Array = []
var levels_overlay: Control
var hud_root: Control
var toast: Label


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if Array(args).any(func(a): return a.begins_with("--tut-shot")) or "--autotest" in args or Array(args).any(func(a): return a.begins_with("--balance")):
		get_tree().change_scene_to_file.call_deferred("res://scenes/game.tscn")
		return
	randomize()
	for i in 90:
		stars.append(Vector3(randf(), randf(), randf_range(1.5, 4.5)))
	_build_ui()
	get_viewport().size_changed.connect(queue_redraw)
	for a in args:
		if a.begins_with("--menu-shot="):
			_shot(a.substr(12))


func _shot(path: String) -> void:
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	_open_levels()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_levels.png"))
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if levels_overlay and levels_overlay.visible:
			levels_overlay.visible = false
		else:
			get_tree().quit()


func _draw() -> void:
	var vs := get_viewport_rect().size
	var top := Color("4a2f9e")
	var bottom := Color("0f0828")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(vs.x, 0), vs, Vector2(0, vs.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	for s in stars:
		draw_circle(Vector2(s.x * vs.x, s.y * vs.y), s.z, Color(1, 0.95, 0.8, 0.2 + s.z * 0.1))
	# Ada silüetleri
	var base_y := vs.y * 0.80
	draw_circle(Vector2(vs.x * 0.22, base_y + 260), 330, Color("1d1250"))
	draw_circle(Vector2(vs.x * 0.82, base_y + 300), 380, Color("170e42"))
	draw_circle(Vector2(vs.x * 0.5, base_y + 520), 520, Color("120a33"))
	# Ay ışığı
	draw_circle(Vector2(vs.x * 0.78, vs.y * 0.12), 90, Color(1, 0.95, 0.75, 0.10))
	draw_circle(Vector2(vs.x * 0.78, vs.y * 0.12), 58, Color(1, 0.96, 0.8, 0.9))


func _label(text: String, size: int, col := Color.WHITE, outline := 12) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("1d1046"))
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _style(bg: Color, border: Color, radius := 44, bw := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 16
	return sb


func _button(text: String, bg: Color, _border: Color, size: Vector2, font: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(size.x, maxf(size.y, 124.0))
	b.add_theme_font_size_override("font_size", font)
	UiKit.style_button(b, UiKit.kind_for(bg))
	return b


func _build_ui() -> void:
	var it := UiKit.top_inset(get_viewport())
	var ib := UiKit.bottom_inset(get_viewport())
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud_root)
	var sky := ColorRect.new()
	sky.color = Color8(37, 18, 105)
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(sky)
	var bg_img := TextureRect.new()
	bg_img.texture = load("res://assets/ui/arkaplan_ana.jpg")
	bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_img.offset_top = it + 300
	bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color8(37, 18, 105, 255))
	grad.set_color(1, Color8(37, 18, 105, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0)
	gt.fill_to = Vector2(0.5, 1)
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	fade.offset_top = it + 290
	fade.offset_bottom = it + 470
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bg_img)
	hud_root.add_child(fade)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_TOP_WIDE)
	col.offset_top = it + 150
	col.offset_bottom = it + 470
	col.add_theme_constant_override("separation", -16)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(col)
	col.add_child(_label("Dream Islands", 140, Color("fff4c2"), 22))
	col.add_child(_label("Lantern Quest", 76, GOLD, 16))
	col.add_child(_label("Rüya Adaları: Fener Yolculuğu", 40, Color(1, 1, 1, 0.85), 8))


	var lv := Progress.next_level()
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 40
	row.offset_right = -40
	row.offset_top = -(420 + ib)
	row.offset_bottom = -(236 + ib)
	row.add_theme_constant_override("separation", 30)
	hud_root.add_child(row)
	var play := _button("Bölüm %d" % lv, Color("4cc93a"), Color("1d5410"), Vector2(0, 180), 76)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.pressed.connect(func(): _start(Progress.next_level()))
	row.add_child(play)
	var done := 0
	for n in range(1, Progress.LEVEL_COUNT + 1):
		if Progress.is_completed(n):
			done += 1
	var area := _button("Ada 1  %d/%d" % [done, Progress.LEVEL_COUNT], Color("f0a53a"), Color("7a4a10"), Vector2(0, 180), 56)
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.pressed.connect(_open_levels)
	row.add_child(area)

	_build_top_bar(it)
	_build_nav(ib)

	var ver := _label("v" + str(ProjectSettings.get_setting("application/config/version")), 26, Color(1, 1, 1, 0.45), 4)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -220
	ver.offset_top = -(218 + ib)
	ver.offset_right = -24
	ver.offset_bottom = -(180 + ib)
	hud_root.add_child(ver)

	toast = _label("", 64, Color("fff1a8"), 14)
	toast.set_anchors_preset(Control.PRESET_CENTER)
	toast.offset_left = -500
	toast.offset_right = 500
	toast.offset_top = -80
	toast.offset_bottom = 80
	toast.modulate.a = 0.0
	hud_root.add_child(toast)


## Üst çubuk: profil, altın, can, yıldız, ayarlar. Şimdilik görsel; dokununca "Çok yakında".
func _build_top_bar(it: float) -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 20
	bar.offset_right = -20
	bar.offset_top = it
	bar.offset_bottom = it + 130
	bar.add_theme_constant_override("separation", 8)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_root.add_child(bar)

	var avatar := _tap_area(Vector2(130, 130))
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/portre.png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 18
	pic.offset_top = 18
	pic.offset_right = -18
	pic.offset_bottom = -18
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.add_child(pic)
	avatar.add_child(_full_tex(UiKit.PORTRAIT_FRAME))
	bar.add_child(avatar)

	bar.add_child(_pill("res://assets/ui/altin.png", "1000", true))
	bar.add_child(_pill("res://assets/ui/kalp.png", "Dolu", false, "5"))
	bar.add_child(_pill("res://assets/ui/yildiz.png", str(_done_count()), false))

	var gear := _tap_area(Vector2(116, 116))
	gear.add_child(_full_tex(load("res://assets/ui/btn_ayar.png")))
	bar.add_child(gear)


func _pill(icon_path: String, text: String, plus: bool, badge := "") -> Control:
	var c := _tap_area(Vector2(220, 100))
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := NinePatchRect.new()
	bg.texture = load("res://assets/ui/hap.png")
	bg.patch_margin_left = 60
	bg.patch_margin_right = 60
	bg.patch_margin_top = 40
	bg.patch_margin_bottom = 40
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 40
	bg.offset_top = 18
	bg.offset_bottom = -12
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	var lbl := _label(text, 40, Color.WHITE, 10)
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 80
	lbl.offset_top = 14
	lbl.offset_right = -14 if not plus else -40
	lbl.offset_bottom = -10
	c.add_child(lbl)
	var icon := TextureRect.new()
	icon.texture = load(icon_path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(0, 4)
	icon.size = Vector2(92, 92)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(icon)
	if badge != "":
		var b := _label(badge, 38, Color.WHITE, 8)
		b.position = Vector2(0, 4)
		b.size = Vector2(92, 86)
		c.add_child(b)
	if plus:
		var pl := _label("+", 48, Color.WHITE, 10)
		var pb := PanelContainer.new()
		var sb := _style(Color("4cc93a"), Color("1d5410"), 999, 4)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 0
		sb.content_margin_bottom = 4
		pb.add_theme_stylebox_override("panel", sb)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pb.add_child(pl)
		pb.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		pb.offset_left = -62
		pb.offset_right = -14
		pb.offset_top = -24
		pb.offset_bottom = 34
		c.add_child(pb)
	return c


## Alt menü: Mağaza, Sıralama, Ana Ekran, Takım, Etkinlik. Ana Ekran dışındakiler "Çok yakında".
func _build_nav(ib: float) -> void:
	var nav := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2a1670")
	sb.border_width_top = 6
	sb.border_color = GOLD
	nav.add_theme_stylebox_override("panel", sb)
	nav.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_top = -(170 + ib)
	hud_root.add_child(nav)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	nav.add_child(row)
	var items := [
		["Mağaza", "res://assets/ui/altin.png"],
		["Sıralama", "res://assets/ui/yildiz.png"],
		["Ana Ekran", "res://assets/specials/fener.png"],
		["Takım", "res://assets/ui/kalp.png"],
		["Etkinlik", "res://assets/specials/atesbocegi.png"],
	]
	for i in items.size():
		var home := i == 2
		var cell := _tap_area(Vector2(0, 164 + ib), not home)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_stretch_ratio = 1.4 if home else 1.0
		if home:
			var hl := Panel.new()
			var hs := StyleBoxFlat.new()
			hs.bg_color = Color("4a2db0")
			hs.corner_radius_top_left = 30
			hs.corner_radius_top_right = 30
			hl.add_theme_stylebox_override("panel", hs)
			hl.set_anchors_preset(Control.PRESET_FULL_RECT)
			hl.offset_top = -26
			hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(hl)
		var ic := TextureRect.new()
		ic.texture = load(items[i][1])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.set_anchors_preset(Control.PRESET_CENTER_TOP)
		var s := 120 if home else 90
		ic.offset_left = -s / 2
		ic.offset_right = s / 2
		ic.offset_top = -40 if home else 10
		ic.offset_bottom = ic.offset_top + s
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not home:
			ic.modulate = Color(1, 1, 1, 0.8)
		cell.add_child(ic)
		var lb := _label(items[i][0], 32 if home else 28, Color.WHITE if home else Color(1, 1, 1, 0.8), 8)
		lb.set_anchors_preset(Control.PRESET_TOP_WIDE)
		lb.offset_top = 100
		lb.offset_bottom = 150
		cell.add_child(lb)
		row.add_child(cell)


## Dokunulabilir boş alan. soon=true ise dokununca "Çok yakında!" der.
func _tap_area(min_size: Vector2, soon := true) -> Control:
	var c := Control.new()
	c.custom_minimum_size = min_size
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	if soon:
		c.gui_input.connect(func(e):
			if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
				_soon(c))
	return c


func _full_tex(t: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _soon(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(0.9, 0.9), 0.06)
	tw.tween_property(c, "scale", Vector2.ONE, 0.1)
	toast.text = "Çok yakında!"
	toast.pivot_offset = toast.size * 0.5
	toast.scale = Vector2(0.5, 0.5)
	toast.modulate.a = 1.0
	var t2 := toast.create_tween()
	t2.tween_property(toast, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_interval(0.8)
	t2.tween_property(toast, "modulate:a", 0.0, 0.3)


func _done_count() -> int:
	var done := 0
	for n in range(1, Progress.LEVEL_COUNT + 1):
		if Progress.is_completed(n):
			done += 1
	return done

func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _center(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.add_child(c)
	return cc


func _start(n: int) -> void:
	Progress.current = n
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _open_levels() -> void:
	if levels_overlay:
		levels_overlay.queue_free()
	levels_overlay = Control.new()
	levels_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.add_child(levels_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.01, 0.1, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	levels_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	levels_overlay.add_child(center)
	var panel := PanelContainer.new()
	var sb := _style(Color(0.15, 0.09, 0.38, 1), GOLD, 50, 8)
	sb.content_margin_left = 50
	sb.content_margin_right = 50
	sb.content_margin_top = 40
	sb.content_margin_bottom = 50
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 30)
	panel.add_child(v)
	v.add_child(_label("Bölümler", 80, Color("fff1a8"), 14))
	v.add_child(_label("1. Ada: Fener Koyu", 40, GOLD, 8))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	for n in range(1, Progress.LEVEL_COUNT + 1):
		var done := Progress.is_completed(n)
		var open := Progress.is_unlocked(n)
		var bg := Color("4cc93a") if done else (Color("f0a53a") if open else Color("3a3354"))
		var border := Color("1d5410") if done else (Color("7a4a10") if open else Color("221c38"))
		var b := _button(str(n), bg, border, Vector2(150, 150), 64)
		b.disabled = not open
		b.pressed.connect(func(): _start(n))
		grid.add_child(b)
	v.add_child(_center(grid))
	var close := _button("Kapat", Color("5b3cc4"), Color("23125e"), Vector2(400, 120), 50)
	close.pressed.connect(func(): levels_overlay.visible = false)
	v.add_child(_center(close))
