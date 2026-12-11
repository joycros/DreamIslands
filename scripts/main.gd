extends Node2D
## Dream Islands: Lantern Quest - ilk deneme sürümü.
## 8x8 tahta, 5 taş, kaydırarak eşleştirme, düşme, zincirleme, ipucu ve karıştırma.

const COLS := 8
const ROWS := 8
const TYPES := 5
const CELL := 116.0
const TILE_FILL := 0.88
const SWAP_TIME := 0.15
const CLEAR_TIME := 0.18
const HINT_DELAY := 5.0
const TILE_FILES := ["yildiz", "kristal", "yaprak", "ay", "alev"]
const TILE_COLORS := [Color("ffd23f"), Color("4fc3ff"), Color("6fd44a"), Color("b066ff"), Color("ff6a3d")]
const GOLD := Color("f3c35b")

const START_MOVES := 25
const START_GOALS := {0: 20, 2: 20}
const INVALID := Vector2i(-1, -1)

var textures: Array[Texture2D] = []
var grid: Array = []
var sprites: Array = []
var board_origin := Vector2.ZERO
var board_size := Vector2(COLS * CELL, ROWS * CELL)

var busy := false
var game_over := false
var press_cell := INVALID
var press_pos := Vector2.ZERO
var dragged := false
var selected := INVALID

var moves_left := START_MOVES
var goals := {}
var score := 0
var idle_time := 0.0
var hint_tween: Tween
var hint_sprites: Array = []
var stars: Array = []

var board_clip: Control
var tiles_root: Node2D
var fx_root: Node2D
var hud_root: Control
var moves_label: Label
var score_label: Label
var level_label: Label
var toast_label: Label
var goal_labels := {}
var goal_icons := {}


func _ready() -> void:
	randomize()
	for n in TILE_FILES:
		textures.append(load("res://assets/tiles/%s.png" % n))
	goals = START_GOALS.duplicate()
	for i in 80:
		stars.append(Vector3(randf(), randf() * 0.85, randf_range(1.5, 4.0)))

	board_clip = Control.new()
	board_clip.clip_contents = true
	board_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_clip.size = board_size
	add_child(board_clip)
	tiles_root = Node2D.new()
	board_clip.add_child(tiles_root)
	fx_root = Node2D.new()
	add_child(fx_root)

	_build_hud()
	get_viewport().size_changed.connect(_layout)
	_layout()

	_init_grid()
	_fill_new_board()
	_spawn_all_sprites(true)
	update_hud()

	if "--autotest" in OS.get_cmdline_user_args():
		_run_autotest()


# ---------------------------------------------------------------- yerleşim

func _layout() -> void:
	var vs := get_viewport_rect().size
	board_origin = Vector2(round((vs.x - board_size.x) * 0.5), round(max(430.0, (vs.y - board_size.y) * 0.5 + 70.0)))
	board_clip.position = board_origin
	fx_root.position = board_origin
	if level_label:
		level_label.position = Vector2(0, board_origin.y - 96)
		level_label.size = Vector2(vs.x, 70)
	queue_redraw()


func _draw() -> void:
	var vs := get_viewport_rect().size
	var top := Color("3b2a8c")
	var bottom := Color("120a33")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(vs.x, 0), vs, Vector2(0, vs.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	for s in stars:
		draw_circle(Vector2(s.x * vs.x, s.y * vs.y), s.z, Color(1, 0.95, 0.8, 0.25 + s.z * 0.1))

	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.09, 0.06, 0.26, 0.92)
	frame.set_corner_radius_all(40)
	frame.set_border_width_all(7)
	frame.border_color = GOLD
	frame.shadow_color = Color(0, 0, 0, 0.45)
	frame.shadow_size = 24
	frame.shadow_offset = Vector2(0, 10)
	frame.draw(get_canvas_item(), Rect2(board_origin - Vector2(22, 22), board_size + Vector2(44, 44)))

	var cell_box := StyleBoxFlat.new()
	cell_box.set_corner_radius_all(18)
	for x in COLS:
		for y in ROWS:
			cell_box.bg_color = Color(1, 1, 1, 0.10 if (x + y) % 2 == 0 else 0.05)
			cell_box.draw(get_canvas_item(), Rect2(board_origin + Vector2(x * CELL + 3, y * CELL + 3), Vector2(CELL - 6, CELL - 6)))


# ---------------------------------------------------------------- tahta verisi

func _init_grid() -> void:
	grid.clear()
	sprites.clear()
	for x in COLS:
		var g := []
		g.resize(ROWS)
		g.fill(-1)
		grid.append(g)
		var s := []
		s.resize(ROWS)
		s.fill(null)
		sprites.append(s)


func _fill_new_board() -> void:
	for attempt in 100:
		for x in COLS:
			for y in ROWS:
				var options: Array = []
				for t in TYPES:
					if x >= 2 and grid[x - 1][y] == t and grid[x - 2][y] == t:
						continue
					if y >= 2 and grid[x][y - 1] == t and grid[x][y - 2] == t:
						continue
					options.append(t)
				grid[x][y] = options.pick_random()
		if not find_hint().is_empty():
			return


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS


func cell_pos(c: Vector2i) -> Vector2:
	return Vector2(c.x * CELL + CELL * 0.5, c.y * CELL + CELL * 0.5)


func pos_to_cell(p: Vector2) -> Vector2i:
	var l := p - board_origin
	if l.x < 0 or l.y < 0 or l.x >= board_size.x or l.y >= board_size.y:
		return INVALID
	return Vector2i(int(l.x / CELL), int(l.y / CELL))


func base_scale() -> Vector2:
	var s := CELL * TILE_FILL / float(textures[0].get_width())
	return Vector2(s, s)


func make_sprite(t: int, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = textures[t]
	s.scale = base_scale()
	s.position = at
	tiles_root.add_child(s)
	return s


func _spawn_all_sprites(animated: bool) -> void:
	for x in COLS:
		for y in ROWS:
			var target := cell_pos(Vector2i(x, y))
			var s := make_sprite(grid[x][y], target - Vector2(0, ROWS * CELL) if animated else target)
			sprites[x][y] = s
			if animated:
				var tw := s.create_tween()
				tw.tween_interval(0.03 * x + 0.04 * (ROWS - y))
				tw.tween_property(s, "position", target, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if animated:
		busy = true
		await get_tree().create_timer(0.03 * COLS + 0.04 * ROWS + 0.5).timeout
		busy = false


func match_at(c: Vector2i) -> bool:
	var t: int = grid[c.x][c.y]
	if t < 0:
		return false
	var h := 1
	var x := c.x - 1
	while x >= 0 and grid[x][c.y] == t:
		h += 1
		x -= 1
	x = c.x + 1
	while x < COLS and grid[x][c.y] == t:
		h += 1
		x += 1
	if h >= 3:
		return true
	var v := 1
	var y := c.y - 1
	while y >= 0 and grid[c.x][y] == t:
		v += 1
		y -= 1
	y = c.y + 1
	while y < ROWS and grid[c.x][y] == t:
		v += 1
		y += 1
	return v >= 3


func find_matches() -> Dictionary:
	var res := {}
	for y in ROWS:
		var x := 0
		while x < COLS:
			var t: int = grid[x][y]
			var e := x
			while e + 1 < COLS and t >= 0 and grid[e + 1][y] == t:
				e += 1
			if t >= 0 and e - x + 1 >= 3:
				for i in range(x, e + 1):
					res[Vector2i(i, y)] = true
			x = e + 1
	for x in COLS:
		var y := 0
		while y < ROWS:
			var t: int = grid[x][y]
			var e := y
			while e + 1 < ROWS and t >= 0 and grid[x][e + 1] == t:
				e += 1
			if t >= 0 and e - y + 1 >= 3:
				for i in range(y, e + 1):
					res[Vector2i(x, i)] = true
			y = e + 1
	return res


func _swap_data(a: Vector2i, b: Vector2i) -> void:
	var t = grid[a.x][a.y]
	grid[a.x][a.y] = grid[b.x][b.y]
	grid[b.x][b.y] = t
	var s = sprites[a.x][a.y]
	sprites[a.x][a.y] = sprites[b.x][b.y]
	sprites[b.x][b.y] = s


func find_hint() -> Array:
	for x in COLS:
		for y in ROWS:
			var a := Vector2i(x, y)
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if not in_bounds(b) or grid[a.x][a.y] == grid[b.x][b.y]:
					continue
				var ta = grid[a.x][a.y]
				grid[a.x][a.y] = grid[b.x][b.y]
				grid[b.x][b.y] = ta
				var ok := match_at(a) or match_at(b)
				grid[b.x][b.y] = grid[a.x][a.y]
				grid[a.x][a.y] = ta
				if ok:
					return [a, b]
	return []


# ---------------------------------------------------------------- dokunma

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			press_cell = pos_to_cell(event.position)
			press_pos = event.position
			dragged = false
			reset_idle()
		else:
			if not dragged and press_cell != INVALID and press_cell == pos_to_cell(event.position):
				_handle_tap(press_cell)
			press_cell = INVALID
	elif event is InputEventScreenDrag:
		if press_cell == INVALID or dragged:
			return
		var d: Vector2 = event.position - press_pos
		if d.length() > CELL * 0.3:
			dragged = true
			var dir := Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))
			clear_selection()
			try_swap(press_cell, press_cell + dir)


func _handle_tap(c: Vector2i) -> void:
	if busy or game_over:
		return
	if selected == INVALID:
		select_cell(c)
	elif selected == c:
		clear_selection()
	elif absi(selected.x - c.x) + absi(selected.y - c.y) == 1:
		var a := selected
		clear_selection()
		try_swap(a, c)
	else:
		clear_selection()
		select_cell(c)


func select_cell(c: Vector2i) -> void:
	selected = c
	var s: Sprite2D = sprites[c.x][c.y]
	if s:
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "scale", base_scale() * 1.14, 0.12)
		tw.tween_property(s, "modulate", Color(1.3, 1.3, 1.3), 0.12)


func clear_selection() -> void:
	if selected != INVALID:
		var s: Sprite2D = sprites[selected.x][selected.y]
		if is_instance_valid(s):
			var tw := s.create_tween().set_parallel()
			tw.tween_property(s, "scale", base_scale(), 0.1)
			tw.tween_property(s, "modulate", Color.WHITE, 0.1)
	selected = INVALID


# ---------------------------------------------------------------- oyun akışı

func try_swap(a: Vector2i, b: Vector2i) -> void:
	if busy or game_over or not in_bounds(a) or not in_bounds(b):
		return
	busy = true
	stop_hint()
	_swap_data(a, b)
	await _animate_swap(a, b)
	if find_matches().is_empty():
		_swap_data(a, b)
		await _animate_swap(a, b)
		busy = false
		return
	moves_left -= 1
	update_hud()
	await resolve_board()
	busy = false
	reset_idle()
	check_end()


func _animate_swap(a: Vector2i, b: Vector2i) -> void:
	var tw := create_tween().set_parallel()
	for c in [a, b]:
		var s: Sprite2D = sprites[c.x][c.y]
		s.scale = base_scale()
		s.modulate = Color.WHITE
		tw.tween_property(s, "position", cell_pos(c), SWAP_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func resolve_board() -> void:
	var combo := 0
	while true:
		var m := find_matches()
		if m.is_empty():
			break
		combo += 1
		await clear_cells(m, combo)
		await collapse_and_refill()
	if combo >= 3:
		show_toast(["Harika!", "Süper!", "Muhteşem!"][min(combo - 3, 2)])
	if find_hint().is_empty():
		await shuffle_board()


func clear_cells(m: Dictionary, combo: int) -> void:
	for c in m.keys():
		var t: int = grid[c.x][c.y]
		var s: Sprite2D = sprites[c.x][c.y]
		if goals.has(t) and goals[t] > 0:
			goals[t] -= 1
			_pop_goal(t)
		score += 10 * combo
		spawn_burst(cell_pos(c), TILE_COLORS[t])
		grid[c.x][c.y] = -1
		sprites[c.x][c.y] = null
		if s:
			var tw := s.create_tween()
			tw.tween_property(s, "scale", base_scale() * 1.2, CLEAR_TIME * 0.35)
			tw.tween_property(s, "scale", Vector2.ZERO, CLEAR_TIME * 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(s.queue_free)
	update_hud()
	await get_tree().create_timer(CLEAR_TIME).timeout


func fall_time(cells: int) -> float:
	return 0.1 + sqrt(float(cells)) * 0.1


func _drop(s: Sprite2D, target: Vector2, cells: int) -> float:
	var d := fall_time(cells)
	var tw := s.create_tween()
	tw.tween_property(s, "position", target, d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var bs := base_scale()
	tw.tween_property(s, "scale", Vector2(bs.x * 1.08, bs.y * 0.9), 0.05)
	tw.tween_property(s, "scale", bs, 0.08)
	return d + 0.13


func collapse_and_refill() -> void:
	var longest := 0.0
	for x in COLS:
		var write := ROWS - 1
		for y in range(ROWS - 1, -1, -1):
			if grid[x][y] >= 0:
				if y != write:
					grid[x][write] = grid[x][y]
					sprites[x][write] = sprites[x][y]
					grid[x][y] = -1
					sprites[x][y] = null
					longest = maxf(longest, _drop(sprites[x][write], cell_pos(Vector2i(x, write)), write - y))
				write -= 1
		var missing := write + 1
		for y in range(write, -1, -1):
			var t := randi() % TYPES
			grid[x][y] = t
			var s := make_sprite(t, cell_pos(Vector2i(x, y - missing)))
			sprites[x][y] = s
			longest = maxf(longest, _drop(s, cell_pos(Vector2i(x, y)), missing))
	if longest > 0.0:
		await get_tree().create_timer(longest).timeout


func shuffle_board() -> void:
	show_toast("Karıştırılıyor")
	var tw := create_tween().set_parallel()
	for x in COLS:
		for y in ROWS:
			tw.tween_property(sprites[x][y], "scale", Vector2.ZERO, 0.2)
	await tw.finished
	var types: Array = []
	for x in COLS:
		for y in ROWS:
			types.append(grid[x][y])
	var ok := false
	for attempt in 200:
		types.shuffle()
		for i in types.size():
			grid[i / ROWS][i % ROWS] = types[i]
		if find_matches().is_empty() and not find_hint().is_empty():
			ok = true
			break
	if not ok:
		_fill_new_board()
	var tw2 := create_tween().set_parallel()
	for x in COLS:
		for y in ROWS:
			var s: Sprite2D = sprites[x][y]
			s.texture = textures[grid[x][y]]
			tw2.tween_property(s, "scale", base_scale(), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw2.finished


func check_end() -> void:
	if game_over:
		return
	var won := goals.values().all(func(v): return v <= 0)
	if won:
		game_over = true
		await get_tree().create_timer(0.4).timeout
		show_end(true)
	elif moves_left <= 0:
		game_over = true
		await get_tree().create_timer(0.4).timeout
		show_end(false)


# ---------------------------------------------------------------- ipucu

func _process(delta: float) -> void:
	if busy or game_over or press_cell != INVALID:
		return
	idle_time += delta
	if idle_time > HINT_DELAY and hint_sprites.is_empty():
		show_hint()


func reset_idle() -> void:
	idle_time = 0.0
	stop_hint()


func show_hint() -> void:
	var h := find_hint()
	if h.is_empty():
		return
	for c in h:
		hint_sprites.append(sprites[c.x][c.y])
	var bs := base_scale()
	hint_tween = create_tween().set_loops()
	hint_tween.tween_property(hint_sprites[0], "scale", bs * 1.13, 0.3)
	hint_tween.parallel().tween_property(hint_sprites[1], "scale", bs * 1.13, 0.3)
	hint_tween.tween_property(hint_sprites[0], "scale", bs, 0.3)
	hint_tween.parallel().tween_property(hint_sprites[1], "scale", bs, 0.3)
	hint_tween.tween_interval(0.5)


func stop_hint() -> void:
	if hint_tween:
		hint_tween.kill()
		hint_tween = null
	for s in hint_sprites:
		if is_instance_valid(s):
			s.scale = base_scale()
	hint_sprites.clear()


# ---------------------------------------------------------------- efektler

func spawn_burst(at: Vector2, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.amount = 12
	p.explosiveness = 1.0
	p.lifetime = 0.5
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0, 900)
	p.scale_amount_min = 7.0
	p.scale_amount_max = 13.0
	var fade := Gradient.new()
	fade.set_color(0, color.lightened(0.3))
	fade.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = fade
	fx_root.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.pivot_offset = toast_label.size * 0.5
	toast_label.modulate.a = 1.0
	toast_label.scale = Vector2(0.4, 0.4)
	var tw := toast_label.create_tween()
	tw.tween_property(toast_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.3)


func _pop_goal(t: int) -> void:
	var icon: Control = goal_icons.get(t)
	if icon == null:
		return
	icon.pivot_offset = icon.size * 0.5
	var tw := icon.create_tween()
	tw.tween_property(icon, "scale", Vector2(1.18, 1.18), 0.08)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.12)


# ---------------------------------------------------------------- arayüz

func make_label(text: String, size: int, color := Color.WHITE, outline := 10) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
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


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud_root)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_panel_style(Color(0.13, 0.08, 0.34, 0.95), GOLD))
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 44
	panel.offset_right = -44
	panel.offset_top = 70
	panel.offset_bottom = 330
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)

	# Hedefler
	var goal_box := VBoxContainer.new()
	goal_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_box.add_child(make_label("HEDEF", 34, GOLD, 8))
	var goal_row := HBoxContainer.new()
	goal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_row.add_theme_constant_override("separation", 22)
	goal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_box.add_child(goal_row)
	for t in START_GOALS.keys():
		var item := VBoxContainer.new()
		item.add_theme_constant_override("separation", -14)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.texture = textures[t]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(92, 92)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(icon)
		var lbl := make_label("", 44)
		item.add_child(lbl)
		goal_row.add_child(item)
		goal_labels[t] = lbl
		goal_icons[t] = icon
	row.add_child(goal_box)

	# Hamle
	var moves_box := PanelContainer.new()
	var msb := make_panel_style(Color("2b1a6e"), GOLD, 999, 6)
	msb.shadow_size = 0
	moves_box.add_theme_stylebox_override("panel", msb)
	moves_box.custom_minimum_size = Vector2(210, 210)
	moves_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", -18)
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.add_child(make_label("HAMLE", 32, GOLD, 8))
	moves_label = make_label("", 92, Color.WHITE, 14)
	mv.add_child(moves_label)
	moves_box.add_child(mv)
	row.add_child(moves_box)

	# Puan
	var score_box := VBoxContainer.new()
	score_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_box.alignment = BoxContainer.ALIGNMENT_CENTER
	score_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_box.add_child(make_label("PUAN", 34, GOLD, 8))
	score_label = make_label("0", 58)
	score_box.add_child(score_label)
	row.add_child(score_box)

	level_label = make_label("Seviye 1", 50, Color.WHITE, 12)
	hud_root.add_child(level_label)

	toast_label = make_label("", 110, Color("fff1a8"), 20)
	toast_label.set_anchors_preset(Control.PRESET_CENTER)
	toast_label.offset_left = -500
	toast_label.offset_right = 500
	toast_label.offset_top = -100
	toast_label.offset_bottom = 100
	toast_label.modulate.a = 0.0
	hud_root.add_child(toast_label)


func update_hud() -> void:
	moves_label.text = str(moves_left)
	moves_label.add_theme_color_override("font_color", Color("ff7a6b") if moves_left <= 5 else Color.WHITE)
	score_label.text = str(score)
	for t in goal_labels.keys():
		var left: int = goals[t]
		goal_labels[t].text = "Tamam" if left <= 0 else str(left)
		goal_labels[t].add_theme_font_size_override("font_size", 34 if left <= 0 else 44)
		goal_labels[t].add_theme_color_override("font_color", Color("8dff7a") if left <= 0 else Color.WHITE)


func show_end(won: bool) -> void:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.01, 0.1, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	var sb := make_panel_style(Color(0.15, 0.09, 0.38, 1), GOLD, 50, 8)
	sb.content_margin_left = 70
	sb.content_margin_right = 70
	sb.content_margin_top = 50
	sb.content_margin_bottom = 60
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	panel.add_child(box)
	box.add_child(make_label("Tebrikler!" if won else "Hamleler bitti", 96, Color("fff1a8") if won else Color.WHITE, 16))
	box.add_child(make_label("Adada bir fener daha yandı." if won else "Bir kez daha dene!", 44, Color.WHITE, 8))
	box.add_child(make_label("Puan: %d" % score, 56, GOLD, 10))

	var btn := Button.new()
	btn.text = "Tekrar Oyna"
	btn.custom_minimum_size = Vector2(520, 140)
	btn.add_theme_font_size_override("font_size", 58)
	btn.add_theme_color_override("font_outline_color", Color("1d5410"))
	btn.add_theme_constant_override("outline_size", 10)
	for st in ["normal", "hover", "pressed", "focus"]:
		var bsb := make_panel_style(Color("4cc93a") if st != "pressed" else Color("3aa82b"), Color("1d5410"), 40, 6)
		bsb.shadow_size = 0
		btn.add_theme_stylebox_override(st, bsb)
	btn.pressed.connect(func(): get_tree().reload_current_scene())
	var bc := CenterContainer.new()
	bc.add_child(btn)
	box.add_child(bc)

	panel.pivot_offset = Vector2(0, 0)
	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.25)


# ---------------------------------------------------------------- otomatik test

func _run_autotest() -> void:
	var args := OS.get_cmdline_user_args()
	var shot := ""
	for a in args:
		if a.begins_with("--shot="):
			shot = a.substr(7)
	while busy:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	if shot != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_start.png"))
	var swaps := 0
	var errors := 0
	errors += await _check_invalid_swap()
	errors += _verify_board()
	while not game_over and swaps < 60:
		var h := find_hint()
		if h.is_empty():
			print("AUTOTEST: ipucu yok")
			errors += 1
			break
		await try_swap(h[0], h[1])
		while busy:
			await get_tree().process_frame
		swaps += 1
		errors += _verify_board()
		if swaps == 3 and shot != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_mid.png"))
	await get_tree().create_timer(1.0).timeout
	if shot != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_end.png"))
	print("AUTOTEST swaps=%d moves_left=%d score=%d goals=%s game_over=%s errors=%d" % [swaps, moves_left, score, str(goals), str(game_over), errors])
	get_tree().quit(0 if errors == 0 else 1)


func _check_invalid_swap() -> int:
	# Eşleşme yaratmayan bir kaydırma geri dönmeli ve hamle harcamamalı.
	for x in COLS - 1:
		for y in ROWS:
			var a := Vector2i(x, y)
			var b := Vector2i(x + 1, y)
			_swap_data(a, b)
			var none := find_matches().is_empty()
			_swap_data(a, b)
			if none and grid[a.x][a.y] != grid[b.x][b.y]:
				var before_moves := moves_left
				var before_grid := str(grid)
				await try_swap(a, b)
				if moves_left != before_moves or str(grid) != before_grid:
					print("AUTOTEST: geçersiz kaydırma tahtayı değiştirdi")
					return 1
				return 0
	return 0


func _verify_board() -> int:
	var errs := 0
	if not find_matches().is_empty():
		print("AUTOTEST: tahtada çözülmemiş eşleşme var")
		errs += 1
	for x in COLS:
		for y in ROWS:
			var s = sprites[x][y]
			if grid[x][y] < 0 or s == null or not is_instance_valid(s):
				print("AUTOTEST: boş hücre ", x, ",", y)
				errs += 1
			elif s.texture != textures[grid[x][y]] or s.position.distance_to(cell_pos(Vector2i(x, y))) > 1.0:
				print("AUTOTEST: taş yanlış yerde ", x, ",", y)
				errs += 1
	if tiles_root.get_child_count() > COLS * ROWS + 20:
		print("AUTOTEST: fazla sprite ", tiles_root.get_child_count())
		errs += 1
	if find_hint().is_empty():
		print("AUTOTEST: hamle kalmadı ama karıştırılmadı")
		errs += 1
	return errs
