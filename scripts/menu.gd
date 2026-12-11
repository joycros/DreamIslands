extends Node2D
## Ana menü: oyun adı, Oyna düğmesi, bölüm seçme.

const GOLD := Color("f3c35b")

var stars: Array = []
var levels_overlay: Control
var hud_root: Control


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
	bg_img.offset_top = it + 180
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
	fade.offset_top = it + 170
	fade.offset_bottom = it + 350
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bg_img)
	hud_root.add_child(fade)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_TOP_WIDE)
	col.offset_top = it
	col.offset_bottom = it + 830
	col.add_theme_constant_override("separation", 10)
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
	row.offset_top = -(400 + ib)
	row.offset_bottom = -(220 + ib)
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

	var nav := ColorRect.new()
	nav.color = Color(0.12, 0.06, 0.32, 0.92)
	nav.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav.offset_top = -(156 + ib)
	hud_root.add_child(nav)
	var nav_line := ColorRect.new()
	nav_line.color = GOLD
	nav_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav_line.offset_top = -(162 + ib)
	nav_line.offset_bottom = -(156 + ib)
	hud_root.add_child(nav_line)

	var foot := _label("Joycros", 38, Color(1, 1, 1, 0.6), 6)
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -(100 + ib)
	foot.offset_bottom = -(40 + ib)
	hud_root.add_child(foot)
	var ver := _label("v" + str(ProjectSettings.get_setting("application/config/version")), 28, Color(1, 1, 1, 0.4), 4)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -200
	ver.offset_top = -(90 + ib)
	ver.offset_right = -30
	ver.offset_bottom = -(40 + ib)
	hud_root.add_child(ver)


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
