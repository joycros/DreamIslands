class_name Regions
extends RefCounted
## Bölgeler ve sahneler. Her bölge res://regions/region_NN.json dosyasında:
##   name  : bölge adının çeviri anahtarı (örn. "ISLAND_1")
##   first, last : bölgenin ilk ve son bölümü
##   scenes: [{from, name, menu, level, thumb}] — "from" bölümüne gelince o sahne açılır.
##           menu = ana menü resmi (karakterli), level = bölüm arka planı (karaktersiz, bulanık),
##           thumb = Kâşif Günlüğü için küçük resim.
## Sahne sayısı bölgeye göre değişebilir. Yeni bölge = yeni dosya.

static var _cache: Array = []


static func all() -> Array:
	if not _cache.is_empty():
		return _cache
	var n := 1
	while true:
		var path := "res://regions/region_%02d.json" % n
		if not FileAccess.file_exists(path):
			break
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(d) != TYPE_DICTIONARY:
			push_error("Bölge dosyası okunamadı: " + path)
			break
		d["index"] = n
		_cache.append(d)
		n += 1
	return _cache


static func count() -> int:
	return all().size()


## Bölümün bölgesi (bulunamazsa son bölge).
static func of_level(n: int) -> Dictionary:
	var rs := all()
	if rs.is_empty():
		return {}
	for r in rs:
		if n >= int(r["first"]) and n <= int(r["last"]):
			return r
	return rs[-1]


## Bölümün sahnesi: bölgede "from" değeri bölüme en yakın (aşmayan) sahne.
static func scene_of_level(n: int) -> Dictionary:
	var r := of_level(n)
	if r.is_empty():
		return {}
	var best: Dictionary = r["scenes"][0]
	for s in r["scenes"]:
		if int(s["from"]) <= n:
			best = s
	return best


## Bölüm ekranının arka planı.
static func level_bg(n: int) -> String:
	var s := scene_of_level(n)
	return s.get("level", "res://assets/scenes/r1_s1_bolum.jpg")


## Sahnenin bölge içindeki sırası (1'den).
static func scene_index(n: int) -> int:
	var r := of_level(n)
	var i := 0
	for s in r.get("scenes", []):
		if int(s["from"]) <= n:
			i += 1
	return maxi(i, 1)


## Oyuncunun ulaştığı bölüme göre sahne açık mı.
static func is_scene_open(s: Dictionary, reached: int) -> bool:
	return int(s["from"]) <= reached
