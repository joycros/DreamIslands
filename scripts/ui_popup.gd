class_name UiPopup
extends Control
## Ortak pencere (v0.8): arka plan kararır, turkuaz gövde zıplayarak açılır; üstte altın çerçeveli
## başlık şeridi, sağ üstte kırmızı X. İçerik gövdenin içinde, istenirse krem kutuda.
## Kullanım: var p := UiPopup.open(parent, "Başlık"); p.body.add_child(...)

signal closed

const BANNER := preload("res://assets/ui2/baslik.png")
const CLOSE := "res://assets/ui2/kapat.png"
## Başlık şeridinin gövdenin üstünden taşan kısmı.
const BANNER_RISE := 92.0

var dim: ColorRect
var holder: Control
var panel: PanelContainer
var body: VBoxContainer
var close_btn: Control
var banner: TextureRect
var title_l: Label
var _closing := false


static func open(parent: Node, title: String, width := 880.0, closable := true) -> UiPopup:
	var p := UiPopup.new()
	p._build(title, width, closable)
	parent.add_child(p)
	return p


func _build(title: String, width: float, closable: bool) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	dim = ColorRect.new()
	dim.color = Color(0.02, 0.06, 0.1, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(holder)
	panel = PanelContainer.new()
	var sb := UiKit.panel_style()
	# Başlık şeridinin altında kalan pay
	sb.content_margin_top = 150
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(width, 0)
	holder.add_child(panel)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 30)
	panel.add_child(body)

	banner = TextureRect.new()
	banner.texture = BANNER
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_SCALE
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(banner)
	title_l = UiKit.label(title, 66, UiKit.CREAM, 14)
	banner.add_child(title_l)
	if closable:
		close_btn = UiKit.image_button(CLOSE, Vector2(124, 126), close)
		holder.add_child(close_btn)
	panel.resized.connect(_fit)


func _fit() -> void:
	holder.custom_minimum_size = panel.size
	var bw := panel.size.x + 56.0
	var bh := minf(bw * BANNER.get_height() / BANNER.get_width(), 250.0)
	banner.size = Vector2(bw, bh)
	banner.position = Vector2(-28.0, -BANNER_RISE)
	# Yazı: şeridin boyalı iç alanının ortası (yüksekliğin ~%42'si), X hesaba katılmaz.
	title_l.size = Vector2(bw * 0.74, bh * 0.5)
	title_l.position = Vector2(bw * 0.13, bh * 0.42 - title_l.size.y * 0.5)
	title_l.add_theme_font_size_override("font_size", 66)
	UiKit.shrink_to_fit(title_l, bw * 0.72, 30)
	if close_btn:
		close_btn.position = Vector2(panel.size.x - 74.0, -BANNER_RISE - 40.0)


func _ready() -> void:
	holder.modulate.a = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	_fit()
	UiKit.popup_in(dim, holder)


func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	UiKit.popup_out(self, dim, holder)


## Açıklama yazısı: turkuaz gövde üstünde krem, koyu kenarlı.
static func text(t: String, size := 44) -> Label:
	var l := UiKit.label(t, size, UiKit.CREAM, 9)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -int(size * 0.3))
	return l


## Krem kutunun içindeki koyu yazı.
static func box_text(t: String, size := 44) -> Label:
	var l := UiKit.label(t, size, UiKit.BOX_TEXT, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -int(size * 0.3))
	return l


## Krem iç kutu: içine dikey sıralı öğeler eklenir (dönen kutunun "Items" çocuğu).
static func box(min_h := 0.0) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiKit.box_style())
	pc.custom_minimum_size = Vector2(0, min_h)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.name = "Items"
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(v)
	return pc


## Butonu ortalamak için.
static func centered(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	return cc


## Resim (kutu içinde simge vb.)
static func picture(path: String, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(path)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
