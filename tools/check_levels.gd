extends SceneTree
## Bölüm dosyalarını denetler: godot --headless --path . --script tools/check_levels.gd
## (KARSILASTIR=klasör verilirse eski biçimdeki dosyalarla birebir aynı mı diye de bakar.)

func _init() -> void:
	var n := Levels.count()
	var bad := 0
	var cmp := OS.get_environment("KARSILASTIR")
	for i in range(1, n + 1):
		var d := Levels.load_level(i)
		if d.has("error"):
			print("HATA ", d["error"])
			bad += 1
			continue
		if cmp != "":
			var old = JSON.parse_string(FileAccess.get_file_as_string(cmp + "/level_%02d.json" % i))
			for k in old.keys():
				if JSON.stringify(old[k]) != JSON.stringify(JSON.parse_string(JSON.stringify(d.get(k)))):
					print("FARK bölüm %d alan %s: eski=%s yeni=%s" % [i, k, JSON.stringify(old[k]), JSON.stringify(d.get(k))])
					bad += 1
			for k in d.keys():
				if not old.has(k):
					print("FARK bölüm %d fazladan alan %s" % [i, k])
					bad += 1
	# Telefonda klasör listelenemezse diye bölüm listesini index.json'a yazar.
	if bad == 0:
		var nums := []
		for i in range(1, n + 1):
			nums.append(i)
		var f := FileAccess.open("res://levels/index.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"levels": nums}))
	# Numara atlanmış mı (ör. 21 yok ama 22 var)
	var dir := DirAccess.open("res://levels")
	if dir:
		for fn in dir.get_files():
			if fn.begins_with("level_") and fn.ends_with(".json"):
				var k := int(fn.substr(6, fn.length() - 11))
				if k > n:
					print("UYARI: %s var ama bölüm %d eksik; %d sonrası oyunda görünmez" % [fn, n + 1, n])
					bad += 1
	print("BOLUM KONTROL: %d bölüm, %d sorun" % [n, bad])
	quit(1 if bad > 0 else 0)
