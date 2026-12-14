class_name Levels
extends RefCounted
## Bölüm dosyaları: her bölüm res://levels/level_NN.json içinde kendi dosyasıdır (asıl kaynak).
##
## Dosya biçimi (elle düzenlenebilir):
##   "moves": 25                      hamle sayısı
##   "colors": ["alev", "yildiz", ...] bölümde düşen taş renkleri (yildiz, kristal, yaprak, ay, alev)
##   "layout": ["SESA...", ...]        tahta; her harf bir kare, bütün satırlar eşit uzunlukta
##   "fog": ["...##...", ...]          isteğe bağlı çimen haritası (layout ile aynı boyda):
##                                    # ya da 1 açık çimen, 2 koyu çimen (iki kat), 3 kar (üç kat), . yok
##   "under": "fog"                    isteğe bağlı: çimen yerine eski rüya sisi (1-2 kat)
##   "stars": [4000, 6500, 9500]       1, 2, 3 yıldız puanları
##   (isteğe bağlı) "gold_level", "intro_obstacle", "booster_tut", "tutorial"
##
## Tahta harfleri:
##   A alev  E elmas  Y yaprak  S yıldız  M ay   (taşlar)
##   B tek katlı sandık  D iki katlı sandık  V kavanoz  G altın para
##   R roket  O bomba  F uçan top  K küre
##   x tahta dışı (boşluk)   . başta boş kare
## Hedefler (kaç sandık, kavanoz, sis) tahtadan otomatik sayılır.

const DIR := "res://levels"
const COLOR_KEYS := ["yildiz", "kristal", "yaprak", "ay", "alev"]
const TILE_CH := {"S": 0, "E": 1, "Y": 2, "M": 3, "A": 4}
const BOARD_CH := {"B": "B", "D": "C", "V": "V", "G": "G", "K": "L", "O": "b", "R": "r", "F": "f", "x": "x"}

static var _count := -1


## Kaç bölüm var: klasördeki level_NN.json dosyaları 1'den başlayıp aralıksız sayılır.
## (Telefonda klasör listelenemezse levels/index.json'daki liste kullanılır.)
static func count() -> int:
	if _count >= 0:
		return _count
	var nums := {}
	var dir := DirAccess.open(DIR)
	if dir:
		for f in dir.get_files():
			var name := f.trim_suffix(".remap").trim_suffix(".import")
			if name.begins_with("level_") and name.ends_with(".json"):
				nums[int(name.substr(6, name.length() - 11))] = true
	if nums.is_empty() and FileAccess.file_exists(DIR + "/index.json"):
		var idx = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/index.json"))
		if typeof(idx) == TYPE_DICTIONARY:
			for v in idx.get("levels", []):
				nums[int(v)] = true
	var n := 0
	while nums.has(n + 1):
		n += 1
	_count = maxi(n, 1)
	return _count


## Ham dosya (düzenlenebilir biçim).
static func read_source(n: int) -> Dictionary:
	var path := DIR + "/level_%02d.json" % n
	if not FileAccess.file_exists(path):
		return {"error": "Bölüm %d dosyası yok (%s)" % [n, path]}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY:
		return {"error": "Bölüm %d dosyası okunamadı: JSON yazımı bozuk (virgül, tırnak, köşeli parantez?)" % n}
	return d


## Oyunun kullandığı biçime çevrilmiş bölüm. Hata varsa {"error": "..."} döner.
static func load_level(n: int) -> Dictionary:
	var src := read_source(n)
	if src.has("error"):
		return src
	var errs := validate(src, n)
	if not errs.is_empty():
		return {"error": "\n".join(errs)}
	return to_game(src, n)


## Dosyayı denetler; her sorun için okunur bir satır döner.
static func validate(src: Dictionary, n: int) -> Array:
	var e := []
	var p := "Bölüm %d: " % n
	if not src.has("layout") or typeof(src["layout"]) != TYPE_ARRAY or src["layout"].is_empty():
		e.append(p + "\"layout\" (tahta) yok")
		return e
	var lay: Array = src["layout"]
	var w: int = String(lay[0]).length()
	if lay.size() > 9 or w > 9:
		e.append(p + "tahta en fazla 9x9 olabilir (şu an %d satır, %d sütun)" % [lay.size(), w])
	for y in lay.size():
		var row := String(lay[y])
		if row.length() != w:
			e.append(p + "%d. satırda %d harf var, ilk satırda %d (hepsi eşit olmalı)" % [y + 1, row.length(), w])
		for x in row.length():
			var ch := row[x]
			if not (TILE_CH.has(ch) or BOARD_CH.has(ch) or ch == "."):
				e.append(p + "%d. satır %d. harf '%s' tanınmıyor" % [y + 1, x + 1, ch])
	var moves = src.get("moves", 0)
	if typeof(moves) not in [TYPE_INT, TYPE_FLOAT] or int(moves) < 1:
		e.append(p + "\"moves\" (hamle) 1 veya daha büyük bir sayı olmalı")
	var cols = src.get("colors", [])
	if typeof(cols) != TYPE_ARRAY or cols.size() < 2:
		e.append(p + "\"colors\" en az 2 renk içermeli")
	else:
		for c in cols:
			if not c in COLOR_KEYS:
				e.append(p + "renk '%s' tanınmıyor (yildiz, kristal, yaprak, ay, alev)" % c)
	if src.has("fog"):
		var fog = src["fog"]
		if typeof(fog) != TYPE_ARRAY or fog.size() != lay.size():
			e.append(p + "\"fog\" (sis) satır sayısı tahtayla aynı olmalı")
		else:
			for y in fog.size():
				var fr := String(fog[y])
				if fr.length() != w:
					e.append(p + "sis %d. satırda %d işaret var, %d olmalı" % [y + 1, fr.length(), w])
				for ch in fr:
					if not ch in "#.123":
						e.append(p + "çimen haritasında yalnız # 1 2 3 ve . olabilir ('%s' var)" % ch)
						break
	var st = src.get("stars", [])
	if typeof(st) != TYPE_ARRAY or st.size() != 3:
		e.append(p + "\"stars\" 3 sayı olmalı (1, 2, 3 yıldız puanı)")
	return e


static func to_game(src: Dictionary, n: int) -> Dictionary:
	var lay: Array = src["layout"]
	var board := []
	var pieces := []
	var cnt := {"box": 0, "jar": 0}
	for y in lay.size():
		var row := String(lay[y])
		var b := ""
		var pc := ""
		for x in row.length():
			var ch := row[x]
			if TILE_CH.has(ch):
				b += "."
				pc += str(TILE_CH[ch])
			elif ch == ".":
				b += "."
				pc += "-"
			else:
				b += BOARD_CH[ch]
				pc += "."
				if ch == "B" or ch == "D":
					cnt["box"] += 1
				elif ch == "V":
					cnt["jar"] += 1
		board.append(b)
		pieces.append(pc)
	var out := {"name": "Bölüm %d" % n, "moves": int(src["moves"]), "colors": src["colors"],
		"board": board, "pieces": pieces, "stars": src["stars"]}
	var goals := {}
	if cnt["box"] > 0:
		goals["box"] = cnt["box"]
	if cnt["jar"] > 0:
		goals["jar"] = cnt["jar"]
	if src.has("fog"):
		var fog := []
		var total := 0
		for y in src["fog"].size():
			var fr := String(src["fog"][y])
			var s := ""
			for x in fr.length():
				var lvch := "1" if fr[x] == "#" else fr[x]
				var on: bool = lvch in "123" and String(lay[y])[x] != "x"
				s += lvch if on else "0"
				if on:
					total += 1
			fog.append(s)
		if total > 0:
			out["fog"] = fog
			goals["shadow"] = total
	if src.get("gold_level", false):
		out["gold_level"] = true
		goals = {"gold": 0}
	out["goals"] = goals
	for k in ["intro_obstacle", "booster_tut", "tutorial", "under"]:
		if src.has(k):
			out[k] = src[k]
	return out
