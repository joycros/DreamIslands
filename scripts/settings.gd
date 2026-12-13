extends Node
## Oyuncu ayarları: müzik, ses, titreşim, dil. Telefonda saklanır.

const SAVE_PATH := "user://settings.json"
const LANGUAGES := ["tr", "en"]
## Dil seçme penceresinde her dil kendi adıyla görünür.
const LANGUAGE_NAMES := {"tr": "Türkçe", "en": "English"}

var music := true
var sound := true
var vibration := true
var notifications := true
## Boşsa telefonun dili kullanılır.
var language := ""


func _ready() -> void:
	load_settings()
	apply_language()


func apply_language() -> void:
	var lang := language
	if lang == "":
		lang = OS.get_locale_language()
	if not lang in LANGUAGES:
		lang = "en"
	TranslationServer.set_locale(lang)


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
		}))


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
