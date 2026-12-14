extends Control
## Joycros açılış animasyonu (~2 sn), ardından yükleme ekranı.

const BG := Color8(103, 4, 251)
const DURATION := 2.0

var stage: Node2D


func _ready() -> void:
	# Testler açılışı atlar.
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--autotest" or a.begins_with("--balance") or a.begins_with("--tut-shot") or a.begins_with("--ui-shot") or a.begins_with("--flow-shot") or a.begins_with("--fx-shot") or a.begins_with("--anim-shot") or a.begins_with("--rt-sim") or a.begins_with("--fx2-shot") or a.begins_with("--combo-shot") or a.begins_with("--bonus-shot") or a == "--bench" or a.begins_with("--gap-shot") or a.begins_with("--tip-shot") or a.begins_with("--lv-shot") or a.begins_with("--sp-shot") or a.begins_with("--chaos"):
			get_tree().change_scene_to_file.call_deferred("res://scenes/game.tscn")
			return
		if a.begins_with("--menu-shot"):
			get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")
			return

	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	# Android açılışındaki simge zemininden (mavi) Joycros moruna yumuşak geçiş
	bg.color = Color(0.133333, 0.666667, 0.941176)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	bg.create_tween().tween_property(bg, "color", BG, 0.3)

	stage = Node2D.new()
	add_child(stage)
	var vs := get_viewport_rect().size
	stage.position = Vector2(vs.x * 0.5, vs.y * 0.44)

	# Arkadaki yumuşak ışık
	var glow := Sprite2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.45))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 512
	gt.height = 512
	glow.texture = gt
	glow.scale = Vector2(1.9, 1.9)
	glow.modulate.a = 0.0
	stage.add_child(glow)

	# Logo parçaları (orijinal logodaki yerleriyle)
	var s := 0.8
	var chara := _sprite("res://assets/brand/joy_karakter.png", Vector2(-77.5, 71.5) * s, s)
	var star := _sprite("res://assets/brand/joy_yildiz.png", Vector2(231, -232.5) * s, s)
	var word := _sprite("res://assets/brand/joy_yazi.png", Vector2(0, 0), s / 0.459)
	word.position = Vector2(-13.0 * s / 0.459, (939 - 583) * s + 68 + 61 * s / 0.459)
	chara.scale = Vector2.ZERO
	star.scale = Vector2.ZERO
	word.modulate.a = 0.0
	var word_y := word.position.y
	word.position.y += 60

	var sparkles := CPUParticles2D.new()
	sparkles.position = star.position
	sparkles.emitting = false
	sparkles.one_shot = true
	sparkles.amount = 18
	sparkles.explosiveness = 1.0
	sparkles.lifetime = 0.7
	sparkles.spread = 180.0
	sparkles.initial_velocity_min = 140.0
	sparkles.initial_velocity_max = 320.0
	sparkles.gravity = Vector2.ZERO
	sparkles.damping_min = 200.0
	sparkles.damping_max = 300.0
	sparkles.scale_amount_min = 5.0
	sparkles.scale_amount_max = 10.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	sparkles.color_ramp = fade
	stage.add_child(sparkles)

	var tw := create_tween()
	tw.tween_property(glow, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(chara, "scale", Vector2(s, s) * 1.12, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.1)
	tw.tween_property(chara, "scale", Vector2(s, s), 0.12)
	tw.tween_callback(func(): sparkles.emitting = true)
	tw.parallel().tween_property(star, "scale", Vector2(s, s) * 1.25, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(star, "rotation", TAU, 0.35).from(-PI)
	tw.tween_property(star, "scale", Vector2(s, s), 0.12)
	tw.parallel().tween_property(word, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(word, "position:y", word_y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(chara, "scale", Vector2(s * 1.05, s * 0.95), 0.1)
	tw.tween_property(chara, "scale", Vector2(s, s), 0.12)
	tw.tween_interval(maxf(DURATION - 1.55, 0.2))
	tw.tween_callback(func(): UiKit.go_scene(self, "res://scenes/loading.tscn"))
	for a in args:
		if a.begins_with("--splash-shot="):
			var path := a.substr(14)
			for t in [0.25, 0.6, 1.0, 1.6]:
				await get_tree().create_timer(t - (0.0 if t == 0.25 else [0.25, 0.6, 1.0, 1.6][[0.25, 0.6, 1.0, 1.6].find(t) - 1])).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % int(t * 100)))


func _sprite(path: String, pos: Vector2, sc: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(path)
	sp.position = pos
	sp.scale = Vector2(sc, sc)
	stage.add_child(sp)
	return sp
