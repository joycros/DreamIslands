class_name TipScreen
extends Control
## Bölüm yükleme ekranı: mor gece zemini, dönen ışık halkaları, ipucu kartı ve "Yükleniyor...".
## Kartlar bölüme göre sırayla değişir. Özel taş kartlarında karakter yok; bilgi kartlarında Puf ortada.

signal finished

const GEM := ["res://assets/tiles/yildiz.png", "res://assets/tiles/kristal.png", "res://assets/tiles/yaprak.png",
	"res://assets/tiles/ay.png", "res://assets/tiles/alev.png"]
## kind: "make" (taş dizilimi -> özel taş) ya da "info" (Puf + yazı)
const TIPS := [
	{"kind": "make", "title": "TIP_4", "gem": 4, "cells": [[0, 0], [1, 0], [2, 0], [3, 0]], "result": "res://assets/specials/roket.png", "name": "TIP_ROCKET"},
	{"kind": "rocket_dir", "text": "TIP_ROCKET_DIR"},
	{"kind": "make", "title": "TIP_LT", "gem": 1, "cells": [[0, 0], [0, 1], [0, 2], [1, 2], [2, 2]], "result": "res://assets/specials/bomba.png", "name": "TIP_BOMB"},
	{"kind": "make", "title": "TIP_SQUARE", "gem": 2, "cells": [[0, 0], [1, 0], [0, 1], [1, 1]], "result": "res://assets/specials/pervaneli_fener.png", "name": "TIP_FIREFLY"},
	{"kind": "make", "title": "TIP_5", "gem": 1, "cells": [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0]], "result": "res://assets/specials/kure.png", "name": "TIP_GLOBE"},
	{"kind": "combo", "title": "TIP_COMBO", "a": "res://assets/specials/roket.png", "b": "res://assets/specials/bomba.png", "name": "TIP_COMBO_TEXT"},
	{"kind": "combo", "title": "TIP_COMBO", "a": "res://assets/specials/kure.png", "b": "res://assets/specials/kure.png", "name": "TIP_GLOBE_GLOBE"},
	{"kind": "info", "text": "TIP_PLUS_MOVES"},
]

var level_num := 1
var rings: Node2D
var t := 0.0


static func show_for(parent: Node, n: int) -> TipScreen:
	var s := TipScreen.new()
	s.level_num = n
	parent.add_child(s)
	return s


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vs := get_viewport_rect().size
	var bg := ColorRect.new()
	bg.color = Color("2a0f6e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	rings = Node2D.new()
	rings.position = Vector2(vs.x * 0.5, vs.y * 0.44)
	add_child(rings)
	rings.draw.connect(_draw_rings)
	var tip: Dictionary = TIPS[(level_num - 1) % TIPS.size()]
	var card := Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var cy := vs.y * 0.45
	match tip["kind"]:
		"make":
			var cells: Array = tip["cells"]
			var gs := 150.0
			var maxx := 0
			var maxy := 0
			for c in cells:
				maxx = maxi(maxx, c[0])
				maxy = maxi(maxy, c[1])
			var block_h := (maxy + 1) * gs
			# Dikeyde ortalanmış sütun: başlık, taşlar, ok, özel taş, ad.
			var total := 120.0 + 40.0 + block_h + 40.0 + 120.0 + 300.0 + 30.0 + 110.0
			var y := cy - total * 0.5
			_title(card, tr(tip["title"]), y, Color("ffd23f"), 92)
			y += 120.0 + 40.0
			var ox := vs.x * 0.5 - (maxx + 1) * gs * 0.5
			var i := 0
			for c in cells:
				var g := _img(card, GEM[tip["gem"]], gs * 0.92, Vector2(ox + (c[0] + 0.5) * gs, y + (c[1] + 0.5) * gs))
				_pop_in(g, 0.08 * i)
				i += 1
			y += block_h + 40.0
			var arrow := Tutor.arrow_node(100.0)
			arrow.position = Vector2(vs.x * 0.5, y + 105.0)
			card.add_child(arrow)
			y += 120.0
			var res := _img(card, tip["result"], 300, Vector2(vs.x * 0.5, y + 150.0))
			_pop_in(res, 0.08 * i + 0.15)
			y += 300.0 + 30.0
			_title(card, "= " + tr(tip["name"]), y, Color.WHITE, 84)
		"combo":
			var total2 := 120.0 + 60.0 + 260.0 + 40.0 + 120.0 + 40.0 + 220.0
			var y2 := cy - total2 * 0.5
			_title(card, tr(tip["title"]), y2, Color("ffd23f"), 92)
			y2 += 180.0
			var a := _img(card, tip["a"], 250, Vector2(vs.x * 0.5 - 190, y2 + 130))
			var b := _img(card, tip["b"], 250, Vector2(vs.x * 0.5 + 190, y2 + 130))
			_pop_in(a, 0.0)
			_pop_in(b, 0.15)
			_title(card, "+", y2 + 130 - 75, Color("ffd23f"), 115)
			y2 += 300.0
			var arrow2 := Tutor.arrow_node(100.0)
			arrow2.position = Vector2(vs.x * 0.5, y2 + 105.0)
			card.add_child(arrow2)
			y2 += 160.0
			_title(card, tr(tip["name"]), y2, Color.WHITE, 72, vs.x - 120)
		"rocket_dir":
			var rp := "res://assets/specials/roket.png"
			var size := 230.0
			var gap := 300.0
			var ry := cy - 330.0
			var r1 := _img(card, rp, size, Vector2(vs.x * 0.5 - gap, ry))
			var r2 := _img(card, rp, size, Vector2(vs.x * 0.5 + gap, ry))
			r2.rotation = PI / 2
			_pop_in(r1, 0.0)
			_pop_in(r2, 0.15)
			# "YA DA" iki roketin tam ortasında, dikeyde de ortalı.
			_title(card, tr("TIP_OR"), ry - 64 * 0.65, Color("ffd23f"), 64)
			_puf(card, Vector2(vs.x * 0.5, cy + 30))
			_title(card, tr(tip["text"]), cy + 270, Color.WHITE, 76, vs.x - 120)
		_:
			_puf(card, Vector2(vs.x * 0.5, cy - 170))
			_title(card, tr(tip["text"]), cy + 110, Color.WHITE, 72, vs.x - 120)
	var load_l := UiKit.label(tr("LOADING"), 46, Color("e6d2ff"), 8)
	load_l.position = Vector2(0, vs.y - UiKit.bottom_inset(get_viewport()) - 230)
	load_l.size = Vector2(vs.x, 70)
	add_child(load_l)
	var dots := HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 22)
	dots.position = Vector2(0, load_l.position.y + 80)
	dots.size = Vector2(vs.x, 40)
	add_child(dots)
	for i in 3:
		var d := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("ffd23f")
		sb.set_corner_radius_all(14)
		d.add_theme_stylebox_override("panel", sb)
		d.custom_minimum_size = Vector2(26, 26)
		dots.add_child(d)
		var tw := d.create_tween().set_loops()
		tw.tween_interval(0.15 * i)
		tw.tween_property(d, "position:y", -18.0, 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(0.45 - 0.15 * i)


## Ekranı süre dolunca kayarak kapatır.
func close_after(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_property(self, "position:y", -80.0, 0.3).set_ease(Tween.EASE_IN)
	await tw.finished
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	t += delta
	rings.queue_redraw()


func _draw_rings() -> void:
	for i in 9:
		var r := 1200.0 - i * 130.0 + fmod(t * 40.0, 130.0)
		var a := 0.05 + i * 0.012
		rings.draw_circle(Vector2.ZERO, r, Color(0.6, 0.4, 1.0, a))


func _title(parent: Control, text: String, y: float, col := Color("ffd23f"), size := 80, w := 0.0) -> Label:
	var vs := get_viewport_rect().size
	var l := UiKit.label(text, size, col, int(size * 0.16), Color("2a0c5a"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if w > 0 else TextServer.AUTOWRAP_OFF
	var ww := w if w > 0 else vs.x
	l.position = Vector2((vs.x - ww) * 0.5, y)
	l.size = Vector2(ww, size * (2.8 if w > 0 else 1.3))
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	parent.add_child(l)
	return l


func _img(parent: Control, path: String, size: float, center: Vector2) -> TextureRect:
	var tr_ := TextureRect.new()
	tr_.texture = load(path)
	tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_.size = Vector2(size, size)
	tr_.position = center - tr_.size * 0.5
	tr_.pivot_offset = tr_.size * 0.5
	tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr_)
	return tr_


func _pop_in(c: Control, delay: float) -> void:
	c.scale = Vector2.ZERO
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.1)


func _puf(parent: Control, center: Vector2) -> void:
	var p := _img(parent, "res://assets/ui/puf.png", 380, center)
	var tw := p.create_tween().set_loops()
	tw.tween_property(p, "position:y", p.position.y - 22, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(p, "position:y", p.position.y, 0.9).set_trans(Tween.TRANS_SINE)
