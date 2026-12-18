extends Node
## Oyuncu ilerlemesi: açılan bölümler, tamamlananlar, seçili bölüm. Telefonda saklanır.

const SAVE_PATH := "user://progress.json"
## Kayıt biçimi sürümü. Bulut eşitlemesi eklenince eski kayıtlar buna göre taşınır.
const SAVE_VERSION := 1
## Test sürümlerinde bütün bölümler açık olsun diye. Yayından önce false yapılacak.
const DEV_UNLOCK_ALL := true

## Can sistemi: en fazla 5 can, her 30 dakikada bir can dolar.
const MAX_LIVES := 5
const LIFE_SECONDS := 1800
## Bölüm başı güçlendiricileri bu bölümden itibaren açılır.
const BOOSTER_UNLOCK := 8
const BOOSTER_KEYS := ["globe", "bomb", "rocket"]
## Oyun içi güçlendiriciler ve açıldıkları bölüm.
const GAME_BOOSTERS := ["cekic", "zipkin", "capa", "zar"]
const GAME_BOOSTER_LEVEL := {"cekic": 12, "zipkin": 15, "capa": 17, "zar": 19}
## Ekonomi (altın).
const START_COINS := 1000
const WIN_COINS := [20, 35, 50]
const COINS_PER_MOVE := 2
const PLUS_MOVES_PRICE := [900, 1900, 2900]
const REFILL_LIVES_PRICE := 900
const START_BOOSTER_PRICE := [300, 800]
const GAME_BOOSTER_PRICE := [400, 1100]

var lives := MAX_LIVES
## Dolmakta olan canın sayılmaya başladığı an (Unix saniye). Canlar doluyken 0.
var life_ts := 0
var boosters := {"globe": 3, "bomb": 3, "rocket": 3}
## Bir sonraki bölüm başında tahtaya konacak güçlendiriciler (giriş penceresinde seçilir).
var start_boosters: Array = []
## Menü açılınca bu bölümün giriş penceresi açılsın (0 = açılmasın).
var open_level_popup := 0

var coins := START_COINS
var game_boosters := {"cekic": 0, "zipkin": 0, "capa": 0, "zar": 0}
## Bölüm başına en iyi yıldız ("3": 2 gibi).
var stars := {}
## Görülen tanıtım/öğretici ekranları.
var seen := {}
var player_id := ""
## Oyuncunun adı ("" = dile göre varsayılan "Kâşif") ve seçtiği avatar (1-9).
var player_name := ""
var avatar := 1
## Toplam yıldız: bölümlerde en iyi yıldız artınca sadece fark eklenir (tekrar oynayıp kasılamaz).
var total_stars := 0
## Ana sayfada verilecek güçlendirici hediyesi ("" = yok).
var pending_gift := ""
var unlocked := 1
var completed := {}
var current := 1
## Son değişiklik zamanı (Unix saniye). Bulut eşitlemesinde hangi kaydın yeni olduğunu gösterir.
var updated_at := 0


func _ready() -> void:
	load_progress()
	if player_id == "":
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		player_id = "%04d-%04d-%04d" % [rng.randi_range(1000, 9999), rng.randi_range(0, 9999), rng.randi_range(0, 9999)]
		save_progress()


func _now() -> int:
	return int(Time.get_unix_time_from_system())


## Geçen süreye göre dolan canları ekler.
func refresh_lives() -> void:
	if lives >= MAX_LIVES:
		lives = MAX_LIVES
		life_ts = 0
		return
	if life_ts <= 0:
		life_ts = _now()
	var gained := (_now() - life_ts) / LIFE_SECONDS
	if gained > 0:
		lives = mini(MAX_LIVES, lives + gained)
		life_ts += gained * LIFE_SECONDS
		if lives >= MAX_LIVES:
			life_ts = 0
		save_progress()


func lose_life() -> void:
	refresh_lives()
	if lives >= MAX_LIVES:
		life_ts = _now()
	lives = maxi(0, lives - 1)
	save_progress()


## Bir sonraki cana kalan saniye (canlar doluysa 0).
func seconds_to_next_life() -> int:
	refresh_lives()
	if lives >= MAX_LIVES:
		return 0
	return maxi(0, life_ts + LIFE_SECONDS - _now())


func use_boosters(keys: Array) -> void:
	for k in keys:
		boosters[k] = maxi(0, int(boosters.get(k, 0)) - 1)
	save_progress()


func add_coins(n: int) -> void:
	coins = maxi(0, coins + n)
	save_progress()


## Altın yeterse harcar ve true döner.
func spend(n: int) -> bool:
	if coins < n:
		Sfx.play("hata")
		return false
	coins -= n
	save_progress()
	Sfx.play("satin_alma")
	return true


func refill_lives() -> void:
	lives = MAX_LIVES
	life_ts = 0
	save_progress()


func best_stars(n: int) -> int:
	return int(stars.get(str(n), 0))


func set_stars(n: int, s: int) -> void:
	var old := best_stars(n)
	if s > old:
		total_stars += s - old
	stars[str(n)] = maxi(old, s)
	save_progress()


func _sum_best_stars() -> int:
	var t := 0
	for k in stars:
		t += int(stars[k])
	return t


## Hiç bölüm bitirmemiş (ilk kurulum) oyuncu.
func is_first_run() -> bool:
	return completed.is_empty()


## Görünen ad: kayıtlı ad yoksa dile göre "Kâşif".
func display_name() -> String:
	return player_name if player_name != "" else tr("DEFAULT_NAME")


func avatar_path(i := -1) -> String:
	return "res://assets/avatar/avatar_%d.png" % clampi(avatar if i < 0 else i, 1, 9)


func was_seen(key: String) -> bool:
	return seen.has(key)


func mark_seen(key: String) -> void:
	seen[key] = true
	save_progress()


func is_unlocked(n: int) -> bool:
	return DEV_UNLOCK_ALL or n <= unlocked


func is_completed(n: int) -> bool:
	return completed.has(str(n))


func next_level() -> int:
	return clampi(unlocked, 1, Levels.count())


func complete(n: int) -> void:
	completed[str(n)] = true
	unlocked = clampi(maxi(unlocked, n + 1), 1, Levels.count())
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
			"lives": lives,
			"life_ts": life_ts,
			"boosters": boosters,
			"coins": coins,
			"game_boosters": game_boosters,
			"stars": stars,
			"seen": seen.keys(),
			"player_id": player_id,
			"pending_gift": pending_gift,
			"player_name": player_name,
			"avatar": avatar,
			"total_stars": total_stars,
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
	unlocked = clampi(int(data.get("unlocked", 1)), 1, Levels.count())
	completed.clear()
	for k in data.get("completed", []):
		completed[str(k)] = true
	lives = clampi(int(data.get("lives", MAX_LIVES)), 0, MAX_LIVES)
	life_ts = int(data.get("life_ts", 0))
	var bs = data.get("boosters", {})
	if typeof(bs) == TYPE_DICTIONARY:
		for k in BOOSTER_KEYS:
			boosters[k] = maxi(0, int(bs.get(k, boosters[k])))
	coins = maxi(0, int(data.get("coins", START_COINS)))
	var gb = data.get("game_boosters", {})
	if typeof(gb) == TYPE_DICTIONARY:
		for k in GAME_BOOSTERS:
			game_boosters[k] = maxi(0, int(gb.get(k, 0)))
	var st = data.get("stars", {})
	if typeof(st) == TYPE_DICTIONARY:
		stars = st
	seen.clear()
	for k in data.get("seen", []):
		seen[str(k)] = true
	player_id = str(data.get("player_id", ""))
	pending_gift = str(data.get("pending_gift", ""))
	player_name = str(data.get("player_name", ""))
	avatar = clampi(int(data.get("avatar", 1)), 1, 9)
	# Eski kayıtta toplam yoksa: şimdiye kadarki en iyi yıldızların toplamı.
	total_stars = int(data.get("total_stars", _sum_best_stars()))
	refresh_lives()
