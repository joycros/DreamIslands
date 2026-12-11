class_name UiKit
extends RefCounted
## Ortak arayüz görselleri: ChatGPT ile çizilen butonlar ve paneller (9 dilimli).

const BUTTONS := {
	"green": preload("res://assets/ui/btn_yesil.png"),
	"orange": preload("res://assets/ui/btn_turuncu.png"),
	"purple": preload("res://assets/ui/btn_mor.png"),
}
const OUTLINES := {
	"green": Color("1d5410"),
	"orange": Color("7a3a08"),
	"purple": Color("2e0f6e"),
}
const PANEL := preload("res://assets/ui/panel_a.png")
const PORTRAIT_FRAME := preload("res://assets/ui/portre_cerceve.png")


## Renge göre buton türü (eski renk kodlarıyla uyumlu).
static func kind_for(bg: Color) -> String:
	if bg.g > bg.r and bg.g > bg.b:
		return "green"
	if bg.r > bg.b and bg.r > 0.7:
		return "orange"
	return "purple"


static func button_style(kind: String, square := false, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = BUTTONS[kind]
	var side := 66 if square else 90
	sb.texture_margin_left = side
	sb.texture_margin_right = side
	sb.texture_margin_top = 56
	sb.texture_margin_bottom = 66
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 6
	sb.content_margin_bottom = 22
	sb.modulate_color = tint
	return sb


static func style_button(b: Button, kind: String) -> void:
	var square := b.custom_minimum_size.x > 0 and b.custom_minimum_size.x < 260
	b.add_theme_stylebox_override("normal", button_style(kind, square))
	b.add_theme_stylebox_override("hover", button_style(kind, square))
	b.add_theme_stylebox_override("focus", button_style(kind, square))
	b.add_theme_stylebox_override("pressed", button_style(kind, square, Color(0.82, 0.82, 0.82)))
	b.add_theme_stylebox_override("disabled", button_style("purple", square, Color(0.45, 0.42, 0.55)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	b.add_theme_color_override("font_outline_color", OUTLINES[kind])
	b.add_theme_constant_override("outline_size", 14)


## Kurdeleli altın çerçeveli krem panel. Başlık kurdelenin üstüne gelir.
static func panel_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = PANEL
	sb.texture_margin_left = 60
	sb.texture_margin_right = 60
	sb.texture_margin_top = 150
	sb.texture_margin_bottom = 70
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 38
	sb.content_margin_bottom = 26
	return sb


## Kamera çentiği / durum çubuğu için üst boşluk (oyun koordinatlarında).
## Telefonun bildirdiği güvenli alan kullanılır; çentik yoksa da en az bir miktar boşluk bırakılır.
static func top_inset(vp: Viewport, minimum := 70.0) -> float:
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return minimum
	var scale := vp.get_visible_rect().size.y / float(win.y)
	var sa := DisplayServer.get_display_safe_area()
	return maxf(float(sa.position.y) * scale, minimum)


## Alttaki hareket çubuğu için boşluk.
static func bottom_inset(vp: Viewport, minimum := 24.0) -> float:
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return minimum
	var scale := vp.get_visible_rect().size.y / float(win.y)
	var sa := DisplayServer.get_display_safe_area()
	var bottom_gap := float(win.y - sa.end.y) if sa.size.y > 0 else 0.0
	return maxf(bottom_gap * scale, minimum)
