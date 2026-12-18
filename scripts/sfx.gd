extends Node
## Ses efektleri ve müzik (autoload "Sfx").
## - Efektler "SFX" kanalında, 14 oynatıcılık havuzdan çalar; aynı ses çok sık tetiklenirse seyreltilir.
## - Müzik "Music" kanalında; iki oynatıcıyla yumuşak geçiş (crossfade), bölüm sonunda kısılır (duck).
## - Seviyeler Settings.sfx_volume / music_volume (0-1); Settings.sound / music = sessize alma.

const SFX_DIR := "res://assets/sfx/"
const MUSIC_DIR := "res://assets/music/"
const POOL := 14

## Sesin kendi seviyesi (dB) ve aynı sesin en kısa tekrar aralığı (sn).
## Sık çalanlar (patlama, oturma, tık) kısık; büyük anlar dolgun.
const MIX := {
	"tik": [-6.0, 0.04], "sekme": [-4.0, 0.05], "pencere_ac": [-5.0, 0.08], "pencere_kapa": [-7.0, 0.08],
	"kaydet": [-3.0, 0.1], "hata": [-4.0, 0.15], "satin_alma": [-2.0, 0.2], "can_doldu": [-2.0, 0.2],
	"kilit_acildi": [-2.0, 0.2], "degistir": [-8.0, 0.05], "gecersiz": [-5.0, 0.1], "patlama": [-7.0, 0.045],
	"oturma": [-14.0, 0.09], "ozel_olusma": [-3.0, 0.08], "guclendirici": [-3.0, 0.1],
	"hedef_toplama": [-9.0, 0.06], "hedef_tamam": [-2.0, 0.15], "acilis": [-4.0, 0.3], "yildiz": [-1.0, 0.05],
	"altin": [-10.0, 0.05], "vazo_kirilma": [-4.0, 0.05], "kasa_kirilma": [-4.0, 0.05], "cimen_kesme": [-6.0, 0.05],
	"kar_dagilma": [-6.0, 0.05], "roket": [0.0, 0.06], "bomba": [0.0, 0.08], "ucan_top": [0.0, 0.08],
	"roket_bomba": [1.0, 0.2], "dev_bomba": [2.0, 0.2],
	"kure": [-2.0, 0.15], "kombo_patlama": [0.0, 0.2], "cekic": [-2.0, 0.1], "zipkin": [-2.0, 0.1],
	"capa": [-2.0, 0.1], "zar": [-2.0, 0.2], "son_hamleler": [-2.0, 0.5], "yeni_sahne": [-1.0, 0.3],
	"kazanma": [0.0, 0.5], "kaybetme": [-1.0, 0.5],
}

## Ses dosyasının başından en güçlü vuruşuna kadar geçen süre (sn)
const PEAK := {"roket": 0.21, "cekic": 0.02, "capa": 0.08, "kure": 0.02, "kombo_patlama": 0.06, "ozel_olusma": 0.2}

## Büyük güçlendirici sesleri ve onların altında susturulan sık sesler
const LOUD := ["roket", "bomba", "ucan_top", "roket_bomba", "dev_bomba", "kure", "kombo_patlama"]
const MINOR := ["patlama", "oturma", "hedef_toplama"]
var _quiet_until := 0.0

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_name := ""
var _music_tw: Tween
var _duck_tw: Tween
var _ui_frame := -1
var _tap_pending := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX")
	_ensure_bus("Music")
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	apply_volumes()
	# Tüm efektleri baştan yükle: ilk çalışta yükleme gecikmesi olmasın
	_preload.call_deferred()


func _preload() -> void:
	for n in MIX.keys():
		_stream(n)


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p


func _ensure_bus(name: String) -> void:
	if AudioServer.get_bus_index(name) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, name)
	AudioServer.set_bus_send(i, "Master")


## Ayarlardaki seviyeleri kanallara uygular (0 ya da sessiz = kapalı).
func apply_volumes() -> void:
	_set_bus("SFX", Settings.sfx_volume if Settings.sound else 0.0)
	_set_bus("Music", Settings.music_volume if Settings.music else 0.0)


func _set_bus(name: String, v: float) -> void:
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.001)
	# Kulağa doğrusal gelsin diye kare eğri
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))


func _stream(name: String, dir := SFX_DIR) -> AudioStream:
	var key := dir + name
	if not _streams.has(key):
		# Efektler WAV (çözme gecikmesi yok, anında çalar); müzik OGG
		var path := dir + name + (".wav" if dir == SFX_DIR else ".ogg")
		_streams[key] = load(path) if ResourceLoader.exists(path) else null
	return _streams[key]


## Efekt çal. pitch: perde (1 = normal), extra_db: ek seviye.
## from: sesin kaçıncı saniyesinden başlasın (vuruş anı görüntüyle çakışsın diye ön kısmı atlamak için).
func play(name: String, pitch := 1.0, extra_db := 0.0, from := 0.0) -> void:
	if not Settings.sound or Settings.sfx_volume <= 0.001:
		return
	var s := _stream(name)
	if s == null:
		return
	var mix: Array = MIX.get(name, [-4.0, 0.05])
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(name, -1.0)) < float(mix[1]):
		return
	# Güçlendirici patlarken sık çalan küçük sesler onu bastırmasın
	if name in LOUD:
		_quiet_until = now + 0.35
	elif name in MINOR and now < _quiet_until:
		return
	_last[name] = now
	if name != "tik":
		_ui_frame = Engine.get_process_frames()
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = float(mix[0]) + extra_db
	p.play(from)


## Görüntüdeki vuruş "delay" saniye sonra olacaksa: sesin en güçlü anı (PEAK) tam o ana denk gelecek şekilde çalar.
func play_hit(name: String, delay: float, pitch := 1.0) -> void:
	var pk: float = PEAK.get(name, 0.0) / maxf(pitch, 0.5)
	if delay > pk + 0.01:
		get_tree().create_timer(delay - pk).timeout.connect(func(): play(name, pitch))
	else:
		play(name, pitch, 0.0, maxf(pk - delay, 0.0) * pitch)


## Düğme dokunuşu: aynı karede başka bir arayüz sesi çalarsa (sekme, pencere...) tık sesi çalmaz.
func tap() -> void:
	if _tap_pending:
		return
	_tap_pending = true
	var f := Engine.get_process_frames()
	await get_tree().process_frame
	_tap_pending = false
	if _ui_frame >= f:
		return
	play("tik")


# ---------------------------------------------------------------- müzik

## Müziği değiştir (aynıysa dokunmaz); eskisi yumuşakça kısılır, yenisi açılır.
func play_music(name: String, fade := 1.0) -> void:
	if name == _music_name and _music_a.playing:
		unduck()
		return
	var s := _stream(name, MUSIC_DIR)
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_music_name = name
	if _duck_tw and _duck_tw.is_valid():
		_duck_tw.kill()
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	_music_a.stream = s
	_music_a.volume_db = -40.0
	_music_a.play()
	if _music_tw and _music_tw.is_valid():
		_music_tw.kill()
	_music_tw = create_tween().set_parallel()
	_music_tw.tween_property(_music_a, "volume_db", 0.0, fade).set_trans(Tween.TRANS_SINE)
	_music_tw.tween_property(_music_b, "volume_db", -60.0, fade).set_trans(Tween.TRANS_SINE)
	_music_tw.chain().tween_callback(_music_b.stop)


func stop_music(fade := 0.8) -> void:
	_music_name = ""
	if _music_tw and _music_tw.is_valid():
		_music_tw.kill()
	_music_tw = create_tween()
	_music_tw.tween_property(_music_a, "volume_db", -60.0, fade)
	_music_tw.tween_callback(_music_a.stop)


## Bölüm sonu gibi anlarda müzik kısılır (kazanma/kaybetme müziği öne çıksın).
func duck(db := -18.0, t := 0.4) -> void:
	if _duck_tw and _duck_tw.is_valid():
		_duck_tw.kill()
	_duck_tw = create_tween()
	_duck_tw.tween_property(_music_a, "volume_db", db, t)


func unduck(t := 0.8) -> void:
	if _duck_tw and _duck_tw.is_valid():
		_duck_tw.kill()
	_duck_tw = create_tween()
	_duck_tw.tween_property(_music_a, "volume_db", 0.0, t)
