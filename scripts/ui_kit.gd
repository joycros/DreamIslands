class_name UiKit
extends RefCounted
## Ortak arayüz ailesi (v0.8): turkuaz gövde, altın çerçeve, kalın koyu çizgi, krem iç kutu.
## Butonlar: yeşil (ana iş), kırmızı (tehlikeli iş), turkuaz (ikincil). Eski "orange"/"purple" adları turkuaza gider.

const BUTTONS := {
	"green": preload("res://assets/ui2/btn_yesil.png"),
	"red": preload("res://assets/ui2/btn_kirmizi.png"),
	"teal": preload("res://assets/ui2/btn_turkuaz.png"),
}
const SQUARE := preload("res://assets/nav/nav_secili.png")
const SQUARE_SMALL := preload("res://assets/ui2/kare.png")
const OUTLINES := {
	"green": Color("1d5410"),
	"red": Color("6e0a0a"),
	"teal": Color("0d3b4f"),
}
## Yazı renkleri
const CREAM := Color("fff6e1")
const INK := Color("1e2a3c")
const BOX_TEXT := Color("24466a")
const PANEL := preload("res://assets/ui2/pencere.png")
const BOX := preload("res://assets/ui2/kutu.png")
const PORTRAIT_FRAME := preload("res://assets/ui/portre_cerceve.png")


static func _kind(kind: String) -> String:
	if kind in BUTTONS:
		return kind
	return "teal"


## Renge göre buton türü (eski renk kodlarıyla uyumlu).
static func kind_for(bg: Color) -> String:
	if bg.g > bg.r and bg.g > bg.b:
		return "green"
	if bg.r > 0.7 and bg.g < 0.4:
		return "red"
	return "teal"


static func button_style(kind: String, square := false, tint := Color.WHITE) -> StyleBoxTexture:
	kind = _kind(kind)
	var sb := StyleBoxTexture.new()
	if square:
		sb.texture = SQUARE_SMALL
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			sb.set_texture_margin(side, 40)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		# Kare düğmenin boyalı yüzü resmin 28-134. satırında (merkez -4 px): yazı yüzün ortasında.
		sb.content_margin_top = 12
		sb.content_margin_bottom = 12
		if kind == "green":
			tint = Color(0.62, 1.0, 0.45) * tint
		elif kind == "red":
			tint = Color(1.0, 0.5, 0.45) * tint
	else:
		sb.texture = BUTTONS[kind]
		sb.texture_margin_left = 74
		sb.texture_margin_right = 74
		sb.texture_margin_top = 40
		sb.texture_margin_bottom = 48
		sb.content_margin_left = 40
		sb.content_margin_right = 40
		# Butonun boyalı yüzü resmin 30-118. satırında (alt kalın kenar): yüzün merkezi ~2.5 px yukarıda.
		# Ölçülen yazı mürekkep merkezi bu ayarla yüzün merkezine oturur.
		sb.content_margin_top = 12
		sb.content_margin_bottom = 16
	sb.modulate_color = tint
	return sb


static func style_button(b: Button, kind: String) -> void:
	kind = _kind(kind)
	var square := b.custom_minimum_size.x > 0 and b.custom_minimum_size.x < 260
	b.add_theme_stylebox_override("normal", button_style(kind, square))
	b.add_theme_stylebox_override("hover", button_style(kind, square))
	b.add_theme_stylebox_override("focus", button_style(kind, square))
	b.add_theme_stylebox_override("pressed", button_style(kind, square, Color(0.85, 0.85, 0.85)))
	b.add_theme_stylebox_override("disabled", button_style("teal", square, Color(0.5, 0.52, 0.56)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREAM)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
	b.add_theme_color_override("font_outline_color", OUTLINES[kind])
	b.add_theme_constant_override("outline_size", 12)
	b.add_theme_color_override("font_shadow_color", Color(OUTLINES[kind], 0.6))
	b.add_theme_constant_override("shadow_offset_x", 0)
	b.add_theme_constant_override("shadow_offset_y", 4)
	b.add_theme_constant_override("shadow_outline_size", 12)
	fit_button_text(b)


## Uzun yazılar butona sığana kadar küçülür (her dilde taşmasın diye).
static func fit_button_text(b: Button) -> void:
	var fit := func():
		var font: Font = b.get_theme_font("font")
		var fs: int = b.get_meta("base_fs", b.get_theme_font_size("font_size"))
		b.set_meta("base_fs", fs)
		var avail := b.size.x - 90.0
		if avail <= 0 or b.text == "":
			return
		var s := fs
		while s > 22 and font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > avail:
			s -= 2
		b.add_theme_font_size_override("font_size", s)
	if not b.resized.is_connected(fit):
		b.resized.connect(fit)


## Turkuaz pencere gövdesi (9 dilimli).
static func panel_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = PANEL
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sb.set_texture_margin(side, 90)
	sb.content_margin_left = 56
	sb.content_margin_right = 56
	sb.content_margin_top = 40
	sb.content_margin_bottom = 56
	return sb


## Krem iç kutu (9 dilimli).
static func box_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = BOX
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sb.set_texture_margin(side, 60)
	# Krem alan dokunun ~22 px içinden başlar: yazı krem kenarından her yönde eşit ve rahat boşlukta.
	sb.content_margin_left = 58
	sb.content_margin_right = 58
	sb.content_margin_top = 40
	sb.content_margin_bottom = 40
	return sb


## Etiketin yazısı genişliğe sığana kadar küçülür (tek satırlık başlıklar için).
static func shrink_to_fit(l: Label, max_w: float, min_size := 24) -> void:
	var font: Font = l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	while fs > min_size and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
		fs -= 2
	l.add_theme_font_size_override("font_size", fs)


## Kamera çentiği / durum çubuğu için üst boşluk (oyun koordinatlarında).
## Telefonun bildirdiği güvenli alan kullanılır; çentik yoksa da en az bir miktar boşluk bırakılır.
static func top_inset(vp: Viewport, minimum := 70.0) -> float:
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return minimum
	var scale := vp.get_visible_rect().size.y / float(win.y)
	var sa := DisplayServer.get_display_safe_area()
	return maxf(float(sa.position.y) * scale, minimum)


## Alttaki hareket çubuğu için boşluk.
static func bottom_inset(vp: Viewport, minimum := 24.0) -> float:
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return minimum
	var scale := vp.get_visible_rect().size.y / float(win.y)
	var sa := DisplayServer.get_display_safe_area()
	var bottom_gap := float(win.y - sa.end.y) if sa.size.y > 0 else 0.0
	return maxf(bottom_gap * scale, minimum)


# ---------------------------------------------------------------- dokunsal his

## Düğmeye basınca çöker ve titrer; parmak kalkınca yaylanarak geri döner.
## İşlev Button'ın kendi "pressed" sinyalinde, parmak düğmenin üstünde kalkınca çalışır.
static func tactile(b: Button) -> void:
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func():
		b.set_meta("dp", b.get_global_mouse_position())
		press_down(b))
	b.button_up.connect(func(): press_up(b))
	# Kaydırma listesinde parmak sürüklenirse basma sayılmaz (liste kayar).
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion and b.has_meta("dp") and not b.disabled \
				and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
				and b.get_global_mouse_position().distance_to(b.get_meta("dp")) > DRAG_CANCEL:
			b.remove_meta("dp")
			press_up(b)
			b.disabled = true
			_reenable_after_release(b))


const DRAG_CANCEL := 26.0


static func _reenable_after_release(b: BaseButton) -> void:
	while is_instance_valid(b) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await b.get_tree().process_frame
	if is_instance_valid(b):
		await b.get_tree().process_frame
		if is_instance_valid(b):
			b.disabled = false


## Kaydırma kutusunun içindeki her şeyi dokunmayı yukarı geçirir hâle getirir (PASS):
## düğmeler yine çalışır, ama parmak sürüklenince kaydırma kutusu da kayar.
static func scroll_friendly(root: Node) -> void:
	if root is Control and (root as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
		(root as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for ch in root.get_children():
		scroll_friendly(ch)


## Herhangi bir alanı (Control) dokunsal düğme yapar. on_tap, parmak alanın içinde kalkınca çağrılır.
static func tactile_area(c: Control, on_tap: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.resized.connect(func(): c.pivot_offset = c.size * 0.5)
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				c.set_meta("down", true)
				c.set_meta("dp", c.get_global_mouse_position())
				press_down(c)
			elif c.get_meta("down", false):
				c.set_meta("down", false)
				press_up(c)
				if Rect2(Vector2.ZERO, c.size).has_point(e.position):
					on_tap.call()
		elif e is InputEventMouseMotion and c.get_meta("down", false) \
				and c.get_global_mouse_position().distance_to(c.get_meta("dp", Vector2.ZERO)) > DRAG_CANCEL:
			# Sürükleme: basma iptal (kaydırma kutusu kayar)
			c.set_meta("down", false)
			press_up(c))


static func press_down(c: Control) -> void:
	Settings.vibrate(15)
	Sfx.tap()
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2(0.92, 0.9), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate", Color(0.86, 0.86, 0.9), 0.07)


static func press_up(c: Control) -> void:
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.06, 1.06), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "modulate", Color.WHITE, 0.09)
	tw.tween_property(c, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pencere açılışı: arka plan yumuşakça kararır, pencere küçükten zıplayarak büyür.
static func popup_in(dim: CanvasItem, panel: Control) -> void:
	dim.modulate.a = 0.0
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.6, 0.6)
	panel.resized.connect(func(): panel.pivot_offset = panel.size * 0.5)
	panel.pivot_offset = panel.size * 0.5
	var tw := panel.create_tween().set_parallel()
	tw.tween_property(dim, "modulate:a", 1.0, 0.2)
	tw.tween_property(panel, "modulate:a", 1.0, 0.15)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pencere kapanışı: küçülerek kaybolur, sonra root silinir.
static func popup_out(root: Node, dim: CanvasItem, panel: Control) -> void:
	panel.pivot_offset = panel.size * 0.5
	var tw := panel.create_tween().set_parallel()
	tw.tween_property(dim, "modulate:a", 0.0, 0.18)
	tw.tween_property(panel, "scale", Vector2(0.7, 0.7), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(root.queue_free)


## Sahneye yumuşak geçiş (ekran kararır, yeni sahne açılır).
static func go_scene(from: Node, path: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	from.get_tree().root.add_child(layer)
	var cover := ColorRect.new()
	cover.color = Color(0.02, 0.08, 0.12, 0.0)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(cover)
	var tw := cover.create_tween()
	tw.tween_property(cover, "color:a", 1.0, 0.2)
	tw.tween_callback(func(): from.get_tree().change_scene_to_file(path))
	tw.tween_interval(0.05)
	tw.tween_property(cover, "color:a", 0.0, 0.25)
	tw.tween_callback(layer.queue_free)


## Sahne geçişi, karartmasız: o anki görüntü üstte kalır ve yeni sahnenin üzerinden yavaşça erir.
static func crossfade_scene(from: Node, path: String, t := 0.45) -> void:
	var tree := from.get_tree()
	var img := from.get_viewport().get_texture().get_image()
	var layer := CanvasLayer.new()
	layer.layer = 100
	tree.root.add_child(layer)
	var snap := TextureRect.new()
	snap.texture = ImageTexture.create_from_image(img)
	snap.set_anchors_preset(Control.PRESET_FULL_RECT)
	snap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	snap.stretch_mode = TextureRect.STRETCH_SCALE
	snap.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(snap)
	tree.change_scene_to_file(path)
	var tw := snap.create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(snap, "modulate:a", 0.0, t).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(layer.queue_free)


# ---------------------------------------------------------------- ortak parçalar

const FLAT_BANNER := preload("res://assets/ui2/baslik_duz.png")

## Düz başlık şeridi (9 dilimli, yüksekliği ayrı ayarlanır). Yazı turkuaz iç alanın tam ortasında,
## sığmazsa küçülür. Dönen Control'ün "Title" çocuğu yazıdır.
static func banner(text: String, w: float, h := 170.0, font := 64) -> Control:
	var c := Control.new()
	c.size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var np := NinePatchRect.new()
	np.texture = FLAT_BANNER
	np.patch_margin_left = 170
	np.patch_margin_right = 80
	np.patch_margin_top = 72
	np.patch_margin_bottom = 72
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Şerit görünür boyutun ~%58'i ölçekte çizilir (kenarlar ince kalsın).
	c.add_child(np)
	var l := label(text, font, CREAM, 12)
	l.name = "Title"
	c.add_child(l)
	var lay := func():
		var k := clampf(c.size.y / 250.0, 0.45, 1.0)
		np.position = Vector2.ZERO
		np.scale = Vector2(k, k)
		np.size = c.size / k
		# İç turkuaz alan: üstten 49.5, alttan 62 (doku ölçeğinde)
		var top := 49.5 * k
		var bot := c.size.y - 62.0 * k
		var side := 50.0 * k
		l.position = Vector2(side, top)
		l.size = Vector2(c.size.x - 2.0 * side, bot - top)
		l.add_theme_font_size_override("font_size", font)
		shrink_to_fit(l, c.size.x - 2.0 * side - 20.0, 26)
	c.resized.connect(lay)
	c.set_meta("lay", lay)
	lay.call()
	return c


## Ses seviyesi satırı: solda yuvarlak simge düğmesi (dokununca sessiz / açık), yanında kaydırma çubuğu.
## kind: "sfx" (ses efektleri) ya da "music". Seviye anında uygulanır ve kaydedilir.
static func volume_row(kind: String, width := 620.0, icon_size := 116.0, show_icon := true) -> HBoxContainer:
	var music := kind == "music"
	var icon_key := "muzik" if music else "ses"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	var area := Control.new()
	area.custom_minimum_size = Vector2(icon_size, icon_size)
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(bg)
	var ic := TextureRect.new()
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(icon_size, icon_size) * 0.23
	ic.size = Vector2(icon_size, icon_size) * 0.54
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(ic)
	if show_icon:
		row.add_child(area)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = 100
	sl.step = 1
	sl.custom_minimum_size = Vector2(width - (icon_size + 22 if show_icon else 0.0), icon_size * 0.6)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	style_slider(sl)
	row.add_child(sl)
	var on_get := func() -> bool: return Settings.music if music else Settings.sound
	var vol_get := func() -> float: return Settings.music_volume if music else Settings.sfx_volume
	var paint := func():
		var on: bool = on_get.call() and vol_get.call() > 0.001
		bg.texture = load("res://assets/ui2/tus_%s.png" % ("acik" if on else "kapali"))
		ic.texture = load("res://assets/ikon/ik_%s_%s.png" % [icon_key, "acik" if on else "kapali"])
		sl.modulate = Color(1, 1, 1, 1.0 if on_get.call() else 0.55)
	sl.value = round(vol_get.call() * 100.0)
	paint.call()
	row.set_meta("paint", paint)
	row.add_to_group("volume_rows")
	sl.value_changed.connect(func(v: float):
		if music:
			Settings.music_volume = v / 100.0
			if v > 0:
				Settings.music = true
		else:
			Settings.sfx_volume = v / 100.0
			if v > 0:
				Settings.sound = true
		Sfx.apply_volumes()
		if not music:
			Sfx.play("tik")
		paint.call())
	sl.drag_ended.connect(func(_c): Settings.save_settings())
	tactile_area(area, func():
		if music:
			Settings.music = not Settings.music
		else:
			Settings.sound = not Settings.sound
		Settings.save_settings()
		paint.call())
	return row


static func style_slider(sl: HSlider) -> void:
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("fff6e1")
	groove.border_color = Color("46230f")
	groove.set_border_width_all(4)
	groove.set_corner_radius_all(18)
	groove.content_margin_top = 14
	groove.content_margin_bottom = 14
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("ffb21e")
	fill.border_color = Color("c96a00")
	fill.set_border_width_all(4)
	fill.set_corner_radius_all(18)
	fill.content_margin_top = 14
	fill.content_margin_bottom = 14
	sl.add_theme_stylebox_override("slider", groove)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	var g := _grabber_tex()
	sl.add_theme_icon_override("grabber", g)
	sl.add_theme_icon_override("grabber_highlight", g)
	sl.add_theme_icon_override("grabber_disabled", g)


static var _grab: Texture2D


## Yuvarlak altın tutamak (kalın koyu kenar, üstte parlaklık).
static func _grabber_tex() -> Texture2D:
	if _grab:
		return _grab
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var r := n * 0.5 - 1.0
			if d > r + 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var a := clampf(r + 0.5 - d, 0.0, 1.0)
			var col := Color("46230f")
			if d < r - 4.5:
				var t := float(y) / n
				col = Color("ffd84a").lerp(Color("f39a12"), t)
				if d < r - 12 and y < n * 0.42:
					col = col.lerp(Color(1, 1, 0.92), 0.45)
			img.set_pixel(x, y, Color(col, a))
	_grab = ImageTexture.create_from_image(img)
	return _grab


## Kilitli güçlendirici yuvası: soluk gri yuva, içinde güçlendiricinin gri silüeti, sağ altta altın kilit.
static func locked_slot(icon_path: String, size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size = Vector2(size, size)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/kilit/yuva_kilitli.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	var ic := TextureRect.new()
	ic.texture = load(icon_path)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = size * 0.2
	ic.offset_top = size * 0.2
	ic.offset_right = -size * 0.2
	ic.offset_bottom = -size * 0.2
	ic.material = _silhouette_mat()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ic)
	var lk := TextureRect.new()
	lk.texture = load("res://assets/kilit/kilit.png")
	lk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lk.size = Vector2(size * 0.42, size * 0.42)
	lk.position = Vector2(size * 0.62, size * 0.58)
	lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(lk)
	return c


static var _sil_mat: ShaderMaterial


static func _silhouette_mat() -> ShaderMaterial:
	if _sil_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float g = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(vec3(0.42 + g * 0.25), t.a * 0.55);
}"""
		_sil_mat = ShaderMaterial.new()
		_sil_mat.shader = sh
	return _sil_mat


## Şeridin yazısını değiştirir (sığma yeniden hesaplanır).
static func set_banner_text(b: Control, text: String, font := 64) -> void:
	var l: Label = b.get_node("Title")
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	var side := 50.0 * clampf(b.size.y / 250.0, 0.45, 1.0)
	shrink_to_fit(l, b.size.x - 2.0 * side - 20.0, 26)

## Ortalanmış, dış çizgili yazı.
static func label(text: String, size: int, col := CREAM, outline := 10, outline_col := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", outline_col)
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Dokunsal, dokulu düğme.
static func button(text: String, kind: String, size: Vector2, font: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font)
	style_button(b, kind)
	tactile(b)
	return b


## Resimden dokunsal düğme (ayar menüsü, kapatma vb.).
static func image_button(path: String, size: Vector2, on_tap: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size = size
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.name = "Tex"
	c.add_child(t)
	tactile_area(c, on_tap)
	return c


## Büyük sayıları kısaltır: 1000'den küçükse tam, sonra 1.1K, 12.3K, 150K, 1.2M, 3.4B.
## Hep AŞAĞI yuvarlar (1999 → 1.9K): oyuncu sahip olduğundan fazlasını görmesin.
static func short_number(n: int) -> String:
	if n < 1000:
		return str(n)
	var units := [[1000000000, "B"], [1000000, "M"], [1000, "K"]]
	for u in units:
		var d: int = u[0]
		if n >= d:
			var whole := n / d
			if whole >= 100:
				return "%d%s" % [whole, u[1]]
			var tenth := (n % d) * 10 / d
			return ("%d%s" % [whole, u[1]]) if tenth == 0 else ("%d.%d%s" % [whole, tenth, u[1]])
	return str(n)


## Tam sayı, dile uygun binlik ayraçla (12.345 / 12,345 / 12 345).
static func full_number(n: int) -> String:
	var sep := ","
	match TranslationServer.get_locale().substr(0, 2):
		"tr", "de", "nl", "id", "it", "es", "pt":
			sep = "."
		"fr", "pl", "ru":
			sep = " "
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = sep + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Kalan süreyi "12:34" ya da "1:02:03" biçiminde yazar.
static func clock(sec: int) -> String:
	sec = maxi(sec, 0)
	if sec >= 3600:
		return "%d:%02d:%02d" % [sec / 3600, (sec / 60) % 60, sec % 60]
	return "%d:%02d" % [sec / 60, sec % 60]
