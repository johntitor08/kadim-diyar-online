extends Node
## Ağ yönetimi: sunucu/istemci kurulumu, oyuncu kaydı ve sohbet.
## Sunucu (peer id 1) otoritedir: canavarlar, can, XP, seviye, altın, eşya ve görevler sunucuda hesaplanır.
## Masaüstü oyuncular ENet (UDP) ile, tarayıcı oyuncuları WebSocket (TCP, port + 1) ile bağlanır.

signal game_started
signal game_ended(reason: String)
signal join_failed(reason: String)
signal player_registered(id: int, player_name: String)
signal player_left(id: int)
signal chat_received(sender: String, text: String, is_system: bool)
signal party_invited(from_name: String)

## Protokol sürümü: RPC imzaları ya da senkronlanan alanlar değişince artır.
const VERSION := 10         # ağ protokolü (uyumsuz istemci reddedilir)
const GAME_VERSION := "1.7.0"
const DEFAULT_PORT := 7820  # 7777 bu makinede MyCity sunucusunda
const WS_PORT_OFFSET := 1   # tarayıcılar için WebSocket portu: DEFAULT_PORT + 1
const MAX_PLAYERS := 16
## Resmi sunucu: playit UDP tüneli -> sunucu makinesinde 127.0.0.1:7820
const OFFICIAL_ADDRESS := "scooter-regs.tun.ply.gg:37826"
const WEB_AUTO_ADDRESS := "Otomatik"
const IDENTITY_PATH := "user://kimlik.cfg"
const DualPeer := preload("res://scripts/dual_peer.gd")
const Look := preload("res://scripts/look.gd")
const Achievements := preload("res://scripts/achievements.gd")
const AUTH_ROUNDS := 2000         # sunucudaki şifre özeti tur sayısı
const AUTH_MAX_FAILS := 5         # bu kadar yanlış denemeden sonra ...
const AUTH_LOCK_SECONDS := 30.0   # ... hesap bu kadar saniye kilitlenir
const MSG_WRONG_PASSWORD := "Şifre yanlış."
## ENet datagramları sıkıştırılır (iki taraf da aynı yöntemi kullanmalı). Sıkıştırmasız tam boy
## datagramlar (~1400 bayt) playit tünelinde yol MTU'suna takılıp sessizce düşüyordu; ENet onları
## sonsuza dek yeniden gönderdiği için o istemcinin güvenilir kanalı kilitleniyordu (iki oyuncu
## aynı anda girince). Sıkıştırma datagramları küçültür ve bant genişliğini de azaltır.
const ENET_COMPRESSION := ENetConnection.COMPRESS_RANGE_CODER
const PARTY_MAX := 4
const PARTY_INVITE_TIME := 60.0
const PARTY_PREFIX := "[Grup] "   # grup sohbeti göndereninin önüne eklenir (arayüz yeşil gösterir)
const COMMAND_HELP := "Komutlar: /grup Ad (gruba çağır) • /kabul • /red • /ayril (gruptan çık) • /g mesaj (grup sohbeti) • /unvan Ad (unvan seç; boş: kaldır)"

var player_names: Dictionary = {}  # peer_id -> isim (yalnızca sunucuda dolu)
var player_keys: Dictionary = {}   # peer_id -> kayıt anahtarı (yalnızca sunucuda dolu)
var player_looks: Dictionary = {}  # peer_id -> görünüm (yalnızca sunucuda dolu)
var local_name := "Gezgin%d" % randi_range(100, 999)
var local_look: Dictionary = {}
var is_dedicated := false
var bot_mode := false  # test için: oyuncu kendi kendine savaşır
var bot_zone := ""      # test botu bu bölgeye geçip orada avlanır
var bot_pvp := false    # --bot-pvp: test botu PvP açar ve yakındaki PvP oyuncusuna saldırır

## Bu cihazın kimliği: sunucu ilerlemeyi (seviye, altın, eşya) bu anahtarla saklar.
var client_key := ""
var local_auth := ""        # şifre ön özeti (password_digest) ya da "" (şifresiz oyun)
var remember_password := true
var saved_auth := ""        # "Beni hatırla": kimlik.cfg'deki ön özet ...
var saved_auth_name := ""   # ... ve hangi isim için olduğu
var accounts = null         # sunucu: hesapları tutan SaveStore (world.gd atar)
var _login_fails := {}      # sunucu: küçük harf isim -> [yanlış deneme, kilit bitişi]
var key_from_cli := false  # --key= ile verildiyse diske yazılmaz
## Sunucu ayarları (komut satırından değiştirilebilir)
var save_path := "user://kayit.json"
var boss_interval := 240.0
var zone_boss_interval := 180.0  # Ejderha / Kraken: bölgede oyuncu varken bu kadar saniyede bir
var goblin_interval := 480.0     # Hazine Goblini: çayırda oyuncu varken bu kadar saniyede bir
var pos_log := false   # --konum-log: oyuncu konumlarını zaman damgasıyla yazar (senkron ölçümü)
## Gün/gece: oyun içi bir gün bu kadar saniye sürer; saat sunucunun saatinden hesaplanır.
var day_length := 720.0
var clock_offset := 0.0   # sunucu saati - yerel saat (giriş sırasında eşitlenir)
var forced_hour := -1.0   # --saat=H: saati sabitler (görsel kontrol)
var bot_invite := ""      # --bot-davet=Ad: test botu bu oyuncuyu gruba çağırır
var _parties := {}        # sunucu: grup no -> [peer_id]
var _party_invites := {}  # sunucu: çağrılan peer -> [çağıran peer, bitiş zamanı]
var _next_party := 1
var test_mode := false  # --test-modu: ganimet şansı yüksek, görevler kısa, portal seviyesi yok, başlangıç altını 500


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	local_look = Look.random_look()
	_load_identity()
	# Ortak arayüz teması: hiçbir arayüz düğümü oluşmadan önce (autoload) uygulanmalı.
	preload("res://scripts/ui_theme.gd").apply(ThemeDB.get_default_theme())


func _exit_tree() -> void:
	# Oyun kapanırken bağlantıları kapat (ENet/WebSocket nesneleri sızmasın).
	if is_online():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func is_online() -> bool:
	return not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


func is_web() -> bool:
	return OS.has_feature("web")


# --- Kimlik (isim + görünüm + kayıt anahtarı) ---

func _load_identity() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(IDENTITY_PATH) != OK:
		return
	client_key = str(cfg.get_value("kimlik", "anahtar", ""))
	var saved_name := str(cfg.get_value("kimlik", "isim", ""))
	if not saved_name.is_empty():
		local_name = _sanitize_name(saved_name)
	saved_auth = str(cfg.get_value("kimlik", "sifre_ozet", ""))
	saved_auth_name = str(cfg.get_value("kimlik", "sifre_isim", ""))
	var saved_look = cfg.get_value("kimlik", "gorunum", {})
	if saved_look is Dictionary and not saved_look.is_empty():
		local_look = Look.sanitize(saved_look)


func _ensure_identity() -> void:
	if not _valid_key(client_key):
		client_key = _random_key()
		key_from_cli = false
	save_identity()


## İsmi, görünümü ve anahtarı diske yazar (test botları ve --key= ile verilen anahtar yazılmaz).
func save_identity() -> void:
	if key_from_cli or bot_mode:
		return
	var cfg := ConfigFile.new()
	cfg.load(IDENTITY_PATH)
	if _valid_key(client_key):
		cfg.set_value("kimlik", "anahtar", client_key)
	cfg.set_value("kimlik", "isim", local_name)
	cfg.set_value("kimlik", "gorunum", Look.sanitize(local_look))
	if _valid_auth(saved_auth):
		cfg.set_value("kimlik", "sifre_ozet", saved_auth)
		cfg.set_value("kimlik", "sifre_isim", saved_auth_name)
	else:
		if cfg.has_section_key("kimlik", "sifre_ozet"):
			cfg.erase_section_key("kimlik", "sifre_ozet")
		if cfg.has_section_key("kimlik", "sifre_isim"):
			cfg.erase_section_key("kimlik", "sifre_isim")
	cfg.save(IDENTITY_PATH)


# --- Şifreli hesaplar ---
# İstemci şifrenin kendisini göndermez: isimle tuzlanmış SHA-256 ön özetini gönderir.
# Sunucu bu ön özeti hesaba özel rastgele tuzla AUTH_ROUNDS tur daha özetleyip saklar;
# kayıt dosyası ele geçse de şifre ya da gönderilecek ön özet doğrudan okunamaz.

static func password_digest(player_name: String, password: String) -> String:
	return ("kadim-diyar:%s:%s" % [player_name.to_lower(), password]).sha256_text()


## Menü/komut satırı: şifre boşsa ve bu isim için hatırlanan bir ön özet varsa o kullanılır.
func set_password(player_name: String, password: String) -> void:
	var n := _sanitize_name(player_name)
	if not password.is_empty():
		local_auth = password_digest(n, password)
	elif saved_auth_name.to_lower() == n.to_lower() and _valid_auth(saved_auth):
		local_auth = saved_auth
	else:
		local_auth = ""


func has_saved_password(player_name: String) -> bool:
	return _valid_auth(saved_auth) and saved_auth_name.to_lower() == _sanitize_name(player_name).to_lower()


func forget_password() -> void:
	saved_auth = ""
	saved_auth_name = ""
	save_identity()


func _valid_auth(auth: String) -> bool:
	return auth.length() == 64 and auth.is_valid_hex_number()


func _slow_hash(salt: String, auth: String) -> String:
	var h := (salt + auth).sha256_buffer()
	var salt_bytes := salt.to_utf8_buffer()
	for i in AUTH_ROUNDS:
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(h)
		ctx.update(salt_bytes)
		h = ctx.finish()
	return h.hex_encode()


## Sunucu: girişi denetler. {"error": metin} ya da {"key": kayıt anahtarı, "note": oyuncuya bilgi}.
func _login(player_name: String, key: String, auth: String) -> Dictionary:
	var name_l := player_name.to_lower()
	var acc: Dictionary = accounts.get_account(name_l) if accounts != null else {}
	var now := Time.get_unix_time_from_system()
	if not acc.is_empty():
		if auth.is_empty():
			return {"error": "\"%s\" şifreli bir hesap. Şifreni gir ya da başka bir isim seç." % player_name}
		var fail: Array = _login_fails.get(name_l, [0, 0.0])
		if now < float(fail[1]):
			return {"error": "Çok fazla yanlış deneme. %d sn sonra yeniden dene." % ceili(float(fail[1]) - now)}
		if not _valid_auth(auth) or _slow_hash(str(acc.get("salt", "")), auth) != str(acc.get("hash", "")):
			fail[0] = int(fail[0]) + 1
			if int(fail[0]) >= AUTH_MAX_FAILS:
				fail = [0, now + AUTH_LOCK_SECONDS]
			_login_fails[name_l] = fail
			print("[Hesap] %s: şifre yanlış" % player_name)
			return {"error": MSG_WRONG_PASSWORD}
		_login_fails.erase(name_l)
		if player_keys.values().has(str(acc.get("key", ""))):
			return {"error": "Bu hesap zaten oyunda."}
		print("[Hesap] %s giriş yaptı" % player_name)
		return {"key": str(acc.get("key", "")), "note": "Hesabına giriş yapıldı."}
	var bound: String = accounts.account_of_key(key) if accounts != null and _valid_key(key) else ""
	if auth.is_empty():
		if bound != "":
			# Cihazın ilerlemesi bir hesaba taşınmış: şifresiz isimle o ilerleme kullanılamaz.
			return {"key": "", "note": "Bu cihazın ilerlemesi \"%s\" hesabında. Kaydetmek için o hesapla gir; şimdilik misafirsin." % bound}
		return {"key": key if _valid_key(key) else ""}
	if not _valid_auth(auth):
		return {"error": "Geçersiz şifre."}
	# Yeni hesap: cihazın mevcut ilerlemesi (başka hesaba bağlı değilse) hesaba taşınır.
	var acc_key := key if _valid_key(key) and bound == "" else _random_key()
	var salt := _random_key()
	accounts.put_account(name_l, {"name": player_name, "salt": salt, "hash": _slow_hash(salt, auth),
		"key": acc_key, "created": int(now)})
	accounts.flush()
	print("[Hesap] %s oluşturuldu" % player_name)
	return {"key": acc_key, "note": "Hesap oluşturuldu. Bir dahaki girişte aynı isim ve şifreyi kullan."}


func _random_key() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	if bytes.size() == 16:
		return bytes.hex_encode()
	var key := ""
	for i in 4:
		key += "%08x" % randi()
	return key


func _valid_key(key: String) -> bool:
	if key.length() < 8 or key.length() > 64:
		return false
	for c in key:
		if not (c in "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"):
			return false
	return true


# --- Sunucu kur / katıl ---

func host(port: int, player_name: String, dedicated := false, password := "") -> Error:
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_server(port, MAX_PLAYERS)
	if err != OK:
		return err
	enet.host.compress(ENET_COMPRESSION)
	# Tarayıcılar UDP kullanamaz: aynı oyuna WebSocket ile (port + 1, TCP) bağlanırlar.
	var ws := WebSocketMultiplayerPeer.new()
	var ws_err := ws.create_server(port + WS_PORT_OFFSET)
	if ws_err == OK:
		var dual := DualPeer.new()
		dual.setup(enet, ws)
		multiplayer.multiplayer_peer = dual
	else:
		print("[Ağ] UYARI: WebSocket portu %d açılamadı (%s), yalnızca UDP." % [port + WS_PORT_OFFSET, error_string(ws_err)])
		multiplayer.multiplayer_peer = enet
	is_dedicated = dedicated
	player_names.clear()
	player_keys.clear()
	player_looks.clear()
	print("[Ağ] Sunucu %d portunda başlatıldı%s." % [port, " (dedicated)" if dedicated else ""])
	if ws_err == OK:
		print("[Ağ] Tarayıcılar için WebSocket %d portunda." % (port + WS_PORT_OFFSET))
	game_started.emit()
	if not dedicated:
		local_name = _sanitize_name(player_name)
		set_password(local_name, password)
		_ensure_identity()
		var login := _login(local_name, client_key, local_auth)
		if login.has("error"):
			leave(login.error)
			return ERR_UNAUTHORIZED
		_remember_login()
		player_names[1] = local_name
		player_keys[1] = login.key
		player_looks[1] = Look.sanitize(local_look)
		player_registered.emit(1, local_name)
		if login.has("note"):
			_login_note.call_deferred(login.note)
	return OK


## "adres:port" biçimini ayırır; port yazılmamışsa default_port kullanılır.
func split_address(address: String, default_port: int) -> Array:
	address = address.strip_edges()
	var i := address.rfind(":")
	if i > 0 and address.count(":") == 1 and address.substr(i + 1).is_valid_int():
		var p := address.substr(i + 1).to_int()
		if p > 0 and p < 65536:
			return [address.left(i), p]
	return [address, default_port]


func join(address: String, port: int, player_name: String, password := "") -> Error:
	address = address.strip_edges()
	local_name = _sanitize_name(player_name)
	set_password(local_name, password)
	if is_web() or address.begins_with("ws://") or address.begins_with("wss://"):
		var ws := WebSocketMultiplayerPeer.new()
		var ws_err := ws.create_client(address)
		if ws_err != OK:
			return ws_err
		multiplayer.multiplayer_peer = ws
	else:
		var target := split_address(address, port)
		address = target[0]
		port = target[1]
		var enet := ENetMultiplayerPeer.new()
		var err := enet.create_client(address, port)
		if err != OK:
			return err
		enet.host.compress(ENET_COMPRESSION)
		multiplayer.multiplayer_peer = enet
		address = "%s:%d" % [address, port]
	_ensure_identity()
	print("[Ağ] %s adresine bağlanılıyor..." % address)
	return OK


func leave(reason := "") -> void:
	if is_online():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online_count = -1
	game_ended.emit(reason)
	player_names.clear()
	player_keys.clear()
	player_looks.clear()
	is_dedicated = false


# --- Bağlantı olayları ---

func _on_connected_to_server() -> void:
	print("[Ağ] Sunucuya bağlanıldı. ID: %d" % multiplayer.get_unique_id())
	game_started.emit()
	_register.rpc_id(1, local_name, client_key, VERSION, Look.sanitize(local_look), local_auth)


func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	join_failed.emit("Bağlantı kurulamadı.")


func _on_server_disconnected() -> void:
	leave("Sunucu bağlantısı koptu.")


func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		print("[Ağ] Peer bağlandı: %d" % id)


func _on_peer_disconnected(id: int) -> void:
	if not multiplayer.is_server() or not player_names.has(id):
		return
	var left_name: String = player_names[id]
	_party_leave(id, false)
	_party_invites.erase(id)
	player_names.erase(id)
	player_left.emit(id)
	player_keys.erase(id)
	player_looks.erase(id)
	broadcast_system("%s oyundan ayrıldı." % left_name)


## Eski sürümler görünüm göndermez; varsayılan değer sayesinde sürüm uyarısını yine de alırlar.
@rpc("any_peer", "reliable")
func _register(player_name: String, key: String, version: int, look: Dictionary = {}, auth: String = "") -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if player_names.has(id):
		return
	if version != VERSION:
		print("[Ağ] Peer %d reddedildi: sürüm %d (sunucu %d)" % [id, version, VERSION])
		_rejected.rpc_id(id, "Sürüm uyumsuz: oyunun güncel sürümünü indir (sunucu v%d, sen v%d)." % [VERSION, version])
		return
	player_name = _sanitize_name(player_name)
	var login := _login(player_name, key, auth)
	if login.has("error"):
		print("[Ağ] Peer %d (%s) reddedildi: %s" % [id, player_name, login.error])
		_rejected.rpc_id(id, login.error)
		return
	player_names[id] = player_name
	player_keys[id] = login.key
	player_looks[id] = Look.sanitize(look)
	_login_ok.rpc_id(id, login.get("note", ""), Time.get_unix_time_from_system(), day_length)
	var dual := multiplayer.multiplayer_peer as DualPeer
	var via := " (tarayıcı)" if dual != null and dual.is_web_peer(id) else ""
	print("[Ağ] %s kaydoldu%s." % [player_names[id], via])
	player_registered.emit(id, player_names[id])
	broadcast_system("%s oyuna katıldı." % player_names[id])


@rpc("authority", "reliable")
func _rejected(reason: String) -> void:
	print("[Hesap] Giriş reddedildi: %s" % reason)
	if reason == MSG_WRONG_PASSWORD and has_saved_password(local_name):
		forget_password()
	leave(reason)


## Sunucu girişi kabul etti: "Beni hatırla" açıksa ön özet saklanır.
@rpc("authority", "reliable")
func _login_ok(note: String, server_time: float, server_day_length: float) -> void:
	clock_offset = server_time - Time.get_unix_time_from_system()
	day_length = clampf(server_day_length, 10.0, 86400.0)
	_remember_login()
	if not note.is_empty():
		_login_note(note)


func _remember_login() -> void:
	if local_auth.is_empty() or bot_mode:
		return
	if remember_password:
		saved_auth = local_auth
		saved_auth_name = local_name
		save_identity()
	elif has_saved_password(local_name):
		forget_password()


func _login_note(note: String) -> void:
	print("[Hesap] %s" % note)
	chat_received.emit("", note, true)


# --- Sohbet ---

func send_chat(text: String) -> void:
	text = text.strip_edges().left(200)
	if text.is_empty() or not is_online():
		return
	_server_chat.rpc_id(1, text)


@rpc("any_peer", "call_local", "reliable")
func _server_chat(text: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if not player_names.has(id):
		return
	text = text.strip_edges().left(200)
	if text.begins_with("/"):
		_server_command(id, text)
		return
	_receive_chat.rpc(player_names[id], text, false)


func broadcast_system(text: String) -> void:
	if multiplayer.is_server() and is_online():
		_receive_chat.rpc("", text, true)


## Yalnızca bir oyuncuya giden sistem mesajı (görev, ganimet bildirimi).
func send_private(peer_id: int, text: String) -> void:
	if not multiplayer.is_server() or not is_online():
		return
	if peer_id == multiplayer.get_unique_id():
		_receive_chat("", text, true)
	elif player_names.has(peer_id):
		_receive_chat.rpc_id(peer_id, "", text, true)


## Çevrimiçi oyuncu sayısı: sunucu sayar ve herkese yollar (istemcilerin kendi saydığı karakter
## sayısı bir karakter eksik ya da fazla kalırsa sunucudan ayrışabiliyordu). -1 = henüz bilinmiyor.
var online_count := -1
var _online_acc := 0.0


var _bw_acc := 0.0


func _process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or not is_online():
		return
	if pos_log:
		_log_bandwidth(delta)
	_online_acc += delta
	if _online_acc < 1.0:
		return
	_online_acc = 0.0
	var world := get_tree().get_first_node_in_group("world")
	if world == null:
		return
	var n := 0
	for p in world.get_node("Entities/Players").get_children():
		if not p.is_queued_for_deletion():
			n += 1
	_online_count.rpc(n)


## --konum-log: sunucunun ENet üzerinden saniyede gönderdiği/aldığı bayt (senkron ölçümü).
func _log_bandwidth(delta: float) -> void:
	_bw_acc += delta
	if _bw_acc < 2.0:
		return
	var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer.enet if multiplayer.multiplayer_peer is DualPeer \
		else multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or enet.host == null:
		return
	var sent := enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	var recv := enet.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	print("[Bant] gonderilen=%d B/sn alinan=%d B/sn dusman=%d" % [int(sent / _bw_acc), int(recv / _bw_acc),
		get_tree().get_nodes_in_group("enemies").size()])
	_bw_acc = 0.0


@rpc("authority", "call_local", "unreliable_ordered")
func _online_count(n: int) -> void:
	if bot_mode and n != online_count:
		print("[Çevrimiçi] %d" % n)
	online_count = n


@rpc("authority", "call_local", "reliable")
func _receive_chat(sender: String, text: String, is_system: bool) -> void:
	print("[Sohbet] %s%s" % ["" if is_system else sender + ": ", text])
	chat_received.emit(sender, text, is_system)


func _sanitize_name(n: String) -> String:
	n = n.strip_edges().replace("[", "").replace("]", "").left(16)
	return n if not n.is_empty() else "Gezgin"


# --- Saat (gün/gece) ---

## Oyun içi saat (0–24). Herkeste aynı: sunucunun saati + gün uzunluğu.
func world_hour() -> float:
	if forced_hour >= 0.0:
		return forced_hour
	var t := Time.get_unix_time_from_system() + clock_offset
	return fmod(t, day_length) / day_length * 24.0


func is_night() -> bool:
	var h := world_hour()
	return h >= 20.0 or h < 5.0


# --- Sohbet komutları ve grup (yalnızca sunucu) ---

func _server_command(id: int, text: String) -> void:
	var parts := text.substr(1).strip_edges().split(" ", false, 1)
	var cmd := parts[0].to_lower() if parts.size() > 0 else ""
	var arg := parts[1].strip_edges() if parts.size() > 1 else ""
	match cmd:
		"grup", "davet", "parti", "party", "invite":
			_party_invite(id, arg)
		"kabul", "accept":
			_party_accept(id)
		"red", "reddet", "decline":
			_party_decline(id)
		"ayril", "ayrıl", "leave":
			_party_leave(id, true)
		"g", "p":
			_party_say(id, arg)
		"unvan", "title":
			_title_command(id, arg)
		"yardim", "yardım", "help", "komutlar":
			send_private(id, COMMAND_HELP)
		_:
			send_private(id, "Bilinmeyen komut: /%s  (%s)" % [cmd, COMMAND_HELP])


## /unvan Ad: açılmış bir başarımın unvanını seçer; /unvan yalnız başına açık unvanları listeler,
## /unvan yok ya da /unvan - unvanı kaldırır.
func _title_command(id: int, arg: String) -> void:
	var p := player_node(id)
	if p == null:
		return
	if arg == "":
		var names := PackedStringArray()
		for a in Achievements.ORDER:
			if a in p.achievements:
				names.append(Achievements.title_of(a))
		send_private(id, ("Unvanların: %s. Seçmek için /unvan Ad (ya da K penceresi)." % ", ".join(names)) if not names.is_empty()
			else "Henüz unvanın yok: başarımları K penceresinde görebilirsin.")
		return
	if arg.to_lower() in ["yok", "-", "kaldır", "kaldir"]:
		p.server_set_title("")
		send_private(id, "Unvan kaldırıldı.")
		return
	var aid := Achievements.id_by_title(arg)
	if aid == "":
		send_private(id, "Böyle bir unvan yok: %s" % arg)
	elif not p.server_set_title(aid):
		send_private(id, "Bu unvan henüz açılmadı: %s (%s)" % [Achievements.title_of(aid), Achievements.LIST[aid][1]])
	else:
		send_private(id, "Unvanın: %s" % Achievements.title_of(aid))


func player_node(id: int) -> Node:
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id == id and not p.is_queued_for_deletion():
			return p
	return null


func _peer_by_name(n: String) -> int:
	n = n.to_lower()
	for id in player_names:
		if str(player_names[id]).to_lower() == n:
			return id
	return 0


func party_of(id: int) -> int:
	for pid in _parties:
		if id in _parties[pid]:
			return pid
	return 0


func _set_party(id: int, pid: int) -> void:
	var p := player_node(id)
	if p != null:
		p.party_id = pid


func _party_notify(pid: int, text: String) -> void:
	for m in _parties.get(pid, []):
		send_private(m, text)


func _party_invite(id: int, target_name: String) -> void:
	if target_name.is_empty():
		send_private(id, "Kimi çağıracaksın? Örnek: /grup %s" % "Ad")
		return
	var target := _peer_by_name(target_name)
	if target == 0:
		send_private(id, "Oyunda \"%s\" adında biri yok." % target_name)
		return
	if target == id:
		send_private(id, "Kendini gruba çağıramazsın.")
		return
	var pid := party_of(id)
	if pid != 0 and _parties[pid].size() >= PARTY_MAX:
		send_private(id, "Grup dolu (en çok %d kişi)." % PARTY_MAX)
		return
	if party_of(target) != 0:
		send_private(id, "%s zaten bir grupta." % player_names[target])
		return
	_party_invites[target] = [id, Time.get_ticks_msec() * 0.001 + PARTY_INVITE_TIME]
	send_private(id, "%s gruba çağrıldı." % player_names[target])
	send_private(target, "%s seni grubuna çağırıyor. Kabul: /kabul  •  Reddet: /red" % player_names[id])
	if target == multiplayer.get_unique_id():
		_party_invited(player_names[id])
	else:
		_party_invited.rpc_id(target, player_names[id])
	print("[Grup] %s, %s oyuncusunu çağırdı" % [player_names[id], player_names[target]])


func _party_accept(id: int) -> void:
	var inv = _party_invites.get(id)
	_party_invites.erase(id)
	if inv == null or Time.get_ticks_msec() * 0.001 > inv[1] or not player_names.has(inv[0]):
		send_private(id, "Bekleyen grup çağrısı yok.")
		return
	if party_of(id) != 0:
		send_private(id, "Zaten bir gruptasın (/ayril ile çık).")
		return
	var from: int = inv[0]
	var pid := party_of(from)
	if pid == 0:
		pid = _next_party
		_next_party += 1
		_parties[pid] = [from]
		_set_party(from, pid)
	if _parties[pid].size() >= PARTY_MAX:
		send_private(id, "Grup dolu.")
		return
	_parties[pid].append(id)
	_set_party(id, pid)
	var names: PackedStringArray = []
	for m in _parties[pid]:
		names.append(player_names.get(m, "?"))
	_party_notify(pid, "%s gruba katıldı (%d/%d): %s" % [player_names[id], _parties[pid].size(), PARTY_MAX, ", ".join(names)])
	print("[Grup] %s gruba katıldı: %s" % [player_names[id], ", ".join(names)])


func _party_decline(id: int) -> void:
	var inv = _party_invites.get(id)
	_party_invites.erase(id)
	if inv == null:
		send_private(id, "Bekleyen grup çağrısı yok.")
		return
	send_private(id, "Çağrı reddedildi.")
	send_private(inv[0], "%s grup çağrını reddetti." % player_names.get(id, "?"))


func _party_leave(id: int, verbose: bool) -> void:
	var pid := party_of(id)
	if pid == 0:
		if verbose:
			send_private(id, "Bir grupta değilsin.")
		return
	_parties[pid].erase(id)
	_set_party(id, 0)
	if verbose:
		send_private(id, "Gruptan ayrıldın.")
	var who: String = player_names.get(id, "?")
	print("[Grup] %s gruptan ayrıldı" % who)
	if _parties[pid].size() <= 1:
		for m in _parties[pid]:
			_set_party(m, 0)
			send_private(m, "%s ayrıldı, grup dağıldı." % who)
		_parties.erase(pid)
	else:
		_party_notify(pid, "%s gruptan ayrıldı." % who)


func _party_say(id: int, text: String) -> void:
	var pid := party_of(id)
	if pid == 0:
		send_private(id, "Bir grupta değilsin. Grup kurmak için: /grup Ad")
		return
	if text.is_empty():
		return
	var sender := PARTY_PREFIX + str(player_names[id])
	for m in _parties[pid]:
		if m == multiplayer.get_unique_id():
			_receive_chat(sender, text, false)
		else:
			_receive_chat.rpc_id(m, sender, text, false)


## Sunucudan: biri seni gruba çağırdı (arayüz kabul/ret kutusu gösterir; test botu kabul eder).
@rpc("authority", "reliable")
func _party_invited(from_name: String) -> void:
	party_invited.emit(from_name)
	if bot_mode:
		get_tree().create_timer(1.0).timeout.connect(send_chat.bind("/kabul"))
