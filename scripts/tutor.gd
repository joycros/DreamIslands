class_name Tutor
extends RefCounted
## Öğretici parçaları: bir alanı aydınlatıp gerisini karartan "spot", zıplayan ok ve kâşif balonu.


## rect (ekran koordinatı) dışındaki her yeri karartır; rect'e dokunuşlar alttaki düğmeye geçer.
static func spotlight(parent: Control, rect: Rect2, text: String, on_skip: Callable, bubble_above := true) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(root)
	var vs := parent.get_viewport_rect().size
	var parts := [
		Rect2(0, 0, vs.x, rect.position.y),
		Rect2(0, rect.end.y, vs.x, vs.y - rect.end.y),
		Rect2(0, rect.position.y, rect.position.x, rect.size.y),
		Rect2(rect.end.x, rect.position.y, vs.x - rect.end.x, rect.size.y),
	]
	for r in parts:
		var d := ColorRect.new()
		d.color = Color(0.02, 0.0, 0.08, 0.72)
		d.position = r.position
		d.size = r.size
		d.mouse_filter = Control.MOUSE_FILTER_STOP
		root.add_child(d)
		d.modulate.a = 0.0
		d.create_tween().tween_property(d, "modulate:a", 1.0, 0.25)
	# Zıplayan ok
	var arrow := arrow_node(110.0)
	var ax := rect.get_center().x
	var ay := rect.position.y - 70.0 if bubble_above else rect.end.y + 70.0
	arrow.position = Vector2(ax, ay)
	if not bubble_above:
		arrow.rotation = PI
	root.add_child(arrow)
	var tw := arrow.create_tween().set_loops()
	var dy := -26.0 if bubble_above else 26.0
	tw.tween_property(arrow, "position:y", ay + dy, 0.38).set_trans(Tween.TRANS_SINE)
	tw.tween_property(arrow, "position:y", ay, 0.38).set_trans(Tween.TRANS_SINE)
	# Balon
	var b := bubble(text, vs.x - 80.0)
	root.add_child(b)
	b.position.x = 40
	if bubble_above:
		b.position.y = rect.position.y - 150.0 - 300.0
	else:
		b.position.y = rect.end.y + 150.0
	# Atla
	var skip := UiKit.button(tr_safe("BTN_SKIP") + "  ›", "purple", Vector2(250, 104), 40)
	skip.position = Vector2(vs.x - 290, UiKit.top_inset(parent.get_viewport()) + 30)
	skip.pressed.connect(func(): on_skip.call())
	root.add_child(skip)
	return root


static func tr_safe(k: String) -> String:
	return TranslationServer.translate(k)


## Sarı ok (aşağıyı gösterir).
static func arrow_node(size: float) -> Polygon2D:
	var p := Polygon2D.new()
	var w := size * 0.5
	p.polygon = PackedVector2Array([
		Vector2(-w * 0.42, -size), Vector2(w * 0.42, -size), Vector2(w * 0.42, -size * 0.38),
		Vector2(w, -size * 0.38), Vector2(0, 0), Vector2(-w, -size * 0.38), Vector2(-w * 0.42, -size * 0.38)])
	p.color = Color("ffd23f")
	var o := Line2D.new()
	o.points = p.polygon
	o.closed = true
	o.width = 7.0
	o.default_color = Color("7a3a08")
	p.add_child(o)
	return p


## Kâşif portreli konuşma balonu.
static func bubble(text: String, width: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(width, 300)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fff7e6")
	sb.border_color = Color("f3c35b")
	sb.set_border_width_all(7)
	sb.set_corner_radius_all(40)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 14
	sb.content_margin_left = 230
	sb.content_margin_right = 34
	sb.content_margin_top = 30
	sb.content_margin_bottom = 34
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(0, 40)
	panel.custom_minimum_size = Vector2(width, 220)
	panel.size = Vector2(width, 220)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(panel)
	var l := UiKit.label(text, 44, Color("3a2470"), 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(l)
	var face := portrait(190.0)
	face.position = Vector2(22, 40 + 15)
	c.add_child(face)
	c.scale = Vector2(0.8, 0.8)
	c.pivot_offset = Vector2(width * 0.5, 150)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2)
	return c


## Yuvarlak, altın çerçeveli kâşif portresi.
static func portrait(size: float) -> Control:
	var clip := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("5b3cc4")
	csb.border_color = Color("f3c35b")
	csb.set_border_width_all(7)
	csb.set_corner_radius_all(int(size / 2))
	clip.add_theme_stylebox_override("panel", csb)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip.size = Vector2(size, size)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := TextureRect.new()
	face.texture = load("res://assets/ui/profil_yuz.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 7
	face.offset_top = 7
	face.offset_right = -7
	face.offset_bottom = -7
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(face)
	return clip
