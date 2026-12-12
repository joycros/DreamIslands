extends Node2D
## Ana ekran: ada sahnesi, üst çubuk, Bölüm ve Ada düğmeleri, alt menü, ayarlar ve bölüm listesi.

const GOLD := Color("f3c35b")
const SKY := Color8(37, 18, 105)
## Arka plan resminde fener lambasının yeri (resim pikselinde).
const LAMP_POS := Vector2(671, 384)

var hud_root: Control
var toast: Label
var popup: Control
var popup_dim: ColorRect
var popup_panel: Control
var bg_tex: Texture2D
var lives_badge: Label
var lives_text: Label


func _ready() -> void:
	randomize()
	_build_ui()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu-shot="):
			_shot(a.substr(12))


func _shot(path: String) -> void:
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	_open_levels()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_levels.png"))
	_close_popup()
	await get_tree().create_timer(0.4).timeout
	_open_settings()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_settings.png"))
	_open_language()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_lang.png"))
	for ch in hud_root.get_children():
		if ch is UiPopup:
			ch.queue_free()
	_start(8)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_start.png"))
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if popup:
			_close_popup()
		else:
			get_tree().quit()


# ---------------------------------------------------------------- yardımcılar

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


func _button(text: String, kind: String, size: Vector2, font: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(size.x, maxf(size.y, 124.0))
	b.add_theme_font_size_override("font_size", font)
	UiKit.style_button(b, kind)
	UiKit.tactile(b)
	return b


func _tex_rect(path: String, size := Vector2.ZERO) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(path)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c


func _center(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	return cc


func _done_count() -> int:
	var done := 0
	for n in range(1, Progress.LEVEL_COUNT + 1):
		if Progress.is_completed(n):
			done += 1
	return done


# ---------------------------------------------------------------- ekran

func _build_ui() -> void:
	var it := UiKit.top_inset(get_viewport())
	var ib := UiKit.bottom_inset(get_viewport())
	var vs := get_viewport_rect().size
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud_root)

	var sky := ColorRect.new()
	sky.color = SKY
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_full(sky))
	bg_tex = load("res://assets/ui/arkaplan_ana.jpg")
	var bg := _tex_rect("res://assets/ui/arkaplan_ana.jpg")
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hud_root.add_child(_full(bg))
	_build_ambience(vs)
	_build_characters(vs, ib)

	_build_top_bar(it)

	# Ortada tek büyük Bölüm düğmesi, sağda fenerli Ada düğmesi.
	var lv := Progress.next_level()
	var play := _button(tr("LEVEL_BTN") % lv, "green", Vector2(560, 196), 76)
	play.position = Vector2(round((vs.x - 560) * 0.5), vs.y - (450 + ib))
	play.size = Vector2(560, 196)
	play.pressed.connect(func(): _start(Progress.next_level()))
	hud_root.add_child(play)
	# Nefes alma: oyuncunun gözü buraya gitsin.
	var breathe := play.create_tween().set_loops()
	breathe.tween_property(play, "scale", Vector2(1.04, 1.04), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breathe.tween_property(play, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	play.button_down.connect(func(): breathe.pause())
	play.button_up.connect(func(): breathe.play())
	_build_island_button(vs, ib, play)

	_build_nav(ib)

	toast = _label("", 64, Color("fff1a8"), 14)
	toast.set_anchors_preset(Control.PRESET_CENTER)
	toast.offset_left = -500
	toast.offset_right = 500
	toast.offset_top = -80
	toast.offset_bottom = 80
	toast.modulate.a = 0.0
	hud_root.add_child(toast)


## Fenerli Ada düğmesi: kurdelede "Ada 1", köşede yakılan fener sayısı.
func _build_island_button(vs: Vector2, ib: float, play: Control) -> void:
	var w := 210.0
	var tex: Texture2D = load("res://assets/ui/ada_dugme.png")
	var h := w * tex.get_height() / tex.get_width()
	var btn := Control.new()
	btn.size = Vector2(w, h)
	btn.position = Vector2(vs.x - w - 26, play.position.y + play.size.y * 0.5 - h * 0.5)
	btn.add_child(_full(_tex_rect("res://assets/ui/ada_dugme.png")))
	var name_l := _label(tr("AREA_BTN") % 1, 36, Color.WHITE, 9)
	name_l.position = Vector2(0, h * 0.745)
	name_l.size = Vector2(w, h * 0.16)
	btn.add_child(name_l)
	var badge := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("e0362c")
	sb.border_color = Color.WHITE
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(40)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	badge.add_theme_stylebox_override("panel", sb)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(_label("%d/%d" % [_done_count(), Progress.LEVEL_COUNT], 32, Color.WHITE, 7))
	badge.position = Vector2(w - 92, -6)
	btn.add_child(badge)
	UiKit.tactile_area(btn, _open_levels)
	hud_root.add_child(btn)


func _build_ambience(vs: Vector2) -> void:
	var tex_size := bg_tex.get_size()
	var sc := maxf(vs.x / tex_size.x, vs.y / tex_size.y)
	var off := (vs - tex_size * sc) * 0.5
	var fx := Node2D.new()
	hud_root.add_child(fx)

	var grad := Gradient.new()
	grad.set_color(0, Color(1, 0.85, 0.5, 0.7))
	grad.set_color(1, Color(1, 0.8, 0.4, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	var lamp := Sprite2D.new()
	lamp.texture = gt
	lamp.position = off + LAMP_POS * sc
	lamp.scale = Vector2(1.1, 1.1) * sc
	fx.add_child(lamp)
	var pulse := lamp.create_tween().set_loops()
	pulse.tween_property(lamp, "modulate:a", 0.35, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(lamp, "modulate:a", 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var flies := CPUParticles2D.new()
	flies.amount = 26
	flies.lifetime = 6.0
	flies.preprocess = 6.0
	flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flies.position = Vector2(vs.x * 0.5, vs.y * 0.62)
	flies.emission_rect_extents = Vector2(vs.x * 0.5, vs.y * 0.2)
	flies.direction = Vector2(0, -1)
	flies.spread = 60.0
	flies.gravity = Vector2.ZERO
	flies.initial_velocity_min = 8.0
	flies.initial_velocity_max = 30.0
	flies.scale_amount_min = 4.0
	flies.scale_amount_max = 8.0
	var fg := Gradient.new()
	fg.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fg.colors = PackedColorArray([Color(1, 0.9, 0.4, 0), Color(1, 0.9, 0.4, 0.95), Color(1, 0.9, 0.4, 0.95), Color(1, 0.9, 0.4, 0)])
	flies.color_ramp = fg
	fx.add_child(flies)

	var glints := CPUParticles2D.new()
	glints.amount = 14
	glints.lifetime = 1.4
	glints.preprocess = 1.4
	glints.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	glints.position = off + Vector2(LAMP_POS.x, 1150) * sc
	glints.emission_rect_extents = Vector2(110, 200) * sc
	glints.gravity = Vector2.ZERO
	glints.initial_velocity_min = 0.0
	glints.initial_velocity_max = 4.0
	glints.scale_amount_min = 3.0
	glints.scale_amount_max = 6.0
	var gg := Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gg.colors = PackedColorArray([Color(1, 1, 0.85, 0), Color(1, 1, 0.85, 0.9), Color(1, 1, 0.85, 0)])
	glints.color_ramp = gg
	fx.add_child(glints)


## Kâşif iskelede durur, Puf yanında süzülür; ikisine de dokunulabilir.
func _build_characters(vs: Vector2, ib: float) -> void:
	var ktex: Texture2D = load("res://assets/ui/kasif.png")
	var ptex: Texture2D = load("res://assets/ui/puf.png")
	var feet_y := vs.y - (430.0 + ib) + 30.0
	var kh := clampf(feet_y - vs.y * 0.42, 560.0, 820.0)
	var ks := kh / ktex.get_size().y

	# Kâşif: ayak tabanından ölçeklenir, hafifçe nefes alır.
	var hero := Control.new()
	hero.size = ktex.get_size() * ks
	hero.position = Vector2(vs.x * 0.06, feet_y - hero.size.y)
	hero.pivot_offset = Vector2(hero.size.x * 0.5, hero.size.y)
	hud_root.add_child(hero)
	var hy := hero.position.y
	var shadow := Sprite2D.new()
	shadow.texture = _soft_dot(Color(0, 0, 0, 0.55))
	shadow.scale = Vector2(hero.size.x / 230.0, 0.32)
	shadow.position = Vector2(hero.size.x * 0.52, hero.size.y - 8)
	hero.add_child(shadow)
	var kimg := _tex_rect("res://assets/ui/kasif.png")
	hero.add_child(_full(kimg))
	# Fener ışığı
	var glow := Sprite2D.new()
	glow.texture = _soft_dot(Color(0.55, 1.0, 0.95, 0.75))
	glow.position = Vector2(156.5, 200.2) * ks
	glow.scale = Vector2.ONE * 1.4 * ks / 0.7
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	hero.add_child(glow)
	var gl := glow.create_tween().set_loops()
	gl.tween_property(glow, "modulate:a", 0.45, 1.1).set_trans(Tween.TRANS_SINE)
	gl.tween_property(glow, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	var br := hero.create_tween().set_loops()
	br.tween_property(hero, "scale", Vector2(1.0, 1.015), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	br.tween_property(hero, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_on_tap(hero, func():
		Settings.vibrate(20)
		br.pause()
		var j := hero.create_tween()
		j.tween_property(hero, "scale", Vector2(1.06, 0.92), 0.08)
		j.tween_property(hero, "scale", Vector2(0.96, 1.06), 0.12)
		j.parallel().tween_property(hero, "position:y", hy - 40, 0.16).set_ease(Tween.EASE_OUT)
		j.tween_property(hero, "position:y", hy, 0.18).set_ease(Tween.EASE_IN)
		j.parallel().tween_property(hero, "scale", Vector2.ONE, 0.18)
		j.tween_callback(func(): br.play()))

	# Puf: kâşifin sağında süzülür.
	var ph := kh * 0.30
	var puf := Control.new()
	puf.size = ptex.get_size() * (ph / ptex.get_size().y)
	puf.position = Vector2(hero.position.x + hero.size.x * 0.92, hero.position.y + kh * 0.08)
	puf.pivot_offset = puf.size * 0.5
	hud_root.add_child(puf)
	puf.add_child(_full(_tex_rect("res://assets/ui/puf.png")))
	var y0 := puf.position.y
	var bob := puf.create_tween().set_loops()
	bob.tween_property(puf, "position:y", y0 - 22, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.parallel().tween_property(puf, "rotation", 0.06, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(puf, "position:y", y0 + 10, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.parallel().tween_property(puf, "rotation", -0.05, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_on_tap(puf, func():
		Settings.vibrate(20)
		var t := puf.create_tween()
		t.tween_property(puf, "scale", Vector2(1.18, 0.86), 0.09)
		t.tween_property(puf, "scale", Vector2(0.9, 1.12), 0.1)
		t.tween_property(puf, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## Ölçeği bozmadan dokunma: bırakınca, parmak hâlâ üstündeyse çalışır.
func _on_tap(c: Control, cb: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				c.set_meta("down", true)
			elif c.get_meta("down", false):
				c.set_meta("down", false)
				if Rect2(Vector2.ZERO, c.size).has_point(e.position):
					cb.call())


func _soft_dot(c: Color) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t


## Üst çubuk: profil, altın, can, yıldız, ayarlar.
func _build_top_bar(it: float) -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 22
	bar.offset_right = -22
	bar.offset_top = it
	bar.offset_bottom = it + 150
	bar.add_theme_constant_override("separation", 14)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bar)

	# Kare profil: yuvarlak köşeli altın çerçeve, içinde kâşifin yüzü.
	var avatar := Control.new()
	avatar.custom_minimum_size = Vector2(150, 150)
	var clip := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("4a24a0")
	csb.set_corner_radius_all(30)
	clip.add_theme_stylebox_override("panel", csb)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cl := _full(clip)
	cl.offset_left = 16
	cl.offset_top = 16
	cl.offset_right = -16
	cl.offset_bottom = -16
	avatar.add_child(cl)
	var face := _tex_rect("res://assets/ui/profil_yuz.png")
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip.add_child(_full(face))
	avatar.add_child(_full(_tex_rect("res://assets/ui/profil_cerceve.png")))
	UiKit.tactile_area(avatar, _soon)
	bar.add_child(avatar)

	bar.add_child(_pill("res://assets/ui/altin.png", "1000", true))
	var heart := _pill("res://assets/ui/kalp.png", "", false, str(Progress.lives))
	bar.add_child(heart)
	lives_badge = heart.get_node("Badge")
	lives_text = heart.get_node("Text")
	_update_lives()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_update_lives)
	add_child(t)

	var gear := Control.new()
	gear.custom_minimum_size = Vector2(128, 128)
	gear.add_child(_full(_tex_rect("res://assets/ui/btn_ayar.png")))
	UiKit.tactile_area(gear, _open_settings)
	bar.add_child(gear)


## Can: kalbin içinde sayı; eksikse yanında geri sayım.
func _update_lives() -> void:
	Progress.refresh_lives()
	lives_badge.text = str(Progress.lives)
	if Progress.lives >= Progress.MAX_LIVES:
		lives_text.text = tr("FULL")
	else:
		lives_text.text = UiKit.clock(Progress.seconds_to_next_life())


func _pill(icon_path: String, text: String, plus: bool, badge := "") -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(250, 110)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := NinePatchRect.new()
	bg.texture = load("res://assets/ui/hap.png")
	bg.patch_margin_left = 60
	bg.patch_margin_right = 60
	bg.patch_margin_top = 40
	bg.patch_margin_bottom = 40
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 50
	bg.offset_top = 24
	bg.offset_bottom = -14
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	var lbl := _label(text, 42, Color.WHITE, 10)
	lbl.name = "Text"
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 100
	lbl.offset_top = 20
	lbl.offset_right = -18
	lbl.offset_bottom = -12
	c.add_child(lbl)
	var icon := _tex_rect(icon_path)
	icon.position = Vector2(0, 0)
	icon.size = Vector2(110, 110)
	c.add_child(icon)
	if badge != "":
		var b := _label(badge, 46, Color.WHITE, 9)
		b.name = "Badge"
		b.position = Vector2(0, 2)
		b.size = Vector2(110, 100)
		c.add_child(b)
	if plus:
		# Yeşil "+" rozeti: altın simgesinin sol alt köşesinde.
		var pb := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("4cc93a")
		sb.border_color = Color.WHITE
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(30)
		pb.add_theme_stylebox_override("panel", sb)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pb.position = Vector2(-4, 62)
		pb.size = Vector2(52, 52)
		var pl := _label("+", 46, Color.WHITE, 8)
		pl.set_anchors_preset(Control.PRESET_FULL_RECT)
		pl.offset_top = -6
		pb.add_child(pl)
		c.add_child(pb)
	UiKit.tactile_area(c, _soon)
	return c


## Alt menü. Ana Ekran dışındakiler "Çok yakında".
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
		["NAV_SHOP", "magaza"], ["NAV_RANK", "siralama"], ["NAV_HOME", "ana"],
		["NAV_TEAM", "takim"], ["NAV_EVENTS", "etkinlik"],
	]
	for i in items.size():
		var home := i == 2
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(0, 164 + ib)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_stretch_ratio = 1.4 if home else 1.0
		if home:
			var hl := Panel.new()
			var hs := StyleBoxFlat.new()
			hs.bg_color = Color("4a2db0")
			hs.corner_radius_top_left = 30
			hs.corner_radius_top_right = 30
			hl.add_theme_stylebox_override("panel", hs)
			hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_full(hl).offset_top = -26
			cell.add_child(hl)
		var ic := _tex_rect("res://assets/nav/%s.png" % items[i][1])
		ic.set_anchors_preset(Control.PRESET_CENTER_TOP)
		var s := 124 if home else 96
		ic.offset_left = -s / 2
		ic.offset_right = s / 2
		ic.offset_top = -44 if home else 6
		ic.offset_bottom = ic.offset_top + s
		if not home:
			ic.modulate = Color(1, 1, 1, 0.85)
		cell.add_child(ic)
		var lb := _label(tr(items[i][0]), 32 if home else 28, Color.WHITE if home else Color(1, 1, 1, 0.85), 8)
		lb.set_anchors_preset(Control.PRESET_TOP_WIDE)
		lb.offset_top = 100
		lb.offset_bottom = 150
		cell.add_child(lb)
		if not home:
			UiKit.tactile_area(cell, _soon)
		row.add_child(cell)


func _soon() -> void:
	toast.text = tr("SOON")
	toast.pivot_offset = toast.size * 0.5
	toast.scale = Vector2(0.5, 0.5)
	toast.modulate.a = 1.0
	var t2 := toast.create_tween()
	t2.tween_property(toast, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_interval(0.8)
	t2.tween_property(toast, "modulate:a", 0.0, 0.3)


## Bölüm giriş penceresini açar; Oyna'ya basılınca oyuna geçer.
func _start(n: int) -> void:
	_close_popup()
	LevelStart.open(hud_root, n, func():
		Progress.current = n
		UiKit.go_scene(self, "res://scenes/game.tscn"))


# ---------------------------------------------------------------- pencereler

## Ortak pencere: karartma + kurdeleli panel + köşede kapatma düğmesi.
func _make_popup(title: String) -> VBoxContainer:
	if popup:
		popup.queue_free()
	popup = Control.new()
	popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.add_child(popup)
	popup_dim = ColorRect.new()
	popup_dim.color = Color(0.03, 0.01, 0.1, 0.75)
	popup_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	popup.add_child(_full(popup_dim))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_child(_full(center))
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(holder)
	var panel := PanelContainer.new()
	var sb := UiKit.panel_style()
	sb.content_margin_left = 50
	sb.content_margin_right = 50
	sb.content_margin_top = 40
	sb.content_margin_bottom = 76
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(880, 0)
	holder.add_child(panel)
	popup_panel = holder
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 28)
	panel.add_child(v)
	v.add_child(_label(title, 60, Color.WHITE, 14))

	var close := Control.new()
	close.size = Vector2(120, 120)
	close.add_child(_full(_tex_rect("res://assets/ui/btn_kapat.png")))
	UiKit.tactile_area(close, _close_popup)
	holder.add_child(close)
	holder.modulate.a = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	var fit := func():
		holder.custom_minimum_size = panel.size
		close.position = Vector2(panel.size.x - 100, -24)
	panel.resized.connect(fit)
	fit.call()
	close.pivot_offset = close.size * 0.5
	UiKit.popup_in(popup_dim, holder)
	return v


func _close_popup() -> void:
	if popup == null:
		return
	var p := popup
	popup = null
	UiKit.popup_out(p, popup_dim, popup_panel)


func _open_levels() -> void:
	var v: VBoxContainer = await _make_popup(tr("LEVELS"))
	v.add_child(_label(tr("ISLAND_1"), 40, Color("7a4a10"), 0))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	for n in range(1, Progress.LEVEL_COUNT + 1):
		var done := Progress.is_completed(n)
		var open := Progress.is_unlocked(n)
		var b := _button(str(n), "green" if done else "orange", Vector2(150, 150), 58)
		b.disabled = not open
		b.pressed.connect(func(): _start(n))
		grid.add_child(b)
	v.add_child(_center(grid))


func _open_settings() -> void:
	var v: VBoxContainer = await _make_popup(tr("SETTINGS"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	v.add_child(row)
	row.add_child(_toggle("SET_MUSIC", "muzik", func(): return Settings.music, func(on): Settings.music = on))
	row.add_child(_toggle("SET_SOUND", "ses", func(): return Settings.sound, func(on): Settings.sound = on))
	row.add_child(_toggle("SET_VIBRATION", "titresim", func(): return Settings.vibration, func(on): Settings.vibration = on))

	var lang := _button("%s: %s" % [tr("SET_LANGUAGE"), tr("LANG_NAME")], "purple", Vector2(560, 130), 40)
	lang.pressed.connect(_open_language)
	v.add_child(_center(lang))
	var privacy := _button(tr("SET_PRIVACY"), "orange", Vector2(560, 124), 36)
	privacy.pressed.connect(_soon)
	v.add_child(_center(privacy))
	var ver := _label(tr("SET_VERSION") % str(ProjectSettings.get_setting("application/config/version")) + "  ·  Joycros", 32, Color("7a4a10"), 0)
	v.add_child(ver)


## Dil seçme penceresi: her dil kendi adıyla, seçili olanın yanında tik.
func _open_language() -> void:
	_close_popup()
	var p := UiPopup.open(hud_root, tr("LANGUAGE_TITLE"), 760.0)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 22)
	p.body.add_child(list)
	var cur := Settings.current_language()
	for code in Settings.LANGUAGES:
		var row := Control.new()
		row.custom_minimum_size = Vector2(600, 130)
		var b := _button(Settings.LANGUAGE_NAMES[code], "green" if code == cur else "purple", Vector2(600, 130), 48)
		b.pressed.connect(func():
			p.close()
			if code != cur:
				Settings.set_language(code)
				get_tree().reload_current_scene())
		row.add_child(b)
		if code == cur:
			var tick := _tex_rect("res://assets/ui/tamam.png")
			tick.position = Vector2(500, 20)
			tick.size = Vector2(80, 80)
			row.add_child(tick)
		list.add_child(_center(row))


## Aç/kapa simgesi: dokununca değişir ve kaydedilir.
func _toggle(key: String, icon: String, getter: Callable, setter: Callable) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var area := Control.new()
	area.custom_minimum_size = Vector2(150, 150)
	var img := _full(_tex_rect("res://assets/settings/%s_%s.png" % [icon, "acik" if getter.call() else "kapali"]))
	area.add_child(img)
	UiKit.tactile_area(area, func():
		var on: bool = not getter.call()
		setter.call(on)
		Settings.save_settings()
		img.texture = load("res://assets/settings/%s_%s.png" % [icon, "acik" if on else "kapali"]))
	col.add_child(_center(area))
	col.add_child(_label(tr(key), 34, Color("3a2470"), 0))
	return col
