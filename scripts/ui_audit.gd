class_name UiAudit
extends RefCounted
## Yazı yerleşim denetimi (yalnız test): UI_AUDIT=dosya ortam değişkeni varken ekran görüntüsü
## alınan her durumda, görünen her yazının MÜREKKEP kutusunu (piksel olarak) ölçer: yazı gizlenip
## yeniden çizilir, fark alınır. Yazının kendi kutusuna ve çerçeve kabına göre kaymasını dosyaya yazar.

const COLOR_KEYS := ["font_color", "font_outline_color", "font_pressed_color", "font_hover_color",
	"font_focus_color", "font_hover_pressed_color", "font_disabled_color"]


static func enabled() -> bool:
	return OS.get_environment("UI_AUDIT") != ""


static func run(node: Node, tag: String) -> void:
	if not enabled():
		return
	var tree := node.get_tree()
	var old_ts := Engine.time_scale
	Engine.time_scale = 0.0
	var items: Array = []
	_collect(tree.root, items)
	var vp := node.get_viewport()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var base: Image = vp.get_texture().get_image()
	var lines := PackedStringArray()
	for c in items:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var txt := String(c.text).strip_edges()
		if txt == "":
			continue
		var r := _px_rect(c)
		if r.size.x < 4 or r.size.y < 4:
			continue
		var area := r.grow(48).intersection(Rect2(Vector2.ZERO, Vector2(base.get_width(), base.get_height())))
		if area.size.x < 2 or area.size.y < 2:
			continue
		var saved := _hide_text(c)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		_show_text(c, saved)
		var res := _diff_bbox(base, img, area)
		var ink: Rect2 = res[0]
		if ink.size.x <= 0:
			continue
		var cont := _container_rect(c)
		var ha := 1
		var va := 1
		if c is Label:
			ha = c.horizontal_alignment
			va = c.vertical_alignment
		var d := {
			"tag": tag, "path": str(c.get_path()).replace("/root/", ""), "text": txt.substr(0, 40),
			"type": c.get_class(), "ha": ha, "va": va,
			"rect": [r.position.x, r.position.y, r.size.x, r.size.y],
			"ink": [ink.position.x, ink.position.y, ink.size.x, ink.size.y],
			"mass": [res[1].x, res[1].y],
			"cont": [cont.position.x, cont.position.y, cont.size.x, cont.size.y],
		}
		lines.append(JSON.stringify(d))
	var f: FileAccess
	var path := OS.get_environment("UI_AUDIT")
	if FileAccess.file_exists(path):
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
	for l in lines:
		f.store_line(l)
	f.close()
	Engine.time_scale = old_ts


static func _collect(n: Node, out: Array) -> void:
	if n is Label or (n is Button and String(n.text) != ""):
		out.append(n)
	for ch in n.get_children():
		_collect(ch, out)


static func _px_rect(c: Control) -> Rect2:
	var xf: Transform2D = c.get_viewport().get_final_transform() * c.get_global_transform_with_canvas()
	return xf * Rect2(Vector2.ZERO, c.size)


static func _hide_text(c: Control) -> Dictionary:
	var saved := {}
	if c is Label:
		saved["sm"] = c.self_modulate
		c.self_modulate = Color(1, 1, 1, 0)
	else:
		for k in COLOR_KEYS:
			saved[k] = c.get_theme_color(k) if c.has_theme_color_override(k) else null
			c.add_theme_color_override(k, Color(0, 0, 0, 0))
		if c is Button and c.icon:
			saved["icon_mod"] = true
	return saved


static func _show_text(c: Control, saved: Dictionary) -> void:
	if c is Label:
		c.self_modulate = saved["sm"]
	else:
		for k in COLOR_KEYS:
			if saved[k] == null:
				c.remove_theme_color_override(k)
			else:
				c.add_theme_color_override(k, saved[k])


## İki görüntü arasında belirgin farkı olan piksellerin sınır kutusu.
static func _diff_bbox(a: Image, b: Image, area: Rect2) -> Array:
	var ra := a.get_region(Rect2i(area))
	var rb := b.get_region(Rect2i(area))
	ra.convert(Image.FORMAT_RGBA8)
	rb.convert(Image.FORMAT_RGBA8)
	var da := ra.get_data()
	var db := rb.get_data()
	var w := ra.get_width()
	var h := ra.get_height()
	var x0 := w
	var y0 := h
	var x1 := -1
	var y1 := -1
	var i := 0
	var sx := 0.0
	var sy := 0.0
	var sw := 0.0
	for y in h:
		for x in w:
			var dd := absi(da[i] - db[i]) + absi(da[i + 1] - db[i + 1]) + absi(da[i + 2] - db[i + 2])
			if dd > 60:
				sx += x * dd
				sy += y * dd
				sw += dd
				if x < x0: x0 = x
				if x > x1: x1 = x
				if y < y0: y0 = y
				if y > y1: y1 = y
			i += 4
	if x1 < 0:
		return [Rect2(), Vector2.ZERO]
	return [Rect2(area.position + Vector2(x0, y0), Vector2(x1 - x0 + 1, y1 - y0 + 1)), area.position + Vector2(sx / sw, sy / sw)]


## Yazının görsel çerçevesi: kendisi düğmeyse kendisi; değilse görünür zemini olan en yakın ata
## (Panel, PanelContainer, NinePatchRect, Button) ya da arka planı olan kardeş (TextureRect/NinePatch
## yazıyla aynı ebeveynde ve yazıyı kapsıyorsa).
static func _container_rect(c: Control) -> Rect2:
	if c is Button:
		return _px_rect(c)
	var lr := _px_rect(c)
	var p := c.get_parent()
	while p and p is Control:
		if p is Button or p is Panel or p is PanelContainer or p is NinePatchRect:
			return _px_rect(p)
		for s in p.get_children():
			if s != c and s is Control and (s is NinePatchRect or s is Panel or (s is TextureRect and s.get_index() < c.get_index())) \
					and s.is_visible_in_tree():
				var sr := _px_rect(s)
				if sr.encloses(lr.grow(-2)) and sr.get_area() < lr.get_area() * 12.0:
					return sr
		p = p.get_parent()
	return lr
