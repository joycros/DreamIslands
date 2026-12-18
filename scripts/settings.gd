extends Node
## Oyuncu ayarları: müzik, ses, titreşim, dil. Telefonda saklanır.

const SAVE_PATH := "user://settings.json"
const LANGUAGES := ["en", "tr", "fr", "de", "pt", "es", "it", "nl", "pl", "id", "ru", "ja", "ko", "ar"]
## Dil seçme penceresinde her dil kendi adıyla (kendi alfabesiyle) görünür.
const LANGUAGE_NAMES := {
	"en": "English", "tr": "Türkçe", "fr": "Français", "de": "Deutsch", "pt": "Português",
	"es": "Español", "it": "Italiano", "nl": "Nederlands", "pl": "Polski", "id": "Bahasa Indonesia",
	"ru": "Русский", "ja": "日本語", "ko": "한국어", "ar": "العربية",
}
## Telefonların bildirdiği farklı kodlar (eski Android Endonezceyi "in" der).
const LANGUAGE_ALIASES := {"in": "id", "nb": "en", "iw": "en"}
## Latin dışı alfabeler için yedek yazı tipleri (Baloo'da olmayan harfler bunlardan gelir).
const FALLBACK_FONTS := [
	"res://assets/fonts/fallback_cyrillic.ttf",
	"res://assets/fonts/fallback_arabic.ttf",
	"res://assets/fonts/fallback_ja.ttf",
	"res://assets/fonts/fallback_ko.ttf",
]

var music := true
var sound := true
## Ses seviyeleri (0-1). Başlangıçta ikisi de kısık: efektler %50, müzik %40.
var sfx_volume := 0.5
var music_volume := 0.4
var vibration := true
var notifications := true
var _rtl := false
## Boşsa telefonun dili kullanılır.
var language := ""


func _ready() -> void:
	load_settings()
	_setup_fonts()
	apply_language()
	# Arapçada yazı sağdan sola yazılır ama ekran düzeni aynalanmaz (butonlar, çubuklar yerinde kalır).
	get_tree().root.set_layout_direction(Window.LAYOUT_DIRECTION_LTR)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	# Düzen soldan sağa kalır; Arapça yazıların kendisi sağdan sola dizilsin.
	if _rtl and (n is Label or n is Button):
		n.text_direction = Control.TEXT_DIRECTION_AUTO


## Ana yazı tipine yedekleri ekler: Rusça, Arapça, Japonca, Korece harfleri boş kutu çıkmasın.
func _setup_fonts() -> void:
	var main: Font = load("res://assets/fonts/Baloo2-ExtraBold.ttf")
	var fb: Array[Font] = []
	for p in FALLBACK_FONTS:
		if ResourceLoader.exists(p):
			fb.append(load(p))
	if main and not fb.is_empty():
		main.fallbacks = fb


func apply_language() -> void:
	var lang := language
	if lang == "":
		lang = OS.get_locale_language()
	lang = LANGUAGE_ALIASES.get(lang, lang)
	if not lang in LANGUAGES:
		lang = "en"
	TranslationServer.set_locale(lang)
	_rtl = lang == "ar"


func current_language() -> String:
	return TranslationServer.get_locale().substr(0, 2)


func set_language(code: String) -> void:
	language = code
	apply_language()
	save_settings()


func next_language() -> void:
	var i := LANGUAGES.find(current_language())
	language = LANGUAGES[(i + 1) % LANGUAGES.size()]
	apply_language()
	save_settings()


## Kısa titreşim (ayarlardan kapatılabilir).
func vibrate(ms := 18) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func save_settings() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"music": music, "sound": sound, "vibration": vibration, "language": language, "notifications": notifications,
			"sfx_volume": sfx_volume, "music_volume": music_volume,
		}))
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.apply_volumes()


func load_settings() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	music = bool(d.get("music", true))
	sound = bool(d.get("sound", true))
	vibration = bool(d.get("vibration", true))
	notifications = bool(d.get("notifications", true))
	language = str(d.get("language", ""))
	sfx_volume = clampf(float(d.get("sfx_volume", 0.5)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", 0.4)), 0.0, 1.0)
