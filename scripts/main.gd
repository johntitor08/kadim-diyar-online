extends Node
## Komut satırı argümanlarıyla otomatik başlatma:
##   godot -- --server              -> dedicated (ekransız) sunucu
##   godot -- --host --name=Ali     -> sunucu kur ve oyna
##   godot -- --join=127.0.0.1      -> sunucuya katıl ("adres:port" da olur)
##   godot -- --bot                 -> karakter kendi kendine savaşır (test)
##   godot -- --sure=30             -> 30 saniye sonra kendiliğinden kapanır (test.sh)
##   godot -- --key=abc12345        -> kayıt anahtarını elle ver (diske yazılmaz; test)
##   godot -- --sifre=gizli         -> hesabın şifresi (yoksa oluşturulur; test)
##   godot -- --kayit=user://x.json -> sunucu kayıt dosyası (varsayılan user://kayit.json)
##   godot -- --boss-sure=10        -> boss'un uyanma aralığı, saniye (varsayılan 240)
##   godot -- --test-modu           -> sunucu: ganimet şansı 6 kat, görevler 2 canavarlık, portal seviyesi yok (test.sh)
##   godot -- --bolge-boss-sure=20  -> Ejderha/Kraken uyanma aralığı, saniye (varsayılan 180)
##   godot -- --bot-bolge=volcano   -> test botu önce bu bölgeye geçer, orada avlanır
##   godot -- --bot-pvp             -> test botu PvP açar, yakındaki PvP oyuncusuyla dövüşür
##   godot -- --foto                -> görsel kontrol: user://foto_*.png yazar ve kapanır
##   godot -- --fragman             -> senaryolu fragman (--write-movie ile kaydedilir, tools/fragman.sh)


const Items := preload("res://scripts/items.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var port := Network.DEFAULT_PORT
	var join_address := ""
	var foto := false
	var fragman := false
	var cli_name := false
	var password := ""
	for a in args:
		if a.begins_with("--name="):
			Network.local_name = a.get_slice("=", 1)
			cli_name = true
		elif a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--join="):
			join_address = a.get_slice("=", 1)
		elif a == "--bot":
			Network.bot_mode = true
		elif a == "--foto":
			foto = true
		elif a == "--fragman":
			fragman = true
		elif a.begins_with("--key="):
			Network.client_key = a.get_slice("=", 1)
			Network.key_from_cli = true
		elif a.begins_with("--sifre="):
			password = a.substr(a.find("=") + 1)
		elif a.begins_with("--kayit="):
			Network.save_path = a.get_slice("=", 1)
		elif a == "--konum-log":
			Network.pos_log = true
		elif a == "--test-modu":
			Network.test_mode = true
		elif a.begins_with("--bolge-boss-sure="):
			Network.zone_boss_interval = maxf(a.get_slice("=", 1).to_float(), 5.0)
		elif a.begins_with("--saat="):
			Network.forced_hour = fmod(absf(a.get_slice("=", 1).to_float()), 24.0)
		elif a.begins_with("--gun-suresi="):
			Network.day_length = maxf(a.get_slice("=", 1).to_float(), 10.0)
		elif a.begins_with("--bot-davet="):
			Network.bot_invite = a.substr(a.find("=") + 1)
		elif a == "--bot-pvp":
			Network.bot_pvp = true
		elif a.begins_with("--bot-bolge="):
			Network.bot_zone = a.get_slice("=", 1)
		elif a.begins_with("--goblin-sure="):
			Network.goblin_interval = maxf(a.get_slice("=", 1).to_float(), 5.0)
		elif a.begins_with("--boss-sure="):
			Network.boss_interval = maxf(a.get_slice("=", 1).to_float(), 5.0)
		elif a.begins_with("--sure="):
			get_tree().create_timer(a.get_slice("=", 1).to_float()).timeout.connect(get_tree().quit)

	# Menu bizim alt düğümümüz, _ready'si bizden önce çalışıp isim kutusunu eski isimle doldurdu;
	# menüden Katıl / Sunucu Kur denince de komut satırındaki isim kullanılsın.
	if cli_name:
		$Menu.name_edit.text = Network.local_name

	if fragman:
		if Network.forced_hour < 0.0:
			Network.forced_hour = 12.0  # fragman gündüz çekilir
		add_child(preload("res://scripts/trailer.gd").new())
	elif foto:
		Network.client_key = "fototest0001"
		Network.key_from_cli = true
		Network.save_path = "user://foto_kayit.json"
		SFX.muted = true
		_foto()
	elif "--server" in args or (DisplayServer.get_name() == "headless" and join_address.is_empty()):
		Network.host(port, "", true)
	elif "--host" in args:
		Network.host(port, Network.local_name, false, password)
	elif not join_address.is_empty():
		Network.join(join_address, port, Network.local_name, password)


## Görsel kontrol: karakter oluşturma, kamp + arayüz, market, bölgeler, dünya haritası, kapak.
func _foto() -> void:
	$Menu.name_edit.text = "Gezgin"  # gerçek oyuncu adı herkese açık görüntülere girmesin
	if Network.forced_hour < 0.0:
		Network.forced_hour = 12.0  # görüntüler gündüz; gece karesi sonda
	await get_tree().create_timer(0.8).timeout
	await _shot("foto_0_karakter")
	Network.host(Network.DEFAULT_PORT + 9, "Gezgin")
	await get_tree().create_timer(1.0).timeout
	var me = get_tree().get_first_node_in_group("local_player")
	var world = $World
	me.position = Vector2(1600, 1560)
	me.facing = Vector2(0.3, 1.0).normalized()
	me.level = 14
	me.server_set_inventory([
		Items.make("weapon", 1, 12), Items.make("armor", 0, 10), Items.make("armor", 2, 14), Items.make("weapon", 0, 9),
	], Items.make("weapon", 2, 15), Items.make("armor", 1, 13))
	me.hp = me.max_hp
	me.gold = 2400
	me.potions = 3
	me.quest_kind = "imp"
	me.quest_need = 5
	me.quest_have = 2
	me._send_inventory()
	me._show_emote.rpc(7)
	await get_tree().create_timer(0.8).timeout
	await _shot("foto_1_kamp")
	# Market + çanta
	me.position = me.MERCHANT_POS + Vector2(-30, 70)
	await get_tree().create_timer(0.3).timeout
	$HUD.market.open()
	$HUD.inventory.visible = true
	await get_tree().create_timer(0.8).timeout
	await _shot("foto_2_market")
	$HUD.market.visible = false
	$HUD.inventory.visible = false
	# Demirci (+4 kılıç), yakında bir Hazine Goblini ve oyuncunun unvanı
	me.weapon["plus"] = 4
	me.weapon["power"] = Items.power_of("weapon", int(me.weapon.rarity), int(me.weapon.ilvl), 4)
	me._recalc_stats()
	me.hp = me.max_hp
	me._send_inventory()
	me.achievements = ["ilk_kan", "avci", "seviye10", "gezgin", "kahin", "dev", "goblin"]
	me.server_set_title("goblin")
	me._send_achievements("")
	me.position = me.SMITH_POS + Vector2(-40, 75)
	var gob: Node = world.enemy_spawner.spawn({"name": "FotoGoblin", "type": "goblin", "pos": me.position + Vector2(300, -40)})
	gob.set_physics_process(false)  # kaçmasın, karede kalsın
	await get_tree().create_timer(0.3).timeout
	$HUD._open_smith()
	await get_tree().create_timer(1.0).timeout
	await _shot("foto_11_demirci")
	$HUD.smith.visible = false
	gob.queue_free()
	$HUD.achievements.toggle()
	await get_tree().create_timer(0.5).timeout
	await _shot("foto_12_basarimlar")
	$HUD.achievements.visible = false
	# Bölgeler: oyuncuyu ışınla, yanına bölgenin canavarlarını koy
	var scenes := [
		["foto_3_mezarlik", Vector2(4980, 1200), [["zombie", Vector2(170, -70)], ["skeleton", Vector2(240, 90)], ["ghost", Vector2(90, 130)]]],
		["foto_4_buzul", Vector2(8180, 1200), [["snow_wolf", Vector2(160, -60)], ["yeti", Vector2(250, 70)], ["ice_golem", Vector2(-160, 110)]]],
		["foto_5_okyanus", Vector2(1750, 5920), [["crab", Vector2(-60, -280)], ["pirate", Vector2(90, -300)], ["kraken", Vector2(330, 120)]]],
		["foto_6_volkan", Vector2(11420, 1190), [["imp", Vector2(-150, -110)], ["lava_slime", Vector2(-200, 120)], ["dragon", Vector2(230, -40)]]],
	]
	var n := 0
	for sc in scenes:
		me._server_teleport(sc[1])
		me.hp = me.max_hp
		for row in sc[2]:
			n += 1
			world.enemy_spawner.spawn({"name": "Foto%d" % n, "type": row[0], "pos": sc[1] + row[1]})
		await get_tree().create_timer(2.6).timeout
		me.hp = me.max_hp
		await _shot(sc[0])
	$HUD.world_map.visible = true
	await get_tree().create_timer(0.3).timeout
	await _shot("foto_7_dunya")
	$HUD.world_map.visible = false
	$HUD.visible = false  # kapak görseli için arayüzsüz kare (volkan, ejderha)
	me.hp = me.max_hp
	await get_tree().create_timer(1.2).timeout
	await _shot("foto_8_kapak")
	# Gece kampta: kamp ateşi, portal ve oyuncu ışığı
	$HUD.visible = true
	Network.forced_hour = 22.0
	me._server_teleport(Vector2(1640, 1660))
	me.hp = me.max_hp
	# Grup arkadaşı (bağlantısı olmayan örnek karakter): yeşil isim, grup paneli, mini haritada yeşil nokta
	var mate = world.player_spawner.spawn({"id": 77, "name": "Yoldaş", "pos": Vector2(1720, 1700),
		"look": preload("res://scripts/look.gd").random_look(), "level": 12, "xp": 0, "gold": 0, "potions": 0,
		"weapon": Items.make("weapon", 1, 12), "armor": {}, "quest_kind": "", "quest_need": 0, "quest_have": 0})
	mate.hp = int(mate.max_hp * 0.6)
	me.party_id = 1
	mate.party_id = 1
	await get_tree().create_timer(1.5).timeout
	await _shot("foto_9_gece")
	# Sıralama tablosu (örnek isimlerle; gerçek oyuncu adı görünmesin)
	me.client_leaderboard = {"total": 37,
		"level": [["Ayaz", 21, false], ["Gezgin", 14, true], ["Ece", 12, false], ["Kaan", 9, false], ["Deniz", 7, false]],
		"kills": [["Ayaz", 1840, false], ["Ece", 910, false], ["Gezgin", 655, true], ["Kaan", 300, false]],
		"pvp": [["Kaan", 12, false], ["Gezgin", 5, true], ["Ayaz", 2, false]]}
	$HUD.leaderboard.visible = true
	$HUD.leaderboard.set_process(false)  # sunucudan yenilenip örnek veri silinmesin
	$HUD.leaderboard.queue_redraw()
	await get_tree().create_timer(0.5).timeout
	await _shot("foto_10_siralama")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % file_name)
	print("[Foto] user://%s.png" % file_name)
