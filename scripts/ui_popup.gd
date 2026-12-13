class_name UiPopup
extends Control
## Ortak pencere: arka plan kararır, kurdeleli altın panel zıplayarak açılır, sağ üstte kapatma düğmesi.
## Kullanım: var p := UiPopup.open(parent, "Başlık"); p.body.add_child(...)

signal closed

var dim: ColorRect
var holder: Control
var panel: PanelContainer
var body: VBoxContainer
var close_btn: Control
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
	dim.color = Color(0.03, 0.01, 0.1, 0.75)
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
	sb.content_margin_left = 50
	sb.content_margin_right = 50
	sb.content_margin_top = 40
	sb.content_margin_bottom = 76
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(width, 0)
	holder.add_child(panel)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 28)
	panel.add_child(body)
	# Başlık kurdeleye sığsın: uzun başlıklarda yazı küçülür.
	var fs := 60
	if title.length() > 13:
		fs = maxi(40, int(60.0 * 13.0 / title.length()))
	var tl := UiKit.label(title, fs, Color.WHITE, 14)
	tl.custom_minimum_size = Vector2(0, 84)
	body.add_child(tl)
	if closable:
		close_btn = UiKit.image_button("res://assets/ui/btn_kapat.png", Vector2(120, 120), close)
		holder.add_child(close_btn)
	panel.resized.connect(_fit)


func _fit() -> void:
	holder.custom_minimum_size = panel.size
	if close_btn:
		close_btn.position = Vector2(panel.size.x - 100, -24)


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


## Açıklama yazısı (krem panel üstünde koyu mor).
static func text(t: String, size := 44) -> Label:
	var l := UiKit.label(t, size, Color("4a2a7a"), 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Butonu ortalamak için.
static func centered(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	return cc
