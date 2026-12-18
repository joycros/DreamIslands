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
	# Android açılış ekranıyla aynı mor zemin: arada renk değişimi ya da boşluk yok
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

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

	# Açılış simgesi: Android'in gösterdiği simgeyle aynı yer ve boyutta durur, sonra pırıltıyla küçülüp kaybolur
	var icon := Sprite2D.new()
	icon.texture = load("res://assets/brand/simge_yuvarlak.png")
	var isz := vs.x * 150.0 / 411.0
	icon.scale = Vector2.ONE * isz / (icon.texture.get_width() * 600.0 / 800.0)
	icon.position = Vector2(vs.x * 0.5, vs.y * 0.5)
	add_child(icon)
	var poof := CPUParticles2D.new()
	poof.position = icon.position
	poof.emitting = false
	poof.one_shot = true
	poof.amount = 26
	poof.explosiveness = 1.0
	poof.lifetime = 0.6
	poof.spread = 180.0
	poof.initial_velocity_min = 220.0
	poof.initial_velocity_max = 480.0
	poof.gravity = Vector2.ZERO
	poof.damping_min = 300.0
	poof.damping_max = 450.0
	poof.scale_amount_min = 6.0
	poof.scale_amount_max = 12.0
	var pf := Gradient.new()
	pf.set_color(0, Color(1, 0.95, 0.7, 1))
	pf.set_color(1, Color(1, 1, 1, 0))
	poof.color_ramp = pf
	add_child(poof)
	var base := icon.scale
	var it := create_tween()
	it.tween_interval(0.3)
	it.tween_property(icon, "scale", base * 1.08, 0.12).set_trans(Tween.TRANS_SINE)
	it.tween_callback(func(): poof.emitting = true)
	it.tween_property(icon, "scale", base * 0.1, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	it.parallel().tween_property(icon, "modulate:a", 0.0, 0.2).set_delay(0.04)
	it.tween_callback(icon.queue_free)

	var tw := create_tween()
	tw.tween_interval(0.55)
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
	tw.tween_callback(func(): UiKit.crossfade_scene(self, "res://scenes/loading.tscn"))
	for a in args:
		if a.begins_with("--splash-shot="):
			var path := a.substr(14)
			for t in [0.25, 0.6, 1.0, 1.6]:  # örnek kareler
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
