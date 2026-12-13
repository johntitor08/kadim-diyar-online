extends Node
## Ses efektleri ve bölge müziği. Efektlerin bir kısmı hazır ses dosyasıdır (FILES), kalanı açılışta
## kodla sentezlenir. Müzik bulunulan bölgeye, kampa ve yakındaki boss'a göre yumuşak geçişle değişir.
## M tuşu sesi ve müziği açıp kapatır. Kaynaklar ve lisanslar: assets/LISANSLAR.md (hepsi CC0).

const RATE := 22050
const HEAR_RANGE := 750.0
const Zones := preload("res://scripts/zones.gd")

## Hazır efektler: ad -> [ses düzeyi (dB), varyant dosyaları...]. Her çalışta varyantlardan biri seçilir.
## Burada olmayan efektler (hurt, kill, loot, spin, dash) sentezle kalır.
const SFX_DIR := "res://assets/ses/"
const FILES := {
	"swing": [-2.0, "rpg_sound_pack/battle/swing.wav", "rpg_sound_pack/battle/swing2.wav",
		"rpg_sound_pack/battle/swing3.wav"],
	"hit": [0.0, "rpg_kenney/OGG/knifeSlice.ogg", "rpg_kenney/OGG/knifeSlice2.ogg", "rpg_kenney/OGG/chop.ogg"],
	"coin": [-2.0, "rpg_sound_pack/inventory/coin.wav", "rpg_sound_pack/inventory/coin2.wav",
		"rpg_sound_pack/inventory/coin3.wav"],
	"potion": [0.0, "rpg_sound_pack/inventory/bubble.wav", "rpg_sound_pack/inventory/bubble2.wav"],
	"heal": [0.0, "rpg_sound_pack/battle/spell.wav"],
	"levelup": [2.0, "jingles/OGG/jingles_NES/jingles_NES05.ogg"],
	"quest": [2.0, "jingles/OGG/jingles_STEEL/jingles_STEEL00.ogg"],
	"boss": [4.0, "rpg_sound_pack/NPC/giant/giant1.wav", "rpg_sound_pack/NPC/giant/giant3.wav",
		"rpg_sound_pack/NPC/giant/giant5.wav"],
}

## Müzik: parça adı -> dosya. Hangi durumda hangisinin çaldığı _pick_track()'te.
const MUSIC_DIR := "res://assets/muzik/"
const MUSIC := {
	"kamp": "kamp_town_theme.mp3",
	"cayir": "cayir_field_of_dreams.mp3",
	"mezarlik": "mezarlik_creepy_forest.ogg",
	"magara": "volkan_cave_theme.ogg",
	"boss": "boss_battle_theme_a.mp3",
}
const ZONE_MUSIC := {"meadow": "cayir", "graveyard": "mezarlik", "glacier": "magara",
	"volcano": "magara", "ocean": "cayir"}
const MUSIC_DB := -16.0
const MUSIC_FADE := 1.6
const CAMP_RADIUS := 650.0
const BOSS_MUSIC_RANGE := 900.0

var muted := false:
	set(v):
		muted = v
		for m in _music:
			m.stream_paused = v
var _active := false
var _streams: Dictionary = {}
var _gain: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: Array[AudioStreamPlayer] = []
var _music_cur := 0
var _track := ""
var _music_check := 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process_unhandled_key_input(false)
		return
	_active = true
	_build()
	_load_files()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)


func _process(delta: float) -> void:
	if not _active:
		return
	_music_check -= delta
	if _music_check > 0.0:
		return
	_music_check = 0.5
	if Network.is_dedicated:
		return
	var t := _pick_track()
	if t != _track:
		_switch_music(t)


## Yerel oyuncu yoksa (menü) kamp müziği; boss yakındaysa savaş müziği; çayırda kampın yanında kamp müziği.
func _pick_track() -> String:
	var lp = get_tree().get_first_node_in_group("local_player")
	if lp == null:
		return "kamp"
	var pos: Vector2 = lp.global_position
	for g in ["boss", "zone_boss"]:
		for b in get_tree().get_nodes_in_group(g):
			if b is Node2D and b.global_position.distance_to(pos) < BOSS_MUSIC_RANGE:
				return "boss"
	var zone := Zones.zone_at(pos)
	if zone == "meadow" and pos.distance_to(Zones.ZONES.meadow.entry) < CAMP_RADIUS:
		return "kamp"
	return ZONE_MUSIC.get(zone, "cayir")


func _switch_music(track: String) -> void:
	_track = track
	var stream = load(MUSIC_DIR + MUSIC[track])
	if stream == null:
		return
	stream.loop = true
	var old := _music[_music_cur]
	_music_cur = 1 - _music_cur
	var cur := _music[_music_cur]
	cur.stream = stream
	cur.volume_db = -40.0
	cur.play()
	cur.stream_paused = muted
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cur, "volume_db", MUSIC_DB, MUSIC_FADE)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, MUSIC_FADE)
		tw.chain().tween_callback(old.stop)


## FILES tablosundaki hazır sesleri yükler; dosyası bulunamayan efekt sentezle kalır.
func _load_files() -> void:
	for sound in FILES:
		var row: Array = FILES[sound]
		var list: Array[AudioStream] = []
		for path in row.slice(1):
			var st = load(SFX_DIR + path)
			if st is AudioStream:
				list.append(st)
		if not list.is_empty():
			_streams[sound] = list
			_gain[sound] = row[0]


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		muted = not muted
		Network.chat_received.emit("", "Ses kapatıldı (M)." if muted else "Ses açıldı (M).", true)


## pos verilirse ses yerel oyuncuya uzaklığa göre kısılır; uzaksa hiç çalmaz.
func play(sound: String, pos = null, volume_db := 0.0) -> void:
	if not _active or muted or Network.is_dedicated or not _streams.has(sound):
		return
	var db := volume_db
	if pos != null:
		var lp = get_tree().get_first_node_in_group("local_player")
		if lp == null:
			return
		var d: float = lp.global_position.distance_to(pos)
		if d > HEAR_RANGE:
			return
		db -= 18.0 * d / HEAR_RANGE
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	var st = _streams[sound]
	p.stream = st.pick_random() if st is Array else st
	p.volume_db = db - 8.0 + _gain.get(sound, 0.0)
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()


# --- Sentez ---

func _make(duration: float, f: Callable) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var v: float = clampf(f.call(t, t / duration), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


func _noise() -> float:
	return randf() * 2.0 - 1.0


## f0'dan f1'e doğrusal kayan sinüsün t anındaki değeri (d: toplam süre).
func _sweep(t: float, d: float, f0: float, f1: float) -> float:
	return sin(TAU * (f0 * t + (f1 - f0) * t * t / (2.0 * d)))


func _build() -> void:
	# Kılıç savurma: kısa hışırtı
	_streams["swing"] = _make(0.13, func(t: float, u: float) -> float:
		return _noise() * 0.16 * sin(u * PI) + _sweep(t, 0.13, 520.0, 200.0) * 0.1 * (1.0 - u))
	# Canavara isabet: tok vuruş
	_streams["hit"] = _make(0.1, func(t: float, u: float) -> float:
		return _sweep(t, 0.1, 220.0, 80.0) * 0.6 * pow(1.0 - u, 2.0) + _noise() * 0.3 * pow(1.0 - u, 4.0))
	# Oyuncu hasar aldı
	_streams["hurt"] = _make(0.16, func(t: float, u: float) -> float:
		return signf(_sweep(t, 0.16, 320.0, 140.0)) * 0.22 * (1.0 - u))
	# Canavar öldü
	_streams["kill"] = _make(0.26, func(t: float, u: float) -> float:
		return _noise() * 0.28 * pow(1.0 - u, 2.0) + _sweep(t, 0.26, 420.0, 80.0) * 0.4 * (1.0 - u))
	# Seviye atlama: yükselen dört nota
	var notes := [523.25, 659.25, 783.99, 1046.5]
	_streams["levelup"] = _make(0.62, func(t: float, _u: float) -> float:
		var i := mini(int(t / 0.11), 3)
		var local := t - i * 0.11
		var env := exp(-local * (4.0 if i == 3 else 9.0))
		return (sin(TAU * notes[i] * t) * 0.34 + sin(TAU * notes[i] * 2.0 * t) * 0.1) * env)
	# Altın
	_streams["coin"] = _make(0.17, func(t: float, u: float) -> float:
		return sin(TAU * (988.0 if t < 0.06 else 1319.0) * t) * 0.28 * (1.0 - u))
	# İksir
	_streams["potion"] = _make(0.32, func(t: float, u: float) -> float:
		return _sweep(t, 0.32, 300.0, 900.0) * 0.3 * sin(u * PI) * (0.6 + 0.4 * sin(TAU * 18.0 * t)))
	# Ganimet: parlak yükselen üç nota
	var loot_notes := [880.0, 1174.7, 1568.0]
	_streams["loot"] = _make(0.36, func(t: float, _u: float) -> float:
		var i := mini(int(t / 0.08), 2)
		var local := t - i * 0.08
		return (sin(TAU * loot_notes[i] * t) * 0.28 + sin(TAU * loot_notes[i] * 3.0 * t) * 0.05) * exp(-local * (5.0 if i == 2 else 12.0)))
	# Kasırga: dönen rüzgâr
	_streams["spin"] = _make(0.34, func(t: float, u: float) -> float:
		return (_noise() * 0.22 + _sweep(t, 0.34, 260.0, 520.0) * 0.12) * sin(u * PI) * (0.6 + 0.4 * sin(TAU * 14.0 * t)))
	# Atılma: kısa hızlı hışırtı
	_streams["dash"] = _make(0.16, func(t: float, u: float) -> float:
		return (_noise() * 0.2 + _sweep(t, 0.16, 300.0, 900.0) * 0.12) * sin(u * PI))
	# Şifa: yumuşak çan
	_streams["heal"] = _make(0.7, func(t: float, _u: float) -> float:
		var a := sin(TAU * 659.25 * t) * exp(-t * 4.0)
		var b := sin(TAU * 987.77 * t) * exp(-maxf(t - 0.12, 0.0) * 4.0) * (1.0 if t > 0.12 else 0.0)
		return (a + b) * 0.2 * (0.8 + 0.2 * sin(TAU * 7.0 * t)))
	# Görev: kısa zafer ezgisi
	var quest_notes := [392.0, 523.25, 659.25, 783.99]
	_streams["quest"] = _make(0.6, func(t: float, _u: float) -> float:
		var i := mini(int(t / 0.1), 3)
		var local := t - i * 0.1
		return (signf(sin(TAU * quest_notes[i] * t)) * 0.08 + sin(TAU * quest_notes[i] * t) * 0.18) * exp(-local * (3.5 if i == 3 else 8.0)))
	# Boss kükremesi
	_streams["boss"] = _make(0.9, func(t: float, u: float) -> float:
		return (sin(TAU * 65.0 * t) * 0.5 + sin(TAU * 98.0 * t) * 0.25 + _noise() * 0.1) \
			* sin(u * PI) * (0.7 + 0.3 * sin(TAU * 9.0 * t)))
