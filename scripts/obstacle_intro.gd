class_name ObstacleIntro
extends Control
## Yeni engel tanıtımı: ekran kararır, büyük başlık, "Yeni engel!", parlayan engel resmi ve kâşif balonu. Dokununca kapanır.

signal closed

const DATA := {
	"box": {"tex": "res://assets/obstacles/sandik1.png", "name": "OB_BOX", "text": "OB_BOX_TEXT"},
	"shadow": {"tex": "res://assets/cimen/ikon_acik.png", "name": "OB_GRASS", "text": "OB_GRASS_TEXT"},
	"jar": {"tex": "res://assets/obstacles/vazo.png", "name": "OB_JAR", "text": "OB_JAR_TEXT"},
}

var kind := "box"
var ready_to_close := false


static func show_for(parent: Node, k: String) -> ObstacleIntro:
	var o := ObstacleIntro.new()
	o.kind = k
	parent.add_child(o)
	return o


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vs := get_viewport_rect().size
	var d: Dictionary = DATA[kind]
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.1, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var title := UiKit.label(tr(d["name"]), 120, Color.WHITE, 18)
	title.position = Vector2(0, vs.y * 0.18)
	title.size = Vector2(vs.x, 150)
	add_child(title)
	var sub := UiKit.label(tr("OB_NEW"), 60, Color("ffd23f"), 12)
	sub.position = Vector2(0, vs.y * 0.18 + 150)
	sub.size = Vector2(vs.x, 80)
	add_child(sub)
	var glow := TextureRect.new()
	glow.texture = load("res://assets/fx/glow.png")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.size = Vector2(620, 620)
	glow.position = Vector2(vs.x * 0.5 - 310, vs.y * 0.44 - 310)
	glow.modulate = Color(1, 0.85, 0.5, 0.75)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var icon := TextureRect.new()
	icon.texture = load(d["tex"])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(340, 340)
	icon.position = Vector2(vs.x * 0.5 - 170, vs.y * 0.44 - 170)
	icon.pivot_offset = Vector2(170, 170)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	icon.scale = Vector2.ZERO
	var tw := icon.create_tween()
	tw.tween_property(icon, "scale", Vector2(1.15, 1.15), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "scale", Vector2.ONE, 0.15)
	var gt := glow.create_tween().set_loops()
	gt.tween_property(glow, "modulate:a", 0.4, 0.8).set_trans(Tween.TRANS_SINE)
	gt.tween_property(glow, "modulate:a", 0.75, 0.8).set_trans(Tween.TRANS_SINE)
	var b := Tutor.bubble(tr(d["text"]), vs.x - 80)
	b.position = Vector2(40, vs.y * 0.62)
	add_child(b)
	var hint := UiKit.label(tr("TAP_TO_CONTINUE"), 42, Color("e6d2ff"), 8)
	hint.position = Vector2(0, vs.y * 0.62 + 330)
	hint.size = Vector2(vs.x, 60)
	add_child(hint)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(0.6).timeout
	ready_to_close = true


func _gui_input(e: InputEvent) -> void:
	if ready_to_close and e is InputEventMouseButton and e.pressed:
		ready_to_close = false
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.2)
		tw.tween_callback(func():
			closed.emit()
			queue_free())
