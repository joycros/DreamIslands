extends Control
## Yükleme ekranı: kâşif resmi, oyun logosu, dolan altın çubuk. En az MIN_TIME saniye görünür.

const MIN_TIME := 2.0
const TARGETS := ["res://scenes/menu.tscn", "res://scenes/game.tscn"]

var elapsed := 0.0
var done := false
var fill: NinePatchRect
var fill_max := 0.0
var fill_min := 0.0
var pct_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var it := UiKit.top_inset(get_viewport())
	var ib := UiKit.bottom_inset(get_viewport())

	var bg := TextureRect.new()
	bg.texture = load("res://assets/brand/yukleme.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/brand/oyun_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	logo.offset_left = 70
	logo.offset_right = -70
	logo.offset_top = it + 40
	logo.offset_bottom = it + 40 + 470
	add_child(logo)
	logo.pivot_offset = Vector2((get_viewport_rect().size.x - 140) * 0.5, 235)
	logo.scale = Vector2(0.6, 0.6)
	logo.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(logo, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(logo, "modulate:a", 1.0, 0.25)
	var bob := logo.create_tween().set_loops()
	bob.tween_property(logo, "position:y", logo.position.y + 10, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
	bob.tween_property(logo, "position:y", logo.position.y, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Yükleme çubuğu
	var bar_w := 820.0
	var frame_tex: Texture2D = load("res://assets/ui/cubuk_cerceve.png")
	var bar_h := bar_w * frame_tex.get_height() / frame_tex.get_width()
	var bar := Control.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -bar_w * 0.5
	bar.offset_right = bar_w * 0.5
	bar.offset_bottom = -(150 + ib)
	bar.offset_top = bar.offset_bottom - bar_h
	add_child(bar)
	var frame := TextureRect.new()
	frame.texture = frame_tex
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.add_child(frame)
	var fill_tex: Texture2D = load("res://assets/ui/cubuk_dolgu.png")
	fill = NinePatchRect.new()
	fill.texture = fill_tex
	var pad_x := bar_w * 0.035
	var pad_y := bar_h * 0.2
	var fh := bar_h - pad_y * 2
	var cap := int(fill_tex.get_height() * 0.5)
	fill.patch_margin_left = cap
	fill.patch_margin_right = cap
	fill.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	fill.position = Vector2(pad_x, pad_y)
	fill_min = fh
	fill_max = bar_w - pad_x * 2
	fill.size = Vector2(fill_min, fh)
	bar.add_child(fill)

	var lbl := Label.new()
	lbl.text = tr("LOADING")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 46)
	lbl.add_theme_color_override("font_outline_color", Color("1d1046"))
	lbl.add_theme_constant_override("outline_size", 12)
	lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lbl.offset_left = -400
	lbl.offset_right = 400
	lbl.offset_bottom = bar.offset_top - 10
	lbl.offset_top = lbl.offset_bottom - 70
	add_child(lbl)

	for t in TARGETS:
		ResourceLoader.load_threaded_request(t)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--splash-shot="):
			await get_tree().create_timer(1.2).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.substr(14).replace(".png", "_yukleme.png"))
			await get_tree().create_timer(2.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.substr(14).replace(".png", "_menu.png"))
			get_tree().quit()


func _process(delta: float) -> void:
	if done:
		return
	elapsed += delta
	var real := 0.0
	for t in TARGETS:
		var prog := []
		var st := ResourceLoader.load_threaded_get_status(t, prog)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			real += 1.0
		elif not prog.is_empty():
			real += float(prog[0])
	real /= TARGETS.size()
	var p := minf(real, elapsed / MIN_TIME)
	p = clampf(p, 0.0, 1.0)
	fill.size.x = lerpf(fill_min, fill_max, ease(p, 0.8))
	if p >= 1.0:
		done = true
		for t in TARGETS:
			ResourceLoader.load_threaded_get(t)
		await get_tree().create_timer(0.15).timeout
		UiKit.go_scene(self, "res://scenes/menu.tscn")
