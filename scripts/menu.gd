extends Node2D
## Ana ekran (v0.8): bölgenin açılan sahnesi arka planda (karakterler resmin içinde), üst çubuk,
## Bölüm düğmesi + ada rozeti, alt menü (Mağaza, Koleksiyonlar, Ana Menü, Sıralama, Takım),
## ayarlar ve dil pencereleri, Kâşif Günlüğü, "Yakında" sayfaları, yeni sahne kutlaması.

const NAV_ITEMS := [
	["NAV_SHOP", "nav_magaza", 0.947],
	["NAV_COLLECTION", "nav_koleksiyon", 1.031],
	["NAV_HOME", "nav_ana", 1.016],
	["NAV_RANK", "nav_siralama", 1.055],
	["NAV_TEAM", "nav_takim", 1.03],
]
const HOME_TAB := 2
const NAV_H := 210.0

var hud_root: Control
var toast: Label
var popup: Control
var bg_rect: TextureRect
var lives_badge: Label
var lives_text: Label
var coin_text: Label
var name_label: Label
var star_label: Label
var avatar_rect: TextureRect
var nav_layer: Control
var page_root: Control
var home_items: Array[Control] = []
var tab := HOME_TAB
var ib := 0.0
var it := 0.0
static var crash_shown := false


func _ready() -> void:
	randomize()
	_build_ui()
	Sfx.play_music("lobi")
	if Progress.pending_gift == "":
		for k in Progress.GAME_BOOSTERS:
			if Progress.unlocked > Progress.GAME_BOOSTER_LEVEL[k] and not Progress.was_seen("gift_" + k):
				Progress.pending_gift = k
				break
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menu-shot="):
			shot = a.substr(12)
	if shot != "":
		_shot(shot)
		return
	if CrashLog.crashed_last and not crash_shown:
		crash_shown = true
		_show_crash_report.call_deferred(true)
	elif _scene_to_celebrate() != {}:
		_celebrate_scene.call_deferred()
	elif _region_done() and not Progress.was_seen("region_soon_%d" % Regions.of_level(Levels.count())["index"]):
		Progress.mark_seen("region_soon_%d" % Regions.of_level(Levels.count())["index"])
		_show_region_soon.call_deferred()
	elif Progress.pending_gift != "":
		_show_gift.call_deferred(Progress.pending_gift)


func _snap(path: String, suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.replace(".png", suffix + ".png"))
	if UiAudit.enabled():
		await get_tree().create_timer(0.8).timeout
		await UiAudit.run(self, "menu" + suffix)


func _shot(path: String) -> void:
	if OS.get_environment("BIG_COINS") != "":
		Progress.coins = int(OS.get_environment("BIG_COINS"))
		_update_lives()
	await get_tree().create_timer(1.0).timeout
	await _snap(path, "")
	var steps := [
		["_levels", func(): _open_levels()],
		["_settings", func(): _open_settings()],
		["_lang", func(): _open_language()],
		["_start", func(): _start(8)],
		["_exit", func(): LevelStart.exit_game_confirm(hud_root)],
		["_soon", func(): _select_tab(0)],
		["_journal", func(): _select_tab(1)],
		["_rank", func(): _select_tab(3)],
		["_region", func():
			_select_tab(HOME_TAB)
			_show_region_soon()],
		["_newscene", func(): _celebrate_scene(true)],
		["_profile", func():
			_select_tab(HOME_TAB)
			_open_profile()],
		["_avatar", func(): _open_avatar_picker(Progress.avatar, func(_i): pass)],
		["_viewer", func():
			_select_tab(1)
			_view_scene(Regions.all()[0]["scenes"][0])],
	]
	for st in steps:
		_close_all_popups()
		_close_viewer()
		await get_tree().create_timer(0.35).timeout
		st[1].call()
		await get_tree().create_timer(1.3 if st[0] == "_newscene" else 0.8).timeout
		await _snap(path, st[0])
	get_tree().quit()


func _close_all_popups() -> void:
	for ch in hud_root.get_children():
		if ch is UiPopup:
			ch.queue_free()
	popup = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if viewer and is_instance_valid(viewer):
			_close_viewer()
			return
		for ch in hud_root.get_children():
			if ch is UiPopup and not ch.is_queued_for_deletion():
				ch.close()
				return
		if tab != HOME_TAB:
			_select_tab(HOME_TAB)
			return
		LevelStart.exit_game_confirm(hud_root)


# ---------------------------------------------------------------- yardımcılar

func _label(text: String, size: int, col := UiKit.CREAM, outline := 12) -> Label:
	return UiKit.label(text, size, col, outline, UiKit.INK)


func _tex_rect(path: String, size := Vector2.ZERO) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(path)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.size = size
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


func _nine(path: String, m: int) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = load(path)
	n.patch_margin_left = m
	n.patch_margin_right = m
	n.patch_margin_top = m
	n.patch_margin_bottom = m
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func _done_count() -> int:
	var done := 0
	for n in range(1, Levels.count() + 1):
		if Progress.is_completed(n):
			done += 1
	return done


## Oyuncunun ulaştığı bölüm (sahneleri bu açar).
func _reached() -> int:
	return Progress.next_level()


func _region_done() -> bool:
	return Progress.is_completed(Levels.count())


# ---------------------------------------------------------------- ekran

func _build_ui() -> void:
	it = UiKit.top_inset(get_viewport())
	ib = UiKit.bottom_inset(get_viewport())
	var vs := get_viewport_rect().size
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud_root)

	var sky := ColorRect.new()
	sky.color = Color("5fc8f0")
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_full(sky))
	bg_rect = _tex_rect(Regions.scene_of_level(_reached()).get("menu", "res://assets/scenes/r1_s1_menu.jpg"))
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hud_root.add_child(_full(bg_rect))
	_build_ambience(vs)

	page_root = Control.new()
	page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_full(page_root))

	_build_top_bar()
	_build_play(vs)
	_build_nav(vs)

	toast = _label("", 64, Color("fff1a8"), 14)
	toast.set_anchors_preset(Control.PRESET_CENTER)
	toast.offset_left = -500
	toast.offset_right = 500
	toast.offset_top = -80
	toast.offset_bottom = 80
	toast.modulate.a = 0.0
	hud_root.add_child(toast)


## Gündüz havası: güneşte süzülen ışık zerreleri ve ara ara parıltılar (kodla, hafif).
func _build_ambience(vs: Vector2) -> void:
	var fx := Node2D.new()
	hud_root.add_child(fx)
	var motes := CPUParticles2D.new()
	motes.amount = 22
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.position = Vector2(vs.x * 0.5, vs.y * 0.55)
	motes.emission_rect_extents = Vector2(vs.x * 0.5, vs.y * 0.3)
	motes.direction = Vector2(0.3, -1)
	motes.spread = 40.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 6.0
	motes.initial_velocity_max = 22.0
	motes.scale_amount_min = 3.0
	motes.scale_amount_max = 7.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 0.85, 0), Color(1, 1, 0.85, 0.85), Color(1, 1, 0.85, 0.85), Color(1, 1, 0.85, 0)])
	motes.color_ramp = g
	fx.add_child(motes)
	var glints := CPUParticles2D.new()
	glints.amount = 8
	glints.lifetime = 1.6
	glints.preprocess = 1.6
	glints.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	glints.position = Vector2(vs.x * 0.5, vs.y * 0.5)
	glints.emission_rect_extents = Vector2(vs.x * 0.35, vs.y * 0.22)
	glints.gravity = Vector2.ZERO
	glints.initial_velocity_max = 2.0
	glints.scale_amount_min = 4.0
	glints.scale_amount_max = 9.0
	var gg := Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gg.colors = PackedColorArray([Color(1, 1, 0.9, 0), Color(1, 1, 0.9, 0.95), Color(1, 1, 0.9, 0)])
	glints.color_ramp = gg
	fx.add_child(glints)


## Üst çubuk: solda profil kartı (avatar + ad + yıldız), ortada altın ve can yan yana, sağda ayarlar.
func _build_top_bar() -> void:
	var yc := it + 86.0
	# --- profil kartı
	var card := Control.new()
	card.position = Vector2(12, yc - 68)
	card.size = Vector2(346, 136)
	var outer := Panel.new()
	outer.add_theme_stylebox_override("panel", _flat(Color("0b4a60"), Color("46230f"), 6, 34))
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_full(outer))
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", _flat(Color("0b4a60"), Color("f3be3c"), 7, 28))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.position = Vector2(6, 6)
	inner.size = card.size - Vector2(12, 12)
	card.add_child(inner)
	# İnce çerçeveli avatar
	var af := Panel.new()
	af.add_theme_stylebox_override("panel", _flat(Color("f3be3c"), Color("46230f"), 3, 20))
	af.mouse_filter = Control.MOUSE_FILTER_IGNORE
	af.position = Vector2(16, 14)
	af.size = Vector2(108, 108)
	card.add_child(af)
	var clip := Panel.new()
	clip.add_theme_stylebox_override("panel", _flat(Color("137a96"), Color.TRANSPARENT, 0, 15))
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(6, 6)
	clip.size = Vector2(96, 96)
	af.add_child(clip)
	avatar_rect = _tex_rect(Progress.avatar_path())
	avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip.add_child(_full(avatar_rect))
	# Ad: avatarın sağından kartın iç sağına kadar alanın tam ortasında; sığmazsa küçülür.
	var nx0 := 132.0
	var nx1 := card.size.x - 16.0
	name_label = _label(Progress.display_name(), 42, UiKit.CREAM, 10)
	# Kartın iç alanı y 13-123: ad üst yarıda (18-66), yıldız satırı alt yarıda (66-114)
	name_label.position = Vector2(nx0, 18)
	name_label.size = Vector2(nx1 - nx0, 48)
	card.add_child(name_label)
	# Yıldız + sayı, grup olarak ortalı
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_theme_constant_override("separation", 6)
	srow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	srow.position = Vector2(nx0, 68)
	srow.size = Vector2(nx1 - nx0, 46)
	var sic := _tex_rect("res://assets/ustbar/yildiz.png", Vector2(44, 44))
	sic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	srow.add_child(sic)
	star_label = UiKit.label("", 38, Color("ffe678"), 9, Color("502800"))
	star_label.custom_minimum_size = Vector2(0, 46)
	srow.add_child(star_label)
	card.add_child(srow)
	UiKit.tactile_area(card, _open_profile)
	hud_root.add_child(card)
	# --- altın ve can
	var coin := _res_pill("res://assets/ustbar/altin.png", 424.0, 650.0, yc, false, func(): _select_tab(0))
	hud_root.add_child(coin)
	coin_text = coin.get_node("Text")
	var heart := _res_pill("res://assets/ustbar/kalp.png", 722.0, 948.0, yc, true, _open_refill)
	hud_root.add_child(heart)
	lives_badge = heart.get_node("Badge")
	lives_text = heart.get_node("Text")
	_update_lives()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_update_lives)
	add_child(t)
	var gear := UiKit.image_button("res://assets/ustbar/ayar.png", Vector2(104, 104), _open_settings)
	gear.position = Vector2(966, yc - 52)
	hud_root.add_child(gear)


func _flat(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	return sb


func _update_lives() -> void:
	Progress.refresh_lives()
	lives_badge.text = str(Progress.lives)
	if coin_text:
		coin_text.text = UiKit.short_number(Progress.coins)
		coin_text.add_theme_font_size_override("font_size", 50)
		UiKit.shrink_to_fit(coin_text, coin_text.size.x - 4, 26)
	if Progress.lives >= Progress.MAX_LIVES:
		lives_text.text = tr("FULL")
	else:
		lives_text.text = UiKit.clock(Progress.seconds_to_next_life())
	lives_text.add_theme_font_size_override("font_size", 50)
	UiKit.shrink_to_fit(lives_text, lives_text.size.x - 4, 26)
	if star_label:
		star_label.text = UiKit.short_number(Progress.total_stars)
	if name_label:
		name_label.text = Progress.display_name()
		name_label.add_theme_font_size_override("font_size", 40)
		UiKit.shrink_to_fit(name_label, name_label.size.x - 6, 22)


## Kaynak kutusu (krem hap): solda taşan simge, ortada koyu yazı, sağ uçta yeşil "+".
## Hapın uçları sabit, sadece ortadaki temiz 4 px'lik dilim esner (yarı saydam iz kalmasın).
func _res_pill(icon_path: String, a: float, b: float, yc: float, badge: bool, on_plus: Callable) -> Control:
	var h := 104.0
	var c := Control.new()
	c.position = Vector2(a - 60.0, yc - 54.0)
	c.size = Vector2(b - a + 60.0, 108.0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = load("res://assets/ustbar/kaynak_hap.png")
	var k := h / tex.get_height()
	var e_tex := (h * 0.5 + 6.0) / k
	var e := e_tex * k
	var tw := float(tex.get_width())
	var parts := [[Rect2(0, 0, e_tex, tex.get_height()), 0.0, e],
		[Rect2(tw * 0.5 - 2.0, 0, 4, tex.get_height()), e, (b - a) - 2.0 * e],
		[Rect2(tw - e_tex, 0, e_tex, tex.get_height()), (b - a) - e, e]]
	for pr in parts:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = pr[0]
		var r := TextureRect.new()
		r.texture = at
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.position = Vector2(60.0 + pr[1], 2.0)
		r.size = Vector2(pr[2], h)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(r)
	var icon := _tex_rect(icon_path, Vector2(108, 108))
	icon.position = Vector2(0, 0)
	c.add_child(icon)
	if badge:
		var bl := UiKit.label("", 46, Color.WHITE, 9, Color("820f19"))
		bl.name = "Badge"
		bl.position = Vector2(0, -2)
		bl.size = Vector2(108, 100)
		c.add_child(bl)
	# Yazı: simgenin sağından "+"nın soluna kadar alanın ortası
	var tx0 := 60.0 + 54.0 - 6.0
	var tx1 := 60.0 + (b - a) - 62.0
	var lbl := UiKit.label("", 50, Color("243c64"), 0)
	lbl.name = "Text"
	lbl.position = Vector2(tx0, 2.0)
	lbl.size = Vector2(tx1 - tx0, h)
	c.add_child(lbl)
	var plus := UiKit.image_button("res://assets/ustbar/arti.png", Vector2(56, 56), on_plus)
	plus.position = Vector2(60.0 + (b - a) - 66.0, 54.0 - 28.0)
	c.add_child(plus)
	# Hapın kendisine dokunmak da "+" gibi çalışır.
	var hit := Control.new()
	hit.position = Vector2(0, 0)
	hit.size = Vector2(c.size.x - 70.0, c.size.y)
	c.add_child(hit)
	hit.move_to_front()
	plus.move_to_front()
	UiKit.tactile_area(hit, on_plus)
	return c


func _open_refill() -> void:
	Progress.refresh_lives()
	if Progress.lives >= Progress.MAX_LIVES:
		_show_toast(tr("LIVES_ALREADY_FULL"))
		return
	popup = LevelStart.no_lives(hud_root)
	popup.closed.connect(_update_lives)


## Ortada büyük yeşil Bölüm düğmesi, sağında ada rozeti (bölüm listesi).
func _build_play(vs: Vector2) -> void:
	var done := _region_done()
	var lv := Progress.next_level()
	var w := 600.0
	var h := 150.0
	var text := tr("LEVEL_BTN") % lv if not done else tr("NEW_REGION_SOON_BTN")
	var play := UiKit.button(text, "green", Vector2(w, h), 70)
	play.position = Vector2(round((vs.x - w) * 0.5), vs.y - (NAV_H + ib + 96 + h))
	play.size = Vector2(w, h)
	play.pressed.connect(func():
		if _region_done():
			_show_region_soon()
		else:
			_start(Progress.next_level()))
	hud_root.add_child(play)
	home_items.append(play)
	var breathe := play.create_tween().set_loops()
	breathe.tween_property(play, "scale", Vector2(1.04, 1.04), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breathe.tween_property(play, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	play.button_down.connect(func(): breathe.pause())
	play.button_up.connect(func(): breathe.play())

	# Bölüm düğmesinin üstünde bölge şeridi: "Güneş Adası 17/20" (dokununca bölüm listesi).
	var reg := Regions.of_level(lv)
	var first := int(reg.get("first", 1))
	var last := int(reg.get("last", Levels.count()))
	var rdone := 0
	for n in range(first, last + 1):
		if Progress.is_completed(n):
			rdone += 1
	var nk := str(reg.get("name", "ISLAND_1"))
	var nm := tr(nk + "_SHORT")
	if nm == nk + "_SHORT":
		nm = tr(nk)
	var rtext := "%s  %d/%d" % [nm, rdone, last - first + 1]
	var rl := _label(rtext, 36, UiKit.CREAM, 8)
	var font: Font = rl.get_theme_font("font")
	var tw_ := font.get_string_size(rtext, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	var rw := minf(tw_ + 150.0, vs.x - 120.0)
	var rib := Control.new()
	rib.size = Vector2(rw, 64)
	rib.position = Vector2(round((vs.x - rw) * 0.5), play.position.y - 84.0)
	var rbg := Panel.new()
	rbg.add_theme_stylebox_override("panel", _flat(Color(0.03, 0.2, 0.27, 0.9), Color("f3be3c"), 3, 32))
	rbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rib.add_child(_full(rbg))
	var ric := _tex_rect("res://assets/nav/nav_ana.png", Vector2(84, 84))
	ric.position = Vector2(-34, -14)
	rib.add_child(ric)
	# Yazı hapın tam ortasında; simge solda dışarı taştığı için iki yanda eşit iç boşluk
	rl.position = Vector2(60, 0)
	rl.size = Vector2(rw - 120, 64)
	UiKit.shrink_to_fit(rl, rw - 130, 22)
	rib.add_child(rl)
	UiKit.tactile_area(rib, _open_levels)
	hud_root.add_child(rib)
	home_items.append(rib)


# ---------------------------------------------------------------- alt menü

## Alt menü (B): ekranın altı hafifçe koyulaşır, üstünde altın kenarlı yüzen kapsül;
## seçili sekme kapsülden yukarı taşan turkuaz baloncuk, adı baloncuğun altında.
func _build_nav(vs: Vector2) -> void:
	if nav_layer:
		nav_layer.queue_free()
	nav_layer = Control.new()
	nav_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_full(nav_layer))
	# Alttan koyulaşma
	var fade_h := 430.0 + ib
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.12, 0.17, 0.0))
	g.set_color(1, Color(0.02, 0.12, 0.17, 0.78))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	var fade := TextureRect.new()
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.position = Vector2(0, vs.y - fade_h)
	fade.size = Vector2(vs.x, fade_h + 4)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_layer.add_child(fade)
	# Kapsül
	var cap_h := 168.0
	var cap_x := 18.0
	var cap_w := vs.x - 36.0
	var cap_y := vs.y - ib - 14.0 - cap_h
	var outer := Panel.new()
	outer.add_theme_stylebox_override("panel", _flat(Color("46230f"), Color("46230f"), 0, 64))
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.position = Vector2(cap_x, cap_y)
	outer.size = Vector2(cap_w, cap_h)
	nav_layer.add_child(outer)
	var inner := Panel.new()
	inner.add_theme_stylebox_override("panel", _flat(Color(0.05, 0.29, 0.37, 0.96), Color("f3be3c"), 6, 58))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.position = Vector2(cap_x + 5, cap_y + 5)
	inner.size = Vector2(cap_w - 10, cap_h - 10)
	nav_layer.add_child(inner)
	var slot := cap_w / 5.0
	var icy := cap_y + cap_h * 0.5
	for i in NAV_ITEMS.size():
		var cx := cap_x + slot * (i + 0.5)
		var k: float = NAV_ITEMS[i][2]
		var cell := Control.new()
		cell.position = Vector2(cap_x + slot * i, cap_y - 60)
		cell.size = Vector2(slot, cap_h + 60 + ib + 14)
		nav_layer.add_child(cell)
		if i == tab:
			# Uçtaki sekmede baloncuk ve adı kapsülün içinde kalsın
			cx = clampf(cx, cap_x + 112.0, cap_x + cap_w - 112.0)
			var bs := 170.0
			var by := cap_y - 62.0
			var bub := _nine("res://assets/nav/nav_secili.png", 70)
			bub.position = Vector2(cx - bs * 0.5, by)
			bub.size = Vector2(bs, bs)
			nav_layer.add_child(bub)
			var sz := 128.0 * k
			var icon := _tex_rect("res://assets/nav/%s.png" % NAV_ITEMS[i][1], Vector2(sz, sz))
			icon.position = Vector2(cx - sz * 0.5, by + bs * 0.5 - sz * 0.5 - 2.0)
			icon.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
			nav_layer.add_child(icon)
			var lb := _label(tr(NAV_ITEMS[i][0]), 34, Color("fffaeb"), 9)
			lb.position = Vector2(cx - 100.0, by + bs - 2.0)
			lb.size = Vector2(200.0, cap_y + cap_h - 10.0 - (by + bs - 2.0))
			UiKit.shrink_to_fit(lb, 190.0, 20)
			nav_layer.add_child(lb)
			icon.scale = Vector2(0.8, 0.8)
			var pop := icon.create_tween()
			pop.tween_property(icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			var sz2 := 112.0 * k
			var icon2 := _tex_rect("res://assets/nav/%s.png" % NAV_ITEMS[i][1], Vector2(sz2, sz2))
			icon2.position = Vector2(cx - sz2 * 0.5, icy - sz2 * 0.5)
			nav_layer.add_child(icon2)
		var idx := i
		UiKit.tactile_area(cell, func(): _select_tab(idx))


func _select_tab(i: int) -> void:
	if i == tab and (i == HOME_TAB or page_root.get_child_count() > 0):
		return
	tab = i
	Sfx.play("sekme")
	Settings.vibrate(12)
	for ch in page_root.get_children():
		ch.queue_free()
	for c in home_items:
		c.visible = i == HOME_TAB
	_build_nav(get_viewport_rect().size)
	match i:
		HOME_TAB:
			pass
		1:
			_build_journal()
		_:
			_build_soon_page(i)


## Sayfa iskeleti: arka planı hafif karartır, üstte başlık şeridi.
func _page(title: String) -> Control:
	var vs := get_viewport_rect().size
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page_root.add_child(_full(page))
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.1, 0.14, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_full(dim))
	var bw := vs.x - 120.0
	var bh := 180.0
	var ban := UiKit.banner(title, bw, bh, 74)
	ban.position = Vector2(60, it + 170)
	page.add_child(ban)
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.18)
	page.set_meta("content_y", ban.position.y + bh + 30.0)
	return page


## "Yakında geliyor!" sayfası: sekmenin büyük simgesi ve yazı.
func _build_soon_page(i: int) -> void:
	var vs := get_viewport_rect().size
	var page := _page(tr(NAV_ITEMS[i][0]))
	var y0: float = page.get_meta("content_y")
	var win := PanelContainer.new()
	win.add_theme_stylebox_override("panel", UiKit.panel_style())
	win.position = Vector2(90, y0 + 40)
	win.custom_minimum_size = Vector2(vs.x - 180, 0)
	page.add_child(win)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	win.add_child(v)
	var ic := _tex_rect("res://assets/nav/%s.png" % NAV_ITEMS[i][1], Vector2(320, 320))
	v.add_child(_center(ic))
	ic.pivot_offset = Vector2(160, 160)
	var bob := ic.create_tween().set_loops()
	bob.tween_property(ic, "scale", Vector2(1.06, 1.06), 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(ic, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	var bx := UiPopup.box(0)
	var items: VBoxContainer = bx.get_node("Items")
	items.add_theme_constant_override("separation", 10)
	items.add_child(UiPopup.box_text(tr("SOON_PAGE"), 54))
	var sub := UiPopup.box_text(tr("SOON_PAGE_TEXT"), 38)
	sub.custom_minimum_size = Vector2(vs.x - 420, 0)
	items.add_child(UiPopup.centered(sub))
	v.add_child(bx)


## Kâşif Günlüğü: her bölge bir sayfa; açılan sahneler görünür, kilitliler bulanık + "X. bölümde açılır".
func _build_journal() -> void:
	var vs := get_viewport_rect().size
	var page := _page(tr("JOURNAL_TITLE"))
	var y0: float = page.get_meta("content_y")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0, y0)
	scroll.size = Vector2(vs.x, vs.y - y0 - NAV_H - ib - 40)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(vs.x, 0)
	col.add_theme_constant_override("separation", 30)
	scroll.add_child(col)
	var reached := _reached()
	for r in Regions.all():
		var win := PanelContainer.new()
		var sb := UiKit.panel_style()
		sb.content_margin_top = 34
		win.add_theme_stylebox_override("panel", sb)
		win.custom_minimum_size = Vector2(vs.x - 100, 0)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 22)
		win.add_child(v)
		var rn := _label(tr(r["name"]), 50, UiKit.CREAM, 10)
		v.add_child(rn)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 26)
		grid.add_theme_constant_override("v_separation", 26)
		for s in r["scenes"]:
			grid.add_child(_journal_card(s, Regions.is_scene_open(s, reached)))
		v.add_child(_center(grid))
		col.add_child(_center(win))
	scroll.scroll_deadzone = 12
	UiKit.scroll_friendly(col)


func _journal_card(s: Dictionary, open: bool) -> Control:
	var w := 380.0
	var h := 560.0
	var card := Control.new()
	card.custom_minimum_size = Vector2(w, h)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box_style())
	frame.position = Vector2.ZERO
	frame.size = Vector2(w, h)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(frame)
	var clip := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("0c4a5e")
	csb.set_corner_radius_all(26)
	clip.add_theme_stylebox_override("panel", csb)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip.position = Vector2(26, 24)
	clip.size = Vector2(w - 52, h - 120)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(clip)
	var img := _tex_rect(s["thumb"])
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip.add_child(_full(img))
	var name_l := UiKit.label(tr(s["name"]) if open else "???", 38, UiKit.BOX_TEXT, 0)
	name_l.position = Vector2(10, h - 92)
	name_l.size = Vector2(w - 20, 70)
	UiKit.shrink_to_fit(name_l, w - 50, 22)
	card.add_child(name_l)
	if open:
		UiKit.tactile_area(card, func(): _view_scene(s))
	else:
		# Kilitli: resim bulanık ve koyu, üstünde kilit ve açılacağı bölüm
		img.material = _blur_material()
		img.modulate = Color(0.45, 0.5, 0.55)
		var lock := _tex_rect("res://assets/ui/kilit_yuva.png", Vector2(150, 150))
		lock.position = Vector2(w * 0.5 - 75, (h - 120) * 0.5 - 70)
		card.add_child(lock)
		var at := _label(tr("UNLOCK_AT") % int(s["from"]), 34, UiKit.CREAM, 9)
		at.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		at.position = Vector2(30, (h - 120) * 0.5 + 90)
		at.size = Vector2(w - 60, 100)
		card.add_child(at)
	return card


func _blur_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float r = 0.012;
void fragment() {
	vec4 c = vec4(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			c += texture(TEXTURE, UV + vec2(float(x), float(y)) * r);
		}
	}
	COLOR = c / 25.0;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Açık sahneye dokununca tam ekran görüntüleyici: resmin TAMAMI (9:16) ekrana sığar, ince altın
## çerçeve, altta sahne adı; X'e, resme dokununca ya da geri tuşuyla kapanır.
var viewer: Control


func _view_scene(s: Dictionary) -> void:
	var vs := get_viewport_rect().size
	viewer = Control.new()
	viewer.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(_full(viewer))
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.05, 0.08, 0.94)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewer.add_child(_full(dim))
	var top := it + 130.0
	var bottom := ib + 200.0
	var avail := Vector2(vs.x - 60.0, vs.y - top - bottom)
	var tex: Texture2D = load(s["menu"])
	var ar := float(tex.get_width()) / tex.get_height()
	var sz := Vector2(avail.x, avail.x / ar)
	if sz.y > avail.y:
		sz = Vector2(avail.y * ar, avail.y)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = sz + Vector2(16, 16)
	holder.position = Vector2((vs.x - holder.size.x) * 0.5, top + (avail.y - sz.y) * 0.5 - 8.0)
	viewer.add_child(holder)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", _flat(Color("f3be3c"), Color("46230f"), 3, 26))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_full(frame))
	var clip := Panel.new()
	clip.add_theme_stylebox_override("panel", _flat(Color("0c4a5e"), Color.TRANSPARENT, 0, 20))
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(8, 8)
	clip.size = sz
	holder.add_child(clip)
	var img := TextureRect.new()
	img.texture = tex
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_SCALE
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_full(img))
	var ban := UiKit.banner(tr(s["name"]), minf(vs.x - 140.0, 860.0), 150.0, 56)
	ban.position = Vector2((vs.x - ban.size.x) * 0.5, vs.y - ib - 180.0)
	viewer.add_child(ban)
	var x := UiKit.image_button(UiPopup.CLOSE, Vector2(118, 120), _close_viewer)
	x.position = Vector2(vs.x - 150.0, it + 10.0)
	viewer.add_child(x)
	UiKit.tactile_area(viewer, _close_viewer)
	x.move_to_front()
	viewer.modulate.a = 0.0
	holder.pivot_offset = holder.size * 0.5
	holder.scale = Vector2(0.9, 0.9)
	var tw := viewer.create_tween().set_parallel()
	tw.tween_property(viewer, "modulate:a", 1.0, 0.18)
	tw.tween_property(holder, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_viewer() -> void:
	if viewer == null or not is_instance_valid(viewer):
		return
	var v := viewer
	viewer = null
	var tw := v.create_tween()
	tw.tween_property(v, "modulate:a", 0.0, 0.15)
	tw.tween_callback(v.queue_free)


# ---------------------------------------------------------------- profil

const NAME_MAX := 10


## Profil penceresi: büyük avatar (dokununca avatar seçme), ad kutusu (1-10 karakter, ortalı, sayaç),
## altın / yıldız (tam sayı, binlik ayraç), ulaşılan bölüm, can; kullanıcı kimliği (dokununca kopyalanır).
func _open_profile() -> void:
	var p := UiPopup.open(hud_root, tr("PROFILE_TITLE"), 900)
	popup = p
	var state := {"avatar": Progress.avatar}
	# Avatar
	var av := Control.new()
	av.custom_minimum_size = Vector2(230, 230)
	var af := Panel.new()
	af.add_theme_stylebox_override("panel", _flat(Color("f3be3c"), Color("46230f"), 4, 34))
	af.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.add_child(_full(af))
	var clip := Panel.new()
	clip.add_theme_stylebox_override("panel", _flat(Color("137a96"), Color.TRANSPARENT, 0, 26))
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(10, 10)
	clip.size = Vector2(210, 210)
	av.add_child(clip)
	var face := _tex_rect(Progress.avatar_path())
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip.add_child(_full(face))
	av.add_child(_edit_badge(Vector2(176, 176)))
	UiKit.tactile_area(av, func():
		_open_avatar_picker(state["avatar"], func(i: int):
			state["avatar"] = i
			Progress.avatar = i
			Progress.save_progress()
			_refresh_profile_card()
			face.texture = load(Progress.avatar_path(i))))
	p.body.add_child(_center(av))
	# Ad kutusu
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", 4)
	var le := LineEdit.new()
	le.text = Progress.display_name()
	le.max_length = NAME_MAX
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.custom_minimum_size = Vector2(620, 110)
	le.add_theme_font_size_override("font_size", 50)
	le.add_theme_color_override("font_color", UiKit.BOX_TEXT)
	le.add_theme_color_override("caret_color", UiKit.BOX_TEXT)
	le.add_theme_color_override("selection_color", Color(0.95, 0.75, 0.25, 0.5))
	var lsb := _flat(Color("fff6e1"), Color("46230f"), 5, 40)
	lsb.content_margin_left = 30
	lsb.content_margin_right = 30
	le.add_theme_stylebox_override("normal", lsb)
	var lsf := _flat(Color("fff6e1"), Color("f3be3c"), 6, 40)
	lsf.content_margin_left = 30
	lsf.content_margin_right = 30
	le.add_theme_stylebox_override("focus", lsf)
	le.select_all_on_focus = true
	name_box.add_child(_center(le))
	var counter := UiKit.label("", 30, UiKit.CREAM, 6)
	counter.custom_minimum_size = Vector2(620, 40)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_box.add_child(_center(counter))
	p.body.add_child(name_box)
	# İstatistikler
	var bx := UiPopup.box()
	var items: VBoxContainer = bx.get_node("Items")
	items.add_child(_stat_row("res://assets/ustbar/altin.png", tr("STAT_COINS"), UiKit.full_number(Progress.coins)))
	items.add_child(_stat_row("res://assets/ustbar/yildiz.png", tr("STAT_STARS"), UiKit.full_number(Progress.total_stars)))
	items.add_child(_stat_row("res://assets/nav/nav_ana.png", tr("STAT_LEVEL"), str(Progress.next_level())))
	items.add_child(_stat_row("res://assets/ustbar/kalp.png", tr("STAT_LIVES"), "%d/%d" % [Progress.lives, Progress.MAX_LIVES]))
	p.body.add_child(bx)
	# Kaydet
	var save := UiKit.button(tr("BTN_SAVE"), "green", Vector2(520, 150), 60)
	p.body.add_child(UiPopup.centered(save))
	var re := RegEx.new()
	re.compile("[^\\p{L}\\p{M}\\p{N} _]")
	var check := func():
		var clean := re.sub(le.text, "", true)
		if clean != le.text:
			var cp := le.caret_column
			le.text = clean
			le.caret_column = mini(cp, clean.length())
		var n := le.text.strip_edges().length()
		counter.text = "%d/%d" % [le.text.length(), NAME_MAX]
		save.disabled = n < 1
		save.modulate = Color(1, 1, 1, 1.0 if n >= 1 else 0.5)
	le.text_changed.connect(func(_t): check.call())
	check.call()
	save.pressed.connect(func():
		var nm := le.text.strip_edges()
		if nm.length() < 1:
			return
		Progress.player_name = "" if (Progress.player_name == "" and nm == tr("DEFAULT_NAME")) else nm
		Progress.avatar = state["avatar"]
		Progress.save_progress()
		_refresh_profile_card()
		Sfx.play("kaydet")
		p.close())
	# Kullanıcı kimliği (dokununca kopyalanır)
	var idl := UiKit.label(tr("USER_ID") % Progress.player_id, 30, UiKit.CREAM, 6)
	idl.custom_minimum_size = Vector2(0, 50)
	UiKit.tactile_area(idl, func():
		DisplayServer.clipboard_set(Progress.player_id)
		_show_toast(tr("COPIED")))
	p.body.add_child(idl)


func _refresh_profile_card() -> void:
	if avatar_rect:
		avatar_rect.texture = load(Progress.avatar_path())
	_update_lives()


func _stat_row(icon: String, title: String, value: String) -> Control:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(640, 70)
	h.add_theme_constant_override("separation", 18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_tex_rect(icon, Vector2(66, 66)))
	var t := UiKit.label(title, 40, UiKit.BOX_TEXT, 0)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var v := UiKit.label(value, 42, UiKit.BOX_TEXT, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v)
	return h


## Yeşil yuvarlak "düzenle" rozeti (kalem).
func _edit_badge(at: Vector2) -> Control:
	var c := Control.new()
	c.position = at - Vector2(34, 34)
	c.size = Vector2(68, 68)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := Panel.new()
	d.add_theme_stylebox_override("panel", _flat(Color("3fbf2c"), Color("1d5410"), 4, 34))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_full(d))
	var pen := Polygon2D.new()
	pen.color = Color.WHITE
	pen.polygon = PackedVector2Array([Vector2(-14, 10), Vector2(8, -12), Vector2(14, -6), Vector2(-8, 16), Vector2(-17, 19)])
	pen.position = Vector2(34, 34)
	c.add_child(pen)
	return c


## Avatar seçme: 3x3 ızgara, seçili avatar altın çerçeve + tik; Kaydet seçimi geri verir.
func _open_avatar_picker(current: int, on_pick: Callable) -> void:
	var p := UiPopup.open(hud_root, tr("AVATAR_TITLE"), 900)
	var st := {"sel": current}
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 26)
	var frames := {}
	var ticks := {}
	var repaint := func():
		for i in frames:
			frames[i].add_theme_stylebox_override("panel", _flat(Color("f3be3c") if i == st["sel"] else Color("0b4a60"),
				Color("46230f"), 4, 30))
			ticks[i].visible = i == st["sel"]
	for i in range(1, 10):
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(230, 230)
		var fr := Panel.new()
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(_full(fr))
		var cl := Panel.new()
		cl.add_theme_stylebox_override("panel", _flat(Color("137a96"), Color.TRANSPARENT, 0, 22))
		cl.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.position = Vector2(12, 12)
		cl.size = Vector2(206, 206)
		cell.add_child(cl)
		var im := _tex_rect(Progress.avatar_path(i))
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cl.add_child(_full(im))
		var tick := _tex_rect("res://assets/ui/tamam.png", Vector2(74, 74))
		tick.position = Vector2(166, -14)
		cell.add_child(tick)
		frames[i] = fr
		ticks[i] = tick
		var idx := i
		UiKit.tactile_area(cell, func():
			st["sel"] = idx
			repaint.call())
		grid.add_child(cell)
	repaint.call()
	p.body.add_child(_center(grid))
	var save := UiKit.button(tr("BTN_SAVE"), "green", Vector2(520, 150), 60)
	save.pressed.connect(func():
		on_pick.call(st["sel"])
		p.close())
	p.body.add_child(UiPopup.centered(save))


func _soon() -> void:
	_show_toast(tr("SOON"))


func _show_toast(t: String) -> void:
	toast.text = t
	_flash_toast()


func _flash_toast() -> void:
	toast.move_to_front()
	toast.pivot_offset = toast.size * 0.5
	toast.scale = Vector2(0.5, 0.5)
	toast.modulate.a = 1.0
	var t2 := toast.create_tween()
	t2.tween_property(toast, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_interval(0.8)
	t2.tween_property(toast, "modulate:a", 0.0, 0.3)


## Bölüm giriş penceresini açar; Oyna'ya basılınca oyuna geçer.
func _start(n: int) -> void:
	LevelStart.open(hud_root, n, func():
		Progress.current = n
		UiKit.go_scene(self, "res://scenes/game.tscn"))


# ---------------------------------------------------------------- sahne kutlaması, bölge sonu

## Henüz kutlanmamış, yeni açılmış sahne (ilk sahne kutlanmaz).
func _scene_to_celebrate() -> Dictionary:
	var reached := _reached()
	var r := Regions.of_level(reached)
	if r.is_empty():
		return {}
	var idx := Regions.scene_index(reached)
	var key := "scene_%d_%d" % [r["index"], idx]
	if Progress.was_seen(key):
		return {}
	if idx <= 1 and r["index"] == 1:
		Progress.mark_seen(key)
		return {}
	return Regions.scene_of_level(reached)


## Eski sahne parlayarak yenisine geçer; "Yeni sahne açıldı!" şeridi ve ışıltı.
func _celebrate_scene(test := false) -> void:
	var reached := _reached()
	var s := Regions.scene_of_level(reached)
	var r := Regions.of_level(reached)
	var idx := Regions.scene_index(reached)
	Sfx.play("yeni_sahne")
	if not test:
		Progress.mark_seen("scene_%d_%d" % [r["index"], idx])
	var prev: Dictionary = r["scenes"][maxi(idx - 2, 0)]
	var vs := get_viewport_rect().size
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(_full(layer))
	var old := _tex_rect(prev["menu"])
	old.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	layer.add_child(_full(old))
	var flash := ColorRect.new()
	flash.color = Color(1, 0.98, 0.85, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_full(flash))
	var tw := layer.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(flash, "color:a", 1.0, 0.35)
	tw.tween_callback(func(): old.visible = false)
	tw.tween_property(flash, "color:a", 0.0, 0.5)
	# Şerit ve ışıltılar
	var bw := vs.x - 140.0
	var bh := 190.0
	var ban := UiKit.banner(tr("NEW_SCENE"), bw, bh, 72)
	ban.position = Vector2(70, vs.y * 0.3)
	ban.pivot_offset = ban.size * 0.5
	ban.scale = Vector2.ZERO
	layer.add_child(ban)
	var sub := _label(tr(s["name"]), 54, Color("fff1a8"), 12)
	sub.position = Vector2(0, vs.y * 0.3 + bh + 10)
	sub.size = Vector2(vs.x, 80)
	sub.modulate.a = 0.0
	layer.add_child(sub)
	var burst := CPUParticles2D.new()
	burst.position = Vector2(vs.x * 0.5, vs.y * 0.3 + bh * 0.5)
	burst.emitting = false
	burst.one_shot = true
	burst.amount = 60
	burst.explosiveness = 0.9
	burst.lifetime = 1.4
	burst.spread = 180.0
	burst.initial_velocity_min = 300.0
	burst.initial_velocity_max = 900.0
	burst.gravity = Vector2(0, 600)
	burst.scale_amount_min = 8.0
	burst.scale_amount_max = 18.0
	burst.color_ramp = _confetti_ramp()
	burst.hue_variation_min = -1.0
	burst.hue_variation_max = 1.0
	layer.add_child(burst)
	tw.tween_callback(func(): burst.emitting = true)
	tw.parallel().tween_property(ban, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sub, "modulate:a", 1.0, 0.3)
	if test:
		return
	tw.tween_interval(2.2)
	tw.tween_property(layer, "modulate:a", 0.0, 0.4)
	tw.tween_callback(layer.queue_free)
	UiKit.tactile_area(layer, func():
		if is_instance_valid(layer):
			layer.queue_free())


func _confetti_ramp() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	g.colors = PackedColorArray([Color("ff6b6b"), Color("ffd23f"), Color(1, 1, 1, 0)])
	return g


## Bölgenin son bölümü bitince: tabletteki yol yeni bölgeyi gösteriyor, "Yakında".
func _show_region_soon() -> void:
	var r := Regions.of_level(Levels.count())
	var p := UiPopup.open(hud_root, tr("NEW_REGION_SOON"), 900)
	var last: Dictionary = r["scenes"][-1]
	var img := _tex_rect(last["thumb"])
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var clip := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("0c4a5e")
	csb.set_corner_radius_all(30)
	clip.add_theme_stylebox_override("panel", csb)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip.custom_minimum_size = Vector2(700, 520)
	clip.add_child(_full(img))
	p.body.add_child(_center(clip))
	var bx := UiPopup.box()
	bx.get_node("Items").add_child(UiPopup.box_text(tr("NEW_REGION_TEXT"), 40))
	p.body.add_child(bx)
	var ok := UiKit.button(tr("BTN_OK"), "green", Vector2(460, 150), 60)
	ok.pressed.connect(p.close)
	p.body.add_child(UiPopup.centered(ok))


# ---------------------------------------------------------------- pencereler

func _open_levels() -> void:
	var p := UiPopup.open(hud_root, tr("LEVELS"), 900)
	p.body.add_child(_label(tr(Regions.of_level(1).get("name", "ISLAND_1")), 42, UiKit.CREAM, 9))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	for n in range(1, Levels.count() + 1):
		var done := Progress.is_completed(n)
		var open := Progress.is_unlocked(n)
		var b := UiKit.button(str(n), "green" if done else "teal", Vector2(160, 160), 60)
		b.disabled = not open
		b.pressed.connect(func():
			p.close()
			_start(n))
		var best := Progress.best_stars(n)
		if done:
			var stars := HBoxContainer.new()
			stars.alignment = BoxContainer.ALIGNMENT_CENTER
			stars.add_theme_constant_override("separation", -6)
			stars.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			stars.offset_top = -30
			stars.offset_bottom = 14
			stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for i in 3:
				var st := _tex_rect("res://assets/ui/yildiz.png" if i < best else "res://assets/ui/yildiz_yuva.png", Vector2(44, 44))
				stars.add_child(st)
			b.add_child(stars)
		grid.add_child(b)
	p.body.add_child(_center(grid))


## Hata kaydı: son çökmenin kaydı (yoksa şu anki oturumun kaydı), kopyalanıp gönderilebilir.
func _show_crash_report(after_crash: bool) -> void:
	if after_crash:
		await get_tree().create_timer(0.6).timeout
	var rep := CrashLog.last_report()
	var cur := CrashLog.current_trail()
	var p := UiPopup.open(hud_root, tr("CRASH_TITLE") if after_crash else tr("SET_CRASHLOG"), 920)
	p.body.add_child(UiPopup.text(tr("CRASH_TEXT") if after_crash else (tr("CRASH_HAS") if rep != "" else tr("CRASH_NONE")), 38))
	var text := rep if rep != "" else cur
	var box := TextEdit.new()
	box.text = text
	box.editable = false
	box.custom_minimum_size = Vector2(800, 520)
	box.add_theme_font_size_override("font_size", 22)
	p.body.add_child(UiPopup.centered(box))
	var copy := UiKit.button(tr("CRASH_COPY"), "green", Vector2(560, 150), 50)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(text)
		toast.text = tr("SET_COPIED")
		_flash_toast())
	p.body.add_child(UiPopup.centered(copy))


## Güçlendiricinin açıldığı bölüm bitince: ana sayfada "Hediye!" penceresi, x3.
func _show_gift(k: String) -> void:
	Sfx.play("kilit_acildi")
	await get_tree().create_timer(0.5).timeout
	var g := UiPopup.open(hud_root, tr("GIFT_TITLE"), 820, false)
	var bx := UiPopup.box()
	var icon := _tex_rect(Shop.GB_TEX[k], Vector2(280, 280))
	var tw := icon.create_tween().set_loops()
	icon.pivot_offset = Vector2(140, 140)
	tw.tween_property(icon, "scale", Vector2(1.08, 1.08), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	bx.get_node("Items").add_child(_center(icon))
	bx.get_node("Items").add_child(UiKit.label(tr("BNAME_" + k.to_upper()) + "  x3", 60, Color("ffd23f"), 12, Color("6a3a00")))
	g.body.add_child(bx)
	var ok := UiKit.button(tr("BTN_CLAIM"), "green", Vector2(500, 150), 58)
	ok.pressed.connect(func():
		Progress.game_boosters[k] = Progress.game_boosters.get(k, 0) + 3
		Progress.mark_seen("gift_" + k)
		Progress.pending_gift = ""
		Progress.save_progress()
		g.close())
	g.body.add_child(UiPopup.centered(ok))


## Ayarlar penceresi: ses / müzik / titreşim düğmeleri, Dil, Yardım ve Destek, Kullanıcı Kimliği.
func _open_settings() -> void:
	var p := UiPopup.open(hud_root, tr("SET_TITLE"), 900)
	# Ses efektleri ve müzik seviye çubukları, altında titreşim
	var bx := UiPopup.box()
	var items: VBoxContainer = bx.get_node("Items")
	items.add_theme_constant_override("separation", 22)
	for kind in [["sfx", "SET_SOUND"], ["music", "SET_MUSIC"]]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		var lb := UiKit.label(tr(kind[1]), 36, UiKit.BOX_TEXT, 0)
		lb.custom_minimum_size = Vector2(640, 44)
		col.add_child(lb)
		col.add_child(UiKit.volume_row(kind[0], 640))
		items.add_child(_center(col))
	var vrow := HBoxContainer.new()
	vrow.alignment = BoxContainer.ALIGNMENT_CENTER
	vrow.add_child(_toggle("SET_VIBRATION", "titresim", func(): return Settings.vibration, func(on): Settings.vibration = on))
	items.add_child(vrow)
	p.body.add_child(bx)
	var lang := _icon_button(tr("SET_LANGUAGE"), "res://assets/ikon/ik_dil.png", 700)
	lang.pressed.connect(func():
		p.close()
		_open_language())
	p.body.add_child(UiPopup.centered(lang))
	var sup := _icon_button(tr("SET_SUPPORT"), "res://assets/ikon/ik_destek.png", 700)
	sup.pressed.connect(func(): _open_support())
	p.body.add_child(UiPopup.centered(sup))
	# Kullanıcı kimliği: dokununca kopyalanır
	var idrow := HBoxContainer.new()
	idrow.alignment = BoxContainer.ALIGNMENT_CENTER
	idrow.add_theme_constant_override("separation", 18)
	var idl := _label(tr("SET_PLAYER_ID") + ": " + Progress.player_id, 36, UiKit.CREAM, 8)
	idrow.add_child(idl)
	idrow.add_child(_tex_rect("res://assets/ikon/ik_kopya.png", Vector2(56, 56)))
	var idarea := _center(idrow)
	UiKit.tactile_area(idarea, func():
		DisplayServer.clipboard_set(Progress.player_id)
		toast.text = tr("SET_COPIED")
		_flash_toast())
	p.body.add_child(idarea)
	var ver := _label(tr("SET_VERSION") % str(ProjectSettings.get_setting("application/config/version")) + "  ·  Joycros", 28, Color("bfe6f2"), 6)
	p.body.add_child(ver)


## Yardım ve Destek: şimdilik hata kaydı.
func _open_support() -> void:
	var p := UiPopup.open(hud_root, tr("SET_SUPPORT"), 860)
	var bx := UiPopup.box(160)
	bx.get_node("Items").add_child(UiPopup.box_text(tr("SUPPORT_TEXT"), 38))
	p.body.add_child(bx)
	var log_b := _icon_button(tr("SET_CRASHLOG"), "res://assets/ikon/ik_bilgi.png", 640)
	log_b.pressed.connect(func():
		p.close()
		_show_crash_report(false))
	p.body.add_child(UiPopup.centered(log_b))


## Geniş turkuaz buton: solda simge, yazı kalan boşluğun ortasında.
func _icon_button(text: String, icon: String, w: float) -> Button:
	var b := UiKit.button(text, "teal", Vector2(w, 150), 50)
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		var sb: StyleBoxTexture = b.get_theme_stylebox(st)
		sb.content_margin_left = 150
		sb.content_margin_right = 50
	var ic := _tex_rect(icon, Vector2(84, 84))
	ic.position = Vector2(54, 28)
	b.add_child(ic)
	return b


## Aç/kapa düğmesi: açıkken turkuaz, kapalıyken gri; üstünde simge, altında adı.
func _toggle(key: String, icon: String, getter: Callable, setter: Callable) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var area := Control.new()
	area.custom_minimum_size = Vector2(170, 172)
	var btn := _full(_tex_rect("res://assets/ui2/tus_acik.png"))
	area.add_child(btn)
	var ic := _tex_rect("res://assets/ikon/ik_%s_acik.png" % icon, Vector2(92, 92))
	ic.position = Vector2(39, 38)
	area.add_child(ic)
	var paint := func(on: bool):
		btn.texture = load("res://assets/ui2/tus_%s.png" % ("acik" if on else "kapali"))
		ic.texture = load("res://assets/ikon/ik_%s_%s.png" % [icon, "acik" if on else "kapali"])
	paint.call(getter.call())
	UiKit.tactile_area(area, func():
		var on: bool = not getter.call()
		setter.call(on)
		Settings.save_settings()
		paint.call(on))
	col.add_child(_center(area))
	var lb := UiKit.label(tr(key), 36, UiKit.BOX_TEXT, 0)
	lb.custom_minimum_size = Vector2(190, 50)
	UiKit.shrink_to_fit(lb, 190, 22)
	col.add_child(lb)
	return col


## Dil penceresi: iki sütun, kaydırılabilir; seçili dil yeşil ve tikli; Kaydet uygular.
func _open_language() -> void:
	var p := UiPopup.open(hud_root, tr("LANGUAGE_TITLE"), 900)
	var bx := UiPopup.box()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(740, 820)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bx.get_node("Items").add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 20)
	scroll.add_child(grid)
	p.body.add_child(bx)
	var state := {"sel": Settings.current_language()}
	var buttons := {}
	var ticks := {}
	var repaint := func():
		for code in buttons:
			UiKit.style_button(buttons[code], "green" if code == state["sel"] else "teal")
			ticks[code].visible = code == state["sel"]
	for code in Settings.LANGUAGES:
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(358, 122)
		var b := UiKit.button(Settings.LANGUAGE_NAMES[code], "teal", Vector2(358, 122), 44)
		holder.add_child(b)
		var tick := _tex_rect("res://assets/ui/tamam.png", Vector2(64, 64))
		tick.position = Vector2(300, -10)
		holder.add_child(tick)
		buttons[code] = b
		ticks[code] = tick
		b.pressed.connect(func():
			state["sel"] = code
			repaint.call())
		grid.add_child(holder)
	repaint.call()
	scroll.scroll_deadzone = 12
	UiKit.scroll_friendly(grid)
	var save := UiKit.button(tr("BTN_SAVE"), "green", Vector2(520, 150), 60)
	save.pressed.connect(func():
		p.close()
		if state["sel"] != Settings.current_language():
			Settings.set_language(state["sel"])
			Sfx.play("kaydet")
			get_tree().reload_current_scene())
	p.body.add_child(UiPopup.centered(save))
