extends Node2D
## Dream Islands: Mystery Puzzles - bölüm oyunu.
## Taşlar, güçlendiriciler (Roket, Bomba, Uçan Top, Kâşif Küresi), birleşimler,
## engeller (sandık, gölge, zincir), eğik düşme, öğretici ve otomatik test.

const MAX_CELL := 132.0
const FRAME_GAP := 9.0
const FRAME_K := 0.42
const TILE_FILL := 0.88
const SWAP_TIME := 0.2
const CLEAR_TIME := 0.24
const FALL_TICK := 0.06
const HINT_DELAY := 5.0
const BONUS_MAX := 12

enum Sp { NONE, ROCKET_H, ROCKET_V, BOMB, FIREFLY, LANTERN, GOLD, JAR }

const COLOR_KEYS := ["yildiz", "kristal", "yaprak", "ay", "alev"]
const TILE_COLORS := [Color("ffd23f"), Color("4fc3ff"), Color("6fd44a"), Color("b066ff"), Color("ff6a3d")]
const GOLD := Color("f3c35b")
const INVALID := Vector2i(-1, -1)
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const SP_NAMES := {"rocket": [Sp.ROCKET_H, Sp.ROCKET_V], "bomb": [Sp.BOMB], "firefly": [Sp.FIREFLY], "lantern": [Sp.LANTERN]}

# Dokular
var tex_tiles: Array[Texture2D] = []
var tex_sp := {}
var tex_box: Array[Texture2D] = []
var tex_jar: Texture2D
var tex_gold: Texture2D
var tex_karo: Array[Texture2D] = []
var tex_fx := {}
var tex_prop: Texture2D
## Kutlama resmi bölüm başında yüklenir ve tutulur; bitişte yüklenip takılma yapmasın.
var tex_kutlama: Texture2D
var fx_add := CanvasItemMaterial.new()
var tex_chain: Texture2D
var tex_shadow: Texture2D
var tex_fog: Array[Texture2D] = []
## Çimen/kar katı (sis yerine): 1 = açık çimen, 2 = koyu çimen, 3 = kar. Bölümde "under": "fog" ise eski sis.
var tex_turf: Array[Texture2D] = []
var under_fog := false
var tex_plank: Texture2D
var tex_db := {}
var tex_dot: Texture2D
## Efekt kalitesi (1 = tam). Telefon yavaşlarsa (fps düşerse) kendiliğinden azalır, toparlanınca artar.
var fxq := 1.0
var fps_t := 0.0
var fps_frames := 0
## Yerçekimiyle uçan parçalar tek listede güncellenir (her parça için ayrı animasyon yerine: daha hafif).
var flyers: Array = []
var goal_fly_live := 0
var debris_live := 0
const ROCKET_STEP := 0.05
## Puan kazanımı çarpanı (19 Ara: %25 artırıldı)
const SCORE_MULT := 1.25
const ROCKET_IGNITE := 0.14
const DEBRIS_NAMES := ["tahta_kose1", "tahta_kose2", "tahta_kose3", "tahta_uzun", "tahta_orta", "tahta_kisa", "kiymik1", "kiymik2", "cam1", "cam2", "cam3", "cam4", "cam5", "cam6", "toz", "parilti", "roket_koni1", "roket_koni2", "roket_halka1", "roket_halka2", "alev1", "alev2", "bomba_kabuk1", "bomba_kabuk2", "bomba_kabuk3", "bomba_kabuk4", "bomba_yildiz", "bomba_fitil", "ucan_pervane", "ucan_kabuk1", "ucan_kabuk2", "ucan_kabuk3", "ucan_bant", "kure_kirmizi", "kure_mavi", "kure_yesil", "kure_sari", "kure_mor", "kure_turuncu", "kure_bant1", "kure_bant2", "vazo_k1", "vazo_k2", "vazo_k3", "vazo_k4", "cimen1", "cimen2", "cimen3", "cimen4", "kar1", "kar2", "kar3", "kar4"]
var tex_touch: Texture2D
var tex_check: Texture2D

# Bölüm
var level_num := 1
var level := {}
var palette: Array = []
var goals := {}
var goal_order: Array = []
var moves_left := 0
var score := 0

# Tahta
var valid := []
var color := []
var special := []
var box := []
var up_cell := []
var obst := []
var start_empty := []
var gold_level := false
var gold_got := 0
var chain := []
var shadow := []
var piece_node := []
var box_node := []
var chain_node := []
var spawner_y: Array = []
var activation_queue: Array = []

var board_origin := Vector2.ZERO
var COLS := 8
var ROWS := 8
var CELL := 126.0
var board_size := Vector2(COLS * CELL, ROWS * CELL)
var tex_frame: Texture2D
var tex_joint: Texture2D
var busy := false
## Önceki hamle sürerken yapılan hamle: bekletilir, tahta durulunca hemen oynanır.
var queued := {}
var game_over := false
var press_cell := INVALID
var press_pos := Vector2.ZERO
var dragged := false
var selected := INVALID
var idle_time := 0.0
var hint_tween: Tween
var hint_nodes: Array = []
var stars: Array = []
var fast_mode := false
var test_mode := false
var integrity_errors := 0
var moves_at_win := 0
var bonus_skipping := false
var beam_t0 := 0
var beam_n := 0
var extra_buys := 0
var sim_input := false

# Öğretici
var tut_steps: Array = []
var tut_index := -1
var tut_waiting := false
var dim_rects: Array = []
var hand: Sprite2D
var hand_tween: Tween

# Düğümler
var board_clip: Control
var inset_top := 70.0
var inset_bottom := 24.0
var pieces_root: Node2D
var cover_root: Node2D
var fx_root: Node2D
var hud_root: Control
var moves_label: Label
var level_label: Label
var toast_label: Label
var goal_row: HBoxContainer
var goal_labels := {}
var goal_icons := {}
var goal_checks := {}
var bubble: PanelContainer
var menu_btn: Control
var booster_slots: Control
var slot_size := 150.0
var gb_nodes := {}
## Seçili oyun içi güçlendirici ("" = yok). Seçiliyken tahtaya dokunmak onu kullanır.
var booster_mode := ""
var gb_tut: Control
var hud_h := 300.0
var hud_k := 0.33
var hud_top: Control
var top_layer: CanvasLayer
var star_fill: Panel
var star_x0 := 0.0
var star_x1 := 1.0
var star_nodes: Array = []
var star_th: Array = [1, 2, 3]
var stars_lit := 0
var shown_score := 0.0
var goal_icon_size := 96.0
var game_menu: Control
var bubble_label: Label
var end_overlay: Control


var bg_img: TextureRect


func _ready() -> void:
	randomize()
	for n in COLOR_KEYS:
		tex_tiles.append(load("res://assets/tiles/%s.png" % n))
	tex_sp[Sp.ROCKET_H] = load("res://assets/specials/roket.png")
	tex_sp[Sp.ROCKET_V] = tex_sp[Sp.ROCKET_H]
	tex_sp[Sp.BOMB] = load("res://assets/specials/bomba.png")
	tex_sp[Sp.FIREFLY] = load("res://assets/specials/pervane_govde.png")
	tex_prop = load("res://assets/specials/pervane.png")
	tex_kutlama = load("res://assets/ui/kahraman_sevinc.png")
	tex_sp[Sp.LANTERN] = load("res://assets/specials/kure.png")
	tex_gold = load("res://assets/ui/altin.png")
	tex_sp[Sp.GOLD] = tex_gold
	tex_jar = load("res://assets/obstacles/vazo.png")
	tex_sp[Sp.JAR] = tex_jar
	fx_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for k in ["glow", "ring", "spark", "puff", "shard", "streak"]:
		tex_fx[k] = load("res://assets/fx/%s.png" % k)
	for i in 3:
		tex_box.append(load("res://assets/obstacles/sandik%d.png" % (i + 1)))
	tex_chain = load("res://assets/obstacles/zincir.png")
	tex_shadow = load("res://assets/obstacles/golge.png")
	tex_fog = [load("res://assets/obstacles/golge1.png"), load("res://assets/obstacles/golge2.png")]
	tex_turf = [load("res://assets/cimen/cimen_acik.png"), load("res://assets/cimen/cimen_koyu.png"), load("res://assets/cimen/kar.png")]
	tex_plank = load("res://assets/obstacles/tahta.png")
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	dg.add_point(0.45, Color(1, 1, 1, 0.95))
	var dt := GradientTexture2D.new()
	dt.gradient = dg
	dt.fill = GradientTexture2D.FILL_RADIAL
	dt.fill_from = Vector2(0.5, 0.5)
	dt.fill_to = Vector2(1.0, 0.5)
	dt.width = 64
	dt.height = 64
	tex_dot = dt
	for dn in DEBRIS_NAMES:
		tex_db[dn] = load("res://assets/fx/kirik/%s.png" % dn)
	for ck in COLOR_KEYS:
		for i in 4:
			tex_db["%s_%d" % [ck, i + 1]] = load("res://assets/fx/kirik/%s_%d.png" % [ck, i + 1])
	tex_touch = load("res://assets/ui/dokunma.png")
	tex_check = load("res://assets/ui/tamam.png")
	for i in 80:
		stars.append(Vector3(randf(), randf() * 0.9, randf_range(1.5, 4.0)))

	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1
	add_child(bg_layer)
	bg_img = TextureRect.new()
	bg_img.texture = load(Regions.level_bg(Progress.current))
	bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(bg_img)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.08, 0.12, 0.12)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(shade)

	board_clip = Control.new()
	board_clip.clip_contents = true
	board_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_clip.size = board_size
	add_child(board_clip)
	pieces_root = Node2D.new()
	board_clip.add_child(pieces_root)
	cover_root = Node2D.new()
	board_clip.add_child(cover_root)
	fx_root = Node2D.new()
	add_child(fx_root)
	for i in 4:
		var r := ColorRect.new()
		r.color = Color(0.02, 0.0, 0.08, 0.72)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.visible = false
		add_child(r)
		dim_rects.append(r)
	hand = Sprite2D.new()
	hand.texture = load("res://assets/ui/el.png")
	# Parmak ucu düğümün tam konumunda olsun.
	hand.offset = Vector2(114 - 26.0, 128 - 10.0)
	hand.scale = Vector2(0.8, 0.8)
	hand.visible = false
	hand.z_index = 10
	add_child(hand)

	inset_top = UiKit.top_inset(get_viewport())
	inset_bottom = UiKit.bottom_inset(get_viewport())
	_build_hud()
	get_viewport().size_changed.connect(_layout)
	_layout()

	var args := OS.get_cmdline_user_args()
	if "--autotest" in args or Array(args).any(func(a): return a.begins_with("--balance")):
		test_mode = true
		_run_tests(args)
	else:
		for a in args:
			if a.begins_with("--sp-shot="):
				# --sp-shot=senaryo:yol.png  özel taş / güçlendirici animasyonunu kare kare kaydeder.
				var sparts := a.substr(10).split(":")
				var sc: String = sparts[0]
				var sl := 16 if sc in ["box", "flybomb"] else (6 if sc.ends_with("6") else 2)
				Progress.current = sl
				start_level(sl, false, false)
				while not rt_on:
					await _wait(0.1)
				await _wait(0.6)
				var put := func(cc: Vector2i, sp: int):
					box[cc.x][cc.y] = 0
					if box_node[cc.x][cc.y]:
						box_node[cc.x][cc.y].queue_free()
						box_node[cc.x][cc.y] = null
					special[cc.x][cc.y] = sp
					color[cc.x][cc.y] = -1
					if piece_node[cc.x][cc.y] == null:
						piece_node[cc.x][cc.y] = _make_piece_node(cc, cell_pos(cc))
					_style_piece(piece_node[cc.x][cc.y], -1, sp)
				match sc:
					"rocket":
						put.call(Vector2i(4, 3), Sp.ROCKET_H)
						await _wait(0.2)
						player_tap(Vector2i(4, 3))
					"bomb":
						put.call(Vector2i(4, 3), Sp.BOMB)
						await _wait(0.2)
						player_tap(Vector2i(4, 3))
					"fly":
						put.call(Vector2i(1, 1), Sp.FIREFLY)
						await _wait(0.2)
						player_tap(Vector2i(1, 1))
					"globe":
						put.call(Vector2i(4, 2), Sp.LANTERN)
						await _wait(0.2)
						player_tap(Vector2i(4, 2))
					"globe6":
						put.call(Vector2i(4, 1), Sp.LANTERN)
						put.call(Vector2i(4, 6), Sp.LANTERN)
						await _wait(0.2)
						player_tap(Vector2i(4, 1))
						await _wait(0.3)
						player_tap(Vector2i(4, 6))
					"globerocket":
						put.call(Vector2i(4, 2), Sp.LANTERN)
						put.call(Vector2i(5, 2), Sp.ROCKET_H)
						await _wait(0.2)
						player_swap(Vector2i(4, 2), Vector2i(5, 2))
					"flybomb":
						put.call(Vector2i(4, 4), Sp.FIREFLY)
						put.call(Vector2i(4, 5), Sp.BOMB)
						await _wait(0.2)
						player_swap(Vector2i(4, 4), Vector2i(4, 5))
					"flyrocket":
						put.call(Vector2i(4, 4), Sp.FIREFLY)
						put.call(Vector2i(4, 5), Sp.ROCKET_V)
						await _wait(0.2)
						player_swap(Vector2i(4, 4), Vector2i(4, 5))
					"box":
						put.call(Vector2i(4, 4), Sp.ROCKET_H)
						await _wait(0.2)
						player_tap(Vector2i(4, 4))
					"cekic", "zipkin", "capa", "zar":
						Progress.game_boosters[sc] = 3
						if sc == "zar":
							_use_booster(sc, INVALID)
						else:
							_use_booster(sc, Vector2i(4, 3))
				var nfr := int(sparts[2]) if sparts.size() > 2 else 24
				for i in nfr:
					await _wait(0.06)
					await _snap(sparts[1].replace(".png", "_%02d.png" % i))
				var guard := 0
				while (not rt_quiet()) and guard < 600:
					await get_tree().process_frame
					guard += 1
				await _wait(0.5)
				print("SPVERIFY hata=", _verify_board())
				get_tree().quit()
				return
			if a.begins_with("--lv-shot="):
				# --lv-shot=N:yol.png  bölümü açar, tahta oturunca ekran görüntüsü alır.
				var parts := a.substr(10).split(":")
				var ln := int(parts[0])
				Progress.current = ln
				for gk in Progress.GAME_BOOSTERS:
					Progress.game_boosters[gk] = 2
				start_level(ln, false, false)
				await _wait(3.0)
				await _snap(parts[1])
				get_tree().quit()
				return
			if a.begins_with("--ui-shot="):
				var path := a.substr(10)
				Progress.current = 12
				Progress.start_boosters = ["globe", "bomb", "rocket"]
				start_level(12, true, false)
				await _wait(2.0)
				await _snap(path.replace(".png", "_boost.png"))
				_open_game_menu()
				await _wait(0.6)
				await _snap(path.replace(".png", "_menu.png"))
				_confirm_quit()
				await _wait(0.7)
				await _snap(path.replace(".png", "_quit.png"))
				for ch in hud_root.get_children():
					if ch is UiPopup:
						ch.queue_free()
				var saved := Progress.lives
				Progress.lives = 0
				Progress.life_ts = int(Time.get_unix_time_from_system()) - 600
				LevelStart.open(hud_root, 13, func(): pass)
				await _wait(0.7)
				await _snap(path.replace(".png", "_nolives.png"))
				Progress.lives = saved
				Progress.life_ts = 0
				Progress.save_progress()
				get_tree().quit()
				return
			if a.begins_with("--flow-shot="):
				var fp := a.substr(12)
				Progress.seen.clear()
				Progress.current = 13
				start_level(13, true, true)
				await _wait(0.9)
				await _snap(fp.replace(".png", "_tip.png"))
				await _wait(2.6)
				await _snap(fp.replace(".png", "_intro.png"))
				for ch in top_layer.get_children():
					ch.queue_free()
				await _wait(0.5)
				await _snap(fp.replace(".png", "_board.png"))
				_open_game_menu()
				await _wait(0.6)
				await _snap(fp.replace(".png", "_gmenu.png"))
				_close_game_menu()
				await _wait(0.4)
				score = int(star_th[1] * 0.6)
				moves_at_win = 6
				await _wait(1.0)
				await _snap(fp.replace(".png", "_stars.png"))
				_celebrate()
				await _wait(0.8)
				await _snap(fp.replace(".png", "_celebrate.png"))
				await _wait(1.6)
				_show_result()
				await _wait(1.2)
				await _snap(fp.replace(".png", "_result_a.png"))
				await _wait(3.0)
				await _snap(fp.replace(".png", "_result.png"))
				if end_overlay:
					end_overlay.queue_free()
					end_overlay = null
				for ch in hud_root.get_children():
					if ch is UiPopup:
						ch.queue_free()
				_offer_moves()
				await _wait(0.7)
				await _snap(fp.replace(".png", "_offer.png"))
				for ch in hud_root.get_children():
					if ch is UiPopup:
						ch.queue_free()
				await _wait(0.2)
				_show_lose()
				await _wait(0.7)
				await _snap(fp.replace(".png", "_lose.png"))
				for ch in hud_root.get_children():
					if ch is UiPopup:
						ch.queue_free()
				Progress.game_boosters = {"cekic": 0, "zipkin": 2, "capa": 0, "zar": 0}
				start_level(19, false, false)
				await _wait(2.0)
				Progress.seen.erase("gb_ruzgar")
				_maybe_gb_tutorial()
				await _wait(0.8)
				await _snap(fp.replace(".png", "_gbtut.png"))
				_close_gb_tutorial()
				Shop.buy_game_booster(hud_root, "cekic", func(): pass)
				await _wait(0.7)
				await _snap(fp.replace(".png", "_buy.png"))
				for ch in hud_root.get_children():
					if ch is UiPopup:
						ch.queue_free()
				LevelStart.open(hud_root, 8, func(): pass)
				await _wait(1.3)
				await _snap(fp.replace(".png", "_l8.png"))
				get_tree().quit()
				return
			if a.begins_with("--chaos="):
				# Karmaşa testi: hamleler, özel taşlar, birleşimler, güçlendiriciler, geçersiz hamleler
				# tahta durulmadan üst üste yapılır; donma, kayıp/hayalet taş, boş kalan hücre aranır.
				var clv := int(a.substr(8))
				Engine.time_scale = 2.5
				for ok_ in ["ob_box", "ob_shadow", "ob_jar"]:
					Progress.seen[ok_] = true
				for gk in Progress.GAME_BOOSTERS:
					Progress.seen["gb_" + gk] = true
				start_level(clv, false, false)
				while busy or not rt_on:
					await _wait(0.1)
				moves_left = 999
				for gk2 in goals.keys():
					goals[gk2] = 9999
				var cerr := 0
				var nact := 0
				var t0c := Time.get_ticks_msec()
				var last_quiet := rt_time
				var sps := [Sp.ROCKET_H, Sp.ROCKET_V, Sp.BOMB, Sp.FIREFLY, Sp.LANTERN]
				while Time.get_ticks_msec() - t0c < int(OS.get_environment("CHAOS_MS") if OS.get_environment("CHAOS_MS") != "" else "25000"):
					await _wait(randf_range(0.12, 0.35))
					if game_over or not rt_on:
						if game_over:
							break
						continue
					moves_left = 999
					if rt_quiet():
						last_quiet = rt_time
						cerr += _verify_board()
						cerr += _ghost_check()
					elif rt_time - last_quiet > 6.0:
						# Eylemi bırak, tahtanın kendiliğinden durulmasını bekle.
						var tq := rt_time
						while not rt_quiet() and rt_time - tq < 15.0:
							await get_tree().process_frame
						if rt_quiet():
							last_quiet = rt_time
							continue
						print("HATA: DONMA bolum %d hareket=%d is=%d kuyruk=%d" % [clv, rt_moving.size(), rt_jobs, activation_queue.size()])
						_print_rt_state()
						for mn in rt_moving.keys():
							var md: Dictionary = rt_moving[mn]
							var mc: Vector2i = md["c"]
							var bl := mc + Vector2i(0, 1)
							print("  hareket: hedef=", mc, " konum=", pos_to_cell(mn.global_position), " sahip=", piece_node[mc.x][mc.y] == mn, " alt=", bl, " alt_bos=", is_empty_slot(bl), " alt_kilit=", rt_locked(bl), " t0=", md.get("t0", -1), " simdi=", rt_time, " v=", md["v"])
						cerr += 1
						break
					var r := randf()
					var still := []
					for x in COLS:
						for y in ROWS:
							var cc := Vector2i(x, y)
							if is_cell(cc) and rt_still(cc) and has_piece(cc):
								still.append(cc)
					if still.is_empty():
						continue
					nact += 1
					if r < 0.4:
						var qm := quick_move()
						if not qm.is_empty() and rt_still(qm["a"]):
							if qm["kind"] == "swap":
								player_swap(qm["a"], qm["b"])
							else:
								player_tap(qm["a"])
					elif r < 0.55:
						var act_sp := still.filter(func(q): return is_active_sp(special[q.x][q.y]))
						if not act_sp.is_empty():
							player_tap(act_sp.pick_random())
					elif r < 0.72:
						var pa: Vector2i = still.pick_random()
						var pb: Vector2i = pa + DIRS4.pick_random()
						if is_cell(pb) and rt_still(pb) and is_swappable(pa) and is_swappable(pb):
							for pc in [pa, pb]:
								special[pc.x][pc.y] = sps.pick_random()
								color[pc.x][pc.y] = -1
								_style_piece(piece_node[pc.x][pc.y], -1, special[pc.x][pc.y])
							player_swap(pa, pb)
					elif r < 0.82:
						var gk: String = Progress.GAME_BOOSTERS.pick_random()
						Progress.game_boosters[gk] = 9
						if gk == "zar":
							if rt_quiet():
								_use_booster(gk, INVALID)
						else:
							_use_booster(gk, still.pick_random())
					else:
						var qa: Vector2i = still.pick_random()
						player_swap(qa, qa + DIRS4.pick_random())
				var tq2 := rt_time
				while not rt_quiet() and rt_time - tq2 < 15.0:
					await get_tree().process_frame
				if not rt_quiet():
					print("HATA: DONMA (son) bolum %d hareket=%d is=%d kuyruk=%d" % [clv, rt_moving.size(), rt_jobs, activation_queue.size()])
					_print_rt_state()
					cerr += 1
				elif not game_over:
					await _wait(0.6)
					cerr += _verify_board() + _ghost_check()
				print("CHAOS bolum %d: eylem=%d hata=%d bitti=%s en_uzun_kare=%.1fms" % [clv, nact, cerr, game_over, tick_max / 1000.0])
				get_tree().quit()
				return
			if a.begins_with("--rt-sim="):
				var lv := int(a.substr(9))
				Engine.time_scale = 2.5
				Progress.seen["ob_box"] = true
				Progress.seen["ob_shadow"] = true
				Progress.seen["ob_jar"] = true
				start_level(lv, false, false)
				while busy or not rt_on:
					await _wait(0.1)
				var errs := 0
				var t0 := Time.get_ticks_msec()
				var acts_done := 0
				while not game_over and Time.get_ticks_msec() - t0 < 90000:
					await _wait(0.25)
					if not rt_on:
						continue
					if rt_quiet():
						errs += _verify_board()
						if not find_groups().is_empty():
							print("HATA: duran tahtada patlamamış eşleşme")
							errs += 1
					var qm := quick_move()
					var acts := [] if qm.is_empty() else [qm]
					for act in acts:
						var ok: bool = rt_still(act["a"]) and (act["kind"] == "tap" or rt_still(act["b"]))
						if ok:
							if act["kind"] == "swap":
								player_swap(act["a"], act["b"])
							else:
								player_tap(act["a"])
							acts_done += 1
							break
				if OS.get_environment("RT_FULL") != "":
					await _wait(14.0)
					print("RTSIM bonus sonrasi tamam")
				print("RTSIM kare: en uzun %.1f ms, 4 ms ustu %d kez, en cok dugum %d, bellek %.0f MB" % [tick_max / 1000.0, tick_slow, node_max, OS.get_static_memory_peak_usage() / 1048576.0])
				print("RTSIM seviye %d: bitti=%s kazandi=%s hamle_kaldi=%d eylem=%d hata=%d sure=%.1f" % [lv, game_over, _all_goals_done() or gold_level, moves_left, acts_done, errs, (Time.get_ticks_msec() - t0) / 1000.0])
				get_tree().quit()
				return
			if a.begins_with("--anim-shot="):
				var ap := a.substr(12)
				start_level(3, false, false)
				await _wait(2.5)
				var acts := best_actions(1)
				var act: Dictionary = acts[0]
				if act["kind"] == "swap":
					player_swap(act["a"], act["b"])
				else:
					player_tap(act["a"])
				for i in 24:
					await _wait(0.05)
					await _snap(ap.replace(".png", "_%02d.png" % i))
				get_tree().quit()
				return
			if a.begins_with("--fx2-shot="):
				var xp2 := a.substr(11)
				start_level(2, false, false)
				while not rt_on:
					await _wait(0.1)
				for spc in [[Vector2i(4, 2), Sp.ROCKET_H], [Vector2i(2, 1), Sp.FIREFLY], [Vector2i(6, 1), Sp.BOMB]]:
					var cc: Vector2i = spc[0]
					special[cc.x][cc.y] = spc[1]
					color[cc.x][cc.y] = -1
					_style_piece(piece_node[cc.x][cc.y], -1, spc[1])
				await _wait(0.5)
				player_tap(Vector2i(4, 2))
				await _wait(0.08)
				await _snap(xp2.replace(".png", "_r1.png"))
				await _wait(1.2)
				player_tap(_find_sp(Sp.FIREFLY))
				await _wait(0.3)
				await _snap(xp2.replace(".png", "_f1.png"))
				await _wait(0.15)
				await _snap(xp2.replace(".png", "_f2.png"))
				await _wait(1.2)
				player_tap(_find_sp(Sp.BOMB))
				await _wait(0.22)
				await _snap(xp2.replace(".png", "_b1.png"))
				await _wait(0.06)
				await _snap(xp2.replace(".png", "_b2.png"))
				get_tree().quit()
				return
			if a.begins_with("--combo-shot="):
				var cp := a.substr(13)
				start_level(5, false, false)
				while not rt_on:
					await _wait(0.1)
				var pair := [[Vector2i(4, 4), Sp.LANTERN], [Vector2i(5, 4), Sp.ROCKET_H]]
				if OS.get_environment("COMBO") == "bomb_rocket":
					pair = [[Vector2i(4, 4), Sp.BOMB], [Vector2i(5, 4), Sp.ROCKET_H]]
				for spc in pair:
					var cc: Vector2i = spc[0]
					special[cc.x][cc.y] = spc[1]
					color[cc.x][cc.y] = -1
					_style_piece(piece_node[cc.x][cc.y], -1, spc[1])
				await _wait(0.5)
				player_swap(Vector2i(4, 4), Vector2i(5, 4))
				await _wait(float(OS.get_environment("COMBO_WAIT")) if OS.get_environment("COMBO_WAIT") != "" else 1.0)
				for i in 14:
					await _wait(0.04)
					await _snap(cp.replace(".png", "_%02d.png" % i))
				get_tree().quit()
				return
			if a.begins_with("--bonus-shot="):
				var bp := a.substr(13)
				start_level(2, false, false)
				while not rt_on:
					await _wait(0.1)
				for k in goals.keys():
					goals[k] = 0
				moves_left = 12
				rt_was_active = true
				for i in 30:
					await _wait(0.2)
					if i >= 14:
						await _snap(bp.replace(".png", "_%02d.png" % (i - 14)))
				get_tree().quit()
				return
			if a == "--bench":
				for lv in [2, 10, 13]:
					start_level(lv, false, false)
					while not rt_on:
						await _wait(0.1)
					var t := Time.get_ticks_usec()
					for i in 10:
						has_any_move()
					var ba := (Time.get_ticks_usec() - t) / 10.0
					t = Time.get_ticks_usec()
					for i in 10:
						quick_move()
					print("quick_move %.0f us" % ((Time.get_ticks_usec() - t) / 10.0))
					t = Time.get_ticks_usec()
					for i in 100:
						find_groups()
					var fg := (Time.get_ticks_usec() - t) / 100.0
					t = Time.get_ticks_usec()
					for i in 100:
						rt_quiet()
					var rq := (Time.get_ticks_usec() - t) / 100.0
					t = Time.get_ticks_usec()
					for i in 100:
						_rt_gravity()
					var rg := (Time.get_ticks_usec() - t) / 100.0
					t = Time.get_ticks_usec()
					for i in 10:
						_verify_board()
					print("BENCH seviye %d: has_any_move %.0f us, find_groups %.0f us, rt_quiet %.0f us, rt_gravity %.0f us" % [lv, ba, fg, rq, rg])
				get_tree().quit()
				return
			if a.begins_with("--gap-shot="):
				var gp := a.substr(11)
				start_level(6, false, false)
				while not rt_on:
					await _wait(0.1)
				# Alt parçanın en üst sırasındaki 3 taşı kır: yerlerine üst parçadan taş inmeli.
				for x in range(3, 6):
					hit_cell(Vector2i(x, 5))
				for i in 8:
					await _wait(0.07)
					await _snap(gp.replace(".png", "_%d.png" % i))
				get_tree().quit()
				return
			if a.begins_with("--tip-shot="):
				var tp := a.substr(11)
				for i in 8:
					var ts := TipScreen.show_for(top_layer, i + 1)
					await _wait(1.2)
					await _snap(tp.replace(".png", "_%d.png" % i))
					ts.queue_free()
				get_tree().quit()
				return
			if a.begins_with("--fx-shot="):
				var xp := a.substr(10)
				start_level(7, false, false)
				await _wait(2.0)
				_handle_tap(Vector2i(3, 4))
				await _wait(0.16)
				await _snap(xp.replace(".png", "_rocket.png"))
				await _wait(2.0)
				for x in COLS:
					for y in ROWS:
						if special[x][y] == Sp.BOMB:
							_handle_tap(Vector2i(x, y))
				await _wait(0.1)
				await _snap(xp.replace(".png", "_bomb.png"))
				get_tree().quit()
				return
			if a.begins_with("--tut-shot="):
				var parts := a.substr(11).split(":")
				Progress.current = int(parts[0])
				start_level(Progress.current, true, false)
				await _wait(2.5)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(parts[1])
				get_tree().quit()
				return
		if OS.get_environment("RESUME_TEST") != "":
			for ob in ["box", "jar", "grass", "chain", "gold"]:
				Progress.mark_seen("ob_" + ob)
			if OS.get_environment("RESUME_TEST") == "1":
				Progress.current = 6
		start_level(Progress.current)
		# Geliştirici denemesi: RESUME_TEST=1 → iki hamle yap, kaydet, çık; =2 → açılışta durumu yaz, resim al, çık
		var rtst := OS.get_environment("RESUME_TEST")
		if rtst != "":
			var w := 0
			while (not rt_on or busy) and w < 100:
				w += 1
				await _wait(0.2)
			print("DEVAM_TEST hazır rt=%s busy=%s tut=%d" % [rt_on, busy, tut_index])
			await _wait(1.0)
			if rtst == "1":
				for i in 2:
					var mv := quick_move()
					print("DEVAM_TEST hamle ", mv)
					if mv.has("b"):
						player_swap(mv["a"], mv["b"])
					await _wait(3.0)
				_save_resume(true)
			print("DEVAM_TEST bölüm=%d hamle=%d puan=%d hedef=%s" % [level_num, moves_left, score, str(goals)])
			await _snap("/tmp/resume_%s.png" % rtst)
			get_tree().quit()


func _notification(what: int) -> void:
	# Uygulama arka plana atılınca / kapanınca son durgun durumu hemen yaz
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save_resume(true)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if game_menu:
			_close_game_menu()
		elif game_over or end_overlay:
			if Progress.is_completed(level_num):
				_after_result()
			else:
				go_menu()
		else:
			_confirm_quit()


# ================================================================ oyun içi ayar menüsü

## Sağ altta dişliye basınca ekran kararır ve düğmeler alt alta açılır.
func _open_game_menu() -> void:
	if game_menu or end_overlay:
		return
	var vs := get_viewport_rect().size
	game_menu = Control.new()
	game_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(game_menu)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.07, 0.11, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close_game_menu())
	game_menu.add_child(dim)
	dim.modulate.a = 0.0
	dim.create_tween().tween_property(dim, "modulate:a", 1.0, 0.18)
	var size := menu_btn.size
	var items := [
		["cikis", _confirm_quit],
		["bilgi", func(): show_toast(tr("SOON"), 1.2)],
		["muzik", func(): _toggle_setting("music")],
		["ses", func(): _toggle_setting("sound")],
		["titresim", func(): _toggle_setting("vibration")],
		["kapat", _close_game_menu],
	]
	var gap := 18.0
	var n := items.size()
	for i in n:
		var it: Array = items[i]
		var b := _menu_button(it[0], size, it[1])
		b.name = it[0]
		var y := menu_btn.position.y - (n - 1 - i) * (size.y + gap)
		b.position = Vector2(menu_btn.position.x, y)
		b.pivot_offset = size * 0.5
		b.scale = Vector2(0.3, 0.3)
		b.modulate.a = 0.0
		game_menu.add_child(b)
		var tw := b.create_tween().set_parallel()
		var delay := (n - 1 - i) * 0.035
		tw.tween_property(b, "scale", Vector2.ONE, 0.22).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, 0.12).set_delay(delay)


## Oyun içi menü düğmesi: turkuaz (kapalı ayarda gri) yuvarlak, üstünde krem simge; kapat = kırmızı X.
func _menu_button(key: String, size: Vector2, on_tap: Callable) -> Control:
	if key == "kapat":
		return UiKit.image_button("res://assets/ui2/kapat.png", size, on_tap)
	var c := Control.new()
	c.custom_minimum_size = size
	c.size = size
	var bg := TextureRect.new()
	bg.name = "Bg"
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	var ic := TextureRect.new()
	ic.name = "Tex"
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = size * 0.24
	ic.size = size * 0.52
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ic)
	_paint_menu_button(c, key)
	UiKit.tactile_area(c, on_tap)
	return c


func _paint_menu_button(c: Control, key: String) -> void:
	var on := true
	match key:
		"muzik": on = Settings.music
		"ses": on = Settings.sound
		"titresim": on = Settings.vibration
	(c.get_node("Bg") as TextureRect).texture = load("res://assets/ui2/tus_%s.png" % ("acik" if on else "kapali"))
	var icon := key
	if key in ["muzik", "ses", "titresim"]:
		icon = "%s_%s" % [key, "acik" if on else "kapali"]
	(c.get_node("Tex") as TextureRect).texture = load("res://assets/ikon/ik_%s.png" % icon)


func _toggle_setting(key: String) -> void:
	Settings.set(key, not Settings.get(key))
	# Seviye sıfıra çekilmişse düğmeyle açınca duyulur bir seviyeye dön
	if key == "music" and Settings.music and Settings.music_volume < 0.05:
		Settings.music_volume = 0.4
	if key == "sound" and Settings.sound and Settings.sfx_volume < 0.05:
		Settings.sfx_volume = 0.5
	Settings.save_settings()
	Sfx.apply_volumes()
	var names := {"music": "muzik", "sound": "ses", "vibration": "titresim"}
	var b: Control = game_menu.get_node_or_null(names[key])
	if b:
		_paint_menu_button(b, names[key])


func _close_game_menu() -> void:
	if game_menu == null:
		return
	var m := game_menu
	game_menu = null
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := m.create_tween()
	tw.tween_property(m, "modulate:a", 0.0, 0.15)
	tw.tween_callback(m.queue_free)


## Çıkış onayı: "Vazgeç" bir can götürür ve menüye döner.
func _confirm_quit() -> void:
	_close_game_menu()
	if test_mode:
		return
	LevelStart.quit_confirm(hud_root, func():
		if not game_over:
			Progress.lose_life()
		go_menu())


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	if UiAudit.enabled():
		await UiAudit.run(self, "game_" + path.get_file().get_basename())


func go_menu() -> void:
	clear_resume()
	UiKit.go_scene(self, "res://scenes/menu.tscn")


# ================================================================ bölüm yükleme

func _grid(v) -> Array:
	var g := []
	for x in COLS:
		var col := []
		col.resize(ROWS)
		col.fill(v)
		g.append(col)
	return g


func load_level_data(n: int) -> Dictionary:
	return Levels.load_level(n)


## Bölüm dosyası hatalıysa oyun çökmez: hatayı ekrana yazar, menüye dönüş butonu gösterir.
func _show_level_error(msg: String) -> void:
	push_error(msg)
	CrashLog.crumb("bölüm hatası: " + msg)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.04, 0.18, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var l := Label.new()
	l.text = "Bölüm dosyasında hata var:\n\n" + msg
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 60
	l.offset_right = -60
	l.offset_top = 300
	bg.add_child(l)
	var b := Button.new()
	b.text = "Menüye dön"
	b.add_theme_font_size_override("font_size", 48)
	b.position = Vector2(340, 1700)
	b.size = Vector2(400, 120)
	b.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	bg.add_child(b)


func start_level(n: int, with_tutorial := true, with_tip := true) -> void:
	goal_fly_live = 0
	flyers.clear()
	if not test_mode:
		CrashLog.crumb("bölüm %d başlıyor" % n)
		Sfx.play_music("oyun_%d" % ((n - 1) % 4 + 1))
	level_num = n
	if bg_img:
		bg_img.texture = load(Regions.level_bg(n))
	level = load_level_data(n)
	if level.has("error"):
		game_over = true
		_show_level_error(level["error"])
		return
	game_over = false
	busy = false
	score = 0
	extra_buys = 0
	Engine.time_scale = 1.0 if not test_mode else Engine.time_scale
	selected = INVALID
	press_cell = INVALID
	activation_queue.clear()
	stop_hint()
	if end_overlay:
		end_overlay.queue_free()
		end_overlay = null
	for root in [pieces_root, cover_root, fx_root]:
		for ch in root.get_children():
			ch.queue_free()

	palette = []
	for k in level.get("colors", COLOR_KEYS):
		palette.append(COLOR_KEYS.find(k))
	moves_left = int(level.get("moves", 20))
	goals = {}
	goal_order = []
	for k in level.get("goals", {}).keys():
		goals[k] = int(level["goals"][k])
		goal_order.append(k)

	var brd: Array = level.get("board", [])
	ROWS = maxi(brd.size(), 1) if not brd.is_empty() else 8
	COLS = 8
	if not brd.is_empty():
		COLS = 0
		for row_s in brd:
			COLS = maxi(COLS, String(row_s).length())
	_compute_cell()
	valid = _grid(true)
	color = _grid(-1)
	special = _grid(Sp.NONE)
	box = _grid(0)
	obst = _grid("")
	start_empty = _grid(false)
	gold_level = bool(level.get("gold_level", false))
	gold_got = 0
	chain = _grid(false)
	shadow = _grid(0)
	piece_node = _grid(null)
	box_node = _grid(null)
	chain_node = _grid(null)

	var b: Array = level.get("board", [])
	var fixed: Array = level.get("pieces", [])
	var fog: Array = level.get("fog", [])
	under_fog = str(level.get("under", "grass")) == "fog"
	tex_shadow = load("res://assets/obstacles/golge.png" if under_fog else "res://assets/cimen/ikon_acik.png")
	for y in ROWS:
		for x in COLS:
			var ch := "."
			if y < b.size() and x < b[y].length():
				ch = b[y][x]
			match ch:
				"x": valid[x][y] = false
				"B", "C", "D":
					box[x][y] = "BCD".find(ch) + 1
					obst[x][y] = "box"
				"V":
					# Kavanoz: taş gibi düşer/kayar (sis üstünde de), yanında eşleşme ya da darbeyle kırılır.
					special[x][y] = Sp.JAR
				"G": special[x][y] = Sp.GOLD
				"s": shadow[x][y] = 1
				"S": shadow[x][y] = 2
				"z": chain[x][y] = true
				"r": special[x][y] = Sp.ROCKET_H
				"R": special[x][y] = Sp.ROCKET_V
				"b": special[x][y] = Sp.BOMB
				"f": special[x][y] = Sp.FIREFLY
				"L": special[x][y] = Sp.LANTERN
			if y < fixed.size() and x < fixed[y].length():
				if fixed[y][x] in "01234":
					color[x][y] = int(fixed[y][x])
				elif fixed[y][x] == "-":
					start_empty[x][y] = true
			if y < fog.size() and x < fog[y].length() and valid[x][y]:
				shadow[x][y] = clampi(int(fog[y][x]), 0, 2 if under_fog else 3)

	# Her sütunda, üstü boş (tahta dışı) olan her geçerli kare yeni taş üretir.
	# Böylece ayrık parçalı tahtaların alt parçaları da beslenir.
	# Her karenin "üstü": tahtadaki boşluk (iki parça arası) atlanır, taşlar üst parçadan alta geçer.
	up_cell = _grid(Vector2i(-1, -1))
	spawner_y = []
	for x in COLS:
		var tops := []
		for y in ROWS:
			if not valid[x][y]:
				continue
			var yy := y - 1
			while yy >= 0 and not valid[x][yy]:
				yy -= 1
			if yy >= 0:
				up_cell[x][y] = Vector2i(x, yy)
			else:
				tops.append(y)
		spawner_y.append(tops)

	resume_data = {} if test_mode else _load_resume(n)
	if not resume_data.is_empty():
		_apply_resume(resume_data)
		with_tutorial = false
		Progress.start_boosters = []
	_resume_sig = ""
	_fill_random()
	_place_start_boosters()
	_build_board_nodes()
	_build_goal_hud()
	_build_booster_slots()
	_setup_stars()
	update_hud()
	_layout()
	queue_redraw()

	tut_steps = level.get("tutorial", []) if with_tutorial else []
	tut_index = -1
	_hide_tutorial()
	busy = true
	if with_tip and not test_mode:
		# Yükleme ekranı, sonra tahta ve arayüz kayarak gelir.
		var tip := TipScreen.show_for(top_layer, n)
		_intro_prepare()
		position = Vector2(0, get_viewport_rect().size.y)
		hud_top.position.y = inset_top - 6.0 - hud_h - 80
		booster_slots.modulate.a = 0.0
		menu_btn.modulate.a = 0.0
		await tip.close_after(1.5)
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(hud_top, "position:y", inset_top - 6.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.1)
		tw.tween_property(booster_slots, "modulate:a", 1.0, 0.3).set_delay(0.25)
		tw.tween_property(menu_btn, "modulate:a", 1.0, 0.3).set_delay(0.25)
		await _tw_wait(tw, 3.0)
	if not fast_mode:
		Sfx.play("acilis")
	await _intro_drop()
	if not test_mode:
		_goal_sparkle()
		var ob: String = level.get("intro_obstacle", "") if resume_data.is_empty() else ""
		if ob != "" and not Progress.was_seen("ob_" + ob):
			Progress.mark_seen("ob_" + ob)
			await ObstacleIntro.show_for(top_layer, ob).closed
	busy = false
	_prewarm_fx()
	rt_start()
	if not resume_data.is_empty():
		resume_data = {}
		if not test_mode:
			show_toast(tr("RESUME_TOAST"), 1.4)
		if moves_left <= 0:
			check_end()
			return
		_maybe_gb_tutorial()
		return
	if not tut_steps.is_empty() and not test_mode:
		next_tutorial_step()
	elif not test_mode and level.has("intro"):
		show_toast(tr(level["intro"]), 1.6)
	elif not test_mode:
		_maybe_gb_tutorial()


## Giriş penceresinde seçilen güçlendiricileri rastgele sıradan taşların yerine koyar.
func _place_start_boosters() -> void:
	var picks: Array = Progress.start_boosters
	Progress.start_boosters = []
	if picks.is_empty():
		return
	var cells := []
	for x in COLS:
		for y in ROWS:
			if valid[x][y] and box[x][y] == 0 and not chain[x][y] and special[x][y] == Sp.NONE and color[x][y] >= 0:
				# Kenarlardan uzak dursun ki etkisi boşa gitmesin.
				if x > 0 and x < COLS - 1 and y > 0 and y < ROWS - 1:
					cells.append(Vector2i(x, y))
	cells.shuffle()
	for k in picks:
		if cells.is_empty():
			return
		var c: Vector2i = cells.pop_back()
		match k:
			"globe": special[c.x][c.y] = Sp.LANTERN
			"bomb": special[c.x][c.y] = Sp.BOMB
			"rocket": special[c.x][c.y] = Sp.ROCKET_H if randf() < 0.5 else Sp.ROCKET_V


func _fill_random() -> void:
	var fixed := _grid(false)
	for x in COLS:
		for y in ROWS:
			fixed[x][y] = color[x][y] >= 0
	for attempt in 300:
		for x in COLS:
			for y in ROWS:
				if fixed[x][y] or not valid[x][y] or box[x][y] > 0 or special[x][y] != Sp.NONE or start_empty[x][y]:
					continue
				color[x][y] = -1
		for x in COLS:
			for y in ROWS:
				if fixed[x][y] or not valid[x][y] or box[x][y] > 0 or special[x][y] != Sp.NONE or start_empty[x][y]:
					continue
				var options: Array = palette.duplicate()
				options.shuffle()
				var picked: int = options[0]
				for t in options:
					color[x][y] = t
					if not _makes_group_at(Vector2i(x, y)):
						picked = t
						break
				color[x][y] = picked
		if find_groups().is_empty() and has_any_move():
			return


func _makes_group_at(c: Vector2i) -> bool:
	var t: int = color[c.x][c.y]
	var h := 1
	var x := c.x - 1
	while x >= 0 and is_matchable(Vector2i(x, c.y)) and color[x][c.y] == t:
		h += 1
		x -= 1
	x = c.x + 1
	while x < COLS and is_matchable(Vector2i(x, c.y)) and color[x][c.y] == t:
		h += 1
		x += 1
	if h >= 3:
		return true
	var v := 1
	var y := c.y - 1
	while y >= 0 and is_matchable(Vector2i(c.x, y)) and color[c.x][y] == t:
		v += 1
		y -= 1
	y = c.y + 1
	while y < ROWS and is_matchable(Vector2i(c.x, y)) and color[c.x][y] == t:
		v += 1
		y += 1
	if v >= 3:
		return true
	for dx in [-1, 0]:
		for dy in [-1, 0]:
			var o := c + Vector2i(dx, dy)
			var sq := [o, o + Vector2i(1, 0), o + Vector2i(0, 1), o + Vector2i(1, 1)]
			if sq.all(func(p): return in_bounds(p) and is_matchable(p) and color[p.x][p.y] == t):
				return true
	return false


func _build_board_nodes() -> void:
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			if has_piece(c):
				piece_node[x][y] = _make_piece_node(c, cell_pos(c))
			if box[x][y] > 0:
				var s := Sprite2D.new()
				s.texture = _obst_tex(c)
				s.scale = _scale_for(s.texture, 0.98 if obst[x][y] == "box" else 0.92)
				s.position = cell_pos(c)
				cover_root.add_child(s)
				box_node[x][y] = s
			if chain[x][y]:
				_add_chain_node(c)


func _obst_tex(c: Vector2i) -> Texture2D:
	if obst[c.x][c.y] == "jar":
		return tex_jar
	return tex_box[clampi(box[c.x][c.y], 1, 3) - 1]


## Etkin özel taş mı (altın para patlamaz, sadece toplanır).
func is_active_sp(sp: int) -> bool:
	return sp != Sp.NONE and sp != Sp.GOLD and sp != Sp.JAR


func _add_chain_node(c: Vector2i) -> void:
	var s := Sprite2D.new()
	s.texture = tex_chain
	s.scale = _scale_for(tex_chain, 0.96)
	s.position = cell_pos(c)
	cover_root.add_child(s)
	chain_node[c.x][c.y] = s


## Taşları tahtanın üstüne (görünmez yere) taşır; düşüş _intro_drop ile başlar.
## Bölüm açılışı (A): taşlar tahtanın ortasından dışa doğru dalga hâlinde, sıfırdan hafifçe dönerek
## büyür; yerine oturunca küçük parıltı. Taşlar kendi hücresinde kalır (üst üste binmez), ~1 sn.
func _intro_prepare() -> void:
	for x in COLS:
		for y in ROWS:
			var n: Sprite2D = piece_node[x][y]
			if n and not n.has_meta("intro"):
				n.set_meta("intro", n.scale)
				n.position = cell_pos(Vector2i(x, y))
				n.scale = Vector2.ZERO
				n.rotation = -0.6


func _intro_drop() -> void:
	_intro_prepare()
	var wait := 0.0
	var mid := Vector2((COLS - 1) * 0.5, (ROWS - 1) * 0.5)
	for x in COLS:
		for y in ROWS:
			var n: Sprite2D = piece_node[x][y]
			if n == null:
				continue
			var full: Vector2 = n.get_meta("intro", base_scale())
			n.remove_meta("intro")
			n.position = cell_pos(Vector2i(x, y))
			var d := Vector2(x, y).distance_to(mid) * 0.075
			var tw := n.create_tween()
			tw.tween_interval(d)
			tw.tween_property(n, "scale", full * 1.1, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			# Dikey roket yatık kalmasın: kendi açısına döner
			var rot_to := -PI / 2 if special[x][y] == Sp.ROCKET_V else 0.0
			tw.parallel().tween_property(n, "rotation", rot_to, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "scale", full, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			if not fast_mode:
				var at := n.position
				tw.tween_callback(func(): _intro_sparkle(at))
			wait = maxf(wait, d + 0.38)
	await _wait(wait)


func _intro_sparkle(at: Vector2) -> void:
	var g := Sprite2D.new()
	g.texture = tex_fx["spark"]
	g.material = fx_add
	g.position = at + Vector2(CELL * 0.22, -CELL * 0.22)
	g.modulate = Color(1, 0.97, 0.8, 0.9)
	var k := CELL * 0.55 / float(tex_fx["spark"].get_width())
	g.scale = Vector2(k, k) * 0.3
	g.z_index = 7
	fx_root.add_child(g)
	var tw := g.create_tween().set_parallel()
	tw.tween_property(g, "scale", Vector2(k, k), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "rotation", 0.8, 0.32)
	tw.chain().tween_property(g, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(g.queue_free)


# ================================================================ yardımcılar

## Bir tween'in bitmesini bekler; tween'in bağlı olduğu taş bu arada yok olursa (patlarsa) da devam eder.
## (Düğüme bağlı tween, düğüm silinince "bitti" sinyali vermeden ölür; beklemek oyunu dondururdu.)
func _tw_wait(tw: Tween, max_t: float) -> void:
	var t := 0.0
	while tw != null and tw.is_valid() and tw.is_running() and t < max_t:
		await get_tree().process_frame
		t += get_process_delta_time()


func _wait(t: float) -> void:
	if t <= 0.0:
		return
	await get_tree().create_timer(t).timeout


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS


func is_cell(c: Vector2i) -> bool:
	return in_bounds(c) and valid[c.x][c.y]


func has_piece(c: Vector2i) -> bool:
	return is_cell(c) and box[c.x][c.y] == 0 and (color[c.x][c.y] >= 0 or special[c.x][c.y] != Sp.NONE)


func is_matchable(c: Vector2i) -> bool:
	return has_piece(c) and special[c.x][c.y] == Sp.NONE and color[c.x][c.y] >= 0


func is_movable(c: Vector2i) -> bool:
	return has_piece(c) and not chain[c.x][c.y]


## Oyuncu yer değiştirebilir mi: kavanoz ve altın para yer değiştirmez, sadece altları boşalınca düşer.
func is_swappable(c: Vector2i) -> bool:
	return is_movable(c) and special[c.x][c.y] != Sp.JAR and special[c.x][c.y] != Sp.GOLD


func is_empty_slot(c: Vector2i) -> bool:
	return is_cell(c) and box[c.x][c.y] == 0 and color[c.x][c.y] < 0 and special[c.x][c.y] == Sp.NONE


func cell_pos(c: Vector2i) -> Vector2:
	return Vector2(c.x * CELL + CELL * 0.5, c.y * CELL + CELL * 0.5)


func global_cell_pos(c: Vector2i) -> Vector2:
	return board_origin + cell_pos(c)


func pos_to_cell(p: Vector2) -> Vector2i:
	var l := p - board_origin
	if l.x < 0 or l.y < 0 or l.x >= board_size.x or l.y >= board_size.y:
		return INVALID
	return Vector2i(int(l.x / CELL), int(l.y / CELL))


func _scale_for(t: Texture2D, fill := TILE_FILL) -> Vector2:
	var s := CELL * fill / float(t.get_width())
	return Vector2(s, s)


func base_scale() -> Vector2:
	return _scale_for(tex_tiles[0])


func _make_piece_node(c: Vector2i, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	_style_piece(s, color[c.x][c.y], special[c.x][c.y])
	s.position = at
	pieces_root.add_child(s)
	return s


func _style_piece(s: Sprite2D, col: int, sp: int) -> void:
	s.rotation = 0.0
	s.modulate = Color.WHITE
	var old := s.get_node_or_null("Prop")
	if old:
		old.queue_free()
		old.name = "OldProp"
	if sp == Sp.FIREFLY:
		_add_prop(s, 0.7)
	if sp == Sp.NONE:
		s.texture = tex_tiles[col]
	else:
		s.texture = tex_sp[sp]
		if sp == Sp.ROCKET_V:
			s.rotation = -PI / 2
	s.scale = base_scale()


func sp_kind_name(sp: int) -> String:
	for k in SP_NAMES.keys():
		if sp in SP_NAMES[k]:
			return k
	return ""


# ================================================================ eşleşme

func find_groups() -> Array:
	var marked := {}
	for y in ROWS:
		var x := 0
		while x < COLS:
			var c := Vector2i(x, y)
			if not is_matchable(c):
				x += 1
				continue
			var t: int = color[x][y]
			var e := x
			while e + 1 < COLS and is_matchable(Vector2i(e + 1, y)) and color[e + 1][y] == t:
				e += 1
			if e - x + 1 >= 3:
				for i in range(x, e + 1):
					marked[Vector2i(i, y)] = true
			x = e + 1
	for x in COLS:
		var y := 0
		while y < ROWS:
			var c := Vector2i(x, y)
			if not is_matchable(c):
				y += 1
				continue
			var t: int = color[x][y]
			var e := y
			while e + 1 < ROWS and is_matchable(Vector2i(x, e + 1)) and color[x][e + 1] == t:
				e += 1
			if e - y + 1 >= 3:
				for i in range(y, e + 1):
					marked[Vector2i(x, i)] = true
			y = e + 1
	for x in COLS - 1:
		for y in ROWS - 1:
			var a := Vector2i(x, y)
			if not is_matchable(a):
				continue
			var t: int = color[x][y]
			var sq := [a, Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]
			if sq.all(func(p): return is_matchable(p) and color[p.x][p.y] == t):
				for p in sq:
					marked[p] = true

	var seen := {}
	var groups := []
	for c in marked.keys():
		if seen.has(c):
			continue
		var t: int = color[c.x][c.y]
		var comp := []
		var stack := [c]
		seen[c] = true
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			comp.append(p)
			for d in DIRS4:
				var n: Vector2i = p + d
				if marked.has(n) and not seen.has(n) and color[n.x][n.y] == t:
					seen[n] = true
					stack.append(n)
		groups.append({"cells": comp, "color": t, "sp": _group_special(comp)})
	return groups


func _group_special(comp: Array) -> int:
	var cs := {}
	for c in comp:
		cs[c] = true
	var max_h := 0
	var max_v := 0
	var square := false
	for c in comp:
		if not cs.has(c - Vector2i(1, 0)):
			var n := 0
			var p: Vector2i = c
			while cs.has(p):
				n += 1
				p.x += 1
			max_h = maxi(max_h, n)
		if not cs.has(c - Vector2i(0, 1)):
			var n := 0
			var p: Vector2i = c
			while cs.has(p):
				n += 1
				p.y += 1
			max_v = maxi(max_v, n)
		if cs.has(c + Vector2i(1, 0)) and cs.has(c + Vector2i(0, 1)) and cs.has(c + Vector2i(1, 1)):
			square = true
	if max_h >= 5 or max_v >= 5:
		return Sp.LANTERN
	if max_h >= 3 and max_v >= 3:
		return Sp.BOMB
	if max_h >= 4:
		return Sp.ROCKET_H
	if max_v >= 4:
		return Sp.ROCKET_V
	if square:
		return Sp.FIREFLY
	return Sp.NONE


func _swap_data(a: Vector2i, b: Vector2i) -> void:
	for arr in [color, special, piece_node]:
		var t = arr[a.x][a.y]
		arr[a.x][a.y] = arr[b.x][b.y]
		arr[b.x][b.y] = t


## En iyi hamleleri puanlayıp döndürür. İpucu, karıştırma kontrolü ve test botu kullanır.
func best_actions(limit := 999) -> Array:
	var res := []
	var goal_colors := {}
	for k in goals.keys():
		if goals[k] > 0 and k in COLOR_KEYS:
			goal_colors[COLOR_KEYS.find(k)] = true
	for x in COLS:
		for y in ROWS:
			var a := Vector2i(x, y)
			if not is_swappable(a):
				continue
			if is_active_sp(special[x][y]):
				res.append({"kind": "tap", "a": a, "score": 6 + _sp_value(special[x][y])})
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if not is_swappable(b):
					continue
				var spa: int = special[a.x][a.y]
				var spb: int = special[b.x][b.y]
				if is_active_sp(spa) or is_active_sp(spb):
					var sv := _sp_value(spa) + _sp_value(spb) + (25.0 if is_active_sp(spa) and is_active_sp(spb) else 0.0)
					res.append({"kind": "swap", "a": a, "b": b, "score": sv + 8.0})
					continue
				if color[a.x][a.y] == color[b.x][b.y]:
					continue
				_swap_data(a, b)
				var groups := find_groups()
				var s := 0.0
				for g in groups:
					s += g["cells"].size()
					s += _sp_value(g["sp"])
					if goal_colors.has(g["color"]):
						s += 3.0 * g["cells"].size()
					for c in g["cells"]:
						s += 2.5 * _obstacle_value(c)
						for dd in DIRS4:
							var n: Vector2i = c + dd
							if is_cell(n) and box[n.x][n.y] > 0 and goals.get(obst[n.x][n.y], 0) > 0:
								s += 3.0
							elif is_cell(n) and special[n.x][n.y] == Sp.GOLD:
								s += 3.0
							elif is_cell(n) and special[n.x][n.y] == Sp.JAR and goals.get("jar", 0) > 0:
								s += 3.0
				_swap_data(a, b)
				if not groups.is_empty():
					res.append({"kind": "swap", "a": a, "b": b, "score": s + randf() * 0.5})
	res.sort_custom(func(p, q): return p["score"] > q["score"])
	if res.size() > limit:
		res.resize(limit)
	return res


## Hızlı kontrol: p karesinden geçen eşleşmenin büyüklüğü (0 = eşleşme yok). Yalnızca çevresine bakar.
func _match_at(p: Vector2i) -> int:
	if not is_matchable(p):
		return 0
	var t: int = color[p.x][p.y]
	var h := 1
	var q := p + Vector2i(-1, 0)
	while is_matchable(q) and color[q.x][q.y] == t:
		h += 1
		q.x -= 1
	q = p + Vector2i(1, 0)
	while is_matchable(q) and color[q.x][q.y] == t:
		h += 1
		q.x += 1
	var v := 1
	q = p + Vector2i(0, -1)
	while is_matchable(q) and color[q.x][q.y] == t:
		v += 1
		q.y -= 1
	q = p + Vector2i(0, 1)
	while is_matchable(q) and color[q.x][q.y] == t:
		v += 1
		q.y += 1
	var n := 0
	if h >= 3:
		n += h
	if v >= 3:
		n += v
	if n == 0:
		for o in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			var b: Vector2i = p + o
			var ok := true
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var r: Vector2i = b + d
				if not (is_matchable(r) and color[r.x][r.y] == t):
					ok = false
					break
			if ok:
				return 4
	return n


## Hızlı hamle arama: en iyi (en büyük eşleşme) hamleyi ya da ilk bulunanı döndürür. Boş = hamle yok.
func quick_move(first_only := false) -> Dictionary:
	var best := {}
	var best_s := 0
	for x in COLS:
		for y in ROWS:
			var a := Vector2i(x, y)
			if not is_swappable(a):
				continue
			if is_active_sp(special[x][y]):
				if first_only:
					return {"kind": "tap", "a": a}
				if best_s < 6:
					best_s = 6
					best = {"kind": "tap", "a": a}
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if not is_swappable(b) or color[a.x][a.y] == color[b.x][b.y]:
					continue
				if is_active_sp(special[b.x][b.y]):
					continue
				_swap_data(a, b)
				var sc := _match_at(a) + _match_at(b)
				_swap_data(a, b)
				if sc > 0:
					if first_only:
						return {"kind": "swap", "a": a, "b": b}
					if sc > best_s:
						best_s = sc
						best = {"kind": "swap", "a": a, "b": b}
	return best


func has_any_move() -> bool:
	return not quick_move(true).is_empty()


func _sp_value(sp: int) -> float:
	match sp:
		Sp.ROCKET_H, Sp.ROCKET_V: return 10.0
		Sp.FIREFLY: return 9.0
		Sp.BOMB: return 14.0
		Sp.LANTERN: return 22.0
	return 0.0


func _obstacle_value(c: Vector2i) -> float:
	var v := 0.0
	if shadow[c.x][c.y] > 0 and goals.get("shadow", 0) > 0:
		v += 1.0
	if chain[c.x][c.y] and goals.get("chain", 0) > 0:
		v += 1.0
	return v


func has_valid_swap() -> bool:
	for a_ in best_actions():
		if a_["kind"] == "swap" or a_["kind"] == "tap":
			return true
	return false


# ================================================================ dokunma

func _unhandled_input(event: InputEvent) -> void:
	if test_mode and not sim_input:
		return
	if event is InputEventScreenTouch:
		if event.pressed and bonus_skipping:
			Engine.time_scale = 4.0
			return
		if event.pressed:
			if tut_waiting and _tut_step().get("swap") == null and _tut_step().get("tap") == null:
				next_tutorial_step()
				return
			press_cell = pos_to_cell(event.position)
			press_pos = event.position
			dragged = false
			reset_idle()
		else:
			if not dragged and press_cell != INVALID and press_cell == pos_to_cell(event.position):
				_handle_tap(press_cell)
			press_cell = INVALID
	elif event is InputEventScreenDrag:
		if press_cell == INVALID or dragged or booster_mode != "":
			return
		var d: Vector2 = event.position - press_pos
		if d.length() > CELL * 0.3:
			dragged = true
			var dir := Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))
			clear_selection()
			player_swap(press_cell, press_cell + dir)


func _handle_tap(c: Vector2i) -> void:
	if rt_on and not game_over and booster_mode == "":
		if not is_cell(c) or not rt_still(c) or not is_swappable(c):
			clear_selection()
			return
	if busy and not game_over and booster_mode == "" and is_cell(c) and is_active_sp(special[c.x][c.y]):
		player_tap(c)
		return
	if busy or game_over:
		return
	if booster_mode != "":
		if is_cell(c):
			_use_booster(booster_mode, c)
		return
	if not is_swappable(c):
		clear_selection()
		return
	if is_active_sp(special[c.x][c.y]) and selected == INVALID:
		player_tap(c)
		return
	if selected == INVALID:
		select_cell(c)
	elif selected == c:
		clear_selection()
	elif absi(selected.x - c.x) + absi(selected.y - c.y) == 1:
		var a := selected
		clear_selection()
		player_swap(a, c)
	else:
		clear_selection()
		select_cell(c)


func select_cell(c: Vector2i) -> void:
	if tut_waiting and not _tut_allows_cell(c):
		return
	selected = c
	var s: Sprite2D = piece_node[c.x][c.y]
	if s:
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "scale", base_scale() * 1.14, 0.12)
		tw.tween_property(s, "modulate", Color(1.3, 1.3, 1.3), 0.12)


func clear_selection() -> void:
	if selected != INVALID:
		var s = piece_node[selected.x][selected.y]
		if is_instance_valid(s):
			var tw: Tween = s.create_tween().set_parallel()
			tw.tween_property(s, "scale", base_scale(), 0.1)
			tw.tween_property(s, "modulate", Color.WHITE, 0.1)
	selected = INVALID


# ================================================================ hamleler

func player_swap(a: Vector2i, b: Vector2i) -> void:
	if rt_on and not game_over:
		if moves_left <= 0 or _all_goals_done() or (tut_waiting and not _tut_allows_swap(a, b)):
			return
		rt_swap(a, b)
		return
	if busy and not game_over and not test_mode and booster_mode == "" and is_cell(a) and is_cell(b):
		_queue_action({"kind": "swap", "a": a, "b": b, "na": piece_node[a.x][a.y], "nb": piece_node[b.x][b.y]})
		return
	if busy or game_over or not is_swappable(a) or not is_swappable(b):
		return
	if tut_waiting and not _tut_allows_swap(a, b):
		return
	await do_swap(a, b)


func player_tap(c: Vector2i) -> void:
	if rt_on and not game_over:
		if moves_left <= 0 or _all_goals_done() or not is_cell(c) or (tut_waiting and not _tut_allows_tap(c)):
			return
		rt_tap(c)
		return
	if busy and not game_over and not test_mode:
		_queue_action({"kind": "tap", "a": c, "na": piece_node[c.x][c.y]})
		return
	if busy or game_over or not is_movable(c) or not is_active_sp(special[c.x][c.y]):
		return
	if tut_waiting and not _tut_allows_tap(c):
		return
	await do_tap(c)


func do_tap(c: Vector2i) -> void:
	busy = true
	stop_hint()
	_hide_tutorial_overlay()
	moves_left -= 1
	update_hud()
	_trigger_special(c, {})
	await settle([])
	await _after_turn()


func do_swap(a: Vector2i, b: Vector2i) -> void:
	busy = true
	stop_hint()
	var spa: int = special[a.x][a.y] if is_active_sp(special[a.x][a.y]) else Sp.NONE
	var spb: int = special[b.x][b.y] if is_active_sp(special[b.x][b.y]) else Sp.NONE
	if spa != Sp.NONE and spb != Sp.NONE:
		_hide_tutorial_overlay()
		moves_left -= 1
		update_hud()
		await _combo(a, b)
		await settle([])
		await _after_turn()
		return
	_swap_data(a, b)
	await _animate_swap(a, b)
	if spa != Sp.NONE or spb != Sp.NONE:
		_hide_tutorial_overlay()
		moves_left -= 1
		update_hud()
		# Özel taş yeni yerinde patlar. Küre, yer değiştirdiği taşın rengini toplar.
		var sp_cell := b if spa != Sp.NONE else a
		var other := a if spa != Sp.NONE else b
		var extra := {}
		if special[sp_cell.x][sp_cell.y] == Sp.LANTERN:
			extra["color"] = color[other.x][other.y]
		_trigger_special(sp_cell, extra)
		await settle([a, b])
		await _after_turn()
		return
	if find_groups().is_empty():
		Sfx.play("gecersiz")
		_swap_data(a, b)
		await _animate_swap(a, b)
		busy = false
		return
	_hide_tutorial_overlay()
	moves_left -= 1
	update_hud()
	await settle([a, b])
	await _after_turn()


func _pts(n: int) -> int:
	return int(round(n * SCORE_MULT))


func _animate_swap(a: Vector2i, b: Vector2i) -> void:
	if not fast_mode:
		Sfx.play("degistir")
	var tw := create_tween().set_parallel()
	var first := true
	for c in [b, a]:
		var s: Sprite2D = piece_node[c.x][c.y]
		if s == null:
			continue
		s.scale = base_scale()
		s.modulate = Color.WHITE
		s.z_index = 2 if first else 1
		tw.tween_property(s, "position", cell_pos(c), SWAP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# Sürüklenen taş öne çıkar ve yolda hafifçe büyür.
		var k := 1.16 if first else 0.92
		var st := s.create_tween()
		st.tween_property(s, "scale", base_scale() * k, SWAP_TIME * 0.5).set_trans(Tween.TRANS_SINE)
		st.tween_property(s, "scale", base_scale(), SWAP_TIME * 0.5).set_trans(Tween.TRANS_SINE)
		first = false
	await _tw_wait(tw, 3.0)
	for c in [a, b]:
		var s2: Sprite2D = piece_node[c.x][c.y]
		if s2:
			s2.z_index = 0


func _after_turn() -> void:
	busy = false
	reset_idle()
	if test_mode:
		integrity_errors += _verify_board()
	if tut_waiting:
		tut_waiting = false
		next_tutorial_step()
	await check_end()
	_run_queued()


func _queue_action(q: Dictionary) -> void:
	if q.get("na") == null:
		return
	queued = q
	var n: Sprite2D = q["na"]
	if is_instance_valid(n):
		var tw := n.create_tween()
		tw.tween_property(n, "scale", base_scale() * 1.12, 0.07)
		tw.tween_property(n, "scale", base_scale(), 0.1)


## Bekleyen hamle: taşlar hâlâ aynı yerdeyse hemen oynanır.
func _run_queued() -> void:
	if queued.is_empty() or busy or game_over:
		queued = {}
		return
	var q := queued
	queued = {}
	var a: Vector2i = q["a"]
	if not is_cell(a) or piece_node[a.x][a.y] != q["na"]:
		return
	if q["kind"] == "tap":
		player_tap(a)
		return
	var b: Vector2i = q["b"]
	if not is_cell(b) or piece_node[b.x][b.y] != q["nb"]:
		return
	player_swap(a, b)


## Tahta durulana kadar: patlamalar, düşme, eşleşmeler.
func settle(preferred: Array) -> void:
	var combo := 0
	while true:
		await run_activations()
		await apply_gravity()
		var groups := find_groups()
		if groups.is_empty():
			if activation_queue.is_empty():
				break
			continue
		combo += 1
		await clear_groups(groups, preferred, combo)
		preferred = []
	if combo >= 3 and not test_mode:
		show_toast(tr(["COMBO_1", "COMBO_2", "COMBO_3"][mini(combo - 3, 2)]))
	if not _all_goals_done() and not has_any_move():
		# Altın bölümünde hamle kalmazsa tahtadaki paralar toplanır.
		if gold_level:
			var any := false
			for x in COLS:
				for y in ROWS:
					if special[x][y] == Sp.GOLD:
						collect_gold(Vector2i(x, y))
						any = true
			if any:
				await _wait(0.2 if not fast_mode else 0.02)
				await settle([])
				return
		# Kilitlenme koruması: beslenemeyen boş kareler yerinde belirerek dolar.
		if _refill_blocked() > 0:
			await _wait(0.25 if not fast_mode else 0.02)
			if not find_groups().is_empty():
				await settle([])
				return
		if not has_any_move():
			await shuffle_board()


## Hiç hamle kalmadığında boş kalan kareleri yeni taşlarla doldurur (yukarıdan beslenemeyen yerler).
func _refill_blocked() -> int:
	var n := 0
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			if is_empty_slot(c) and not chain[x][y]:
				color[x][y] = palette.pick_random()
				special[x][y] = Sp.NONE
				var pn := _make_piece_node(c, cell_pos(c))
				pn.scale = Vector2.ZERO
				pn.create_tween().tween_property(pn, "scale", base_scale(), 0.2 if not fast_mode else 0.01).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				piece_node[x][y] = pn
				n += 1
	return n


func clear_groups(groups: Array, preferred: Array, combo: int) -> void:
	var hit_boxes := {}
	var new_specials := []
	if not fast_mode and not groups.is_empty():
		Sfx.play("patlama", 1.0 + minf(combo, 8) * 0.06)
	for g in groups:
		var cells: Array = g["cells"]
		var place := INVALID
		if g["sp"] != Sp.NONE:
			for p in preferred:
				if p in cells and not chain[p.x][p.y]:
					place = p
					break
			if place == INVALID:
				place = _central_cell(cells)
			if place != INVALID:
				new_specials.append([place, g["sp"]])
		if place != INVALID:
			rt_lock_cell(place, CLEAR_TIME + 0.1)
		for c in cells:
			if chain[c.x][c.y]:
				break_chain(c)
			else:
				clear_piece(c, combo, place if place != INVALID else INVALID)
			for d in DIRS4:
				var n: Vector2i = c + d
				if is_cell(n) and box[n.x][n.y] > 0:
					hit_boxes[n] = true
				elif is_cell(n) and (special[n.x][n.y] == Sp.GOLD or special[n.x][n.y] == Sp.JAR):
					hit_boxes[n] = true
	for bc in hit_boxes.keys():
		if special[bc.x][bc.y] == Sp.GOLD:
			collect_gold(bc)
		elif special[bc.x][bc.y] == Sp.JAR:
			break_jar(bc)
		else:
			damage_box(bc)
	await _wait(CLEAR_TIME)
	if not new_specials.is_empty() and not fast_mode:
		Sfx.play("ozel_olusma")
	for ns in new_specials:
		var c: Vector2i = ns[0]
		if not is_empty_slot(c):
			continue
		color[c.x][c.y] = -1
		special[c.x][c.y] = ns[1]
		var n := _make_piece_node(c, cell_pos(c))
		n.scale = Vector2.ZERO
		var tw := n.create_tween()
		tw.tween_property(n, "scale", base_scale() * 1.2, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "scale", base_scale(), 0.08)
		piece_node[c.x][c.y] = n
	if not new_specials.is_empty():
		await _wait(0.18)


func _central_cell(cells: Array) -> Vector2i:
	var avg := Vector2.ZERO
	for c in cells:
		avg += Vector2(c)
	avg /= cells.size()
	var best := INVALID
	var bd := INF
	for c in cells:
		if chain[c.x][c.y]:
			continue
		var d := Vector2(c).distance_squared_to(avg)
		if d < bd:
			bd = d
			best = c
	return best


# ================================================================ temizleme ve hasar

func clear_piece(c: Vector2i, combo := 1, merge_to := INVALID) -> void:
	var col: int = color[c.x][c.y]
	var n: Sprite2D = piece_node[c.x][c.y]
	if col >= 0:
		goal_hit(COLOR_KEYS[col], global_cell_pos(c), tex_tiles[col])
		score += _pts(10 * combo)
		if not fast_mode:
			var at := cell_pos(c)
			var tex := tex_tiles[col]
			var tc: Color = TILE_COLORS[col]
			_fx_tile_pop(at, col, tc)
	color[c.x][c.y] = -1
	special[c.x][c.y] = Sp.NONE
	piece_node[c.x][c.y] = null
	decrease_shadow(c)
	if n:
		var tw := n.create_tween()
		if merge_to != INVALID and merge_to != c:
			tw.tween_property(n, "position", cell_pos(merge_to), CLEAR_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(n, "scale", base_scale() * 0.6, CLEAR_TIME)
		else:
			tw.tween_property(n, "scale", base_scale() * 1.22, CLEAR_TIME * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(n, "modulate", Color(1.7, 1.7, 1.7), CLEAR_TIME * 0.4)
			tw.tween_property(n, "scale", Vector2.ZERO, CLEAR_TIME * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(n, "modulate:a", 0.0, CLEAR_TIME * 0.6)
		tw.tween_callback(n.queue_free)


func decrease_shadow(c: Vector2i) -> void:
	if shadow[c.x][c.y] <= 0:
		return
	var was: int = shadow[c.x][c.y]
	shadow[c.x][c.y] -= 1
	if not fast_mode and not under_fog:
		Sfx.play("kar_dagilma" if was == 3 else "cimen_kesme", randf_range(0.95, 1.06))
	if shadow[c.x][c.y] == 0:
		goal_hit("shadow", global_cell_pos(c), tex_shadow)
	if not fast_mode:
		if under_fog:
			_fx_puffs(cell_pos(c))
		elif was == 3:
			# Kar dağılır
			_debris(cell_pos(c), ["kar1", "kar2", "kar3", "kar4"], 5, 0.3, Vector2(1.4, 2.8), 0.7)
			_dust(cell_pos(c), 2, Color(0.95, 0.98, 1.0, 0.9), 0.7)
		else:
			# Çimen biçilir: yaprak ve ot parçaları savrulur
			_debris(cell_pos(c), ["cimen1", "cimen2", "cimen3", "cimen4"], 5, 0.28, Vector2(1.4, 2.8), 0.7)
	queue_redraw()


func break_chain(c: Vector2i) -> void:
	if not chain[c.x][c.y]:
		return
	chain[c.x][c.y] = false
	var n: Sprite2D = chain_node[c.x][c.y]
	chain_node[c.x][c.y] = null
	goal_hit("chain", global_cell_pos(c), tex_chain)
	if n:
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "scale", n.scale * 1.3, 0.18)
		tw.tween_property(n, "modulate:a", 0.0, 0.18)
		tw.chain().tween_callback(n.queue_free)
	if not fast_mode:
		spawn_burst(cell_pos(c), Color("d0d4e4"), 10)


func damage_box(c: Vector2i) -> void:
	if box[c.x][c.y] <= 0:
		return
	box[c.x][c.y] -= 1
	if not fast_mode:
		Sfx.play("kasa_kirilma", 1.0 if box[c.x][c.y] == 0 else 1.12)
	var n: Sprite2D = box_node[c.x][c.y]
	if box[c.x][c.y] == 0:
		box_node[c.x][c.y] = null
		var kind: String = obst[c.x][c.y]
		obst[c.x][c.y] = ""
		goal_hit(kind, global_cell_pos(c), tex_jar if kind == "jar" else tex_box[0])
		if kind == "jar" and not fast_mode:
			_fx_shatter(cell_pos(c))
		elif not fast_mode:
			_fx_chunks(cell_pos(c), [])
		if n:
			var tw := n.create_tween()
			tw.tween_property(n, "scale", n.scale * 1.15, 0.06)
			tw.tween_property(n, "scale", Vector2.ZERO, 0.14)
			tw.tween_callback(n.queue_free)
	elif n:
		var was: int = box[c.x][c.y] + 1
		n.texture = _obst_tex(c)
		if not fast_mode:
			_drop_plank(n, was == 3)
			var at := cell_pos(c)
			if obst[c.x][c.y] == "jar":
				_debris(at, ["cam4", "cam5", "cam6"], 3, 0.3, Vector2(1.6, 2.8), 0.6)
			else:
				_debris(at, ["kiymik1", "kiymik2", "tahta_kisa"], 4, 0.3, Vector2(1.6, 3.0), 0.7)
			_dust(at, 1, Color(1, 0.95, 0.85, 0.85))
		var tw := n.create_tween()
		var s0 := n.scale
		tw.tween_property(n, "scale", Vector2(s0.x * 1.12, s0.y * 0.82), 0.06)
		tw.tween_property(n, "scale", Vector2(s0.x * 0.94, s0.y * 1.08), 0.07)
		tw.tween_property(n, "scale", s0, 0.08)


## Altın para: yanında eşleşme ya da darbe olunca sayaca uçar.
func collect_gold(c: Vector2i) -> void:
	if special[c.x][c.y] != Sp.GOLD:
		return
	var n: Sprite2D = piece_node[c.x][c.y]
	special[c.x][c.y] = Sp.NONE
	color[c.x][c.y] = -1
	piece_node[c.x][c.y] = null
	decrease_shadow(c)
	gold_got += 1
	score += _pts(50)
	goal_hit("gold", global_cell_pos(c), tex_gold)
	if n:
		var tw := n.create_tween()
		tw.tween_property(n, "scale", n.scale * 1.25, 0.06)
		tw.tween_property(n, "scale", Vector2.ZERO, 0.1)
		tw.tween_callback(n.queue_free)


## Kavanoz (düşen engel): yanında eşleşme ya da darbe olunca cam kırıklarıyla kırılır.
func break_jar(c: Vector2i) -> void:
	if special[c.x][c.y] != Sp.JAR:
		return
	if not fast_mode:
		Sfx.play("vazo_kirilma", randf_range(0.95, 1.06))
	var n: Sprite2D = piece_node[c.x][c.y]
	special[c.x][c.y] = Sp.NONE
	color[c.x][c.y] = -1
	piece_node[c.x][c.y] = null
	decrease_shadow(c)
	score += _pts(30)
	goal_hit("jar", global_cell_pos(c), tex_jar)
	if not fast_mode:
		_fx_shatter(cell_pos(c))
	if n:
		var tw := n.create_tween()
		tw.tween_property(n, "scale", n.scale * 1.18, 0.06)
		tw.tween_property(n, "scale", Vector2.ZERO, 0.12)
		tw.tween_callback(n.queue_free)


## Sandıktan kopan çapraz tahta: dönerek aşağı düşer ve kaybolur.
func _drop_plank(box_sprite: Sprite2D, mirrored: bool) -> void:
	if not _fx_ok():
		return
	var p := Sprite2D.new()
	p.texture = tex_plank
	p.flip_h = mirrored
	p.scale = box_sprite.scale
	p.position = box_sprite.position
	p.z_index = 6
	box_sprite.get_parent().add_child(p)
	var dir := -1.0 if mirrored else 1.0
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "position", p.position + Vector2(dir * CELL * 0.35, -CELL * 0.25), 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "rotation", dir * 0.5, 0.5)
	tw.chain().tween_property(p, "position:y", p.position.y + CELL * 1.6, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(p.queue_free)


## Bir hücreye güçlendirici darbesi.
func hit_cell(c: Vector2i) -> void:
	if not is_cell(c):
		return
	if box[c.x][c.y] > 0:
		damage_box(c)
		return
	if chain[c.x][c.y]:
		break_chain(c)
		return
	if special[c.x][c.y] == Sp.GOLD:
		collect_gold(c)
		return
	if special[c.x][c.y] == Sp.JAR:
		break_jar(c)
		return
	if special[c.x][c.y] != Sp.NONE:
		_trigger_special(c, {})
		return
	if color[c.x][c.y] >= 0:
		clear_piece(c)
		return
	decrease_shadow(c)


## Özel taşı tahtadan alıp patlama kuyruğuna ekler.
func _trigger_special(c: Vector2i, extra: Dictionary) -> void:
	var sp: int = special[c.x][c.y]
	if sp == Sp.NONE:
		return
	if sp == Sp.GOLD:
		collect_gold(c)
		return
	if sp == Sp.JAR:
		break_jar(c)
		return
	var n: Sprite2D = piece_node[c.x][c.y]
	special[c.x][c.y] = Sp.NONE
	color[c.x][c.y] = -1
	piece_node[c.x][c.y] = null
	decrease_shadow(c)
	if n:
		var tw := n.create_tween()
		tw.tween_property(n, "scale", base_scale() * 1.35, 0.08)
		tw.tween_property(n, "modulate:a", 0.0, 0.08)
		tw.tween_callback(n.queue_free)
	var a := {"cell": c, "sp": sp}
	a.merge(extra)
	activation_queue.append(a)


func run_activations() -> void:
	while not activation_queue.is_empty():
		var a: Dictionary = activation_queue.pop_front()
		await _activate(a)


func _activate(a: Dictionary) -> void:
	var c: Vector2i = a["cell"]
	if not test_mode:
		CrashLog.crumb("patlama %s %s %s" % [a.get("kind", ""), sp_kind_name(a.get("sp", 0)) if a.get("sp", 0) != 0 else "", c])
	match a.get("kind", ""):
		"cross":
			_fx_rocket(c, true)
			_fx_rocket(c, false)
			_hit_line_wave(c, true)
			await _hit_line_wave(c, false)
			await _wait(0.15)
			return
		"rocket_bomb":
			# 3 satırda yan yana 3 yatay, 3 sütunda yan yana 3 dikey havai fişek
			Sfx.play("roket_bomba")
			for o in [-1, 0, 1]:
				if c.y + o >= 0 and c.y + o < ROWS:
					_fx_rocket(c + Vector2i(0, o), true, 1.0, true)
				if c.x + o >= 0 and c.x + o < COLS:
					_fx_rocket(c + Vector2i(o, 0), false, 1.0, true)
			_shake(10.0)
			for o in [-1, 1]:
				_hit_line_wave(c + Vector2i(0, o), true, true)
				_hit_line_wave(c + Vector2i(o, 0), false, true)
			_hit_line_wave(c, true)
			await _hit_line_wave(c, false)
			await _wait(0.15)
			return
		"big_bomb":
			await _bomb_charge(c, 1.6)
			_fx_bomb(c, 3.5)
			await _hit_area_wave(c, 3)
			await _wait(0.25)
			return
		"triple_firefly":
			_hit_neighbors(c)
			var targets := _firefly_targets(3)
			for t in targets:
				_fly_firefly(c, t, a.get("carry", Sp.NONE))
			await _wait(0.5)
			return
		"lantern_all":
			var orb2 := _globe_orb(c, 1.8)
			await _wait(0.35)
			_globe_blast(orb2, 2.5)
			for r in range(1, maxi(COLS, ROWS)):
				for x in COLS:
					for y in ROWS:
						var p := Vector2i(x, y)
						if maxi(absi(x - c.x), absi(y - c.y)) == r:
							hit_cell(p)
				await _wait(0.05)
			await _wait(0.2)
			return
		"lantern_convert":
			await _lantern_convert(c, a["into"])
			return
	match a["sp"]:
		Sp.ROCKET_H, Sp.ROCKET_V:
			var horiz: bool = a["sp"] == Sp.ROCKET_H
			_fx_rocket(c, horiz)
			await _hit_line_wave(c, horiz)
			await _wait(0.12)
		Sp.BOMB:
			await _bomb_charge(c)
			_fx_bomb(c, 2.5)
			await _hit_area_wave(c, 2)
			await _wait(0.18)
		Sp.FIREFLY:
			_hit_neighbors(c)
			var carry: int = a.get("carry", Sp.NONE)
			var t := _firefly_best(carry) if carry != Sp.NONE else _firefly_targets(1)
			if not t.is_empty():
				await _fly_firefly(c, t[0], carry)
		Sp.LANTERN:
			var col: int = a.get("color", -1)
			if col < 0:
				col = _most_common_color()
			var cells := []
			for x in COLS:
				for y in ROWS:
					var p := Vector2i(x, y)
					if is_matchable(p) and color[x][y] == col:
						cells.append(p)
			var orb := _globe_orb(c)
			cells.shuffle()
			var hold := 0.2 + cells.size() * 0.04 + 0.45
			for p in cells:
				rt_lock_cell(p, hold + 0.1)
			await _wait(0.15)
			var marked := []
			for p in cells:
				if not is_matchable(p) or color[p.x][p.y] != col:
					continue
				_fx_beam(c, p, false, 0.35 + (cells.size() - marked.size()) * 0.04)
				var pp: Vector2i = p
				var mn: Sprite2D = piece_node[p.x][p.y]
				get_tree().create_timer(0.07).timeout.connect(func(): _globe_mark(pp, mn))
				marked.append(mn)
				await _wait(0.04)
			await _wait(0.4 if not fast_mode else 0.0)
			# Yakalanan taşlar küçük gruplar hâlinde, çift halka ve kendi kırıntılarıyla patlar.
			var i := 0
			for mn in marked:
				var p := _cell_of_node(mn)
				if p != INVALID and is_matchable(p) and color[p.x][p.y] == col:
					if not fast_mode:
						var at := cell_pos(p)
						_ring_at(at, Color(1, 1, 1, 0.9), 1.3, 0.26)
						_ring_at(at, TILE_COLORS[col], 1.9, 0.34, 0.05)
						_dots_burst(at, TILE_COLORS[col], 6, 0.8, 0.15)
					rt_lock[p.x][p.y] = 0.0 if rt_on else 0.0
					hit_cell(p)
				i += 1
				if i % 3 == 0 and not fast_mode:
					await _wait(0.03)
			await _wait(0.12)
			_globe_blast(orb, 0.9)


## Kürenin yakaladığı taş: üstünde beyaz ışık nabız gibi atar, taş titrer, çevresinde renkli halka döner.
## Titreme konumla değil resmin kaydırmasıyla (offset) yapılır: taş düşse bile görüntüsü kendi yerinde kalır.
func _globe_mark(c: Vector2i, nd) -> void:
	if fast_mode or not is_instance_valid(nd) or piece_node[c.x][c.y] != nd or not is_matchable(c):
		return
	var col: Color = TILE_COLORS[color[c.x][c.y]]
	var glow := Sprite2D.new()
	glow.texture = (nd as Sprite2D).texture
	glow.material = fx_add
	glow.modulate = Color(1, 1, 1, 0.0)
	nd.add_child(glow)
	var halo := Sprite2D.new()
	halo.texture = tex_fx["ring"]
	halo.material = fx_add
	halo.modulate = Color(col.r, col.g, col.b, 0.85)
	halo.scale = Vector2.ONE * 1.6
	halo.show_behind_parent = true
	nd.add_child(halo)
	var tw: Tween = nd.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(nd):
			return
		glow.modulate.a = 0.35 + 0.45 * (0.5 + 0.5 * sin(t * TAU * 6.0))
		halo.rotation = t * TAU * 3.0
		halo.scale = Vector2.ONE * (1.55 + 0.12 * sin(t * TAU * 6.0))
		nd.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 9.0, 0.0, 1.0, 2.5)
	# Süre dolarsa (taş patlamadıysa) her şey eski hâline döner.
	tw.tween_callback(func():
		if is_instance_valid(nd):
			nd.offset = Vector2.ZERO
			glow.queue_free()
			halo.queue_free())


func _print_rt_state() -> void:
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			if rt_lock[x][y] > rt_time:
				print("  kilit ", c, " ", rt_lock[x][y] - rt_time)
			if is_empty_slot(c) and _could_fill(c):
				print("  dolmayan bos ", c, " ust=", up_of(c), " ust_tas=", has_piece(up_of(c)) if is_cell(up_of(c)) else false)


## Tahtada görünen ama hiçbir kareye ait olmayan taş (hayalet) var mı.
func _ghost_check() -> int:
	var owned := {}
	for x in COLS:
		for y in ROWS:
			if piece_node[x][y] != null:
				owned[piece_node[x][y]] = true
	var errs := 0
	for ch in pieces_root.get_children():
		if ch is Sprite2D and not owned.has(ch) and not ch.is_queued_for_deletion() and ch.visible and ch.modulate.a > 0.5 and ch.scale.x > base_scale().x * 0.5:
			# Patlarken küçülenler sayılmaz; tam boy kalan sahipsiz taş hatadır.
			if not ch.has_meta("ghost_seen"):
				ch.set_meta("ghost_seen", rt_time)
			elif rt_time - float(ch.get_meta("ghost_seen")) > 1.5:
				print("HATA: hayalet taş ", pos_to_cell(ch.global_position))
				errs += 1
				ch.remove_meta("ghost_seen")
	return errs


func _cell_of_node(n) -> Vector2i:
	if not is_instance_valid(n):
		return INVALID
	for x in COLS:
		for y in ROWS:
			if piece_node[x][y] == n:
				return Vector2i(x, y)
	return INVALID


## Roket geçtikçe kareler## Roket geçtikçe kareler sırayla kırılır (merkezden iki yana). Ateşleme süresi kadar bekler.
func _hit_line_wave(c: Vector2i, horiz: bool, hit_center := false, ignite := true) -> void:
	if ignite and not fast_mode:
		await _wait(ROCKET_IGNITE)
	if hit_center:
		hit_cell(c)
	var n := COLS if horiz else ROWS
	for d in range(1, n):
		for sgn in [-1, 1]:
			var p := c + (Vector2i(d * sgn, 0) if horiz else Vector2i(0, d * sgn))
			if in_bounds(p):
				hit_cell(p)
		if not fast_mode:
			await _wait(ROCKET_STEP)


## Bomba dalgası: halka halka dışarı doğru.
func _hit_area_wave(c: Vector2i, r: int) -> void:
	for ring in range(1, r + 1):
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) == ring:
					hit_cell(c + Vector2i(dx, dy))
		if not fast_mode:
			await _wait(0.05)


## Bomba patlamadan önce şişip titrer.
func _bomb_charge(c: Vector2i, power := 1.0) -> void:
	if fast_mode:
		return
	var g := Sprite2D.new()
	g.texture = tex_sp[Sp.BOMB]
	g.position = cell_pos(c)
	g.scale = base_scale()
	g.z_index = 7
	fx_root.add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "scale", base_scale() * (1.35 * power), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(g, "modulate", Color(2.0, 1.6, 1.2), 0.14)
	tw.tween_property(g, "scale", base_scale() * 0.2, 0.05)
	tw.tween_callback(g.queue_free)
	await _wait(0.17)


## Küre ışınlarından önce küre parlar ve döner.
func _globe_charge(c: Vector2i, power := 1.0) -> void:
	if fast_mode:
		return
	var g := Sprite2D.new()
	g.texture = tex_sp[Sp.LANTERN]
	g.position = cell_pos(c)
	g.scale = base_scale()
	g.z_index = 7
	fx_root.add_child(g)
	_flash(cell_pos(c), Color(0.8, 0.9, 1.0), 2.0 * power)
	var tw := g.create_tween()
	tw.tween_property(g, "scale", base_scale() * 1.4 * power, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(g, "rotation", TAU, 0.6)
	tw.tween_property(g, "modulate:a", 0.0, 0.5)
	tw.tween_callback(g.queue_free)
	await _wait(0.22)


func _hit_line(c: Vector2i, horiz: bool) -> void:
	if horiz:
		if c.y < 0 or c.y >= ROWS:
			return
		for x in COLS:
			if x != c.x:
				hit_cell(Vector2i(x, c.y))
	else:
		if c.x < 0 or c.x >= COLS:
			return
		for y in ROWS:
			if y != c.y:
				hit_cell(Vector2i(c.x, y))


func _hit_area(c: Vector2i, r: int) -> void:
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			if dx != 0 or dy != 0:
				hit_cell(c + Vector2i(dx, dy))


func _hit_neighbors(c: Vector2i) -> void:
	for d in DIRS4:
		hit_cell(c + d)


func _most_common_color() -> int:
	var counts := {}
	for x in COLS:
		for y in ROWS:
			if is_matchable(Vector2i(x, y)):
				counts[color[x][y]] = counts.get(color[x][y], 0) + 1
	var best: int = palette[0] if not palette.is_empty() else 0
	var bn := -1
	for k in counts.keys():
		if counts[k] > bn:
			bn = counts[k]
			best = k
	return best


func _cell_goal_value(p: Vector2i) -> float:
	if not is_cell(p):
		return 0.0
	var x := p.x
	var y := p.y
	if box[x][y] > 0:
		return 6.0 if goals.get(obst[x][y] if obst[x][y] != "" else "box", 0) > 0 or goals.get("box", 0) > 0 else 0.5
	if chain[x][y]:
		return 6.0 if goals.get("chain", 0) > 0 else 1.0
	if special[x][y] == Sp.JAR:
		return 6.0 if goals.get("jar", 0) > 0 else 0.5
	var v := 0.0
	if shadow[x][y] > 0 and goals.get("shadow", 0) > 0:
		v += 5.0
	if is_matchable(p):
		v += 3.0 if goals.get(COLOR_KEYS[color[x][y]], 0) > 0 else 1.0
	return v


func _firefly_targets(n: int) -> Array:
	var scored := []
	for x in COLS:
		for y in ROWS:
			var p := Vector2i(x, y)
			var s := _cell_goal_value(p)
			if s > 0.0:
				scored.append([s + randf(), p])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	var res := []
	for i in mini(n, scored.size()):
		res.append(scored[i][1])
	return res


## Uçan Top bir özel taş taşırken: taşıdığının etki alanında en çok hedef olan yere iner.
## Roket (yatay) -> en değerli satır, roket (dikey) -> en değerli sütun, bomba -> en değerli 5x5 alan.
func _firefly_best(carry: int) -> Array:
	var best := INVALID
	var bv := -1.0
	for x in COLS:
		for y in ROWS:
			var p := Vector2i(x, y)
			if not is_cell(p):
				continue
			var v := 0.0
			match carry:
				Sp.ROCKET_H:
					for xx in COLS:
						v += _cell_goal_value(Vector2i(xx, y))
				Sp.ROCKET_V:
					for yy in ROWS:
						v += _cell_goal_value(Vector2i(x, yy))
				Sp.BOMB:
					for dx in range(-2, 3):
						for dy in range(-2, 3):
							v += _cell_goal_value(p + Vector2i(dx, dy))
				_:
					v = _cell_goal_value(p)
			# Eşitlikte hedefin kendisi değerli olan kare, sonra rastgele.
			v += _cell_goal_value(p) * 0.1 + randf() * 0.05
			if v > bv:
				bv = v
				best = p
	return [] if best == INVALID else [best]


## Uçan Topun ineceği karede beliren nişangâh: dönen, nabız gibi atan halka ve artı işaret.
func _crosshair(c: Vector2i) -> Node2D:
	var root := Node2D.new()
	root.position = cell_pos(c)
	root.z_index = 13
	fx_root.add_child(root)
	if fast_mode:
		return root
	var r := Sprite2D.new()
	r.texture = tex_fx["ring"]
	r.modulate = Color(1.0, 0.85, 0.3, 0.95)
	r.scale = Vector2.ONE * CELL * 1.1 / 128.0
	root.add_child(r)
	for i in 4:
		var l := Line2D.new()
		var d := Vector2.from_angle(i * PI * 0.5)
		l.points = PackedVector2Array([d * CELL * 0.3, d * CELL * 0.62])
		l.width = CELL * 0.07
		l.default_color = Color(1.0, 0.9, 0.4, 0.95)
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		root.add_child(l)
	root.scale = Vector2.ONE * 1.8
	root.modulate.a = 0.0
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(root, "modulate:a", 1.0, 0.2)
	var spin := root.create_tween().set_loops()
	spin.tween_property(root, "rotation", PI * 0.5, 0.6).as_relative()
	var pulse := r.create_tween().set_loops()
	pulse.tween_property(r, "modulate:a", 0.5, 0.25)
	pulse.tween_property(r, "modulate:a", 0.95, 0.25)
	return root


## Uçan Top: pervane hızlanır, top büyüyerek havalanır (altında yerde gölgesi), bir an asılı kalır,
## hedefe yay çizerek uçar (gittiği yöne yatar), hedefe çakılır. Taşıdığı özel taş varsa altında asılıdır,
## inince o ateşlenir.
func _fly_firefly(from: Vector2i, to: Vector2i, carry: int) -> void:
	if not fast_mode:
		Sfx.play("ucan_top")
	if fast_mode:
		if carry != Sp.NONE:
			hit_cell(to)
			activation_queue.append({"cell": to, "sp": carry})
		else:
			hit_cell(to)
		return
	var p0 := cell_pos(from)
	var p2 := cell_pos(to)
	var b := base_scale()
	var lift := CELL * 0.55
	# Yerdeki gölge
	var sh := Sprite2D.new()
	sh.texture = tex_fx["glow"]
	sh.modulate = Color(0.05, 0.0, 0.15, 0.0)
	sh.position = p0 + Vector2(0, CELL * 0.3)
	sh.scale = Vector2(1.0, 0.42) * CELL * 0.9 / 128.0
	sh.z_index = 6
	fx_root.add_child(sh)
	var s := Sprite2D.new()
	s.texture = tex_sp[Sp.FIREFLY]
	s.scale = b
	s.z_index = 10
	s.position = p0
	fx_root.add_child(s)
	_add_prop(s, 0.09)
	if carry != Sp.NONE:
		var cs := Sprite2D.new()
		cs.texture = tex_sp[carry]
		cs.position = Vector2(0, 150)
		cs.scale = Vector2(0.8, 0.8)
		cs.rotation = -PI / 2 if carry == Sp.ROCKET_V else 0.0
		cs.show_behind_parent = true
		s.add_child(cs)
	# Kalkış
	var up := s.create_tween().set_parallel()
	up.tween_property(s, "position:y", p0.y - lift, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(s, "scale", b * 1.35, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(sh, "modulate:a", 0.38, 0.25)
	await _tw_wait(up, 3.0)
	# Asılı kalma
	var hv := s.create_tween()
	hv.tween_property(s, "rotation", 0.12, 0.07)
	hv.tween_property(s, "rotation", -0.1, 0.08)
	await _tw_wait(hv, 3.0)
	var mark := _crosshair(to)
	var start := s.position
	var end := p2 - Vector2(0, lift)
	var side := 1.0 if randf() < 0.5 else -1.0
	var mid := (start + end) * 0.5
	var perp := (end - start).orthogonal().normalized() * side
	var p1 := mid + perp * maxf(CELL * 1.2, start.distance_to(end) * 0.35) + Vector2(0, -CELL * 0.9)
	var dur := 0.42 + start.distance_to(end) / (CELL * 28.0)
	var last := [0.0]
	var tw := s.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(s):
			return
		var q := start.lerp(p1, t).lerp(p1.lerp(end, t), t)
		var dv := q - s.position
		s.position = q + Vector2(0, sin(t * 26.0) * 2.5)
		if dv.length() > 0.5:
			s.rotation = lerpf(s.rotation, clampf(dv.x * 0.025, -0.5, 0.5), 0.35)
		sh.position = p0.lerp(p2, t) + Vector2(0, CELL * 0.3)
		if t - last[0] > 0.07:
			last[0] = t
			_spark_at(q + Vector2(0, CELL * 0.2), Color(0.85, 0.7, 1.0)), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tw_wait(tw, 3.0)
	if not is_instance_valid(s):
		return
	# Çakılma
	var dn := s.create_tween().set_parallel()
	dn.tween_property(s, "position", p2, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	dn.tween_property(s, "scale", b * 0.95, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	dn.tween_property(s, "rotation", 0.0, 0.1)
	await _tw_wait(dn, 3.0)
	s.queue_free()
	if is_instance_valid(mark):
		mark.queue_free()
	_ring_at(p2, Color(1.0, 0.9, 0.55, 0.95), 2.6, 0.35)
	_ring_at(p2, Color(0.85, 0.7, 1.0, 0.8), 1.6, 0.3, 0.06)
	var shf := sh.create_tween()
	shf.tween_property(sh, "modulate:a", 0.0, 0.15)
	shf.tween_callback(sh.queue_free)
	_flash(p2, Color(0.9, 0.75, 1.0), 1.8)
	_shake(4.0)
	_debris(p2, ["ucan_kabuk1", "ucan_kabuk2", "ucan_kabuk3", "ucan_bant"], 4, 0.42, Vector2(2.0, 3.6), 0.8)
	_debris(p2, ["ucan_pervane"], 1, 0.75, Vector2(3.5, 4.5), 1.0)
	_dust(p2, 1, Color(1, 0.95, 1.0, 0.8), 0.8)
	if carry != Sp.NONE:
		hit_cell(to)
		activation_queue.append({"cell": to, "sp": carry})
	else:
		hit_cell(to)


func _find_sp(sp: int) -> Vector2i:
	for x in COLS:
		for y in ROWS:
			if special[x][y] == sp:
				return Vector2i(x, y)
	return INVALID


## Uçan Top'un pervanesi: gövdenin tepesinde, önden görünüşte dönüyormuş gibi daralıp genişler.
func _add_prop(s: Sprite2D, period: float) -> Sprite2D:
	var p := Sprite2D.new()
	p.name = "Prop"
	p.texture = tex_prop
	p.position = Vector2(0, -118)
	p.scale = Vector2(0.86, 0.86)
	s.add_child(p)
	var tw := p.create_tween().set_loops()
	tw.tween_method(func(ph: float):
		if is_instance_valid(p):
			p.scale.x = 0.86 * cos(ph), 0.0, TAU, period)
	return p


## İlk patlamada takılma olmasın: ışık eklemeli çizimi ve çizgi izini bir kez görünmez şekilde çizdirir.
func _prewarm_fx() -> void:
	if fast_mode:
		return
	var g := Sprite2D.new()
	g.texture = tex_fx["glow"]
	g.material = fx_add
	g.modulate = Color(1, 1, 1, 0.01)
	g.position = cell_pos(Vector2i(0, 0))
	fx_root.add_child(g)
	var l := Line2D.new()
	l.points = PackedVector2Array([cell_pos(Vector2i(0, 0)), cell_pos(Vector2i(1, 0))])
	var grad := Gradient.new()
	l.gradient = grad
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.0))
	curve.add_point(Vector2(1, 1.0))
	l.width_curve = curve
	l.material = fx_add
	l.modulate = Color(1, 1, 1, 0.01)
	fx_root.add_child(l)
	await get_tree().create_timer(0.2).timeout
	g.queue_free()
	l.queue_free()


## Küçük sönen ışık noktası (iz için). Yıldız biçimi değil: taşlarla karışmasın.
func _spark_at(at: Vector2, col: Color) -> void:
	if not _fx_ok():
		return
	var sp := Sprite2D.new()
	sp.texture = tex_dot
	sp.material = fx_add
	sp.position = at + Vector2(randf_range(-8, 8), randf_range(-8, 8))
	sp.modulate = col
	var k := CELL * randf_range(0.14, 0.24) / 64.0
	sp.scale = Vector2(k, k)
	sp.z_index = 8
	fx_root.add_child(sp)
	var tw := sp.create_tween().set_parallel()
	tw.tween_property(sp, "scale", Vector2.ZERO, 0.35)
	tw.tween_property(sp, "position:y", sp.position.y + CELL * 0.3, 0.35)
	tw.chain().tween_callback(sp.queue_free)


## Işık noktaları dışa saçılır (taşın renginde).
func _dots_burst(at: Vector2, col: Color, n: int, dist_cells: float, size_cells := 0.16) -> void:
	if fast_mode or not _fx_ok(n):
		return
	n = maxi(2, int(n * fxq))
	for i in n:
		var d := Sprite2D.new()
		d.texture = tex_dot
		d.material = fx_add
		d.modulate = col.lightened(randf_range(0.0, 0.35))
		var k := CELL * size_cells * randf_range(0.7, 1.3) / 64.0
		d.scale = Vector2(k, k)
		d.position = at
		d.z_index = 9
		fx_root.add_child(d)
		var ang := TAU * float(i) / n + randf_range(-0.3, 0.3)
		var to := at + Vector2.from_angle(ang) * CELL * dist_cells * randf_range(0.7, 1.15)
		var tw := d.create_tween().set_parallel()
		tw.tween_property(d, "position", to, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "scale", Vector2.ZERO, 0.38).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(d.queue_free)


## Genişleyen ışık halkası.
func _ring_at(at: Vector2, col: Color, cells: float, dur := 0.3, delay := 0.0) -> void:
	if fast_mode or not _fx_ok():
		return
	var r := Sprite2D.new()
	r.texture = tex_fx["ring"]
	r.material = fx_add
	r.modulate = col
	r.position = at
	r.scale = Vector2(0.1, 0.1)
	r.z_index = 8
	fx_root.add_child(r)
	var k := CELL * cells / 128.0
	var tw := r.create_tween()
	if delay > 0.0:
		r.visible = false
		tw.tween_interval(delay)
		tw.tween_callback(func(): r.visible = true)
	tw.tween_property(r, "scale", Vector2(k, k), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(r, "modulate:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(r.queue_free)


## Taş özel taşa dönüşür: bembeyaz parlar, kart gibi döner (üzerinden ışık süpürülür),
## öbür yüzü özel taş olarak açılır, zıplayıp oturur; çevresinde renkli halka ve altın noktalar.
func _convert_flip(c: Vector2i, sp: int, col: Color) -> void:
	var nd: Sprite2D = piece_node[c.x][c.y]
	if nd == null:
		return
	if fast_mode:
		_style_piece(nd, -1, sp)
		return
	var b := base_scale()
	var at := cell_pos(c)
	var tw := nd.create_tween()
	tw.tween_property(nd, "modulate", Color(2.2, 2.2, 2.2), 0.07)
	tw.parallel().tween_property(nd, "scale", b * 1.12, 0.07)
	tw.tween_property(nd, "scale:x", 0.0, 0.08).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if not is_instance_valid(nd):
			return
		_style_piece(nd, -1, sp)
		nd.modulate = Color(2.0, 2.0, 2.0)
		nd.scale = Vector2(0.0, b.y * 1.2))
	tw.tween_property(nd, "scale", b * 1.25, 0.09).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(nd, "modulate", Color.WHITE, 0.2)
	tw.tween_property(nd, "scale", b, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var sw := Sprite2D.new()
	sw.texture = tex_fx["streak"]
	sw.material = fx_add
	sw.modulate = Color(1, 1, 1, 0.85)
	sw.rotation = 1.0
	sw.scale = Vector2(CELL * 0.9 / 256.0, CELL * 0.35 / 64.0)
	sw.position = at + Vector2(-CELL * 0.45, -CELL * 0.45)
	sw.z_index = 9
	fx_root.add_child(sw)
	var st := sw.create_tween()
	st.tween_property(sw, "position", at + Vector2(CELL * 0.45, CELL * 0.45), 0.22)
	st.parallel().tween_property(sw, "modulate:a", 0.0, 0.22).set_ease(Tween.EASE_IN)
	st.tween_callback(sw.queue_free)
	_ring_at(at, col, 1.5, 0.32, 0.12)
	_dots_burst(at, Color(1.0, 0.85, 0.35), 6, 0.75, 0.13)


func _lantern_convert(c: Vector2i, into: int) -> void:
	var col := _most_common_color()
	var cells := []
	for x in COLS:
		for y in ROWS:
			var p := Vector2i(x, y)
			if is_matchable(p) and color[x][y] == col and not chain[x][y]:
				cells.append(p)
	cells.shuffle()
	var orb := _globe_orb(c, 1.3)
	# Dönüşecek taşlar bu iş bitene kadar yerinde kalır.
	for p in cells:
		rt_lock_cell(p, 0.25 + cells.size() * 0.05 + 0.6)
	await _wait(0.2)
	var made := []
	for p in cells:
		if not is_matchable(p) or color[p.x][p.y] != col:
			continue
		_fx_beam(c, p, false)
		await _wait(0.035)
		var sp := into
		if into == Sp.ROCKET_H:
			sp = Sp.ROCKET_H if randf() < 0.5 else Sp.ROCKET_V
		var pp: Vector2i = p
		get_tree().create_timer(0.07).timeout.connect(func():
			if not is_matchable(pp):
				return
			var tcol: Color = TILE_COLORS[color[pp.x][pp.y]]
			color[pp.x][pp.y] = -1
			special[pp.x][pp.y] = sp
			_convert_flip(pp, sp, tcol))
		made.append(p)
	await _wait(0.5)
	_globe_blast(orb, 1.4)
	await _wait(0.12)
	# Hepsi neredeyse aynı anda ateşlenir.
	made.shuffle()
	var i := 0
	for p in made:
		if special[p.x][p.y] != Sp.NONE and is_active_sp(special[p.x][p.y]):
			rt_lock[p.x][p.y] = 0.0 if rt_on else 0.0
			_trigger_special(p, {})
		i += 1
		if i % 3 == 0 and not fast_mode:
			await _wait(0.03)


## İki güçlendirici birbirine kaydırılınca.
func _combo(a: Vector2i, b: Vector2i) -> void:
	var spa: int = special[a.x][a.y]
	var spb: int = special[b.x][b.y]
	var na: Sprite2D = piece_node[a.x][a.y]
	var nb: Sprite2D = piece_node[b.x][b.y]
	if na:
		na.z_index = 3
		var tw := na.create_tween().set_parallel()
		tw.tween_property(na, "position", cell_pos(b), SWAP_TIME * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(na, "scale", base_scale() * 1.3, SWAP_TIME * 0.8)
		if nb:
			tw.tween_property(nb, "scale", base_scale() * 1.3, SWAP_TIME * 0.8)
		await _tw_wait(tw, 3.0)
	if not fast_mode:
		_flash(cell_pos(b), Color(1, 1, 0.9), 2.5)
		# Bomba+havai fişek ve bomba+bomba kendi büyük sesini çalar
		var kk := [sp_kind_name(spa), sp_kind_name(spb)]
		if not (kk.has("bomb") and (kk.has("rocket") or kk[0] == kk[1])):
			Sfx.play_hit("kombo_patlama", 0.0)
	# İkisini de tahtadan al.
	for c in [a, b]:
		var n: Sprite2D = piece_node[c.x][c.y]
		special[c.x][c.y] = Sp.NONE
		color[c.x][c.y] = -1
		piece_node[c.x][c.y] = null
		decrease_shadow(c)
		if n:
			n.queue_free()
	var kinds := [sp_kind_name(spa), sp_kind_name(spb)]
	kinds.sort()
	var k: String = kinds[0] + "+" + kinds[1]
	match k:
		"rocket+rocket":
			activation_queue.append({"cell": b, "sp": Sp.NONE, "kind": "cross"})
		"bomb+rocket":
			activation_queue.append({"cell": b, "sp": Sp.NONE, "kind": "rocket_bomb"})
		"bomb+bomb":
			activation_queue.append({"cell": b, "sp": Sp.NONE, "kind": "big_bomb"})
		"firefly+firefly":
			activation_queue.append({"cell": b, "sp": Sp.NONE, "kind": "triple_firefly"})
		"firefly+rocket", "bomb+firefly":
			var carry := spa if spa != Sp.FIREFLY else spb
			activation_queue.append({"cell": b, "sp": Sp.FIREFLY, "carry": carry})
		"lantern+lantern":
			activation_queue.append({"cell": b, "sp": Sp.NONE, "kind": "lantern_all"})
		_:
			var other := spa if spa != Sp.LANTERN else spb
			var into := other
			if other == Sp.ROCKET_V:
				into = Sp.ROCKET_H
			activation_queue.append({"cell": b, "sp": Sp.NONE, "kind": "lantern_convert", "into": into})


# ================================================================ gerçek zamanlı motor
# Oyuncu oynarken tahta sürekli işler: taşlar kendi hızlarıyla düşer, patlamalar kendi zamanında
# ilerler. Sakin (duran, kilitsiz) taşlarla her an yeni hamle yapılabilir. Test/bot eski sıralı yolu kullanır.

const RT_G := 52.0        # düşme ivmesi (kare/sn²)
const RT_VMAX := 16.0     # en yüksek düşme hızı (kare/sn)
const RT_V0 := 2.5        # düşmeye başlarken hız

var rt_on := false

# ---------------------------------------------------------------- yarıda kalan bölüme devam
## Uygulama kapanıp açılınca bölüme kalınan yerden devam etmek için tahta durumu buraya yazılır.
const RESUME_PATH := "user://devam.json"
var resume_data := {}
var _resume_t := 0.0
var _resume_sig := ""


static func resume_level() -> int:
	if not FileAccess.file_exists(RESUME_PATH):
		return 0
	var d = JSON.parse_string(FileAccess.get_file_as_string(RESUME_PATH))
	if typeof(d) != TYPE_DICTIONARY or not d.has("level"):
		return 0
	return int(d["level"])


static func clear_resume() -> void:
	if FileAccess.file_exists(RESUME_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RESUME_PATH))


func _load_resume(n: int) -> Dictionary:
	if resume_level() != n:
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(RESUME_PATH))
	if typeof(d) != TYPE_DICTIONARY or int(d.get("cols", 0)) != COLS or int(d.get("rows", 0)) != ROWS:
		return {}
	return d


## Tahta durgunken (hiçbir şey düşmüyor/patlamıyor) durumu kaydeder.
func _save_resume(force := false) -> void:
	if test_mode or game_over or busy or not rt_on or level_num <= 0:
		return
	if not rt_quiet():
		return
	var sig := "%d|%d|%s" % [moves_left, score, str(goals)]
	if sig == _resume_sig and not force:
		return
	_resume_sig = sig
	var d := {
		"level": level_num, "cols": COLS, "rows": ROWS,
		"moves": moves_left, "score": score, "goals": goals, "gold_got": gold_got, "extra_buys": extra_buys,
		"color": color, "special": special, "box": box, "chain": chain, "shadow": shadow, "obst": obst,
	}
	var f := FileAccess.open(RESUME_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func _apply_resume(d: Dictionary) -> void:
	moves_left = int(d["moves"])
	score = int(d["score"])
	gold_got = int(d.get("gold_got", 0))
	extra_buys = int(d.get("extra_buys", 0))
	for k in (d["goals"] as Dictionary).keys():
		if goals.has(k):
			goals[k] = int(d["goals"][k])
	for x in COLS:
		for y in ROWS:
			color[x][y] = int(d["color"][x][y])
			special[x][y] = int(d["special"][x][y])
			box[x][y] = int(d["box"][x][y])
			chain[x][y] = bool(d["chain"][x][y])
			shadow[x][y] = int(d["shadow"][x][y])
			obst[x][y] = str(d["obst"][x][y])
			# Kaydedildiğinde boş olan (taş gelemeyen) kareler boş kalsın
			start_empty[x][y] = valid[x][y] and color[x][y] < 0 and special[x][y] == Sp.NONE and box[x][y] == 0
var rt_time := 0.0
var rt_lock := []          # kare -> bu zamana kadar kilitli (patlıyor, yer değiştiriyor)
var rt_moving := {}        # düğüm -> {"c": hedef kare, "v": hız}
var rt_jobs := 0           # süren patlama/uçuş işleri
var rt_dirty := false      # eşleşme kontrolü gerekli
var rt_was_active := false
var rt_combo := 0
## En yakın kilit açılma zamanı: kilit açılınca o taşlar da eşleşme için yeniden kontrol edilir.
var rt_unlock_at := INF
var bonus_rt := false
var shake_amt := 0.0
var tick_max := 0
var node_max := 0
var tick_slow := 0


func rt_start() -> void:
	rt_lock = _grid(0.0)
	rt_unlock_at = INF
	rt_moving.clear()
	rt_jobs = 0
	rt_time = 0.0
	rt_dirty = true
	rt_was_active = false
	rt_combo = 0
	busy = false
	rt_on = not test_mode


func rt_lock_cell(c: Vector2i, t: float) -> void:
	if rt_on and in_bounds(c):
		rt_lock[c.x][c.y] = maxf(rt_lock[c.x][c.y], rt_time + t)
		rt_unlock_at = minf(rt_unlock_at, rt_lock[c.x][c.y])


func rt_locked(c: Vector2i) -> bool:
	return rt_on and in_bounds(c) and rt_lock[c.x][c.y] > rt_time


## Kare sakin mi: taş duruyor, kilit yok.
func rt_still(c: Vector2i) -> bool:
	if not rt_on:
		return true
	if rt_locked(c):
		return false
	var n = piece_node[c.x][c.y]
	return n == null or not rt_moving.has(n)


func rt_quiet() -> bool:
	if not rt_moving.is_empty() or rt_jobs > 0 or not activation_queue.is_empty() or rt_dirty:
		return false
	for x in COLS:
		for y in ROWS:
			if rt_lock[x][y] > rt_time:
				return false
			if is_empty_slot(Vector2i(x, y)) and _could_fill(Vector2i(x, y)):
				return false
	return true


func _rt_tick(delta: float) -> void:
	rt_time += delta
	if rt_time >= rt_unlock_at:
		rt_dirty = true
		rt_unlock_at = INF
		for x in COLS:
			for y in ROWS:
				if rt_lock[x][y] > rt_time:
					rt_unlock_at = minf(rt_unlock_at, rt_lock[x][y])
	# 1) Patlama kuyruğu: her biri kendi başına ilerler.
	while not activation_queue.is_empty():
		var a: Dictionary = activation_queue.pop_front()
		_rt_job(_activate.bind(a))
	# 2) Düşme mantığı (boşluklar dolar), 3) taşların hareketi.
	_rt_gravity()
	_rt_move(delta)
	# 4) Duran taşlarda eşleşme.
	if rt_dirty:
		rt_dirty = false
		_rt_match([])
	# 5) Her şey durulunca: bitiş, kilitlenme, ipucu.
	var quiet := rt_quiet()
	if quiet and rt_was_active:
		rt_was_active = false
		_rt_on_quiet()
	elif not quiet:
		rt_was_active = true


func _rt_job(f: Callable) -> void:
	rt_jobs += 1
	await f.call()
	rt_jobs -= 1
	rt_dirty = true


func _rt_gravity() -> void:
	var changed := true
	var guard := 0
	while changed and guard < 30:
		changed = false
		guard += 1
		for y in range(ROWS - 1, -1, -1):
			for x in COLS:
				var c := Vector2i(x, y)
				if not is_empty_slot(c) or rt_locked(c):
					continue
				var up := up_of(c)
				if is_movable(up) and not rt_locked(up):
					_rt_fall(up, c)
					changed = true
					continue
				if _column_fed(c):
					continue
				for dx in [-1, 1]:
					var side := Vector2i(x + dx, y)
					if not is_cell(side) or box[side.x][side.y] > 0:
						continue
					var src := Vector2i(x + dx, y - 1)
					if is_movable(src) and rt_still(src) and rt_still(side):
						_rt_fall(src, c)
						changed = true
						break
		for x in COLS:
			for sy in spawner_y[x]:
				var s_ := Vector2i(x, sy)
				if not is_empty_slot(s_) or rt_locked(s_):
					continue
				color[x][sy] = palette.pick_random()
				special[x][sy] = Sp.NONE
				if gold_level and randf() < 0.14:
					color[x][sy] = -1
					special[x][sy] = Sp.GOLD
				# Yeni taş her zaman yukarıdan düşerek gelir (sütunun ilk karesi tahtanın ortasında olsa bile).
				var start := cell_pos(s_) - Vector2(0, CELL)
				# Aynı sütunda yukarıdan gelen taşın arkasından, araya boşluk bırakmadan.
				var below = piece_node[x][sy + 1] if sy + 1 < ROWS else null
				if below != null and rt_moving.has(below):
					start.y = minf(start.y, below.position.y - CELL)
				var n := _make_piece_node(s_, start)
				piece_node[x][sy] = n
				rt_moving[n] = {"c": s_, "v": RT_V0, "t0": rt_time}
				changed = true


func _rt_fall(from: Vector2i, to: Vector2i) -> void:
	var n = piece_node[from.x][from.y]
	_move_piece(from, to)
	if n == null:
		return
	if rt_moving.has(n):
		rt_moving[n]["c"] = to
	else:
		rt_moving[n] = {"c": to, "v": RT_V0, "t0": rt_time}
		n.scale = base_scale()


func _rt_move(delta: float) -> void:
	var landed := []
	for n in rt_moving.keys():
		var d: Dictionary = rt_moving[n]
		var c: Vector2i = d["c"]
		if not is_instance_valid(n) or not in_bounds(c) or piece_node[c.x][c.y] != n:
			rt_moving.erase(n)
			continue
		var target := cell_pos(c)
		var v: float = minf(d["v"] + RT_G * delta, RT_VMAX)
		d["v"] = v
		var step: float = v * CELL * delta
		var to: Vector2 = target - n.position
		# Güvenlik: bir taş 2.5 sn'de yerine varamadıysa (bir efekt konumuna dokunduysa) yerine oturtulur.
		if rt_time - float(d.get("t0", rt_time)) > 2.5:
			step = INF
		if to.length() <= step:
			n.position = target
			# Altı boşsa ve dolacaksa düşmeye devam eder (hız korunur).
			var below := c + Vector2i(0, 1)
			if is_empty_slot(below) and not rt_locked(below) and not chain[c.x][c.y]:
				continue
			landed.append([n, v])
			rt_moving.erase(n)
		else:
			n.position += to.normalized() * step
	for l in landed:
		var n: Sprite2D = l[0]
		var b := base_scale()
		var k := clampf(l[1] / RT_VMAX, 0.3, 1.0)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector2(b.x * (1.0 + 0.16 * k), b.y * (1.0 - 0.2 * k)), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "scale", Vector2(b.x * 0.97, b.y * 1.05), 0.08)
		tw.tween_property(n, "scale", b, 0.08)
	if not landed.is_empty():
		rt_dirty = true


## Duran taşlardaki eşleşmeleri temizler (hareket eden ya da kilitli taş içeren grup beklenir).
func _rt_match(preferred: Array) -> bool:
	var groups := find_groups()
	var ok := []
	for g in groups:
		var still := true
		for c in g["cells"]:
			if not rt_still(c):
				still = false
				break
		if still:
			ok.append(g)
	if ok.is_empty():
		return false
	rt_combo += 1
	for g in ok:
		for c in g["cells"]:
			rt_lock_cell(c, CLEAR_TIME + 0.02)
	_rt_job(clear_groups.bind(ok, preferred, rt_combo))
	return true


## Oyuncu hamlesi (gerçek zamanlı): iki sakin taş yer değiştirir.
func rt_swap(a: Vector2i, b: Vector2i) -> void:
	if not is_cell(a) or not is_cell(b):
		return
	if not (rt_still(a) and rt_still(b)) or not is_swappable(a) or not is_swappable(b):
		return
	stop_hint()
	reset_idle()
	rt_combo = 0
	var spa: int = special[a.x][a.y] if is_active_sp(special[a.x][a.y]) else Sp.NONE
	var spb: int = special[b.x][b.y] if is_active_sp(special[b.x][b.y]) else Sp.NONE
	rt_lock_cell(a, SWAP_TIME + 0.05)
	rt_lock_cell(b, SWAP_TIME + 0.05)
	rt_jobs += 1
	if spa != Sp.NONE and spb != Sp.NONE:
		_hide_tutorial_overlay()
		moves_left -= 1
		update_hud()
		await _combo(a, b)
		rt_jobs -= 1
		rt_was_active = true
		return
	_swap_data(a, b)
	var valid := spa != Sp.NONE or spb != Sp.NONE
	if not valid:
		for g in find_groups():
			if a in g["cells"] or b in g["cells"]:
				valid = true
				break
	if not valid:
		# Geçersiz: taşlar gidip geri döner, hamle sayılmaz.
		_swap_data(a, b)
		var na = piece_node[a.x][a.y]
		var nb = piece_node[b.x][b.y]
		var tw := create_tween().set_parallel()
		if na:
			tw.tween_property(na, "position", cell_pos(b), SWAP_TIME * 0.8).set_trans(Tween.TRANS_SINE)
		if nb:
			tw.tween_property(nb, "position", cell_pos(a), SWAP_TIME * 0.8).set_trans(Tween.TRANS_SINE)
		tw.chain()
		if na:
			tw.tween_property(na, "position", cell_pos(a), SWAP_TIME * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if nb:
			tw.tween_property(nb, "position", cell_pos(b), SWAP_TIME * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rt_lock_cell(a, SWAP_TIME * 1.6 + 0.05)
		rt_lock_cell(b, SWAP_TIME * 1.6 + 0.05)
		await _tw_wait(tw, 3.0)
		rt_jobs -= 1
		return
	_hide_tutorial_overlay()
	moves_left -= 1
	update_hud()
	CrashLog.crumb("hamle %s<->%s (kalan %d)" % [a, b, moves_left])
	await _animate_swap(a, b)
	rt_lock[a.x][a.y] = 0.0
	rt_lock[b.x][b.y] = 0.0
	rt_dirty = true
	if spa != Sp.NONE or spb != Sp.NONE:
		var sp_cell := b if spa != Sp.NONE else a
		var other := a if spa != Sp.NONE else b
		var extra := {}
		if special[sp_cell.x][sp_cell.y] == Sp.LANTERN:
			extra["color"] = color[other.x][other.y]
		_trigger_special(sp_cell, extra)
	else:
		_rt_match([a, b])
	rt_jobs -= 1
	rt_was_active = true


func rt_tap(c: Vector2i) -> void:
	if not rt_still(c) or not is_active_sp(special[c.x][c.y]):
		return
	stop_hint()
	reset_idle()
	rt_combo = 0
	_hide_tutorial_overlay()
	moves_left -= 1
	update_hud()
	_trigger_special(c, {})
	rt_was_active = true


## Tahta durulunca: bitiş kontrolü, kilitlenme koruması, öğretici.
func _rt_on_quiet() -> void:
	if rt_combo >= 3:
		show_toast(tr(["COMBO_1", "COMBO_2", "COMBO_3"][mini(rt_combo - 3, 2)]))
	rt_combo = 0
	if game_over or bonus_rt:
		return
	if _all_goals_done() or moves_left <= 0:
		rt_on = false
		busy = true
		await _after_turn()
		return
	if not has_any_move():
		rt_on = false
		busy = true
		await settle([])
		busy = false
		rt_on = true
	reset_idle()
	if test_mode:
		integrity_errors += _verify_board()
	if tut_waiting:
		tut_waiting = false
		next_tutorial_step()


# ================================================================ düşme

func _column_fed(c: Vector2i) -> bool:
	var y := c.y
	while true:
		if y in spawner_y[c.x]:
			return true
		var up := up_of(Vector2i(c.x, y))
		if not is_cell(up) or box[up.x][up.y] > 0 or (has_piece(up) and chain[up.x][up.y]):
			return false
		if is_movable(up):
			return true
		y = up.y
	return false


## Üstteki tahta karesi (aradaki boşluk atlanır); yoksa (-1, -1).
func up_of(c: Vector2i) -> Vector2i:
	if up_cell.is_empty() or not in_bounds(c):
		return Vector2i(c.x, c.y - 1)
	return up_cell[c.x][c.y]


## Düşme: önce mantık (kim nereye), sonra her taş kendi yolunda yerçekimiyle hızlanarak düşer,
## yere değince hafifçe ezilip zıplar. Üstteki taşlar biraz gecikmeyle arkadan gelir.
func apply_gravity() -> void:
	var paths := {}   # node -> [başlangıç adımı, noktalar...]
	var step := 0
	while true:
		var moved := {}
		var moves := []
		var spawned_inplace := false
		for y in range(ROWS - 1, -1, -1):
			for x in COLS:
				var c := Vector2i(x, y)
				if not is_empty_slot(c):
					continue
				var up := up_of(c)
				if is_movable(up) and not moved.has(up):
					_move_piece(up, c)
					moved[c] = true
					moves.append(c)
			for x in COLS:
				var c := Vector2i(x, y)
				if not is_empty_slot(c) or _column_fed(c):
					continue
				for dx in [-1, 1]:
					var src := Vector2i(x + dx, y - 1)
					# İki engelin köşesinden sızma yok: yandaki kare engelse çapraz kayma olmaz.
					var side := Vector2i(x + dx, y)
					if not is_cell(side) or box[side.x][side.y] > 0:
						continue
					if is_movable(src) and not moved.has(src):
						_move_piece(src, c)
						moved[c] = true
						moves.append(c)
						break
		for x in COLS:
			for sy in spawner_y[x]:
				var s_ := Vector2i(x, sy)
				if is_empty_slot(s_) and not moved.has(s_):
					color[x][sy] = palette.pick_random()
					special[x][sy] = Sp.NONE
					if gold_level and randf() < 0.14:
						color[x][sy] = -1
						special[x][sy] = Sp.GOLD
					if true:
						# Tahtanın üstünden, sıraya girerek gelir.
						var above := 1
						for k in paths.keys():
							if is_instance_valid(k) and k.has_meta("col") and k.get_meta("col") == x:
								above += 1
						var pn0 := _make_piece_node(s_, cell_pos(s_) - Vector2(0, CELL * above))
						pn0.set_meta("col", x)
						piece_node[x][sy] = pn0
					else:
						# Boşluğun altındaki kare: taş yerinde belirerek gelir.
						var pn := _make_piece_node(s_, cell_pos(s_))
						pn.scale = Vector2.ZERO
						pn.create_tween().tween_property(pn, "scale", base_scale(), 0.16 if not fast_mode else 0.01).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
						piece_node[x][sy] = pn
						spawned_inplace = true
						continue
					moves.append(s_)
		if moves.is_empty() and not spawned_inplace:
			break
		for c in moves:
			var n: Sprite2D = piece_node[c.x][c.y]
			if n == null:
				continue
			if not paths.has(n):
				paths[n] = [step, n.position]
			paths[n].append(cell_pos(c))
		step += 1
	if paths.is_empty():
		return
	if fast_mode:
		for n in paths.keys():
			n.position = paths[n][-1]
		await _wait(0.016)
		return
	var longest := 0.0
	for nk in paths.keys():
		var n: Sprite2D = nk
		var pts: Array = paths[n].slice(1)
		var delay: float = paths[n][0] * 0.035
		var dist := 0.0
		for i in range(1, pts.size()):
			dist += pts[i - 1].distance_to(pts[i])
		var cells := maxf(dist / CELL, 0.5)
		var dur := 0.13 * sqrt(cells) + 0.05
		longest = maxf(longest, delay + dur + 0.2)
		if n.has_meta("col"):
			n.remove_meta("col")
		var tw := n.create_tween()
		tw.tween_interval(delay)
		tw.tween_method(func(t: float):
			if is_instance_valid(n):
				n.position = _along(pts, t * dist), 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): Sfx.play("oturma", randf_range(0.92, 1.1)))
		var b := base_scale()
		tw.tween_property(n, "scale", Vector2(b.x * 1.14, b.y * 0.82), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "scale", Vector2(b.x * 0.96, b.y * 1.05), 0.08)
		tw.tween_property(n, "scale", b, 0.08)
	await _wait(longest - 0.15)


## Çok parçalı yol üzerinde, baştan d kadar ilerideki nokta.
func _along(pts: Array, d: float) -> Vector2:
	for i in range(1, pts.size()):
		var seg: float = pts[i - 1].distance_to(pts[i])
		if d <= seg or i == pts.size() - 1:
			return pts[i - 1].lerp(pts[i], clampf(d / maxf(seg, 0.001), 0.0, 1.0))
		d -= seg
	return pts[-1]


func _could_fill(c: Vector2i) -> bool:
	if not is_empty_slot(c):
		return false
	if _column_fed(c):
		return true
	for dx in [-1, 1]:
		var side := Vector2i(c.x + dx, c.y)
		if not is_cell(side) or box[side.x][side.y] > 0:
			continue
		if is_movable(Vector2i(c.x + dx, c.y - 1)):
			return true
	return false


func _move_piece(from: Vector2i, to: Vector2i) -> void:
	color[to.x][to.y] = color[from.x][from.y]
	special[to.x][to.y] = special[from.x][from.y]
	piece_node[to.x][to.y] = piece_node[from.x][from.y]
	color[from.x][from.y] = -1
	special[from.x][from.y] = Sp.NONE
	piece_node[from.x][from.y] = null


func shuffle_board(by_booster := false) -> void:
	if not test_mode and not by_booster:
		show_toast(tr("SHUFFLING"), 0.9)
	var cells := []
	var cols := []
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			if is_matchable(c) and not chain[x][y]:
				cells.append(c)
				cols.append(color[x][y])
	if cells.size() < 3:
		return
	var tw := create_tween().set_parallel()
	for c in cells:
		tw.tween_property(piece_node[c.x][c.y], "scale", Vector2.ZERO, 0.18)
	await _tw_wait(tw, 3.0)
	var ok := false
	for attempt in 300:
		cols.shuffle()
		for i in cells.size():
			color[cells[i].x][cells[i].y] = cols[i]
		if find_groups().is_empty() and has_any_move():
			ok = true
			break
	if not ok:
		for c in cells:
			color[c.x][c.y] = palette.pick_random()
	var tw2 := create_tween().set_parallel()
	for c in cells:
		var n: Sprite2D = piece_node[c.x][c.y]
		_style_piece(n, color[c.x][c.y], Sp.NONE)
		n.scale = Vector2.ZERO
		tw2.tween_property(n, "scale", base_scale(), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _tw_wait(tw2, 3.0)
	if not ok and not find_groups().is_empty():
		await settle([])


# ================================================================ hedefler ve bitiş

func goal_hit(key: String, from_global: Vector2, tex: Texture2D) -> void:
	if not goals.has(key):
		return
	if key == "gold":
		goals[key] += 1
	elif goals[key] <= 0:
		return
	else:
		goals[key] -= 1
		if not key in COLOR_KEYS:
			score += _pts(30)
	if fast_mode or not goal_icons.has(key):
		update_hud()
		return
	var icon: Control = goal_icons[key]
	# Aynı anda en fazla birkaç simge uçar; fazlası sayaçtan doğrudan düşer (telefon kasmasın).
	if goal_fly_live >= int(4 + 10 * fxq):
		update_hud()
		return
	goal_fly_live += 1
	var target := icon.get_global_rect().get_center()
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = _scale_for(tex, 0.7)
	s.position = from_global
	s.z_index = 20
	add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "position", target, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "scale", _scale_for(tex, 0.5), 0.45)
	tw.tween_callback(func():
		goal_fly_live -= 1
		s.queue_free()
		update_hud()
		if goals.get(key, 1) <= 0 and key != "gold":
			Sfx.play("hedef_tamam")
		else:
			Sfx.play("hedef_toplama", randf_range(0.97, 1.08))
		_pop(icon))


func _all_goals_done() -> bool:
	if gold_level:
		return false
	for k in goals.keys():
		if goals[k] > 0:
			return false
	return true


func check_end() -> void:
	if game_over:
		return
	if _all_goals_done():
		game_over = true
		clear_resume()
		moves_at_win = moves_left
		if not test_mode:
			await _celebrate()
		await _bonus_round()
		Progress.complete(level_num)
		if not test_mode:
			await _wait(0.3)
			show_end(true)
	elif moves_left <= 0 and gold_level:
		game_over = true
		clear_resume()
		moves_at_win = 0
		Progress.complete(level_num)
		if not test_mode:
			await _wait(0.4)
			show_end(true)
	elif moves_left <= 0:
		if not test_mode:
			game_over = true
			await _wait(0.4)
			_offer_moves()
		else:
			game_over = true


## "Bölüm Tamamlandı!": altın çerçeveli şerit zıplayarak iner, havai fişekler.
func _celebrate() -> void:
	CrashLog.crumb("kutlama")
	Sfx.duck()
	Sfx.play("kazanma")
	var vs := get_viewport_rect().size
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.08, 0.12, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	_hide_combo_text()
	var ban := _banner(tr("LEVEL_DONE"), vs.x - 100.0)
	# Ekranın üst üçte biri
	ban.position = Vector2(50, vs.y * 0.24 - ban.size.y * 0.5)
	root.add_child(ban)
	root.modulate.a = 0.0
	ban.scale = Vector2(0.3, 0.3)
	var tw := root.create_tween().set_parallel()
	tw.tween_property(root, "modulate:a", 1.0, 0.2)
	tw.tween_property(ban, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		_firework(root, Vector2(randf_range(120, vs.x - 120), randf_range(vs.y * 0.12, vs.y * 0.6)), 0.2 * i)
	Settings.vibrate(40)
	await _wait(1.6)
	var out := root.create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.25)
	out.tween_callback(root.queue_free)
	await _wait(0.25)


## Düz başlık şeridi (pencerelerdeki şeridin aynısı), yazı ortada ve sığdırılmış.
func _banner(text: String, w: float) -> Control:
	var ban := UiKit.banner(text, w, 200.0, 88)
	ban.pivot_offset = ban.size * 0.5
	return ban


## Havai fişek: renkli parıltılar dairesel saçılır.
func _firework(parent: Control, at: Vector2, delay: float) -> void:
	# Düğümler patlama anında oluşturulur; hepsi aynı karede yaratılıp takılma yapmasın.
	await get_tree().create_timer(delay + 0.05).timeout
	if not is_instance_valid(parent):
		return
	delay = 0.0
	var cols := [Color("ffd23f"), Color("ff6a3d"), Color("4fc3ff"), Color("b066ff"), Color("6fd44a")]
	var col: Color = cols.pick_random()
	var n := 14
	for i in n:
		var sp := TextureRect.new()
		sp.texture = tex_fx["spark"]
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.size = Vector2(54, 54)
		sp.pivot_offset = sp.size * 0.5
		sp.position = at - sp.size * 0.5
		sp.modulate = Color(col.r, col.g, col.b, 0.0)
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(sp)
		var ang := TAU * i / n
		var dist := randf_range(150, 230)
		var tw := sp.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(sp, "modulate:a", 1.0, 0.01)
		tw.tween_property(sp, "position", sp.position + Vector2(cos(ang), sin(ang)) * dist, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sp, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(sp, "rotation", PI, 0.6)
	var g := TextureRect.new()
	g.texture = tex_fx["glow"]
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.size = Vector2(260, 260)
	g.position = at - g.size * 0.5
	g.modulate = Color(col.r, col.g, col.b, 0.0)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)
	var t2 := g.create_tween()
	t2.tween_interval(delay)
	t2.tween_property(g, "modulate:a", 0.9, 0.06)
	t2.tween_property(g, "modulate:a", 0.0, 0.4)


## Bonus tur: kalan her hamle tahtada bir rokete ya da bombaya dönüşür, sonra hepsi patlar.
## Kalan her hamle ayrıca altın kazandırır. Ekrana dokunmak turu hızlandırır.
func _bonus_round() -> void:
	if moves_left <= 0:
		return
	busy = true
	var skip_lbl: Label
	if not test_mode:
		show_toast(tr("BONUS"), 0.9)
		skip_lbl = UiKit.label(tr("TAP_TO_SKIP"), 46, Color("fff1a8"), 10)
		skip_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		skip_lbl.offset_top = -inset_bottom - 260
		skip_lbl.offset_bottom = -inset_bottom - 190
		hud_root.add_child(skip_lbl)
		var bl := skip_lbl.create_tween().set_loops()
		bl.tween_property(skip_lbl, "modulate:a", 0.4, 0.5)
		bl.tween_property(skip_lbl, "modulate:a", 1.0, 0.5)
		bonus_skipping = true
		await _wait(0.7)
	var src := moves_label.get_global_rect().get_center() - position
	# 1) Hamle sayacı hızla geri sayar; her sayışta Hamle kutusundan kuyruklu yıldız rastgele bir taşa uçar,
	#    değdiği taş özel taşa dönüşür. Aynı anda havada birçok yıldız olur.
	var picked := {}
	var conv := 0
	while moves_left > 0:
		moves_left -= 1
		score += _pts(100)
		update_hud()
		if conv >= BONUS_MAX * 2:
			continue
		var cands := []
		for x in COLS:
			for y in ROWS:
				var cc := Vector2i(x, y)
				if is_matchable(cc) and not chain[x][y] and not picked.has(cc):
					cands.append(cc)
		if cands.is_empty():
			continue
		var c: Vector2i = cands.pick_random()
		picked[c] = true
		conv += 1
		var r := randf()
		var sp := Sp.BOMB if r < 0.3 else (Sp.FIREFLY if r < 0.45 else (Sp.ROCKET_H if randf() < 0.5 else Sp.ROCKET_V))
		if fast_mode:
			special[c.x][c.y] = sp
			color[c.x][c.y] = -1
			_style_piece(piece_node[c.x][c.y], -1, sp)
			continue
		var cc2: Vector2i = c
		var sp2: int = sp
		_fly_comet(src, global_cell_pos(c) - position, func():
			if piece_node[cc2.x][cc2.y] == null or not is_matchable(cc2):
				return
			var tcol: Color = TILE_COLORS[color[cc2.x][cc2.y]]
			special[cc2.x][cc2.y] = sp2
			color[cc2.x][cc2.y] = -1
			_flash(cell_pos(cc2), Color(1, 1, 0.9), 1.4)
			_convert_flip(cc2, sp2, tcol))
		await _wait(0.08)
	if not fast_mode:
		# 2) Hepsi dönüşünce kısa bekleme: tahta özel taşlarla dolu görünür.
		await _wait(0.35 + 0.6)
	var sps := []
	for x in COLS:
		for y in ROWS:
			if is_active_sp(special[x][y]) and not chain[x][y]:
				sps.append(Vector2i(x, y))
	if test_mode:
		for c in sps:
			_trigger_special(c, {})
		await settle([])
	else:
		CrashLog.crumb("bonus: %d özel taş patlıyor" % sps.size())
		# 3) Hepsi aynı anda ateşlenir; her patlamadan altınlar fışkırır, tahta bu sırada dolar.
		bonus_rt = true
		rt_start()
		_shake(12.0)
		for c in sps:
			if is_active_sp(special[c.x][c.y]):
				_bonus_coins(cell_pos(c))
				_trigger_special(c, {})
		await get_tree().process_frame
		while not rt_quiet():
			await get_tree().process_frame
		rt_on = false
		bonus_rt = false
		busy = true
		CrashLog.crumb("bonus bitti")
	bonus_skipping = false
	if skip_lbl:
		skip_lbl.queue_free()
	Engine.time_scale = 1.0 if not test_mode else Engine.time_scale
	busy = false


## Hamle kutusundan tahtaya uçan kuyruklu yıldız (parlak baş + sönen iz). Varınca done çağrılır.
func _fly_comet(from: Vector2, to: Vector2, done: Callable) -> void:
	var head := Sprite2D.new()
	head.texture = tex_fx["glow"]
	head.material = fx_add
	head.modulate = Color(1, 1, 0.92)
	head.scale = Vector2.ONE * CELL * 0.9 / 128.0
	head.position = from
	head.z_index = 20
	add_child(head)
	var star := Sprite2D.new()
	star.texture = tex_dot
	star.material = fx_add
	star.scale = Vector2.ONE * 1.1
	star.show_behind_parent = false
	head.add_child(star)
	var trail := Line2D.new()
	trail.width = CELL * 0.32
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.0))
	curve.add_point(Vector2(1, 1.0))
	trail.width_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 0.95, 0.7, 0.0))
	grad.set_color(1, Color(1, 1, 1, 0.95))
	trail.gradient = grad
	trail.material = fx_add
	trail.z_index = 19
	trail.points = PackedVector2Array([from, from])
	add_child(trail)
	var mid := (from + to) * 0.5 + Vector2(randf_range(-140, 140), -60)
	var hist: Array = [from]
	var tw := head.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(head):
			return
		var q := from.lerp(mid, t).lerp(mid.lerp(to, t), t)
		head.position = q
		star.rotation = t * 8.0
		hist.append(q)
		if hist.size() > 9:
			hist.pop_front()
		trail.points = PackedVector2Array(hist), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		done.call()
		head.queue_free())
	var tt := trail.create_tween()
	tt.tween_interval(0.3)
	tt.tween_property(trail, "modulate:a", 0.0, 0.15)
	tt.tween_callback(trail.queue_free)


## Bonus patlamasında altınlar fışkırır ve hedef kutusuna uçar.
func _bonus_coins(at: Vector2) -> void:
	if fast_mode or goal_row == null:
		return
	var target := goal_row.get_global_rect().get_center() - fx_root.global_position
	for i in 3:
		var cn := Sprite2D.new()
		cn.texture = tex_gold
		cn.scale = _scale_for(tex_gold, 0.5)
		cn.position = at
		cn.z_index = 15
		fx_root.add_child(cn)
		var up := at + Vector2(randf_range(-1.2, 1.2), randf_range(-1.6, -0.6)) * CELL
		var tw := cn.create_tween()
		tw.tween_interval(0.15 + i * 0.05)
		tw.tween_property(cn, "position", up, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(cn, "scale", _scale_for(tex_gold, 0.7), 0.25)
		tw.tween_property(cn, "position", target, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(cn, "scale", _scale_for(tex_gold, 0.35), 0.45)
		tw.tween_callback(cn.queue_free)


# ================================================================ ipucu

func _process(delta: float) -> void:
	_resume_t += delta
	if _resume_t > 0.5:
		_resume_t = 0.0
		_save_resume()
	_update_flyers(delta)
	_update_fxq(delta)
	if rt_on and (not game_over or bonus_rt):
		var t0 := Time.get_ticks_usec()
		_rt_tick(delta)
		var dt := Time.get_ticks_usec() - t0
		tick_max = maxi(tick_max, dt)
		node_max = maxi(node_max, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		if dt > 4000:
			tick_slow += 1
			if test_mode or OS.get_cmdline_user_args().size() > 0:
				print("YAVAS KARE %.1f ms t=%.2f bitti=%s hedef=%s" % [dt / 1000.0, rt_time, game_over, _all_goals_done()])
	if shake_amt > 0.2:
		position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
		shake_amt *= exp(-delta * 14.0)
		if shake_amt <= 0.2:
			position = Vector2.ZERO
	if star_fill and not star_nodes.is_empty():
		var target := float(gold_got if gold_level else score)
		if absf(shown_score - target) > 0.5:
			shown_score = lerpf(shown_score, target, minf(1.0, delta * 6.0))
			_draw_star_bar()
	if busy or game_over or press_cell != INVALID or test_mode or valid.is_empty() or tut_waiting or (rt_on and not rt_quiet()):
		return
	idle_time += delta
	if idle_time > HINT_DELAY and hint_nodes.is_empty():
		show_hint()


func reset_idle() -> void:
	idle_time = 0.0
	stop_hint()


func show_hint() -> void:
	var a := quick_move()
	if a.is_empty():
		return
	var cells := [a["a"]]
	if a.has("b"):
		cells.append(a["b"])
	for c in cells:
		if piece_node[c.x][c.y]:
			hint_nodes.append(piece_node[c.x][c.y])
	if hint_nodes.is_empty():
		return
	var bs := base_scale()
	hint_tween = create_tween().set_loops()
	for i in hint_nodes.size():
		if i == 0:
			hint_tween.tween_property(hint_nodes[i], "scale", bs * 1.13, 0.3)
		else:
			hint_tween.parallel().tween_property(hint_nodes[i], "scale", bs * 1.13, 0.3)
	for i in hint_nodes.size():
		if i == 0:
			hint_tween.tween_property(hint_nodes[i], "scale", bs, 0.3)
		else:
			hint_tween.parallel().tween_property(hint_nodes[i], "scale", bs, 0.3)
	hint_tween.tween_interval(0.5)


func stop_hint() -> void:
	if hint_tween:
		hint_tween.kill()
		hint_tween = null
	for s in hint_nodes:
		if is_instance_valid(s):
			s.scale = base_scale()
	hint_nodes.clear()


# ================================================================ öğretici

func _tut_step() -> Dictionary:
	if tut_index >= 0 and tut_index < tut_steps.size():
		return tut_steps[tut_index]
	return {}


func next_tutorial_step() -> void:
	tut_index += 1
	if tut_index >= tut_steps.size():
		tut_waiting = false
		_hide_tutorial()
		return
	var st := _tut_step()
	tut_waiting = true
	bubble.visible = true
	menu_btn.visible = false
	booster_slots.visible = false
	var txt: String = tr(st.get("text", ""))
	if st.get("swap") == null and st.get("tap") == null:
		txt += "\n[dokun]"
	bubble_label.text = txt.replace("\n[dokun]", "\n" + tr("TAP_TO_CONTINUE"))
	var cells := []
	if st.get("swap") != null:
		for p in st["swap"]:
			cells.append(Vector2i(p[0], p[1]))
	elif st.get("tap") != null:
		cells.append(Vector2i(st["tap"][0], st["tap"][1]))
	elif st.get("cells") != null:
		for p in st["cells"]:
			cells.append(Vector2i(p[0], p[1]))
	_show_dim(cells)
	_show_hand(cells, st.get("swap") != null)


func _tut_allows_swap(a: Vector2i, b: Vector2i) -> bool:
	var st := _tut_step()
	if st.get("swap") == null:
		return false
	var p := Vector2i(st["swap"][0][0], st["swap"][0][1])
	var q := Vector2i(st["swap"][1][0], st["swap"][1][1])
	return (a == p and b == q) or (a == q and b == p)


func _tut_allows_tap(c: Vector2i) -> bool:
	var st := _tut_step()
	return st.get("tap") != null and c == Vector2i(st["tap"][0], st["tap"][1])


func _tut_allows_cell(c: Vector2i) -> bool:
	var st := _tut_step()
	if st.get("swap") != null:
		for p in st["swap"]:
			if c == Vector2i(p[0], p[1]):
				return true
	return false


func _show_dim(cells: Array) -> void:
	var vs := get_viewport_rect().size
	var r := Rect2(board_origin, Vector2.ZERO)
	if cells.is_empty():
		for d in dim_rects:
			d.visible = false
		return
	var first := true
	for c in cells:
		var cr := Rect2(global_cell_pos(c) - Vector2(CELL, CELL) * 0.5, Vector2(CELL, CELL))
		r = cr if first else r.merge(cr)
		first = false
	r = r.grow(6)
	var parts := [
		Rect2(0, 0, vs.x, r.position.y),
		Rect2(0, r.end.y, vs.x, vs.y - r.end.y),
		Rect2(0, r.position.y, r.position.x, r.size.y),
		Rect2(r.end.x, r.position.y, vs.x - r.end.x, r.size.y)]
	for i in 4:
		dim_rects[i].position = parts[i].position
		dim_rects[i].size = parts[i].size
		dim_rects[i].visible = true


func _show_hand(cells: Array, is_swap: bool) -> void:
	if hand_tween:
		hand_tween.kill()
	if cells.is_empty():
		hand.visible = false
		return
	hand.visible = true
	var p0 := global_cell_pos(cells[0])
	hand.position = p0
	hand.modulate.a = 1.0
	hand_tween = create_tween().set_loops()
	if is_swap and cells.size() > 1:
		var p1 := global_cell_pos(cells[1])
		hand_tween.tween_property(hand, "position", p1, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		hand_tween.tween_interval(0.25)
		hand_tween.tween_property(hand, "modulate:a", 0.0, 0.15)
		hand_tween.tween_callback(func(): hand.position = p0)
		hand_tween.tween_property(hand, "modulate:a", 1.0, 0.15)
	else:
		hand_tween.tween_property(hand, "scale", Vector2(0.6, 0.6), 0.35)
		hand_tween.tween_property(hand, "scale", Vector2(0.8, 0.8), 0.35)


func _hide_tutorial_overlay() -> void:
	for d in dim_rects:
		d.visible = false
	if hand_tween:
		hand_tween.kill()
		hand_tween = null
	hand.visible = false


func _hide_tutorial() -> void:
	_hide_tutorial_overlay()
	if bubble:
		bubble.visible = false
	if menu_btn:
		menu_btn.visible = true
		booster_slots.visible = true


# ================================================================ efektler

func spawn_burst(at: Vector2, col: Color, amount := 12) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.amount = amount
	p.explosiveness = 1.0
	p.lifetime = 0.5
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0, 900)
	p.texture = tex_fx["shard"]
	p.scale_amount_min = 0.14
	p.scale_amount_max = 0.26
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	var fade := Gradient.new()
	fade.set_color(0, col.lightened(0.3))
	fade.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = fade
	fx_root.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	_flash(at, col, 0.9)


## Taş patlaması: hafif. Kendi kırıntıları fırlar, küçük yıldız parıltısı.
func _fx_tile_pop(at: Vector2, col: int, tc: Color) -> void:
	var ck: String = COLOR_KEYS[col]
	_debris(at, [ck + "_1", ck + "_2", ck + "_3", ck + "_4"], 5, 0.24, Vector2(1.4, 3.0), 0.6, CLEAR_TIME * 0.35)
	if debris_live < 110:
		_dots_burst(at, tc, 3, 0.55, 0.12)
	_flash(at, tc, 0.8)


## Kırık parça yağmuru: resimli parçalar yukarı fırlar, dönerek düşer, tahta dışına taşabilir.
## Çok parça varken (büyük birleşimler) sayıyı azaltır, telefon kasmasın.
func _debris(at: Vector2, names: Array, count: int, size_cells: float, speed: Vector2, life: float, delay := 0.0, any_dir := false) -> void:
	if fast_mode:
		return
	var cap := 160.0 * fxq
	if debris_live > cap or not _fx_ok(count):
		return
	elif debris_live > cap * 0.7:
		count = mini(count, 1)
	elif debris_live > cap * 0.45:
		count = maxi(1, count / 2)
	elif fxq < 0.8:
		count = maxi(1, int(count * fxq))
	var order := names.duplicate()
	order.shuffle()
	for i in count:
		var t: Texture2D = tex_db[order[i % order.size()]]
		var s_ := Sprite2D.new()
		s_.texture = t
		var k := CELL * size_cells * randf_range(0.8, 1.2) / float(maxi(t.get_width(), t.get_height()))
		s_.scale = Vector2(k, k)
		s_.flip_h = randf() < 0.5
		s_.position = at + Vector2(randf_range(-0.22, 0.22), randf_range(-0.22, 0.22)) * CELL
		s_.rotation = randf() * TAU
		s_.z_index = 7
		fx_root.add_child(s_)
		debris_live += 1
		s_.tree_exiting.connect(func(): debris_live -= 1)
		var ang := randf() * TAU if any_dir else randf_range(-PI * 0.92, -PI * 0.08)
		_fly_gravity(s_, Vector2(cos(ang), sin(ang)) * CELL * randf_range(speed.x, speed.y), life, delay)


## Toz bulutu: yerinde büyüyerek söner.
func _dust(at: Vector2, n: int, col: Color, size_cells := 0.7) -> void:
	if fast_mode or not _fx_ok(n):
		return
	for i in n:
		var d := Sprite2D.new()
		d.texture = tex_db["toz"]
		d.modulate = col
		d.position = at + Vector2(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25)) * CELL
		d.rotation = randf_range(-0.4, 0.4)
		d.z_index = 6
		var k := CELL * size_cells * randf_range(0.75, 1.1) / 128.0
		d.scale = Vector2(k, k) * 0.5
		fx_root.add_child(d)
		var tw := d.create_tween().set_parallel()
		tw.tween_property(d, "scale", Vector2(k, k) * 1.5, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(d, "position:y", d.position.y - CELL * 0.25, 0.5)
		tw.tween_property(d, "modulate:a", 0.0, 0.5).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(d.queue_free)


## Kısa parlama (yumuşak ışık topu).
func _flash(at: Vector2, col: Color, cells: float) -> void:
	if fast_mode or not _fx_ok():
		return
	# Büyük ışıklar ekranın tamamını boyar (telefonda en pahalı iş): boyut sınırlanır.
	cells = minf(cells, 2.0 + 2.5 * fxq)
	var g := Sprite2D.new()
	g.texture = tex_fx["glow"]
	g.material = fx_add
	g.position = at
	g.modulate = Color(col.lightened(0.4), 0.7)
	var sc := CELL * cells / 128.0
	g.scale = Vector2(sc, sc) * 0.5
	g.z_index = 4
	fx_root.add_child(g)
	var tw := g.create_tween().set_parallel()
	tw.tween_property(g, "scale", Vector2(sc, sc) * 1.4, 0.22)
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(g.queue_free)


## Sis dağılırken lavanta duman topakları.
func _fx_puffs(at: Vector2) -> void:
	_dust(at, 3, Color(0.86, 0.8, 1.0, 0.9), 0.6)


## Ekran sarsıntısı (tahta ve efektler birlikte titrer).
func _shake(power: float) -> void:
	if fast_mode:
		return
	# Sarsıntılar üst üste binmez; en güçlüsü geçerli olur, yumuşakça söner.
	if power > shake_amt:
		shake_amt = minf(power, 14.0)
		Settings.vibrate(int(power * 4))


## Çekiç: hedefin üstünde kalkar, geriye gerilir, hızla iner; çarpınca kalkıp söner.
func _fx_hammer(c: Vector2i) -> void:
	if fast_mode:
		return
	Sfx.play_hit("cekic", 0.29)
	var t: Texture2D = load(GB_TEX["cekic"])
	var h := Sprite2D.new()
	h.texture = t
	h.flip_h = true
	var k := CELL * 1.7 / float(t.get_height())
	h.scale = Vector2(k, k)
	# Dönme noktası sapın ucunda (sağ alt).
	h.offset = Vector2(-t.get_width() * 0.32, -t.get_height() * 0.32)
	var grip := cell_pos(c) + Vector2(CELL * 0.8, CELL * 0.55)
	h.position = grip
	h.rotation = 0.55
	h.modulate.a = 0.0
	h.z_index = 12
	fx_root.add_child(h)
	var tw := h.create_tween()
	tw.tween_property(h, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(h, "rotation", 0.95, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "rotation", -0.32, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _tw_wait(tw, 3.0)
	_dust(cell_pos(c), 2, Color(1, 0.97, 0.9, 0.9), 0.8)
	for i in 4:
		_spark_at(cell_pos(c) + Vector2.from_angle(randf() * TAU) * CELL * 0.4, Color(1.0, 0.9, 0.5))
	var out := h.create_tween()
	out.tween_property(h, "rotation", 0.25, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	out.tween_property(h, "modulate:a", 0.0, 0.2)
	out.tween_callback(h.queue_free)


## Zıpkın: tahtanın solundan fırlar, satırı soldan sağa geçer, arkasında ip uzar; geçtiği taşlar kırılır.
func _fx_harpoon(row: int) -> void:
	var step := 0.055
	var t: Texture2D = load(GB_TEX["zipkin"])
	var hs: Sprite2D = null
	var rope: Line2D = null
	if not fast_mode:
		Sfx.play("zipkin")
		hs = Sprite2D.new()
		hs.texture = t
		var k := CELL * 1.9 / float(t.get_width())
		hs.scale = Vector2(k, k)
		hs.z_index = 12
		var y := cell_pos(Vector2i(0, row)).y
		var x0 := cell_pos(Vector2i(0, row)).x - CELL * 1.6
		var x1 := cell_pos(Vector2i(COLS - 1, row)).x + CELL * 2.6
		hs.position = Vector2(x0, y)
		fx_root.add_child(hs)
		rope = Line2D.new()
		rope.width = CELL * 0.07
		rope.default_color = Color("b07a3a")
		rope.points = PackedVector2Array([Vector2(x0 - CELL * 3.0, y), Vector2(x0, y)])
		rope.z_index = 11
		fx_root.add_child(rope)
		var dur := (x1 - x0) / CELL * step
		var tw := hs.create_tween()
		tw.tween_method(func(xx: float):
			if is_instance_valid(hs):
				hs.position.x = xx
				rope.set_point_position(1, Vector2(xx - CELL * 0.6, y)), x0, x1, dur)
		tw.tween_property(hs, "modulate:a", 0.0, 0.15)
		tw.parallel().tween_property(rope, "modulate:a", 0.0, 0.15)
		tw.tween_callback(func():
			hs.queue_free()
			rope.queue_free())
		_shake(5.0)
		await _wait(step * 2.2)
	for x in COLS:
		var cc := Vector2i(x, row)
		if in_bounds(cc):
			if not fast_mode:
				_spark_at(cell_pos(cc), Color(1.0, 0.9, 0.6))
			hit_cell(cc)
		if not fast_mode:
			await _wait(step)
	if not fast_mode:
		await _wait(0.15)


## Çapa: tahtanın üstünden zincirle iner, sütunu yukarıdan aşağı geçer; dipte yere çarpar.
func _fx_anchor(col: int) -> void:
	var step := 0.055
	var t: Texture2D = load(GB_TEX["capa"])
	var an: Sprite2D = null
	var chain_l: Line2D = null
	if not fast_mode:
		Sfx.play("capa")
		an = Sprite2D.new()
		an.texture = t
		var k := CELL * 1.8 / float(t.get_height())
		an.scale = Vector2(k, k)
		an.z_index = 12
		var x := cell_pos(Vector2i(col, 0)).x
		var y0 := cell_pos(Vector2i(col, 0)).y - CELL * 1.4
		var y1 := cell_pos(Vector2i(col, ROWS - 1)).y
		an.position = Vector2(x, y0)
		fx_root.add_child(an)
		chain_l = Line2D.new()
		chain_l.width = CELL * 0.08
		chain_l.default_color = Color("8f7a5a")
		chain_l.points = PackedVector2Array([Vector2(x, y0 - CELL * 4.0), Vector2(x, y0)])
		chain_l.z_index = 11
		fx_root.add_child(chain_l)
		var dur := (y1 - y0) / CELL * step
		var tw := an.create_tween()
		tw.tween_method(func(yy: float):
			if is_instance_valid(an):
				an.position.y = yy
				an.rotation = sin(yy * 0.03) * 0.08
				chain_l.set_point_position(1, Vector2(x, yy - CELL * 0.6)), y0, y1, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			_shake(9.0)
			_dust(Vector2(x, y1 + CELL * 0.3), 2, Color(1, 0.97, 0.9, 0.9), 0.9))
		tw.tween_property(an, "position:y", y1 - CELL * 0.3, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(an, "modulate:a", 0.0, 0.2)
		tw.parallel().tween_property(chain_l, "modulate:a", 0.0, 0.2)
		tw.tween_callback(func():
			an.queue_free()
			chain_l.queue_free())
		await _wait(step * 1.4)
	for y in ROWS:
		var cc := Vector2i(col, y)
		if in_bounds(cc):
			hit_cell(cc)
		if not fast_mode:
			await _wait(step * (1.0 - 0.3 * float(y) / ROWS))
	if not fast_mode:
		await _wait(0.15)


## Sihirli Zar: tahtanın ortasında belirir, zıplayıp yuvarlanır, parlayarak söner (ardından taşlar karışır).
func _fx_dice() -> void:
	if fast_mode:
		return
	Sfx.play("zar")
	var t: Texture2D = load(GB_TEX["zar"])
	var d := Sprite2D.new()
	d.texture = t
	var k := CELL * 2.2 / float(t.get_height())
	d.scale = Vector2.ZERO
	var center := (cell_pos(Vector2i(0, 0)) + cell_pos(Vector2i(COLS - 1, ROWS - 1))) * 0.5
	d.position = center + Vector2(-CELL * 2.0, CELL * 1.0)
	d.z_index = 12
	fx_root.add_child(d)
	var tw := d.create_tween()
	tw.tween_property(d, "scale", Vector2(k, k), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 3:
		var tx := d.position.x + CELL * (1.0 + i * 0.35) * (1.0 if i < 2 else 0.4)
		tw.tween_property(d, "position", Vector2(tx, center.y - CELL * (1.4 - i * 0.4)), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(d, "rotation", d.rotation + PI * (i + 1) * 0.5, 0.28)
		tw.tween_property(d, "position:y", center.y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			_shake(4.0)
			d.flip_h = not d.flip_h)
	tw.tween_property(d, "rotation", 0.0, 0.12)
	tw.tween_callback(func(): _flash(center, Color(0.85, 0.7, 1.0), 4.0))
	tw.tween_property(d, "scale", Vector2(k, k) * 1.3, 0.1)
	tw.parallel().tween_property(d, "modulate:a", 0.0, 0.18)
	tw.tween_callback(d.queue_free)
	await _tw_wait(tw, 3.0)


## Kavanoz kırılınca cam kırıkları saçılır, parlar.
func _fx_shatter(at: Vector2) -> void:
	# Antik vazo: toprak (terakota) parçaları ve toz
	_debris(at, ["vazo_k1", "vazo_k2", "vazo_k3", "vazo_k4"], 6, 0.42, Vector2(2.0, 3.8), 0.9)
	_dust(at, 2, Color(0.92, 0.72, 0.55, 0.9), 0.8)
	_flash(at, Color(1.0, 0.85, 0.6), 1.6)


## Sandık kırılınca: toz patlaması, büyük tahta parçaları fırlar, dönerek düşer, kıymıklar.
func _fx_chunks(at: Vector2, _cols: Array) -> void:
	_flash(at, Color(1, 0.95, 0.8), 1.6)
	_dust(at, 2, Color(1, 0.97, 0.9, 0.95), 0.9)
	_debris(at, ["tahta_kose1", "tahta_kose2", "tahta_kose3", "tahta_uzun", "tahta_orta", "tahta_kisa"], 5, 0.52, Vector2(2.2, 4.4), 1.0)
	_debris(at, ["kiymik1", "kiymik2"], 2, 0.26, Vector2(2.0, 3.6), 0.8)


## Yerçekimiyle uçan parça: önce fırlar, sonra düşer ve söner.
func _fly_gravity(s: Node2D, v: Vector2, life: float, delay := 0.0) -> void:
	if delay > 0.0:
		s.visible = false
	flyers.append({"n": s, "p0": s.position, "v": v, "life": life, "t": -delay, "spin": randf_range(-8.0, 8.0)})


func _update_flyers(delta: float) -> void:
	if flyers.is_empty():
		return
	var g := CELL * 14.0
	var keep: Array = []
	for f in flyers:
		var n = f["n"]
		if not is_instance_valid(n):
			continue
		f["t"] += delta
		var t: float = f["t"]
		if t < 0.0:
			keep.append(f)
			continue
		var life: float = f["life"]
		if t >= life:
			n.queue_free()
			continue
		n.visible = true
		n.position = f["p0"] + f["v"] * t + Vector2(0, 0.5 * g * t * t)
		n.rotation += f["spin"] * delta
		n.modulate.a = clampf((life - t) / (life * 0.35), 0.0, 1.0)
		keep.append(f)
	flyers = keep


## Efekt bütçesi: ekranda çok efekt varsa ya da telefon yavaşladıysa süs efektleri atlanır.
func _fx_ok(cost := 1) -> bool:
	return fx_root.get_child_count() + cost < int(240.0 * fxq)


func _update_fxq(delta: float) -> void:
	fps_t += delta / maxf(Engine.time_scale, 0.01)
	fps_frames += 1
	if fps_t < 0.5:
		return
	var fps := fps_frames / fps_t
	fps_t = 0.0
	fps_frames = 0
	var old := fxq
	if fps < 45.0:
		fxq = maxf(0.3, fxq - (0.2 if fps < 35.0 else 0.1))
	elif fps > 56.0:
		fxq = minf(1.0, fxq + 0.05)
	if fxq < old - 0.05:
		CrashLog.crumb("fps %d: efektler azaltildi (%.1f)" % [int(fps), fxq])


## Roket: önce yerinde titreyip parlar (ateşleme), sonra iki koniye ayrılır; koniler zıt yönlere uçar,
## arkalarında satır boyunca kalan kalın parlak iz bırakır. Hız, karelerin kırılma hızıyla aynı.
func _fx_rocket(c: Vector2i, horiz: bool, big := 1.0, silent := false) -> void:
	if fast_mode:
		return
	if not silent:
		Sfx.play_hit("roket", ROCKET_IGNITE)
	var tex: Texture2D = tex_sp[Sp.ROCKET_H]
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var origin := cell_pos(c)
	var n := COLS if horiz else ROWS
	var dist := CELL * (n + 3)
	var dur := ROCKET_STEP * (n + 3)
	var rot := 0.0 if horiz else PI * 0.5
	var b := base_scale() * 1.1 * big
	# Ateşleme: titreme + büyüme + parlama
	var body := Sprite2D.new()
	body.texture = tex
	body.rotation = rot
	body.scale = b
	body.position = origin
	body.z_index = 9
	fx_root.add_child(body)
	var glow := Sprite2D.new()
	glow.texture = tex_fx["glow"]
	glow.material = fx_add
	glow.modulate = Color(1.0, 0.75, 0.35, 0.0)
	glow.position = origin
	glow.scale = Vector2.ONE * CELL * 2.2 * big / 128.0
	glow.z_index = 8
	fx_root.add_child(glow)
	var ig := glow.create_tween().set_parallel()
	ig.tween_method(func(t: float):
		if is_instance_valid(body):
			body.position = origin + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * CELL * 0.05 * t
			body.scale = b * (1.0 + 0.22 * t), 0.0, 1.0, ROCKET_IGNITE)
	ig.tween_property(glow, "modulate:a", 0.95, ROCKET_IGNITE)
	ig.chain().tween_callback(func():
		body.queue_free()
		_flash(origin, Color(1.0, 0.85, 0.5), 2.0 * big)
		_debris(origin, ["roket_halka1", "roket_halka2"], 2, 0.4 * big, Vector2(1.6, 2.6), 0.7, 0.0, true)
		_debris(origin, ["alev1", "alev2"], 2, 0.3 * big, Vector2(1.0, 2.0), 0.4, 0.0, true))
	ig.chain().tween_property(glow, "modulate:a", 0.0, 0.25)
	ig.chain().tween_callback(glow.queue_free)
	for dir in [-1, 1]:
		var v := Vector2(dir, 0) if horiz else Vector2(0, dir)
		var half := Sprite2D.new()
		half.texture = tex
		half.region_enabled = true
		half.region_rect = Rect2(0, 0, w * 0.5, h) if dir < 0 else Rect2(w * 0.5, 0, w * 0.5, h)
		half.scale = b * 1.2
		half.rotation = rot
		half.position = origin + v * CELL * 0.2
		half.z_index = 9
		half.visible = false
		fx_root.add_child(half)
		var fire := Sprite2D.new()
		fire.texture = tex_fx["glow"]
		fire.material = fx_add
		fire.modulate = Color(1.0, 0.6, 0.15, 0.95)
		fire.scale = Vector2(1.4, 0.8) * CELL * 0.9 * big / 128.0
		fire.rotation = rot
		fire.z_index = 8
		fire.visible = false
		fx_root.add_child(fire)
		var lines := []
		for li in 2:
			var trail := Line2D.new()
			trail.width = CELL * (0.95 if li == 0 else 0.36) * big
			var curve := Curve.new()
			curve.add_point(Vector2(0, 0.35))
			curve.add_point(Vector2(0.85, 1.0))
			curve.add_point(Vector2(1, 0.7))
			trail.width_curve = curve
			var grad := Gradient.new()
			if li == 0:
				grad.set_color(0, Color(1.0, 0.35, 0.05, 0.25))
				grad.set_color(1, Color(1.0, 0.75, 0.25, 0.85))
			else:
				grad.set_color(0, Color(1.0, 0.85, 0.5, 0.5))
				grad.set_color(1, Color(1.0, 1.0, 0.92, 1.0))
			trail.gradient = grad
			trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
			trail.end_cap_mode = Line2D.LINE_CAP_ROUND
			trail.points = PackedVector2Array([origin, origin])
			trail.material = fx_add
			trail.z_index = 7
			fx_root.add_child(trail)
			lines.append(trail)
		var p0 := half.position
		var last := [0.0]
		var tw := half.create_tween()
		tw.tween_interval(ROCKET_IGNITE)
		tw.tween_callback(func():
			half.visible = true
			fire.visible = true)
		tw.tween_method(func(t: float):
			if not is_instance_valid(half):
				return
			var pos := p0 + v * dist * t
			half.position = pos
			fire.position = pos - v * CELL * 0.42 * big
			fire.scale.x = CELL * 0.9 * big / 128.0 * randf_range(1.2, 1.7)
			for ln in lines:
				ln.points = PackedVector2Array([origin, pos])
			if t - last[0] > 0.06:
				last[0] = t
				_spark_at(pos - v * CELL * 0.5, Color(1.0, 0.8, 0.35))
				_spark_at(pos - v * CELL * 0.8 + v.orthogonal() * CELL * randf_range(-0.3, 0.3), Color(1.0, 0.95, 0.7)), 0.0, 1.0, dur)
		tw.tween_callback(func():
			half.queue_free()
			fire.queue_free())
		for ln in lines:
			var tt: Tween = ln.create_tween()
			tt.tween_interval(ROCKET_IGNITE + dur * 0.8)
			tt.tween_property(ln, "modulate:a", 0.0, 0.3)
			tt.parallel().tween_property(ln, "width", ln.width * 0.3, 0.3)
			tt.tween_callback(ln.queue_free)


## Bomba: beyaz parlama, genişleyen şok halkası, ekran sarsıntısı ve saçılan kıvılcımlar.
func _fx_bomb(c: Vector2i, radius_cells: float) -> void:
	if fast_mode:
		return
	Sfx.play("bomba" if radius_cells < 3.0 else "dev_bomba")
	var at := cell_pos(c)
	_flash(at, Color(1, 0.95, 0.75), radius_cells * 2.6)
	_debris(at, ["bomba_kabuk1", "bomba_kabuk2", "bomba_kabuk3", "bomba_kabuk4", "bomba_yildiz", "bomba_fitil"], 6, 0.5, Vector2(2.6, 4.6), 0.9, 0.0, true)
	_dust(at, 2, Color(1, 0.95, 0.85, 0.8), radius_cells * 0.6)
	_shake(5.0 + radius_cells * 3.0)
	# Aynı anda çok bomba patlıyorsa halka/kıvılcım atlanır: ekran beyaza boğulmasın, telefon kasmasın.
	if not _fx_ok(14):
		return
	for i in 2:
		var r := Sprite2D.new()
		r.texture = tex_fx["ring"]
		r.material = fx_add
		r.position = at
		r.scale = Vector2(0.15, 0.15)
		r.modulate = Color(1, 0.9, 0.55) if i == 0 else Color(1, 1, 1, 0.8)
		r.z_index = 7
		fx_root.add_child(r)
		var target := CELL * radius_cells * 2.4 / 128.0 * (1.0 if i == 0 else 0.7)
		var tw := r.create_tween().set_parallel()
		tw.tween_interval(0.06 * i)
		tw.tween_property(r, "scale", Vector2(target, target), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "modulate:a", 0.0, 0.34).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(r.queue_free)
	for i in int(10 * fxq):
		var sp := Sprite2D.new()
		sp.texture = tex_dot
		sp.material = fx_add
		sp.position = at
		sp.modulate = Color(1, 0.85, 0.4)
		var k := CELL * randf_range(0.22, 0.36) / 64.0
		sp.scale = Vector2(k, k)
		sp.z_index = 8
		fx_root.add_child(sp)
		var ang := TAU * i / 10.0 + randf_range(-0.2, 0.2)
		var tw2 := sp.create_tween().set_parallel()
		tw2.tween_property(sp, "position", at + Vector2(cos(ang), sin(ang)) * CELL * radius_cells * randf_range(0.8, 1.2), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.tween_property(sp, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
		tw2.tween_property(sp, "rotation", PI, 0.35)
		tw2.chain().tween_callback(sp.queue_free)


func _fx_ring(c: Vector2i, radius_cells: float) -> void:
	if fast_mode:
		return
	var s := Sprite2D.new()
	s.texture = tex_fx["ring"]
	s.position = cell_pos(c)
	s.scale = Vector2(0.2, 0.2)
	s.modulate = Color(1, 0.9, 0.6)
	s.z_index = 5
	fx_root.add_child(s)
	_flash(cell_pos(c), Color(1, 0.95, 0.8), radius_cells * 2.2)
	if radius_cells >= 2.0:
		_shake(4.0 + radius_cells * 3.0)
	var target := CELL * radius_cells * 2.0 / 128.0 * 1.3
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2(target, target), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(s.queue_free)
	spawn_burst(cell_pos(c), Color("ffd27a"), 24)


## Küre ışını: küreden ince çıkıp hedefe doğru kalınlaşan, ortası beyaz kenarı turkuaz, elektrik gibi titreyen
## parlak şerit. Uzayarak hedefe "atılır"; ucunda ışık topu, hedefte yıldız patlaması + halka + altın kıvılcımlar.
## Bir süre yelpaze gibi açık kalır, sonra söner.
func _fx_beam(from: Vector2i, to: Vector2i, _stagger := true, hold := 0.45) -> void:
	if fast_mode:
		return
	var a := cell_pos(from)
	var b := cell_pos(to)
	var lines := []
	for li in 2:
		var l := Line2D.new()
		l.points = PackedVector2Array([a, a])
		l.width = CELL * (0.46 if li == 0 else 0.16)
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.25))
		curve.add_point(Vector2(0.8, 1.0))
		curve.add_point(Vector2(1, 0.75))
		l.width_curve = curve
		var grad := Gradient.new()
		if li == 0:
			grad.set_color(0, Color(0.4, 0.85, 1.0, 0.35))
			grad.set_color(1, Color(0.45, 0.95, 1.0, 0.8))
		else:
			grad.set_color(0, Color(0.9, 1.0, 1.0, 0.7))
			grad.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
		l.gradient = grad
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.material = fx_add
		l.z_index = 8
		fx_root.add_child(l)
		lines.append(l)
	var tip := Sprite2D.new()
	tip.texture = tex_fx["glow"]
	tip.material = fx_add
	tip.modulate = Color(0.85, 1.0, 1.0)
	tip.scale = Vector2.ONE * CELL * 1.0 / 128.0
	tip.position = a
	tip.z_index = 9
	fx_root.add_child(tip)
	var w0: float = lines[0].width
	var w1: float = lines[1].width
	var tw := tip.create_tween()
	tw.tween_method(func(t: float):
		var p := a.lerp(b, t)
		for l in lines:
			l.set_point_position(1, p)
		tip.position = p, 0.0, 1.0, 0.07).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _beam_hit(b))
	# Titreşen kalınlık (elektrik gibi)
	tw.tween_method(func(_t: float):
		if is_instance_valid(lines[0]):
			var f := randf_range(0.7, 1.15)
			lines[0].width = w0 * f
			lines[1].width = w1 * randf_range(0.8, 1.2)
			tip.scale = Vector2.ONE * CELL * randf_range(0.7, 0.95) / 128.0, 0.0, 1.0, hold)
	tw.tween_method(func(t: float):
		if is_instance_valid(lines[0]):
			for l in lines:
				l.modulate.a = 1.0 - t
			lines[0].width = w0 * (1.0 - t * 0.7)
			tip.modulate.a = 1.0 - t, 0.0, 1.0, 0.2)
	tw.tween_callback(func():
		for l in lines:
			l.queue_free()
		tip.queue_free())


## Işının değdiği an: beyaz parlama, turkuaz halka, hedef taşın renginde ışık noktaları.
func _beam_hit(at: Vector2) -> void:
	var c := Vector2i(int(floor(at.x / CELL)), int(floor(at.y / CELL)))
	var col := Color(0.6, 0.95, 1.0)
	if in_bounds(c) and color[c.x][c.y] >= 0:
		col = TILE_COLORS[color[c.x][c.y]]
	_flash(at, Color(1, 1, 1), 1.2)
	_ring_at(at, Color(0.55, 0.95, 1.0, 0.95), 1.4, 0.28)
	_dots_burst(at, col, 5, 0.6, 0.14)


## Kürenin ışın atarken kalan parlak hâli: büyür, ışık saçar, döner. Döndürülen düğüm iş bitince söndürülür.
func _globe_orb(c: Vector2i, power := 1.0) -> Node2D:
	var root := Node2D.new()
	root.position = cell_pos(c)
	root.z_index = 9
	fx_root.add_child(root)
	if fast_mode:
		return root
	Sfx.play("kure")
	var halo := Sprite2D.new()
	halo.texture = tex_fx["glow"]
	halo.material = fx_add
	halo.modulate = Color(1.0, 0.95, 0.75, 0.9)
	halo.scale = Vector2.ONE * CELL * 2.6 * power / 128.0
	root.add_child(halo)
	var rays := Sprite2D.new()
	rays.texture = tex_fx["spark"]
	rays.material = fx_add
	rays.modulate = Color(1, 1, 0.9, 0.85)
	rays.scale = Vector2.ONE * CELL * 2.2 * power / 128.0
	root.add_child(rays)
	var g := Sprite2D.new()
	g.texture = tex_sp[Sp.LANTERN]
	g.scale = base_scale()
	root.add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "scale", base_scale() * 1.45 * power, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Gökkuşağı hâle: rengi döner; küre titrer.
	var hue := halo.create_tween().set_loops()
	hue.tween_method(func(h: float):
		if is_instance_valid(halo):
			halo.self_modulate = Color.from_hsv(h, 0.45, 1.0)
		if is_instance_valid(g):
			g.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * CELL * 0.04, 0.0, 1.0, 0.8)
	var spin := rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 1.2).from(0.0)
	var pulse := halo.create_tween().set_loops()
	pulse.tween_property(halo, "modulate:a", 0.55, 0.18)
	pulse.tween_property(halo, "modulate:a", 0.95, 0.18)
	return root


## Küre işini bitirince: beyaz patlama, halka; düğüm söner.
func _globe_blast(orb: Node2D, power := 1.0) -> void:
	if not is_instance_valid(orb):
		return
	if fast_mode:
		orb.queue_free()
		return
	var at := orb.position
	_flash(at, Color(1, 1, 1), 4.0 * power)
	_debris(at, ["kure_kirmizi", "kure_mavi", "kure_yesil", "kure_sari", "kure_mor", "kure_turuncu", "kure_bant1", "kure_bant2"], 8, 0.36, Vector2(2.4, 4.4), 0.95, 0.0, true)
	var r := Sprite2D.new()
	r.texture = tex_fx["ring"]
	r.material = fx_add
	r.position = at
	r.scale = Vector2(0.3, 0.3)
	r.z_index = 9
	fx_root.add_child(r)
	var target := CELL * 3.5 * power / 128.0
	var tw := r.create_tween().set_parallel()
	tw.tween_property(r, "scale", Vector2(target, target), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(r.queue_free)
	var to := orb.create_tween().set_parallel()
	to.tween_property(orb, "scale", Vector2(1.6, 1.6), 0.15)
	to.tween_property(orb, "modulate:a", 0.0, 0.15)
	to.chain().tween_callback(orb.queue_free)
	_shake(8.0 * power)


var _toast_tw: Tween
var _toast_off := false


func show_toast(text: String, hold := 0.6) -> void:
	if _toast_off:
		return
	if _toast_tw and _toast_tw.is_valid():
		_toast_tw.kill()
	toast_label.text = text
	# Uzun yazılar (her dilde) ekrana sığsın diye küçülür
	toast_label.add_theme_font_size_override("font_size", 104)
	UiKit.shrink_to_fit(toast_label, get_viewport_rect().size.x - 120.0, 40)
	toast_label.reset_size()
	# Övgü yazısı her zaman tahtanın tam ortasında
	var bc := (global_cell_pos(Vector2i(0, 0)) + global_cell_pos(Vector2i(COLS - 1, ROWS - 1))) * 0.5
	toast_label.global_position = bc - toast_label.size * 0.5
	toast_label.pivot_offset = toast_label.size * 0.5
	toast_label.modulate.a = 1.0
	toast_label.scale = Vector2(0.4, 0.4)
	var tw := toast_label.create_tween()
	_toast_tw = tw
	tw.tween_property(toast_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.3)


## Bölüm bitince "Muhteşem!" gibi kombo yazıları şeridin arkasında görünmesin.
func _hide_combo_text() -> void:
	_toast_off = true
	if _toast_tw and _toast_tw.is_valid():
		_toast_tw.kill()
	var tw := toast_label.create_tween()
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.12)


func _pop_sprite(n: Sprite2D) -> void:
	if n == null:
		return
	var tw := n.create_tween()
	tw.tween_property(n, "scale", base_scale() * 1.35, 0.08)
	tw.tween_property(n, "scale", base_scale(), 0.12).set_trans(Tween.TRANS_BACK)


func _pop(icon: Control) -> void:
	if not is_instance_valid(icon):
		return
	icon.pivot_offset = icon.size * 0.5
	var tw := icon.create_tween()
	tw.tween_property(icon, "scale", Vector2(1.2, 1.2), 0.08)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.12)


# ================================================================ çizim ve yerleşim

## Tahta ekrana sığacak şekilde kare boyutunu seçer.
func _compute_cell() -> void:
	var vs := get_viewport_rect().size
	var avail_w := vs.x - 36.0
	var avail_h := vs.y - (inset_top + hud_h + 30.0) - (inset_bottom + 200.0) - 30.0
	# Taş boyu her bölümde aynı: 9x9 tahtaya göre. Küçük tahtalar ortada durur.
	CELL = floorf(minf(avail_w / 9.0, avail_h / 9.0))
	board_size = Vector2(COLS * CELL, ROWS * CELL)
	if board_clip:
		board_clip.size = board_size


func _layout() -> void:
	var vs := get_viewport_rect().size
	var top_h := inset_top + hud_h + 30.0
	var bottom_h := inset_bottom + 200.0
	var free := vs.y - top_h - bottom_h - board_size.y
	board_origin = Vector2(round((vs.x - board_size.x) * 0.5), round(top_h + maxf(free * 0.5, 10.0)))
	board_clip.position = board_origin
	fx_root.position = board_origin
	if bubble:
		bubble.position = Vector2(60, board_origin.y + board_size.y + 28)
		bubble.size = Vector2(vs.x - 120, 0)
	queue_redraw()


func _draw() -> void:
	if valid.is_empty():
		return
	var gap := FRAME_GAP * CELL / MAX_CELL
	var rim := maxf(5.0, CELL * 0.055)
	var rad := CELL * 0.16
	# Gölge, koyu dış çizgi, altın şerit, ince iç çizgi, düz açık zemin.
	_draw_board_layer(gap + rim + 4.0, rad + rim + 4.0, Color(0.05, 0.02, 0.15, 0.35), Vector2(0, 8))
	_draw_board_layer(gap + rim + 3.0, rad + rim + 3.0, Color("5a2a08"), Vector2.ZERO)
	_draw_board_layer(gap + rim, rad + rim, Color("f6c443"), Vector2.ZERO)
	_draw_board_layer(gap + 2.0, rad + 2.0, Color("b8731a"), Vector2.ZERO)
	_draw_board_layer(gap, rad, Color("98abdb"), Vector2.ZERO)
	# Tahta B: dama (açık / koyu mavi), boş hücreler arası ince çizgi
	for x in COLS:
		for y in ROWS:
			if valid[x][y] and (x + y) % 2 == 1:
				draw_rect(Rect2(board_origin + Vector2(x * CELL, y * CELL), Vector2(CELL, CELL)), Color("889bcc"))
	var lw := maxf(2.0, CELL * 0.027)
	var line_col := Color("7e90c0")
	for x in COLS:
		for y in ROWS:
			if not valid[x][y] or shadow[x][y] > 0:
				continue
			var o := board_origin + Vector2(x * CELL, y * CELL)
			if x + 1 < COLS and valid[x + 1][y] and shadow[x + 1][y] == 0:
				draw_line(o + Vector2(CELL, 0), o + Vector2(CELL, CELL), line_col, lw)
			if y + 1 < ROWS and valid[x][y + 1] and shadow[x][y + 1] == 0:
				draw_line(o + Vector2(0, CELL), o + Vector2(CELL, CELL), line_col, lw)
	if under_fog:
		for x in COLS:
			for y in ROWS:
				if valid[x][y] and shadow[x][y] > 0:
					# Sis: tek kat açık, iki kat koyu.
					var r := Rect2(board_origin + Vector2(x * CELL, y * CELL), Vector2(CELL, CELL))
					draw_texture_rect(tex_fog[0] if shadow[x][y] == 1 else tex_fog[1], r.grow(-1), false)
		return
	_draw_turf()


## Çimen / kar: hücre başına, dikişsiz doku hücre konumuna göre kesilir (aynı seviyedeki komşular
## kesintisiz birleşir); kenar çizgisi yalnız farklı seviyedeki komşuya ya da boş hücreye bakan yanda.
func _draw_turf() -> void:
	var edge_cols := [Color("2f6b1c"), Color("1b4210"), Color("4f78ad")]
	var ew := maxf(3.0, CELL * 0.04)
	for x in COLS:
		for y in ROWS:
			var lv: int = shadow[x][y]
			if not valid[x][y] or lv <= 0:
				continue
			var tex: Texture2D = tex_turf[lv - 1]
			var tile := tex.get_width() / 3.0
			var src := Rect2((x % 3) * tile, (y % 3) * tile, tile, tile)
			var r := Rect2(board_origin + Vector2(x * CELL, y * CELL), Vector2(CELL, CELL))
			draw_texture_rect_region(tex, r, src)
	for x in COLS:
		for y in ROWS:
			var lv: int = shadow[x][y]
			if not valid[x][y] or lv <= 0:
				continue
			var o := board_origin + Vector2(x * CELL, y * CELL)
			var ec: Color = edge_cols[lv - 1]
			var h := ew * 0.5
			if _turf_lv(x, y - 1) != lv:
				draw_line(o + Vector2(0, h), o + Vector2(CELL, h), ec, ew)
			if _turf_lv(x, y + 1) != lv:
				draw_line(o + Vector2(0, CELL - h), o + Vector2(CELL, CELL - h), ec, ew)
			if _turf_lv(x - 1, y) != lv:
				draw_line(o + Vector2(h, 0), o + Vector2(h, CELL), ec, ew)
			if _turf_lv(x + 1, y) != lv:
				draw_line(o + Vector2(CELL - h, 0), o + Vector2(CELL - h, CELL), ec, ew)


func _turf_lv(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= COLS or y >= ROWS or not valid[x][y]:
		return -1
	return shadow[x][y]


## Tahta şeklinin birleşimi: her hücre büyütülür, yalnız dış (dışbükey) köşeler yuvarlanır.
func _draw_board_layer(grow: float, radius: float, col: Color, off: Vector2) -> void:
	var ci := get_canvas_item()
	for x in COLS:
		for y in ROWS:
			if not valid[x][y]:
				continue
			var c := Vector2i(x, y)
			var up := _cell_on(c + Vector2i(0, -1))
			var dn := _cell_on(c + Vector2i(0, 1))
			var lf := _cell_on(c + Vector2i(-1, 0))
			var rt := _cell_on(c + Vector2i(1, 0))
			var sb := StyleBoxFlat.new()
			sb.bg_color = col
			sb.anti_aliasing = true
			sb.corner_radius_top_left = int(radius) if not up and not lf else 0
			sb.corner_radius_top_right = int(radius) if not up and not rt else 0
			sb.corner_radius_bottom_left = int(radius) if not dn and not lf else 0
			sb.corner_radius_bottom_right = int(radius) if not dn and not rt else 0
			var r := Rect2(board_origin + Vector2(x * CELL, y * CELL) + off, Vector2(CELL, CELL))
			# Komşuya doğru büyütme, aradaki dikişi kapatır.
			r = r.grow_individual(grow if not lf else 1.0, grow if not up else 1.0, grow if not rt else 1.0, grow if not dn else 1.0)
			sb.draw(ci, r)


func _cell_on(c: Vector2i) -> bool:
	return in_bounds(c) and valid[c.x][c.y]


# ================================================================ arayüz

func make_label(text: String, size: int, col := Color.WHITE, outline := 10) -> Label:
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


func make_panel_style(bg: Color, border: Color, radius := 40, border_w := 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 18
	sb.content_margin_bottom = 22
	return sb


func make_button(text: String, bg: Color, _border: Color, size := Vector2(420, 130), font := 54) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(size.x, maxf(size.y, 124.0))
	btn.add_theme_font_size_override("font_size", font)
	UiKit.style_button(btn, UiKit.kind_for(bg))
	UiKit.tactile(btn)
	return btn


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	top_layer = CanvasLayer.new()
	top_layer.layer = 20
	add_child(top_layer)
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud_root)

	var vs := get_viewport_rect().size
	var bar_tex: Texture2D = load("res://assets/ui/hud_bar3.png")
	var bw := minf(vs.x - 16.0, 1064.0)
	var k := bw / float(bar_tex.get_width())
	hud_k = k
	hud_h = bar_tex.get_height() * k
	var top := Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.position = Vector2(round((vs.x - bw) * 0.5), inset_top - 6.0)
	top.size = Vector2(bw, hud_h)
	hud_root.add_child(top)
	hud_top = top

	# Portre: altın halkanın arkasında, daireye kırpılmış.
	var ring_c := Vector2(315.0, 324.0) * k
	var rr := 228.0 * k
	var clip := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("4a24a0")
	csb.set_corner_radius_all(int(rr))
	clip.add_theme_stylebox_override("panel", csb)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.position = ring_c - Vector2(rr, rr)
	clip.size = Vector2(rr, rr) * 2.0
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(clip)
	var face := TextureRect.new()
	face.texture = load("res://assets/ui/profil_yuz.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(face)

	# Yıldız çubuğu dolgusu (oluğun içinde, çerçevenin altında).
	# Dolgu: oluğun içine tam oturan altın hap (üstte parlak şerit).
	star_fill = Panel.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color("ffb21e")
	fsb.border_color = Color("c96a00")
	fsb.border_width_bottom = int(maxf(2.0, 5.0 * k))
	fsb.set_corner_radius_all(int(19.0 * k))
	star_fill.add_theme_stylebox_override("panel", fsb)
	star_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_fill.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var shine := Panel.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(1, 0.95, 0.7, 0.75)
	ssb.set_corner_radius_all(int(12.0 * k))
	shine.add_theme_stylebox_override("panel", ssb)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.anchor_right = 1.0
	shine.offset_left = 10.0 * k
	shine.offset_right = -10.0 * k
	shine.offset_top = 6.0 * k
	shine.offset_bottom = 16.0 * k
	star_fill.add_child(shine)
	star_x0 = 560.0 * k
	star_x1 = 1957.0 * k
	star_fill.position = Vector2(star_x0 + 2.0 * k, 540.0 * k)
	star_fill.size = Vector2(0, 40.0 * k)

	var bar := TextureRect.new()
	bar.texture = bar_tex
	bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(bar)
	top.add_child(star_fill)

	# Yıldız yuvaları (bölüme göre konumlanır) ve parlayan yıldızlar.
	star_nodes.clear()
	for i in 3:
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.size = Vector2(150, 160) * k
		holder.pivot_offset = holder.size * 0.5
		top.add_child(holder)
		var sock := TextureRect.new()
		sock.texture = load("res://assets/ui/yildiz_yuva.png")
		sock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sock.set_anchors_preset(Control.PRESET_FULL_RECT)
		sock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(sock)
		var st := TextureRect.new()
		st.name = "Star"
		st.texture = load("res://assets/ui/yildiz.png")
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.set_anchors_preset(Control.PRESET_FULL_RECT)
		st.offset_left = 13 * k
		st.offset_right = -13 * k
		st.offset_top = 14 * k
		st.offset_bottom = -9 * k
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.visible = false
		holder.add_child(st)
		star_nodes.append(holder)

	# Sekme yazıları
	for t in [[tr("GOAL"), Rect2(820, 56, 587, 116)], [tr("MOVES"), Rect2(1651, 64, 326, 106)]]:
		var tl := make_label(t[0], int(76 * k), Color("6b3a00"), 0)
		tl.position = t[1].position * k
		tl.size = t[1].size * k
		top.add_child(tl)

	# Hedefler (geniş krem kutu)
	var well := Rect2(655, 201, 896, 243)
	goal_row = HBoxContainer.new()
	goal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_row.add_theme_constant_override("separation", int(46 * k))
	goal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Simge + sağ alttaki sayı birlikte kutunun ortasında: simge küçük, sayı kutudan taşmaz;
	# sayı aşağı sarktığı için grup biraz yukarı alınır.
	goal_icon_size = well.size.y * k * 0.70
	goal_row.position = well.position * k - Vector2(0, goal_icon_size * 0.07)
	goal_row.size = well.size * k
	top.add_child(goal_row)

	# Hamle (küçük krem kutu)
	moves_label = make_label("", int(170 * k), Color("1d4f73"), 0)
	moves_label.position = Vector2(1608, 205) * k
	moves_label.size = Vector2(412, 238) * k
	top.add_child(moves_label)

	# Bölüm numarası: halkanın altında şerit
	var pill := PanelContainer.new()
	var psb := make_panel_style(Color("5b3cc4"), GOLD, 30, 5)
	psb.shadow_size = 0
	psb.content_margin_top = 0
	psb.content_margin_bottom = 2
	psb.content_margin_left = 24
	psb.content_margin_right = 24
	pill.add_theme_stylebox_override("panel", psb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_label = make_label(tr("LEVEL_N") % 1, 40, Color.WHITE, 8)
	pill.add_child(level_label)
	var pc := CenterContainer.new()
	pc.position = Vector2(ring_c.x - 170, ring_c.y + rr - 34)
	pc.size = Vector2(340, 64)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(pill)
	top.add_child(pc)

	# Alt sıra: kilitli güçlendirici yuvaları ve ayarlar düğmesi
	var slot := 185.0
	var by := vs.y - inset_bottom - 24.0 - slot
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 16)
	slots.position = Vector2(26, by)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(slots)
	booster_slots = slots
	slot_size = slot
	menu_btn = UiKit.image_button("res://assets/ui/btn_ayar2.png", Vector2(slot, slot), _open_game_menu)
	menu_btn.position = Vector2(vs.x - 26 - slot, by)
	hud_root.add_child(menu_btn)

	bubble = PanelContainer.new()
	var bsb := make_panel_style(Color(1, 0.97, 0.9, 0.97), GOLD, 36, 6)
	bubble.add_theme_stylebox_override("panel", bsb)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.visible = false
	bubble_label = make_label("", 42, Color("2a1a5e"), 0)
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.add_child(bubble_label)
	hud_root.add_child(bubble)

	toast_label = make_label("", 104, Color("fff1a8"), 20)
	toast_label.set_anchors_preset(Control.PRESET_CENTER)
	toast_label.offset_left = -520
	toast_label.offset_right = 520
	toast_label.offset_top = -100
	toast_label.offset_bottom = 100
	toast_label.modulate.a = 0.0
	hud_root.add_child(toast_label)


## Yıldız eşikleri bölüm dosyasından gelir; yuvalar eşiğe göre çubuğa yerleşir.
func _setup_stars() -> void:
	var th: Array = level.get("stars", [])
	if th.size() != 3:
		th = [1000, 3000, 6000]
	star_th = [int(th[0]), int(th[1]), int(th[2])]
	stars_lit = 0
	shown_score = 0.0
	var k := hud_k
	var cy := 560.0 * k
	for i in 3:
		var h: Control = star_nodes[i]
		var x := star_x0 + (star_x1 - star_x0) * float(star_th[i]) / float(star_th[2])
		if i == 2:
			x = star_x1 - 30.0 * k
		h.position = Vector2(x, cy) - h.size * 0.5
		h.scale = Vector2.ONE
		h.get_node("Star").visible = false
	_draw_star_bar()


func _draw_star_bar() -> void:
	var f := clampf(shown_score / float(star_th[2]), 0.0, 1.0)
	var w := (star_x1 - star_x0) * f
	star_fill.size.x = w
	star_fill.visible = w > 40.0 * hud_k
	var lit := 0
	for i in 3:
		if shown_score >= star_th[i]:
			lit = i + 1
	while stars_lit < lit:
		var h: Control = star_nodes[stars_lit]
		var st: Control = h.get_node("Star")
		st.visible = true
		if not fast_mode:
			st.pivot_offset = st.size * 0.5
			st.scale = Vector2(0.2, 0.2)
			var tw := st.create_tween()
			tw.tween_property(st, "scale", Vector2(1.35, 1.35), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(st, "scale", Vector2.ONE, 0.12)
		stars_lit += 1


## Kazanılan yıldız sayısı (kazanınca en az 1).
func earned_stars() -> int:
	var n := 1
	var v := gold_got if gold_level else score
	for i in range(1, 3):
		if v >= star_th[i]:
			n = i + 1
	return n


# ================================================================ oyun içi güçlendiriciler

const GB_TEX := {
	"cekic": "res://assets/ui/gc_cekic.png",
	"zipkin": "res://assets/ui/gc_zipkin.png",
	"capa": "res://assets/ui/gc_capa.png",
	"zar": "res://assets/ui/gc_zar.png",
}


func _build_booster_slots() -> void:
	for ch in booster_slots.get_children():
		ch.queue_free()
	gb_nodes.clear()
	booster_mode = ""
	var slot := slot_size
	for k in Progress.GAME_BOOSTERS:
		var lv: int = Progress.GAME_BOOSTER_LEVEL[k]
		if level_num < lv:
			var sc := UiKit.locked_slot(GB_TEX[k], slot)
			UiKit.tactile_area(sc, func(): show_toast(tr("UNLOCK_AT") % lv, 1.4))
			booster_slots.add_child(sc)
			continue
		var c := Control.new()
		c.custom_minimum_size = Vector2(slot, slot)
		c.pivot_offset = Vector2(slot, slot) * 0.5
		var glow := TextureRect.new()
		glow.name = "Glow"
		glow.texture = tex_fx["glow"]
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.set_anchors_preset(Control.PRESET_FULL_RECT)
		glow.offset_left = -slot * 0.35
		glow.offset_top = -slot * 0.35
		glow.offset_right = slot * 0.35
		glow.offset_bottom = slot * 0.35
		glow.modulate = Color(0.55, 1.0, 0.6, 0.0)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(glow)
		var disc := TextureRect.new()
		disc.texture = load("res://assets/ui/btn_slot.png")
		disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		disc.set_anchors_preset(Control.PRESET_FULL_RECT)
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(disc)
		var icon := TextureRect.new()
		icon.texture = load(GB_TEX[k])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = slot * 0.17
		icon.offset_top = slot * 0.15
		icon.offset_right = -slot * 0.17
		icon.offset_bottom = -slot * 0.19
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(icon)
		var badge := TextureRect.new()
		badge.name = "Badge"
		badge.texture = load("res://assets/ui/rozet.png")
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.position = Vector2(slot - 58, slot - 58)
		badge.size = Vector2(70, 70)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(badge)
		var bl := UiKit.label("", 38, Color.WHITE, 8, Color("6e0a0a"))
		bl.name = "Num"
		bl.set_anchors_preset(Control.PRESET_FULL_RECT)
		badge.add_child(bl)
		UiKit.tactile_area(c, func(): _on_booster_slot(k))
		booster_slots.add_child(c)
		gb_nodes[k] = {"node": c, "glow": glow, "badge": badge, "num": bl}
	_refresh_booster_slots()


func _refresh_booster_slots() -> void:
	for k in gb_nodes.keys():
		var d: Dictionary = gb_nodes[k]
		var n: int = Progress.game_boosters.get(k, 0)
		d["num"].text = str(n) if n > 0 else "+"
		var on: bool = booster_mode == k
		d["glow"].modulate.a = 0.85 if on else 0.0
		var node: Control = d["node"]
		if on:
			var tw := node.create_tween().set_loops()
			tw.tween_property(node, "scale", Vector2(1.08, 1.08), 0.35)
			tw.tween_property(node, "scale", Vector2.ONE, 0.35)
			node.set_meta("pulse", tw)
		elif node.has_meta("pulse"):
			var tw: Tween = node.get_meta("pulse")
			if tw and tw.is_valid():
				tw.kill()
			node.remove_meta("pulse")
			node.scale = Vector2.ONE


func _on_booster_slot(k: String) -> void:
	if busy or game_over or _all_goals_done():
		return
	if gb_tut:
		_close_gb_tutorial()
	if booster_mode == k:
		booster_mode = ""
		_refresh_booster_slots()
		return
	if Progress.game_boosters.get(k, 0) <= 0:
		Shop.buy_game_booster(hud_root, k, _refresh_booster_slots)
		return
	clear_selection()
	if k == "zar":
		_use_booster(k, INVALID)
		return
	Sfx.play("guclendirici")
	booster_mode = k
	_refresh_booster_slots()
	show_toast(tr("PICK_CELL"), 0.9)


func _use_booster(k: String, c: Vector2i) -> void:
	CrashLog.crumb("güçlendirici %s %s" % [k, c])
	if rt_on and k == "zar" and not rt_quiet():
		show_toast(tr("WAIT_BOARD"), 0.8)
		return
	booster_mode = ""
	Progress.game_boosters[k] = maxi(0, Progress.game_boosters.get(k, 0) - 1)
	Progress.save_progress()
	_refresh_booster_slots()
	busy = not rt_on
	stop_hint()
	rt_jobs += 1
	match k:
		"cekic":
			rt_lock_cell(c, 0.45)
			await _fx_hammer(c)
			_fx_ring(c, 0.9)
			_shake(8.0)
			hit_cell(c)
		"zipkin":
			await _fx_harpoon(c.y)
		"capa":
			await _fx_anchor(c.x)
		"zar":
			rt_on = false
			await _fx_dice()
			await shuffle_board(true)
	rt_jobs -= 1
	if not test_mode and not game_over:
		busy = false
		if not rt_on:
			rt_on = true
		rt_dirty = true
		rt_was_active = true
		return
	await _wait(0.2)
	await settle([])
	await _after_turn()


## Güçlendiricinin açıldığı bölümde: karartma, yuvaya ok, kâşif balonu. İlk kullanım bedava.
func _maybe_gb_tutorial() -> void:
	if gb_tut:
		return
	for k in Progress.GAME_BOOSTERS:
		if Progress.GAME_BOOSTER_LEVEL[k] != level_num or Progress.was_seen("gb_" + k) or not gb_nodes.has(k):
			continue
		Progress.mark_seen("gb_" + k)
		if Progress.game_boosters.get(k, 0) <= 0:
			Progress.game_boosters[k] = 1
			Progress.save_progress()
		_refresh_booster_slots()
		await get_tree().process_frame
		var node: Control = gb_nodes[k]["node"]
		gb_tut = Tutor.spotlight(hud_root, node.get_global_rect().grow(10), tr("GB_TUT_" + k.to_upper()), func(): _close_gb_tutorial())
		return


func _close_gb_tutorial() -> void:
	if gb_tut and is_instance_valid(gb_tut):
		gb_tut.queue_free()
	gb_tut = null


## Bölüm başında hedef kutusunda parıltı.
func _goal_sparkle() -> void:
	for k in goal_icons.keys():
		var ic: Control = goal_icons[k]
		ic.pivot_offset = ic.size * 0.5
		var tw := ic.create_tween()
		tw.tween_property(ic, "scale", Vector2(1.25, 1.25), 0.16).set_trans(Tween.TRANS_BACK)
		tw.tween_property(ic, "scale", Vector2.ONE, 0.16)
		var sp := Sprite2D.new()
		sp.texture = tex_fx["spark"]
		sp.position = ic.get_global_rect().get_center()
		sp.scale = Vector2.ZERO
		sp.modulate = Color(1, 0.95, 0.6)
		sp.z_index = 30
		add_child(sp)
		sp.position -= position
		var t2 := sp.create_tween()
		t2.tween_property(sp, "scale", Vector2(1.4, 1.4), 0.2)
		t2.parallel().tween_property(sp, "rotation", PI * 0.5, 0.45)
		t2.tween_property(sp, "modulate:a", 0.0, 0.25)
		t2.tween_callback(sp.queue_free)


func _goal_texture(k: String) -> Texture2D:
	if k in COLOR_KEYS:
		return tex_tiles[COLOR_KEYS.find(k)]
	match k:
		"box": return tex_box[0]
		"chain": return tex_chain
		"shadow": return tex_shadow
		"jar": return tex_jar
		"gold": return tex_gold
	return tex_tiles[0]


func _build_goal_hud() -> void:
	for ch in goal_row.get_children():
		ch.queue_free()
	goal_labels.clear()
	goal_icons.clear()
	goal_checks.clear()
	var icon_size := goal_icon_size if goal_order.size() <= 2 else goal_icon_size * 0.86
	for k in goal_order:
		var item := LevelStart.goal_icon(k, 0, icon_size)
		var tr_: TextureRect = item.get_child(0)
		tr_.texture = _goal_texture(k)
		var chk := TextureRect.new()
		chk.texture = tex_check
		chk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		chk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		chk.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		chk.offset_left = -icon_size * 0.5
		chk.offset_top = -icon_size * 0.5
		chk.offset_right = icon_size * 0.1
		chk.offset_bottom = icon_size * 0.1
		chk.visible = false
		chk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(chk)
		goal_checks[k] = chk
		goal_row.add_child(item)
		goal_labels[k] = item.get_node("Count")
		goal_icons[k] = item


var _warned_moves := false


func update_hud() -> void:
	moves_label.text = str(maxi(moves_left, 0))
	if moves_left == 5 and not _warned_moves and not fast_mode and not game_over:
		_warned_moves = true
		Sfx.play("son_hamleler")
	elif moves_left > 5:
		_warned_moves = false
	moves_label.add_theme_color_override("font_color", Color("e0362c") if moves_left <= 5 else Color("3a2470"))
	level_label.text = tr("LEVEL_N") % level_num
	for k in goal_labels.keys():
		var left: int = goals.get(k, 0)
		var lbl: Label = goal_labels[k]
		if k == "gold":
			lbl.text = str(left)
			goal_checks[k].visible = false
			continue
		lbl.text = " " if left <= 0 else str(left)
		goal_checks[k].visible = left <= 0


func show_end(won: bool) -> void:
	if won:
		_show_result()
	else:
		_show_lose()


func _goal_summary(ticks: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in goal_order:
		if k == "gold":
			continue
		var item := LevelStart.goal_icon(k, goals[k], 120)
		var lbl: Label = item.get_node("Count")
		lbl.text = " " if goals[k] <= 0 else str(goals[k])
		if ticks and goals[k] <= 0:
			var chk := TextureRect.new()
			chk.texture = tex_check
			chk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			chk.position = Vector2(64, 64)
			chk.size = Vector2(70, 70)
			chk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.add_child(chk)
		row.add_child(item)
	return row


## Sevinç ekranı (v0.8): dönen ışık hüzmeleri, "Harika!" şeridi, yıldızlar sırayla uçup oturur,
## "Bir gizem daha çözüldü!", kâşif ve Puf alttan zıplar, konfeti, altın sayarak artar, "Devam".
func _show_result() -> void:
	CrashLog.crumb("sonuç ekranı")
	var st := earned_stars()
	var coins: int = gold_got if gold_level else Progress.WIN_COINS[st - 1] + moves_at_win * Progress.COINS_PER_MOVE
	Progress.set_stars(level_num, st)
	Progress.add_coins(coins)
	var vs := get_viewport_rect().size
	var it := UiKit.top_inset(get_viewport())
	var ib := UiKit.bottom_inset(get_viewport())
	end_overlay = Control.new()
	var root: Control = end_overlay
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	top_layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.09, 0.13, 0.93)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	# Karartma ekrandan her yönde taşar: kenarlarda açık şerit kalmasın.
	dim.position = Vector2(-120, -120)
	dim.size = vs + Vector2(240, 240)
	var star_y := it + 520.0
	# Işık hüzmeleri + parıltı
	var rays := Node2D.new()
	rays.position = Vector2(vs.x * 0.5, star_y)
	root.add_child(rays)
	# Yumuşak hüzmeler: her hüzme üst üste binen 3 ince dilim (kenar yumuşar), uca doğru solar.
	rays.draw.connect(func():
		var r := 950.0
		for i in 12:
			var mid := i * TAU / 12.0
			for k in 3:
				var hw := 0.075 - k * 0.022
				var a0 := mid - hw
				var a1 := mid + hw
				var c0 := Color(1, 0.9, 0.55, 0.075)
				var c1 := Color(1, 0.9, 0.55, 0.0)
				rays.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * r, Vector2(cos(a1), sin(a1)) * r]),
					PackedColorArray([c0, c1, c1])))
	var spin := rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 70.0).from(0.0)
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.position = rays.position
	glow.scale = Vector2(4.5, 4.5)
	glow.modulate = Color(1, 0.85, 0.45, 0.55)
	root.add_child(glow)
	# Konfeti
	var conf := CPUParticles2D.new()
	conf.position = Vector2(vs.x * 0.5, -40)
	conf.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	conf.emission_rect_extents = Vector2(vs.x * 0.55, 10)
	conf.amount = 70
	conf.lifetime = 4.5
	conf.direction = Vector2(0, 1)
	conf.spread = 25.0
	conf.gravity = Vector2(0, 160)
	conf.initial_velocity_min = 120.0
	conf.initial_velocity_max = 260.0
	conf.angular_velocity_min = -300.0
	conf.angular_velocity_max = 300.0
	conf.scale_amount_min = 12.0
	conf.scale_amount_max = 20.0
	conf.color = Color("ff6b6b")
	conf.hue_variation_min = -1.0
	conf.hue_variation_max = 1.0
	conf.emitting = false
	root.add_child(conf)
	# Başlık şeridi
	var ban := _banner(tr("WIN_%d" % clampi(st, 1, 3)), vs.x - 160.0)
	ban.position = Vector2(80, it + 150.0)
	root.add_child(ban)
	var ban_y := ban.position.y
	ban.position.y = -ban.size.y - 40
	# Yıldızlar
	var star_nodes := []
	for i in 3:
		var size := 250.0 if i == 1 else 195.0
		var cx := vs.x * 0.5 + (i - 1) * 265.0
		var cy := star_y + (0.0 if i == 1 else 60.0)
		var sock := TextureRect.new()
		sock.texture = load("res://assets/ui/yildiz_yuva.png")
		sock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sock.size = Vector2(size, size)
		sock.position = Vector2(cx, cy) - sock.size * 0.5
		sock.modulate.a = 0.0
		root.add_child(sock)
		var star := TextureRect.new()
		star.texture = load("res://assets/ui/yildiz.png")
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.size = Vector2(size, size) * 0.9
		star.position = Vector2(cx, cy) - star.size * 0.5
		star.pivot_offset = star.size * 0.5
		star.visible = false
		root.add_child(star)
		star_nodes.append([sock, star, Vector2(cx, cy)])
	var sub_text := tr("GOLD_LEVEL_DONE") % gold_got if gold_level else tr("WIN_TEXT")
	var sub := UiKit.label(sub_text, 54, UiKit.CREAM, 12)
	sub.position = Vector2(40, star_y + 200.0)
	sub.size = Vector2(vs.x - 80, 80)
	UiKit.shrink_to_fit(sub, vs.x - 100, 28)
	sub.modulate.a = 0.0
	root.add_child(sub)
	# Kâşif ve Puf
	var bottom_ui := vs.y - ib - 360.0
	var hero_top := star_y + 300.0
	var hh := clampf(bottom_ui - hero_top, 420.0, 820.0)
	var hero := TextureRect.new()
	hero.texture = tex_kutlama
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.size = Vector2(hh * tex_kutlama.get_width() / tex_kutlama.get_height(), hh)
	hero.position = Vector2(vs.x * 0.5 - hero.size.x * 0.5 - 20, bottom_ui - hh)
	hero.pivot_offset = hero.size * Vector2(0.5, 1.0)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hero_y := hero.position.y
	hero.position.y = vs.y + 40
	root.add_child(hero)
	# Altın hapı
	var pill := Control.new()
	pill.size = Vector2(380, 120)
	pill.position = Vector2(vs.x * 0.5 - 190, vs.y - ib - 350.0)
	var pbg := NinePatchRect.new()
	pbg.texture = load("res://assets/ui2/hap.png")
	pbg.patch_margin_left = 70
	pbg.patch_margin_right = 70
	pbg.position = Vector2(50, 12)
	pbg.size = Vector2(330, 96)
	pill.add_child(pbg)
	var cic := TextureRect.new()
	cic.texture = load("res://assets/ui/altin.png")
	cic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cic.size = Vector2(120, 120)
	pill.add_child(cic)
	var coin_l := UiKit.label("+0", 58, UiKit.CREAM, 12, Color("4a2a00"))
	coin_l.position = Vector2(120, 14)
	coin_l.size = Vector2(250, 90)
	pill.add_child(coin_l)
	pill.modulate.a = 0.0
	root.add_child(pill)
	# Devam
	var cont := UiKit.button(tr("BTN_CONTINUE"), "green", Vector2(600, 160), 66)
	cont.position = Vector2(vs.x * 0.5 - 300, vs.y - ib - 210.0)
	cont.size = Vector2(600, 160)
	cont.pivot_offset = cont.size * 0.5
	cont.modulate.a = 0.0
	cont.disabled = true
	cont.pressed.connect(func(): _after_result())
	root.add_child(cont)

	# --- sıra ile
	var tw := root.create_tween()
	tw.tween_property(ban, "position:y", ban_y, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_callback(func(): conf.emitting = true)
	for sn in star_nodes:
		tw.parallel().tween_property(sn[0], "modulate:a", 1.0, 0.3)
	await _wait(0.4)
	for i in st:
		var sock: TextureRect = star_nodes[i][0]
		var s_: TextureRect = star_nodes[i][1]
		var at: Vector2 = star_nodes[i][2]
		s_.visible = true
		s_.scale = Vector2(2.2, 2.2)
		s_.modulate.a = 0.0
		var t2 := s_.create_tween().set_parallel()
		t2.tween_property(s_, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t2.tween_property(s_, "modulate:a", 1.0, 0.12)
		await _wait(0.24)
		# Yıldız oturunca boş yuva kaybolur (çift çerçeve görünmesin); sadece yıldız hafifçe zıplar.
		sock.create_tween().tween_property(sock, "modulate:a", 0.0, 0.1)
		var hop := s_.create_tween()
		hop.tween_property(s_, "scale", Vector2(1.12, 1.12), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(s_, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		_star_burst(root, at)
		Sfx.play("yildiz", [1.0, 1.12, 1.26][i])
		Settings.vibrate(25)
		await _wait(0.12)
	var t3 := root.create_tween()
	t3.tween_property(sub, "modulate:a", 1.0, 0.25)
	t3.parallel().tween_property(hero, "position:y", hero_y, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t3.tween_property(pill, "modulate:a", 1.0, 0.2)
	t3.tween_method(func(v: int):
		if coin_l.text != "+%d" % v:
			Sfx.play("altin", 1.0 + 0.3 * float(v) / maxf(coins, 1))
		coin_l.text = "+%d" % v, 0, coins, 0.6)
	t3.tween_callback(func():
		cont.disabled = false
		var pulse := cont.create_tween().set_loops()
		pulse.tween_property(cont, "scale", Vector2(1.06, 1.06), 0.55).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(cont, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)
		var bob := hero.create_tween().set_loops()
		bob.tween_property(hero, "position:y", hero_y - 18, 0.8).set_trans(Tween.TRANS_SINE)
		bob.tween_property(hero, "position:y", hero_y, 0.8).set_trans(Tween.TRANS_SINE))
	t3.parallel().tween_property(cont, "modulate:a", 1.0, 0.25)


## Yıldız yerine oturunca: parlak halka + ışıltı noktaları.
func _star_burst(parent: Control, at: Vector2) -> void:
	var ring := Sprite2D.new()
	ring.texture = load("res://assets/fx/ring.png")
	ring.position = at
	ring.scale = Vector2(0.4, 0.4)
	ring.modulate = Color(1, 0.92, 0.5, 0.95)
	parent.add_child(ring)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector2(2.4, 2.4), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)
	var sp := CPUParticles2D.new()
	sp.position = at
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 22
	sp.lifetime = 0.7
	sp.spread = 180.0
	sp.initial_velocity_min = 260.0
	sp.initial_velocity_max = 520.0
	sp.gravity = Vector2(0, 500)
	sp.texture = _soft_dot()
	sp.scale_amount_min = 0.35
	sp.scale_amount_max = 0.8
	sp.color = Color("fff0a0")
	parent.add_child(sp)
	sp.emitting = true
	get_tree().create_timer(1.2).timeout.connect(sp.queue_free)


var _dot_tex: Texture2D


## Yuvarlak, kenarı yumuşak ışıltı noktası (kare parçacık yerine).
func _soft_dot() -> Texture2D:
	if _dot_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.85))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 40
		gt.height = 40
		_dot_tex = gt
	return _dot_tex


func _shake_node(n: Control, amount: float) -> void:
	var tw := n.create_tween()
	for i in 4:
		tw.tween_property(n, "position", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.035)
	tw.tween_property(n, "position", Vector2.ZERO, 0.05)


## Sonuçtan sonra ana sayfa. Güçlendiricinin açıldığı bölüm bitince ana sayfada "x3" hediyesi bekler.
func _after_result() -> void:
	for k in Progress.GAME_BOOSTERS:
		if Progress.GAME_BOOSTER_LEVEL[k] == level_num and not Progress.was_seen("gift_" + k):
			Progress.pending_gift = k
			Progress.save_progress()
	go_menu()


## Hamleler bitti: altınla +5 hamle teklifi. Kapatılırsa bölüm kaybedilir.
func _offer_moves() -> void:
	var price: int = Progress.PLUS_MOVES_PRICE[mini(extra_buys, 2)]
	var p := UiPopup.open(hud_root, tr("OUT_OF_MOVES"), 900)
	var bx := UiPopup.box()
	bx.get_node("Items").add_child(UiPopup.centered(_goal_summary(false)))
	bx.get_node("Items").add_child(UiPopup.box_text(tr("PLUS_MOVES_TEXT"), 42))
	p.body.add_child(bx)
	p.body.add_child(UiPopup.centered(Shop.coin_balance()))
	var bought := [false]
	var btn := Shop.price_button("+5 " + tr("MOVES"), price, func():
		if Progress.spend(price):
			bought[0] = true
			extra_buys += 1
			moves_left += 5
			game_over = false
			busy = false
			rt_on = not test_mode
			update_hud()
			p.close()
		else:
			Shop.not_enough(hud_root))
	btn.custom_minimum_size = Vector2(560, 150)
	p.body.add_child(UiPopup.centered(btn))
	p.closed.connect(func():
		if not bought[0]:
			_show_lose())


## Kaybetme penceresi: kırık kalp, -1 can, Tekrar Dene -> giriş penceresi, X -> ana sayfa.
func _show_lose() -> void:
	clear_resume()
	CrashLog.crumb("kaybetme penceresi")
	Sfx.duck()
	Sfx.play("kaybetme")
	game_over = true
	Progress.lose_life()
	var p := UiPopup.open(hud_root, tr("LOSE_TITLE"), 880)
	var heart := TextureRect.new()
	heart.texture = load("res://assets/ui/kirik_kalp.png")
	heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heart.custom_minimum_size = Vector2(220, 200)
	var bx := UiPopup.box()
	bx.get_node("Items").add_child(UiPopup.centered(heart))
	bx.get_node("Items").add_child(UiKit.label(tr("LIFE_LOST"), 50, Color("d0342a"), 0))
	bx.get_node("Items").add_child(UiPopup.centered(_goal_summary(false)))
	p.body.add_child(bx)
	var retry := UiKit.button(tr("BTN_RETRY"), "green", Vector2(560, 150), 54)
	var retrying := [false]
	retry.pressed.connect(func():
		retrying[0] = true
		p.close()
		LevelStart.open(hud_root, level_num, func(): start_level(level_num, false)))
	p.body.add_child(UiPopup.centered(retry))
	p.closed.connect(func():
		if not retrying[0]:
			go_menu())


func _centered(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.add_child(c)
	return cc


# ================================================================ otomatik test

func _verify_board() -> int:
	var errs := 0
	if not find_groups().is_empty():
		print("HATA: çözülmemiş eşleşme")
		errs += 1
	if not activation_queue.is_empty():
		print("HATA: patlama kuyruğu boş değil")
		errs += 1
	var count := 0
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			if not is_cell(c):
				if piece_node[x][y] != null:
					errs += 1
				continue
			if box[x][y] > 0:
				if piece_node[x][y] != null or box_node[x][y] == null:
					print("HATA: sandık hücresi bozuk ", c)
					errs += 1
				continue
			if not has_piece(c):
				# Üstü kapalı (sandık/zincir altında) boş hücre normaldir; dolabilecekken boşsa hatadır.
				if _could_fill(c):
					print("HATA: boş hücre ", c, " seviye ", level_num)
					errs += 1
				continue
			var n = piece_node[x][y]
			if n == null or not is_instance_valid(n):
				print("HATA: taşın düğümü yok ", c)
				errs += 1
			elif rt_on and n.position.distance_to(cell_pos(c)) > CELL * 0.3:
				print("HATA: taş yerinde değil ", c)
				errs += 1
				continue
			count += 1
			if n.position.distance_to(cell_pos(c)) > 2.0:
				print("HATA: taş yanlış yerde ", c, n.position, cell_pos(c))
				errs += 1
			var expect_tex: Texture2D = tex_tiles[color[x][y]] if special[x][y] == Sp.NONE else tex_sp[special[x][y]]
			if n.texture != expect_tex:
				print("HATA: taş görseli yanlış ", c)
				errs += 1
	return errs


func _bot_turn() -> void:
	var acts := best_actions(3)
	if acts.is_empty():
		print("HATA: hamle yok, karıştırma çalışmadı (seviye %d)" % level_num)
		integrity_errors += 1
		game_over = true
		return
	var a: Dictionary = acts[0] if randf() < 0.75 or acts.size() == 1 else acts[randi() % acts.size()]
	if a["kind"] == "tap":
		await do_tap(a["a"])
	else:
		await do_swap(a["a"], a["b"])


## Ekrana gerçekten dokunup kaydırmayı taklit eder (arayüzün dokunuşu yutmadığını kontrol eder).
func _sim_swap(a: Vector2i, b: Vector2i) -> bool:
	var before := moves_left
	sim_input = true
	var xf := get_viewport().get_final_transform()
	var p0 := xf * global_cell_pos(a)
	var p1 := xf * global_cell_pos(b)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = p0
	t.pressed = true
	Input.parse_input_event(t)
	await get_tree().process_frame
	for i in range(1, 6):
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = p0.lerp(p1, i / 5.0)
		d.relative = (p1 - p0) / 5.0
		Input.parse_input_event(d)
		await get_tree().process_frame
	var r := InputEventScreenTouch.new()
	r.index = 0
	r.position = p1
	r.pressed = false
	Input.parse_input_event(r)
	for i in 600:
		await get_tree().process_frame
		if moves_left != before and not busy:
			break
	sim_input = false
	return moves_left != before


func _play_tutorial_steps() -> int:
	var errs := 0
	var first_swap := true
	for st in level.get("tutorial", []):
		if st.get("swap") != null and first_swap:
			first_swap = false
			var a := Vector2i(st["swap"][0][0], st["swap"][0][1])
			var b := Vector2i(st["swap"][1][0], st["swap"][1][1])
			tut_steps = level.get("tutorial", [])
			tut_index = tut_steps.find(st) - 1
			next_tutorial_step()
			if not await _sim_swap(a, b):
				print("HATA: dokunarak kaydırma çalışmadı, seviye %d" % level_num)
				errs += 1
			tut_steps = []
			tut_waiting = false
			_hide_tutorial()
		elif st.get("swap") != null:
			var a := Vector2i(st["swap"][0][0], st["swap"][0][1])
			var b := Vector2i(st["swap"][1][0], st["swap"][1][1])
			if not is_swappable(a) or not is_swappable(b):
				print("HATA: öğretici hamlesi yapılamaz, seviye %d" % level_num)
				errs += 1
				continue
			var before := moves_left
			await do_swap(a, b)
			if moves_left == before:
				print("HATA: öğretici hamlesi geçersiz, seviye %d" % level_num)
				errs += 1
		elif st.get("tap") != null:
			var c := Vector2i(st["tap"][0], st["tap"][1])
			if not is_movable(c) or special[c.x][c.y] == Sp.NONE:
				print("HATA: öğreticide dokunulacak güçlendirici yok ", c, " seviye %d" % level_num)
				errs += 1
				continue
			await do_tap(c)
		if st.has("expect") and st["expect"] != "match":
			var want: Array = SP_NAMES.get(st["expect"], [])
			var found := false
			for x in COLS:
				for y in ROWS:
					if special[x][y] in want:
						found = true
			if not found:
				print("HATA: öğretici '%s' oluşturmadı, seviye %d" % [st["expect"], level_num])
				errs += 1
	return errs


func _run_tests(args: PackedStringArray) -> void:
	fast_mode = true
	Engine.time_scale = 4.0
	var runs := 1
	var only := 0
	var shot := ""
	for a in args:
		if a.begins_with("--balance="):
			runs = int(a.substr(10))
		if a.begins_with("--level="):
			only = int(a.substr(8))
		if a.begins_with("--shot="):
			shot = a.substr(7)
			fast_mode = false
			Engine.time_scale = 1.0
	var total_err := 0
	var summary := []
	for n in range(1, Levels.count() + 1):
		if only > 0 and n != only:
			continue
		var wins := 0
		var left_sum := 0
		var scores := []
		for r in runs:
			integrity_errors = 0
			start_level(n, false)
			while busy:
				await get_tree().process_frame
			integrity_errors += _verify_board()
			if r == 0:
				integrity_errors += await _play_tutorial_steps()
				if shot != "":
					await _wait(0.6)
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_%02d.png" % n))
			var guard := 0
			while not game_over and guard < 200:
				await _bot_turn()
				guard += 1
			if _all_goals_done() or (gold_level and game_over):
				wins += 1
				left_sum += moves_at_win
				scores.append(score if not gold_level else gold_got)
			elif runs <= 3 or only > 0:
				print("  kaybetti, kalan hedef: ", goals)
			total_err += integrity_errors
		scores.sort()
		var med: int = scores[scores.size() / 2] if not scores.is_empty() else 0
		var p80: int = scores[int(scores.size() * 0.8)] if not scores.is_empty() else 0
		summary.append("seviye %2d: kazanma %d/%d  ort. kalan hamle %.1f  puan medyan %d  p80 %d  min %d" % [n, wins, runs, float(left_sum) / maxf(wins, 1), med, p80, scores[0] if not scores.is_empty() else 0])
		print(summary[-1])
	print("TEST BİTTİ hata=%d" % total_err)
	Engine.time_scale = 1.0
	get_tree().quit(0 if total_err == 0 else 1)
