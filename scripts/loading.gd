extends Control
## Yükleme ekranı: güneşli ada resmi, oyun logosu, açılan yeşil çubuk + yüzde, ipucu. En az MIN_TIME saniye görünür.

const MIN_TIME := 2.0
const TARGETS := ["res://scenes/menu.tscn", "res://scenes/game.tscn"]

var elapsed := 0.0
var done := false
var reveal: Control
var fill_max := 0.0
var pct_label: Label
## İpuçları: [anahtar, oyuncunun en az ulaşmış olması gereken bölüm]
const TIPS := [
	["TIPL_1", 1], ["TIPL_2", 1], ["TIPL_3", 1], ["TIPL_4", 1], ["TIPL_5", 3], ["TIPL_6", 5],
	["TIPL_7", 1], ["TIPL_8", 4], ["TIPL_9", 13], ["TIPL_10", 2], ["TIPL_11", 2], ["TIPL_12", 8],
	["TIPL_13", 2], ["TIPL_14", 5], ["TIPL_15", 1],
]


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
	logo.offset_left = 90
	logo.offset_right = -90
	logo.offset_top = it + 10
	logo.offset_bottom = it + 10 + 440
	add_child(logo)
	logo.pivot_offset = Vector2((get_viewport_rect().size.x - 180) * 0.5, 220)
	logo.scale = Vector2(0.6, 0.6)
	logo.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(logo, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(logo, "modulate:a", 1.0, 0.25)
	var bob := logo.create_tween().set_loops()
	bob.tween_property(logo, "position:y", logo.position.y + 10, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.5)
	bob.tween_property(logo, "position:y", logo.position.y, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Yükleme çubuğu: altın çerçeve; yeşil şerit tam boy durur, soldan sağa açılır (sünmez).
	var bar_w := 840.0
	var frame_tex: Texture2D = load("res://assets/ui/cubuk_cerceve.png")
	var k := bar_w / frame_tex.get_width()
	var bar_h := frame_tex.get_height() * k
	var bar := Control.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -bar_w * 0.5
	bar.offset_right = bar_w * 0.5
	bar.offset_bottom = -(190 + ib)
	bar.offset_top = bar.offset_bottom - bar_h
	add_child(bar)
	var frame := TextureRect.new()
	frame.texture = frame_tex
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.add_child(frame)
	# Oluk iç sınırı (çerçeve resminde x 60-2006, orta y 137)
	var gx0 := 60.0 * k
	var gw := (2006.0 - 60.0) * k
	var fill_tex: Texture2D = load("res://assets/ui/cubuk_dolgu.png")
	var fh := fill_tex.get_height() * gw / fill_tex.get_width() * 0.985
	reveal = Control.new()
	reveal.clip_contents = true
	reveal.position = Vector2(gx0, 137.0 * k - fh * 0.5)
	reveal.size = Vector2(0, fh)
	bar.add_child(reveal)
	fill_max = gw
	var fill_img := TextureRect.new()
	fill_img.texture = fill_tex
	fill_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill_img.stretch_mode = TextureRect.STRETCH_SCALE
	fill_img.size = Vector2(gw, fh)
	reveal.add_child(fill_img)
	# Ortada yüzde
	pct_label = Label.new()
	pct_label.text = "0%"
	pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct_label.add_theme_font_size_override("font_size", 46)
	pct_label.add_theme_color_override("font_color", Color.WHITE)
	pct_label.add_theme_color_override("font_outline_color", Color("285a14"))
	pct_label.add_theme_constant_override("outline_size", 12)
	pct_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	pct_label.offset_top = -4
	bar.add_child(pct_label)

	# Altında ipucu (oyuncunun gördüğü şeylerle ilgili olanlardan rastgele)
	var tip := Label.new()
	tip.text = tr(_pick_tip())
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 40)
	tip.add_theme_color_override("font_color", Color.WHITE)
	tip.add_theme_color_override("font_outline_color", Color("3c2814"))
	tip.add_theme_constant_override("outline_size", 10)
	tip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tip.offset_left = -480
	tip.offset_right = 480
	tip.offset_top = bar.offset_bottom + 16
	tip.offset_bottom = tip.offset_top + 130
	add_child(tip)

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
	reveal.size.x = fill_max * ease(p, 0.8)
	pct_label.text = "%d%%" % int(round(p * 100.0))
	if p >= 1.0:
		done = true
		for t in TARGETS:
			ResourceLoader.load_threaded_get(t)
		await get_tree().create_timer(0.15).timeout
		# İlk kurulum (hiç bölüm bitmemiş): ana menü yerine doğrudan 1. bölüm (giriş penceresi yok).
		# Bölüm bitince ya da çıkınca ana menüye dönülür.
		# Yarıda kalan bölüm varsa doğrudan oraya dön (kalınan yerden devam)
		var rl := preload("res://scripts/game.gd").resume_level()
		if rl > 0 and not Progress.is_completed(rl) and not test_flag():
			Progress.current = rl
			UiKit.go_scene(self, "res://scenes/game.tscn")
		elif Progress.is_first_run():
			Progress.current = 1
			UiKit.go_scene(self, "res://scenes/game.tscn")
		else:
			UiKit.go_scene(self, "res://scenes/menu.tscn")


func _pick_tip() -> String:
	var reached := Progress.next_level()
	var ok := []
	for t in TIPS:
		if reached >= int(t[1]):
			ok.append(t[0])
	return ok[randi() % ok.size()] if not ok.is_empty() else "TIPL_1"


## Test / ekran görüntüsü çalıştırmalarında devam kaydına bakılmaz.
func test_flag() -> bool:
	return not OS.get_cmdline_user_args().is_empty()
