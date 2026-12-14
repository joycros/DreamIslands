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
	]
	for st in steps:
		_close_all_popups()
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


## Üst çubuk: profil, altın, can, ayarlar.
func _build_top_bar() -> void:
	var vs := get_viewport_rect().size
	var y := it + 18.0
	# Profil: altın çerçeveli turkuaz daire içinde kâşifin yüzü
	var avatar := Control.new()
	avatar.position = Vector2(22, y - 10)
	avatar.size = Vector2(150, 150)
	avatar.add_child(_full(_tex_rect("res://assets/ui2/tus_acik.png")))
	var clip := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("137a96")
	csb.set_corner_radius_all(60)
	clip.add_theme_stylebox_override("panel", csb)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(24, 22)
	clip.size = Vector2(102, 102)
	avatar.add_child(clip)
	var face := _tex_rect("res://assets/ui/profil_yuz.png")
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	clip.add_child(_full(face))
	UiKit.tactile_area(avatar, _soon)
	hud_root.add_child(avatar)
	home_items.append(avatar)

	var coin := _pill("res://assets/ui/altin.png", UiKit.short_number(Progress.coins), true)
	coin.position = Vector2(188, y)
	hud_root.add_child(coin)
	coin_text = coin.get_node("Text")
	var heart := _pill("res://assets/ui/kalp.png", "", false, str(Progress.lives))
	heart.position = Vector2(528, y)
	hud_root.add_child(heart)
	lives_badge = heart.get_node("Badge")
	lives_text = heart.get_node("Text")
	_update_lives()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_update_lives)
	add_child(t)

	var gear := UiKit.image_button("res://assets/ui/btn_ayar2.png", Vector2(132, 132), _open_settings)
	gear.position = Vector2(vs.x - 154, y - 6)
	hud_root.add_child(gear)


func _update_lives() -> void:
	Progress.refresh_lives()
	lives_badge.text = str(Progress.lives)
	if coin_text:
		coin_text.text = UiKit.short_number(Progress.coins)
		UiKit.shrink_to_fit(coin_text, 186, 26)
	if Progress.lives >= Progress.MAX_LIVES:
		lives_text.text = tr("FULL")
	else:
		lives_text.text = UiKit.clock(Progress.seconds_to_next_life())


## Turkuaz hap: solda simge, ortada yazı; altında istenirse yeşil "+".
func _pill(icon_path: String, text: String, plus: bool, badge := "") -> Control:
	var c := Control.new()
	c.size = Vector2(320, 120)
	# Hap yalnızca yatayda esner (dikeyde ezilmez), yazı boyalı iç alanın ortasına gelir.
	var bg := _nine("res://assets/ui2/hap.png", 70)
	bg.patch_margin_top = 0
	bg.patch_margin_bottom = 0
	bg.position = Vector2(46, 14)
	bg.size = Vector2(274, 92)
	c.add_child(bg)
	var lbl := _label(text, 44, UiKit.CREAM, 10)
	lbl.name = "Text"
	lbl.position = Vector2(112, 14 + 92 * 0.47 - 40)
	lbl.size = Vector2(196, 80)
	c.add_child(lbl)
	var icon := _tex_rect(icon_path, Vector2(122, 122))
	icon.position = Vector2(0, 14 + 92 * 0.47 - 61)
	c.add_child(icon)
	if badge != "":
		var b := _label(badge, 48, Color.WHITE, 9)
		b.name = "Badge"
		b.position = Vector2(0, 14 + 92 * 0.47 - 52)
		b.size = Vector2(122, 100)
		c.add_child(b)
	if plus:
		var pb := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("3fbf2c")
		sb.border_color = Color("1d5410")
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(30)
		pb.add_theme_stylebox_override("panel", sb)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pb.position = Vector2(-4, 70)
		pb.size = Vector2(56, 56)
		for r in [Rect2(24, 12, 9, 33), Rect2(12, 24, 33, 9)]:
			var bar_ := ColorRect.new()
			bar_.color = Color.WHITE
			bar_.position = r.position
			bar_.size = r.size
			bar_.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pb.add_child(bar_)
		c.add_child(pb)
	UiKit.tactile_area(c, _soon)
	return c


## Ortada büyük yeşil Bölüm düğmesi, sağında ada rozeti (bölüm listesi).
func _build_play(vs: Vector2) -> void:
	var done := _region_done()
	var lv := Progress.next_level()
	var w := 600.0
	var h := 150.0
	var text := tr("LEVEL_BTN") % lv if not done else tr("NEW_REGION_SOON_BTN")
	var play := UiKit.button(text, "green", Vector2(w, h), 70)
	play.position = Vector2(round((vs.x - w) * 0.5), vs.y - (NAV_H + ib + 70 + h))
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

	# Ada rozeti: turkuaz daire, ada simgesi, ilerleme
	var s := 150.0
	var badge := Control.new()
	badge.size = Vector2(s, s)
	badge.position = Vector2(vs.x - s - 18, play.position.y + h * 0.5 - s * 0.5 - 6)
	badge.add_child(_full(_tex_rect("res://assets/ui2/tus_acik.png")))
	var ic := _tex_rect("res://assets/nav/nav_ana.png")
	ic.position = Vector2(26, 20)
	ic.size = Vector2(s - 52, s - 58)
	badge.add_child(ic)
	var prog := _label("%d/%d" % [_done_count(), Levels.count()], 32, UiKit.CREAM, 8)
	prog.position = Vector2(-10, s - 46)
	prog.size = Vector2(s + 20, 44)
	badge.add_child(prog)
	UiKit.tactile_area(badge, _open_levels)
	hud_root.add_child(badge)
	home_items.append(badge)


# ---------------------------------------------------------------- alt menü

func _build_nav(vs: Vector2) -> void:
	if nav_layer:
		nav_layer.queue_free()
	nav_layer = Control.new()
	nav_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_full(nav_layer))
	var bh := NAV_H + ib
	var by := vs.y - bh
	var bar := _nine("res://assets/nav/nav_bar.png", 80)
	bar.patch_margin_bottom = 40
	bar.position = Vector2(-40, by)
	bar.size = Vector2(vs.x + 80, bh + 50)
	nav_layer.add_child(bar)
	var slot := vs.x / 5.0
	var icy := by + 24.0 + (NAV_H - 24.0) * 0.5
	for i in range(1, 5):
		if i == tab or i == tab + 1:
			continue
		var d := ColorRect.new()
		d.color = Color("0a3c50")
		d.position = Vector2(round(slot * i) - 3, by + 58)
		d.size = Vector2(6, NAV_H - 96)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nav_layer.add_child(d)
	for i in NAV_ITEMS.size():
		var cx := slot * (i + 0.5)
		var cell := Control.new()
		cell.position = Vector2(slot * i, by - 40)
		cell.size = Vector2(slot, bh + 40)
		nav_layer.add_child(cell)
		var k: float = NAV_ITEMS[i][2]
		if i == tab:
			var tw := slot + 10.0
			var th := NAV_H + 30.0
			var ty := by - 46.0
			var tile := _nine("res://assets/nav/nav_secili.png", 70)
			tile.position = Vector2(cx - tw * 0.5, ty)
			tile.size = Vector2(tw, th)
			nav_layer.add_child(tile)
			var sz := minf(150.0 * k, tw - 46.0)
			var icon := _tex_rect("res://assets/nav/%s.png" % NAV_ITEMS[i][1], Vector2(sz, sz))
			icon.position = Vector2(cx - sz * 0.5, ty + 138.0 - sz)
			icon.pivot_offset = Vector2(sz * 0.5, sz)
			nav_layer.add_child(icon)
			var lb := _label(tr(NAV_ITEMS[i][0]), 38, Color("fffaeb"), 10)
			lb.position = Vector2(cx - tw * 0.5 + 16, ty + th - 82)
			lb.size = Vector2(tw - 32, 56)
			UiKit.shrink_to_fit(lb, tw - 44, 22)
			nav_layer.add_child(lb)
			icon.scale = Vector2(0.8, 0.8)
			var pop := icon.create_tween()
			pop.tween_property(icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			var sz2 := 118.0 * k
			var icon2 := _tex_rect("res://assets/nav/%s.png" % NAV_ITEMS[i][1], Vector2(sz2, sz2))
			icon2.position = Vector2(cx - sz2 * 0.5, icy - sz2 * 0.5)
			nav_layer.add_child(icon2)
		var idx := i
		UiKit.tactile_area(cell, func(): _select_tab(idx))


func _select_tab(i: int) -> void:
	if i == tab and (i == HOME_TAB or page_root.get_child_count() > 0):
		return
	tab = i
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
	var ban := TextureRect.new()
	ban.texture = UiPopup.BANNER
	ban.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ban.stretch_mode = TextureRect.STRETCH_SCALE
	var bw := vs.x - 120.0
	var bh := bw * UiPopup.BANNER.get_height() / UiPopup.BANNER.get_width()
	ban.size = Vector2(bw, bh)
	ban.position = Vector2(60, it + 150)
	ban.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(ban)
	var tl := _label(title, 74, UiKit.CREAM, 14)
	tl.position = Vector2(bw * 0.13, bh * 0.42 - bh * 0.25)
	tl.size = Vector2(bw * 0.74, bh * 0.5)
	UiKit.shrink_to_fit(tl, bw * 0.72, 30)
	ban.add_child(tl)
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
	var bx := UiPopup.box(160)
	bx.get_node("Items").add_child(UiPopup.box_text(tr("SOON_PAGE"), 54))
	bx.get_node("Items").add_child(UiPopup.box_text(tr("SOON_PAGE_TEXT"), 36))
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


## Açık sahneye dokununca büyük hâli.
func _view_scene(s: Dictionary) -> void:
	var vs := get_viewport_rect().size
	var p := UiPopup.open(hud_root, tr(s["name"]), vs.x - 120)
	var img := _tex_rect(s["menu"], Vector2(vs.x - 240, (vs.x - 240) * 16.0 / 9.0 * 0.62))
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var clip := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("0c4a5e")
	csb.set_corner_radius_all(30)
	clip.add_theme_stylebox_override("panel", csb)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip.custom_minimum_size = img.custom_minimum_size
	clip.add_child(_full(img))
	p.body.add_child(_center(clip))


func _soon() -> void:
	toast.text = tr("SOON")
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
	var ban := TextureRect.new()
	ban.texture = UiPopup.BANNER
	ban.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ban.stretch_mode = TextureRect.STRETCH_SCALE
	var bw := vs.x - 140.0
	var bh := bw * UiPopup.BANNER.get_height() / UiPopup.BANNER.get_width()
	ban.size = Vector2(bw, bh)
	ban.position = Vector2(70, vs.y * 0.3)
	ban.pivot_offset = ban.size * 0.5
	ban.scale = Vector2.ZERO
	ban.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ban)
	var tl := _label(tr("NEW_SCENE"), 68, UiKit.CREAM, 14)
	tl.position = Vector2(bw * 0.12, bh * 0.42 - bh * 0.25)
	tl.size = Vector2(bw * 0.76, bh * 0.5)
	UiKit.shrink_to_fit(tl, bw * 0.74, 30)
	ban.add_child(tl)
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
	var bx := UiPopup.box()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.add_child(_toggle("SET_SOUND", "ses", func(): return Settings.sound, func(on): Settings.sound = on))
	row.add_child(_toggle("SET_MUSIC", "muzik", func(): return Settings.music, func(on): Settings.music = on))
	row.add_child(_toggle("SET_VIBRATION", "titresim", func(): return Settings.vibration, func(on): Settings.vibration = on))
	bx.get_node("Items").add_child(row)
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
	var save := UiKit.button(tr("BTN_SAVE"), "green", Vector2(520, 150), 60)
	save.pressed.connect(func():
		p.close()
		if state["sel"] != Settings.current_language():
			Settings.set_language(state["sel"])
			get_tree().reload_current_scene())
	p.body.add_child(UiPopup.centered(save))
