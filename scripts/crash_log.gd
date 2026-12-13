extends Node
## Çökme kaydı: oyun sırasında önemli olayları (bölüm, hamle, patlama, bonus, ekranlar) ve her 2 saniyede
## bir durum özetini (kare hızı, düğüm sayısı, bellek) bir dosyaya yazar, her satırdan sonra diske işler.
## Oyun düzgün kapanmadan biterse (çökme), bir sonraki açılışta son kayıt "son çökme" olarak saklanır ve
## Ayarlar > Hata Kaydı'ndan kopyalanabilir.

const TRAIL := "user://iz.txt"
const LAST := "user://son_cokme.txt"
const FLAG := "user://acik.flag"
const MAX_LINES := 400

var crashed_last := false
var _f: FileAccess
var _lines := 0
var _t0 := 0
var _beat := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	# Önceki oturum açık kalmışsa (bayrak silinmemiş) çökmüştür.
	if FileAccess.file_exists(FLAG) and FileAccess.file_exists(TRAIL):
		crashed_last = true
		var prev := FileAccess.get_file_as_string(TRAIL)
		var g := _godot_log_tail()
		var w := FileAccess.open(LAST, FileAccess.WRITE)
		if w:
			w.store_string("Sürüm %s · %s\n%s\n--- Godot kaydı (son satırlar) ---\n%s" % [
				ProjectSettings.get_setting("application/config/version"), OS.get_model_name(), prev, g])
			w.close()
	_open_trail()
	_set_flag(true)
	crumb("Oyun açıldı. Cihaz: %s, Android/OS: %s %s, ekran %s" % [OS.get_model_name(), OS.get_name(), OS.get_version(), str(DisplayServer.screen_get_size())])


func _open_trail() -> void:
	_f = FileAccess.open(TRAIL, FileAccess.WRITE)
	_lines = 0


func _set_flag(on: bool) -> void:
	if on:
		var f := FileAccess.open(FLAG, FileAccess.WRITE)
		if f:
			f.store_string("1")
			f.close()
	elif FileAccess.file_exists(FLAG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FLAG))


## Bir olay satırı yazar ve hemen diske işler.
func crumb(msg: String) -> void:
	if _f == null:
		return
	if _lines >= MAX_LINES:
		_f.close()
		_open_trail()
		_f.store_line("(kayıt doldu, baştan başladı)")
	var t := (Time.get_ticks_msec() - _t0) / 1000.0
	_f.store_line("[%7.2f] %s" % [t, msg])
	_f.flush()
	_lines += 1


func _process(delta: float) -> void:
	_beat += delta
	if _beat >= 2.0:
		_beat = 0.0
		crumb("durum: fps %d, düğüm %d, nesne %d, bellek %.0f MB, video bellek %.0f MB" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_COUNT),
			OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_PREDELETE:
			# Arka plana alındı ya da kapatıldı: çökme sayılmaz.
			crumb("uygulama arka plana alındı/kapandı")
			_set_flag(false)
		NOTIFICATION_APPLICATION_RESUMED:
			crumb("uygulama geri geldi")
			_set_flag(true)


func last_report() -> String:
	if FileAccess.file_exists(LAST):
		return FileAccess.get_file_as_string(LAST)
	return ""


func current_trail() -> String:
	return FileAccess.get_file_as_string(TRAIL) if FileAccess.file_exists(TRAIL) else ""


func _godot_log_tail() -> String:
	# Bu oturumun kaydı godot.log; önceki oturumunki tarihli adla saklanır, en yenisini al.
	var d := DirAccess.open("user://logs")
	if d == null:
		return "(yok)"
	var files := []
	for f in d.get_files():
		if f.begins_with("godot") and f != "godot.log":
			files.append(f)
	if files.is_empty():
		return "(yok)"
	files.sort()
	var path: String = "user://logs/" + files[-1]
	var txt := FileAccess.get_file_as_string(path)
	var lines := txt.split("\n")
	return "\n".join(lines.slice(maxi(0, lines.size() - 60)))
