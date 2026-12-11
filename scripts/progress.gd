extends Node
## Oyuncu ilerlemesi: açılan bölümler, tamamlananlar, seçili bölüm. Telefonda saklanır.

const SAVE_PATH := "user://progress.json"
## Kayıt biçimi sürümü. Bulut eşitlemesi eklenince eski kayıtlar buna göre taşınır.
const SAVE_VERSION := 1
const LEVEL_COUNT := 20
## Test sürümlerinde bütün bölümler açık olsun diye. Yayından önce false yapılacak.
const DEV_UNLOCK_ALL := true

var unlocked := 1
var completed := {}
var current := 1
## Son değişiklik zamanı (Unix saniye). Bulut eşitlemesinde hangi kaydın yeni olduğunu gösterir.
var updated_at := 0


func _ready() -> void:
	load_progress()


func is_unlocked(n: int) -> bool:
	return DEV_UNLOCK_ALL or n <= unlocked


func is_completed(n: int) -> bool:
	return completed.has(str(n))


func next_level() -> int:
	return clampi(unlocked, 1, LEVEL_COUNT)


func complete(n: int) -> void:
	completed[str(n)] = true
	unlocked = clampi(maxi(unlocked, n + 1), 1, LEVEL_COUNT)
	save_progress()


func save_progress() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		updated_at = int(Time.get_unix_time_from_system())
		f.store_string(JSON.stringify({
			"version": SAVE_VERSION,
			"updated_at": updated_at,
			"unlocked": unlocked,
			"completed": completed.keys(),
		}))


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	updated_at = int(data.get("updated_at", 0))
	unlocked = clampi(int(data.get("unlocked", 1)), 1, LEVEL_COUNT)
	completed.clear()
	for k in data.get("completed", []):
		completed[str(k)] = true
