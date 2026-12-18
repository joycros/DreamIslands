class_name Shop
extends RefCounted
## Altınla satın alma pencereleri: güçlendiriciler, can doldurma. Gerçek parayla altın paketi Play Store aşamasında.

const GB_TEX := {
	"cekic": "res://assets/ui/gc_cekic.png",
	"zipkin": "res://assets/ui/gc_zipkin.png",
	"capa": "res://assets/ui/gc_capa.png",
	"zar": "res://assets/ui/gc_zar.png",
	"globe": "res://assets/specials/kure.png",
	"bomb": "res://assets/specials/bomba.png",
	"rocket": "res://assets/specials/roket.png",
}


static func tr_(k: String) -> String:
	return TranslationServer.translate(k)


## Altın simgeli fiyat etiketi.
static func price_row(n: int, size := 50, short := false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := TextureRect.new()
	ic.texture = load("res://assets/ui/altin.png")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(size, size) * 1.1
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	h.add_child(UiKit.label(UiKit.short_number(n) if short else str(n), size, Color.WHITE, 10))
	return h


## Fiyatlı yeşil düğme: tek satırda yazı + altın + fiyat, butonun boyalı iç alanında ortalı.
static func price_button(text: String, price: int, on_buy: Callable) -> Button:
	var b := UiKit.button("", "green", Vector2(330, 150), 40)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 30
	h.offset_right = -30
	h.offset_top = 12
	h.offset_bottom = -16
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := UiKit.label(text, 42, UiKit.CREAM, 10, Color("1d5410"))
	h.add_child(tl)
	var pr := price_row(price, 40)
	h.add_child(pr)
	b.add_child(h)
	# Uzun dillerde yazı küçülür
	b.resized.connect(func():
		var avail := b.size.x - 60.0 - pr.get_combined_minimum_size().x - 14.0
		tl.add_theme_font_size_override("font_size", 42)
		UiKit.shrink_to_fit(tl, avail, 22))
	b.pressed.connect(on_buy)
	return b


static func _icon(path: String, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Güçlendirici satın alma: 1 adet ya da 3'lü paket.
static func buy_booster(parent: Node, k: String, game_booster: bool, on_done: Callable) -> UiPopup:
	var prices: Array = Progress.GAME_BOOSTER_PRICE if game_booster else Progress.START_BOOSTER_PRICE
	var p := UiPopup.open(parent, tr_("BNAME_" + k.to_upper()), 880)
	var bx := UiPopup.box()
	bx.get_node("Items").add_child(UiPopup.centered(_icon(GB_TEX[k], 210)))
	bx.get_node("Items").add_child(UiPopup.box_text(tr_("BDESC_" + k.to_upper()), 40))
	p.body.add_child(bx)
	p.body.add_child(UiPopup.centered(coin_balance()))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	for i in 2:
		var cnt := 1 if i == 0 else 3
		var price: int = prices[i]
		row.add_child(price_button("x%d" % cnt, price, func():
			if Progress.spend(price):
				if game_booster:
					Progress.game_boosters[k] = Progress.game_boosters.get(k, 0) + cnt
				else:
					Progress.boosters[k] = Progress.boosters.get(k, 0) + cnt
				Progress.save_progress()
				p.close()
				on_done.call()
			else:
				not_enough(parent)))
	p.body.add_child(row)
	return p


static func buy_game_booster(parent: Node, k: String, on_done: Callable) -> UiPopup:
	return buy_booster(parent, k, true, on_done)


## Altın bakiyesi göstergesi.
static func coin_balance() -> Control:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0b3a4c")
	sb.border_color = Color("f3c35b")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(40)
	sb.content_margin_left = 26
	sb.content_margin_right = 30
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(price_row(Progress.coins, 46, true))
	return pc


static func not_enough(parent: Node) -> void:
	var p := UiPopup.open(parent, tr_("NO_COINS_TITLE"), 820)
	p.body.add_child(UiPopup.centered(_icon("res://assets/ui/altin_yigin.png", 260)))
	var nb := UiPopup.box(180)
	nb.get_node("Items").add_child(UiPopup.box_text(tr_("NO_COINS_TEXT"), 42))
	p.body.add_child(nb)
	var ok := UiKit.button(tr_("BTN_OK"), "green", Vector2(420, 140), 50)
	ok.pressed.connect(p.close)
	p.body.add_child(UiPopup.centered(ok))


## Canları altınla doldur.
static func refill_lives(parent: Node, on_done: Callable) -> void:
	var price := Progress.REFILL_LIVES_PRICE
	if Progress.spend(price):
		Progress.refill_lives()
		Sfx.play("can_doldu")
		on_done.call()
	else:
		not_enough(parent)
