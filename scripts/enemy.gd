extends CharacterBody2D
## Canavar. Yapay zeka ve can tamamen sunucuda çalışır; istemciler sadece çizer.
## Bazı türler uzaktan saldırır (ok, ateş topu: mermi görüntüsü herkeste, isabet sunucuda),
## Ejderha ateş püskürür (koni), Kraken ve hayalet engellerin üstünden geçer.

const Zones := preload("res://scripts/zones.gd")
const Monsters := preload("res://scripts/monsters.gd")
const Rendered := preload("res://scripts/blender_monsters.gd")
const Items := preload("res://scripts/items.gd")

const TYPES := {
	"slime": {"name": "Balçık", "hp": 40, "damage": 6, "speed": 75.0, "xp": 12, "gold": 5,
		"radius": 14.0, "color": Color(0.35, 0.85, 0.4), "aggro": 220.0},
	"wolf": {"name": "Kurt", "hp": 75, "damage": 11, "speed": 145.0, "xp": 25, "gold": 10,
		"radius": 16.0, "color": Color(0.58, 0.58, 0.64), "aggro": 300.0},
	"orc": {"name": "Ork", "hp": 170, "damage": 19, "speed": 95.0, "xp": 60, "gold": 25,
		"radius": 20.0, "color": Color(0.42, 0.6, 0.25), "aggro": 260.0},
	# Boss: uzak köşelerde belirir, vuruşu çevresindeki herkese işler.
	"boss": {"name": "Kadim Dev", "hp": 1200, "damage": 32, "speed": 85.0, "xp": 400, "gold": 300,
		"radius": 34.0, "color": Color(0.5, 0.3, 0.62), "aggro": 380.0},
	# Mezarlık
	"zombie": {"name": "Zombi", "hp": 140, "damage": 15, "speed": 60.0, "xp": 45, "gold": 18,
		"radius": 17.0, "color": Color(0.45, 0.58, 0.4), "aggro": 240.0},
	"skeleton": {"name": "İskelet Okçu", "hp": 95, "damage": 14, "speed": 110.0, "xp": 50, "gold": 20,
		"radius": 15.0, "color": Color(0.9, 0.88, 0.8), "aggro": 340.0,
		"ranged": 260.0, "proj": Color(0.85, 0.8, 0.65), "shot_cd": 1.8},
	"ghost": {"name": "Hayalet", "hp": 80, "damage": 18, "speed": 125.0, "xp": 55, "gold": 22,
		"radius": 15.0, "color": Color(0.8, 0.88, 1.0), "aggro": 300.0, "phase": true},
	# Buzul
	"snow_wolf": {"name": "Kar Kurdu", "hp": 160, "damage": 20, "speed": 165.0, "xp": 80, "gold": 30,
		"radius": 16.0, "color": Color(0.88, 0.92, 0.98), "aggro": 320.0},
	"yeti": {"name": "Yeti", "hp": 380, "damage": 30, "speed": 85.0, "xp": 140, "gold": 55,
		"radius": 24.0, "color": Color(0.92, 0.94, 0.97), "aggro": 280.0},
	"ice_golem": {"name": "Buz Golemi", "hp": 520, "damage": 34, "speed": 60.0, "xp": 180, "gold": 70,
		"radius": 26.0, "color": Color(0.55, 0.78, 0.95), "aggro": 240.0},
	# Volkan
	"lava_slime": {"name": "Lav Balçığı", "hp": 260, "damage": 32, "speed": 80.0, "xp": 160, "gold": 60,
		"radius": 17.0, "color": Color(1.0, 0.42, 0.1), "aggro": 260.0},
	"imp": {"name": "Ateş İblisi", "hp": 300, "damage": 38, "speed": 150.0, "xp": 200, "gold": 75,
		"radius": 15.0, "color": Color(0.85, 0.2, 0.15), "aggro": 340.0,
		"ranged": 280.0, "proj": Color(1.0, 0.5, 0.1), "shot_cd": 2.0},
	"dragon": {"name": "Ejderha", "hp": 5000, "damage": 45, "speed": 100.0, "xp": 2000, "gold": 1200,
		"radius": 46.0, "color": Color(0.72, 0.16, 0.14), "aggro": 460.0, "phase": true, "boss": true},
	# Okyanus
	"crab": {"name": "Dev Yengeç", "hp": 200, "damage": 24, "speed": 95.0, "xp": 95, "gold": 35,
		"radius": 17.0, "color": Color(0.9, 0.36, 0.22), "aggro": 260.0, "land": true},
	"pirate": {"name": "Korsan", "hp": 240, "damage": 26, "speed": 120.0, "xp": 120, "gold": 60,
		"radius": 15.0, "color": Color(0.35, 0.25, 0.45), "aggro": 320.0, "land": true,
		"ranged": 240.0, "proj": Color(0.25, 0.25, 0.28), "shot_cd": 2.2},
	# Dünya olayı: çayırda arada bir belirir, oyuncudan kaçar, saldırmaz; GOBLIN_LIFE sn sonra kaybolur.
	"goblin": {"name": "Hazine Goblini", "hp": 520, "damage": 0, "speed": 190.0, "xp": 150, "gold": 80,
		"radius": 15.0, "color": Color(1.0, 0.82, 0.25), "aggro": 360.0, "flee": true},
	"kraken": {"name": "Kraken", "hp": 4200, "damage": 50, "speed": 90.0, "xp": 1700, "gold": 1000,
		"radius": 44.0, "color": Color(0.45, 0.2, 0.5), "aggro": 420.0, "phase": true, "sea": true, "boss": true},
}
const PROJ_SPEED := 430.0
const BREATH_RANGE := 260.0
const BREATH_HALF_ANGLE := 0.6
const BREATH_DAMAGE := 60
const BOSS_SLAM_RANGE := 95.0
const LEASH_DISTANCE := 900.0
const ATTACK_COOLDOWN := 1.0
const GOBLIN_LIFE := 60.0

# Senkronlanan değerler (EnemySync)
var hp := 40: set = _set_hp
var sync_pos := Vector2.ZERO
var angry := false

var enemy_type := "slime"
var zone := "meadow"
var max_hp := 40
var radius := 14.0
var home := Vector2.ZERO

var _data: Dictionary = TYPES["slime"]
var _target = null
var _attack_cd := 0.0
var _wander_target := Vector2.ZERO
var _wander_wait := 0.0
var _avoid_time := 0.0
var _avoid_dir := Vector2.ZERO
var _flash := 0.0
var _anim := 0.0
var _lunge_time := 0.0
var _lunge_dir := Vector2.ZERO
var _face_x := 1.0
var _moving := false
var _prev_pos := Vector2.ZERO
var _shot_cd := 0.0
var _breath_cd := 2.0
var _breath_time := 0.0
var _breath_dir := Vector2.RIGHT
var _life := 0.0
var _flee_dir := Vector2.ZERO
var _flee_turn := 0.0


## Spawn fonksiyonu tarafından tüm peer'larda aynı verilerle çağrılır.
func setup(type: String, pos: Vector2) -> void:
	enemy_type = type if TYPES.has(type) else "slime"
	_data = TYPES[enemy_type]
	max_hp = _data.hp
	hp = max_hp
	radius = _data.radius
	position = pos
	home = pos
	sync_pos = pos
	_prev_pos = pos
	_wander_target = pos
	zone = Zones.zone_at(pos)


func _ready() -> void:
	add_to_group("enemies")
	if enemy_type == "boss":
		add_to_group("boss")
		SFX.play("boss")
	elif enemy_type == "goblin":
		add_to_group("goblin")
		SFX.play("coin", position)
	elif _data.get("boss", false):
		add_to_group("zone_boss")
		SFX.play("boss")
	var shape := CircleShape2D.new()
	shape.radius = radius * 0.8
	$CollisionShape2D.shape = shape
	if _data.get("phase", false):
		collision_mask = 0  # engellerin ve diğer canavarların üstünden geçer
	_anim = randf() * 10.0
	if Monsters.has(enemy_type) or Rendered.has(enemy_type):
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # küçültülen sprite'lar


## Bant genişliği: canavar yalnızca aynı bölgedeki oyunculara gönderilir (başka bölgeye geçen
## oyuncuda düğüm silinir, geri dönünce güncel hâliyle yeniden oluşur). Spawner düğümü ağaca
## girerken görünürlüğe baktığından filtre ağaca eklemeden önce (sunucuda) kurulmalı.
func add_zone_filter() -> void:
	$EnemySync.add_visibility_filter(_visible_to)


func _visible_to(peer: int) -> bool:
	var p := get_node_or_null("../../Players/%d" % peer)
	return p != null and Zones.zone_at(p.sync_pos) == zone


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		_server_ai(delta)
		sync_pos = position
	else:
		position = position.lerp(sync_pos, clampf(delta * 12.0, 0.0, 1.0))
	var dx := position.x - _prev_pos.x
	if absf(dx) > 0.2:
		_face_x = signf(dx)
	_moving = position.distance_to(_prev_pos) > 0.3
	_prev_pos = position
	_anim += delta
	_flash = maxf(_flash - delta, 0.0)
	_lunge_time = maxf(_lunge_time - delta, 0.0)
	_breath_time = maxf(_breath_time - delta, 0.0)
	if not Network.is_dedicated and FX.on_screen(position):
		queue_redraw()


# --- Sunucu yapay zekası ---

func _server_ai(delta: float) -> void:
	if _data.get("flee", false):
		_server_flee(delta)
		return
	_attack_cd -= delta
	_shot_cd -= delta
	_breath_cd -= delta
	var target = _find_target()
	angry = target != null
	var move := Vector2.ZERO
	if target:
		var to: Vector2 = target.sync_pos - position
		var dist := to.length()
		var ranged: float = _data.get("ranged", 0.0)
		if dist > radius + 12.0:
			move = to / dist
		if ranged > 0.0 and dist < ranged and dist > radius + 40.0:
			if dist < ranged * 0.8:
				move = Vector2.ZERO  # menzildeyken durup ateş eder
			if _shot_cd <= 0.0:
				_shot_cd = float(_data.get("shot_cd", 2.0))
				_server_shoot(target.sync_pos)
		if enemy_type == "dragon" and dist < BREATH_RANGE and _breath_cd <= 0.0:
			_breath_cd = 3.4
			_server_breath(to.normalized())
		if dist < radius + 24.0 and _attack_cd <= 0.0:
			_attack_cd = ATTACK_COOLDOWN
			if enemy_type == "boss":
				# Yer sarsıntısı: yakındaki herkes hasar alır.
				_attack_cd = ATTACK_COOLDOWN * 1.6
				for p in get_tree().get_nodes_in_group("players"):
					if not p.dead and p.sync_pos.distance_to(position) < BOSS_SLAM_RANGE:
						p.server_take_damage(_data.damage)
			else:
				target.server_take_damage(_data.damage)
			_lunge.rpc(to.normalized())
	else:
		_wander_wait -= delta
		if _wander_wait <= 0.0:
			_wander_target = home + Vector2(randf_range(-140, 140), randf_range(-140, 140))
			_wander_wait = randf_range(2.0, 5.0)
		var to := _wander_target - position
		if to.length() > 8.0:
			move = to.normalized() * 0.4

	# Engelin etrafından dolanmak için basit kaçınma
	if _avoid_time > 0.0:
		_avoid_time -= delta
		move = (move + _avoid_dir).normalized() * move.length()
	# Kara canavarı suya, deniz canavarı karaya, kimse lava girmez
	if move != Vector2.ZERO:
		var next := position + move * float(_data.speed) * maxf(delta, 0.05) * 3.0
		if (_data.get("land", false) and not Zones.is_land(next)) or (_data.get("sea", false) and Zones.is_land(next)) \
				or (zone == "volcano" and not _data.get("phase", false) and Zones.in_lava(next)):
			move = Vector2.ZERO
	velocity = move * float(_data.speed)
	move_and_slide()
	if get_slide_collision_count() > 0 and move.length() > 0.5 and _avoid_time <= 0.0:
		_avoid_time = 0.4
		_avoid_dir = move.orthogonal() * (1.0 if randf() < 0.5 else -1.0)


## Hazine Goblini: en yakın oyuncudan uzağa koşar (yön ara ara biraz sapar), engelde yan kayar,
## haritanın kenarından içeri döner. Ömrü dolunca kaçıp gider.
func _server_flee(delta: float) -> void:
	_life += delta
	if _life >= GOBLIN_LIFE:
		print("[Goblin] kaçtı")
		Network.broadcast_system("Hazine Goblini altınlarıyla birlikte kaçıp gitti!")
		FX.broadcast_poof(position, _data.color)
		queue_free()
		return
	var near = null
	var best := float(_data.aggro)
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead:
			continue
		var d: float = p.sync_pos.distance_to(position)
		if d < best:
			best = d
			near = p
	angry = near != null
	var move := Vector2.ZERO
	if near != null:
		_flee_turn -= delta
		if _flee_turn <= 0.0:
			_flee_turn = randf_range(0.6, 1.2)
			_flee_dir = Vector2.from_angle(randf_range(-0.7, 0.7))
		var away: Vector2 = (position - near.sync_pos).normalized()
		move = away.rotated(_flee_dir.angle())
		# Kenara sıkışmasın: haritanın iç kısmına doğru çek
		var center := Zones.ZONES[zone].rect.get_center() as Vector2
		var r: Rect2 = Zones.ZONES[zone].rect.grow(-220.0)
		if not r.has_point(position):
			move = (move + (center - position).normalized() * 1.4).normalized()
	else:
		_wander_wait -= delta
		if _wander_wait <= 0.0:
			_wander_target = position + Vector2(randf_range(-160, 160), randf_range(-160, 160))
			_wander_wait = randf_range(1.5, 3.0)
		var to := _wander_target - position
		if to.length() > 8.0:
			move = to.normalized() * 0.5
	if _avoid_time > 0.0:
		_avoid_time -= delta
		move = (move + _avoid_dir).normalized() * move.length()
	velocity = move * float(_data.speed)
	move_and_slide()
	if get_slide_collision_count() > 0 and move.length() > 0.5 and _avoid_time <= 0.0:
		_avoid_time = 0.35
		_avoid_dir = move.orthogonal() * (1.0 if randf() < 0.5 else -1.0)


func _find_target():
	var aggro: float = _data.aggro
	if position.distance_to(home) > LEASH_DISTANCE:
		_target = null
		_wander_target = home
		return null
	if is_instance_valid(_target) and not _target.dead \
			and _target.sync_pos.distance_to(position) < aggro * 1.8:
		return _target
	_target = null
	var best_d := aggro
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead:
			continue
		var d: float = p.sync_pos.distance_to(position)
		if d < best_d:
			best_d = d
			_target = p
	return _target


## Mermi: hedefin o anki yerine uçar; vardığında oradaki oyuncular vurulur (kaçarak kurtulunabilir).
func _server_shoot(target_pos: Vector2) -> void:
	var from := position + Vector2(0, -radius)
	var to := target_pos + Vector2(0, -16)
	var t := from.distance_to(to) / PROJ_SPEED
	_shoot.rpc(from, to, t)
	get_tree().create_timer(t).timeout.connect(_server_projectile_hit.bind(target_pos))


func _server_projectile_hit(ground_pos: Vector2) -> void:
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and p.sync_pos.distance_to(ground_pos) < 34.0:
			p.server_take_damage(int(_data.damage))


@rpc("authority", "call_local", "reliable")
func _shoot(from: Vector2, to: Vector2, t: float) -> void:
	_lunge_dir = (to - from).normalized()
	_lunge_time = 0.2
	FX.projectile(from, to, t, _data.get("proj", Color.WHITE), enemy_type)
	SFX.play("swing", from, -4.0)


## Ejderha nefesi: 0,45 sn uyarıdan sonra önündeki konide herkes yanar.
func _server_breath(dir: Vector2) -> void:
	_breath.rpc(dir)
	get_tree().create_timer(0.45).timeout.connect(_server_breath_hit.bind(dir))


func _server_breath_hit(dir: Vector2) -> void:
	print("[Ejderha] nefes")
	var mouth := position + Vector2(0, -radius * 0.9)
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead:
			continue
		var to: Vector2 = p.sync_pos + Vector2(0, -16) - mouth
		if to.length() < BREATH_RANGE and absf(dir.angle_to(to)) < BREATH_HALF_ANGLE:
			p.server_take_damage(BREATH_DAMAGE)


@rpc("authority", "call_local", "reliable")
func _breath(dir: Vector2) -> void:
	_breath_dir = dir
	_breath_time = 1.0
	_face_x = signf(dir.x) if absf(dir.x) > 0.1 else _face_x
	SFX.play("boss", position, -6.0)


func server_take_damage(amount: int, attacker) -> void:
	if hp <= 0:
		return
	hp = maxi(hp - amount, 0)
	_target = attacker
	if hp == 0:
		_server_die()


func _server_die() -> void:
	# Yakındaki tüm canlı oyuncular XP kazanır (grup oyunu teşviki); bunların aynı bölgedeki
	# grup arkadaşları uzakta olsalar da pay alır. Grupta avlayan kişi başı %10 fazla XP alır,
	# gece canavarlar %25 fazla XP verir.
	var credited: Array = []
	var all_players := get_tree().get_nodes_in_group("players")
	for p in all_players:
		if not p.dead and p.sync_pos.distance_to(position) < 600.0:
			credited.append(p)
	for p in credited.duplicate():
		if p.party_id == 0:
			continue
		for q in all_players:
			if q not in credited and q.in_party_with(p) and not q.dead and Zones.zone_at(q.sync_pos) == zone:
				credited.append(q)
				if Network.test_mode:
					print("[Grup] %s grup payı aldı: %s" % [q.player_name, _data.name])
	var night_mult := 1.25 if Network.is_night() else 1.0
	var slayers: PackedStringArray = []
	for p in credited:
		var mates := 0
		for q in credited:
			if q != p and q.in_party_with(p):
				mates += 1
		p.server_add_xp(int(round(_data.xp * night_mult * (1.0 + 0.1 * mates))))
		p.server_add_gold(int(_data.gold * randf_range(0.8, 1.2)))
		p.server_on_kill(enemy_type)
		p.server_roll_loot(enemy_type)
		if enemy_type == "goblin":
			# Hazine: seviyeye göre altın ve kesin bir Nadir (bazen Efsanevi) eşya
			p.server_add_gold(120 + 12 * p.level)
			p.server_give_item(Items.random_item(2 if randf() < 0.2 else 1, clampi(p.level, 1, 30)), "Hazine Goblini")
		slayers.append(p.player_name)
	if enemy_type == "goblin":
		print("[Goblin] yakalandı: %s" % ", ".join(slayers))
		Network.broadcast_system("Hazine Goblini yakalandı! Altınlar paylaşıldı: %s" % ", ".join(slayers))
	elif enemy_type == "boss" or _data.get("boss", false):
		Network.broadcast_system("%s yenildi! Kahramanlar: %s" % [_data.name, ", ".join(slayers) if not slayers.is_empty() else "kimse"])
	if zone != "meadow" or _data.get("boss", false):
		print("[Av] %s: %s (%s)" % [", ".join(slayers), _data.name, Zones.ZONES[zone].name])
	FX.broadcast_poof(position, _data.color)
	queue_free()  # MultiplayerSpawner istemcilerde de siler


@rpc("authority", "call_local", "unreliable")
func _lunge(dir: Vector2) -> void:
	_lunge_dir = dir
	_lunge_time = 0.2


func _set_hp(value: int) -> void:
	if is_inside_tree() and value < hp:
		_flash = 0.15
		var big := hp - value > 20
		FX.floating_text(global_position, str(hp - value), Color(1.0, 0.95, 0.4), 22 if big else 16)
		SFX.play("hit", global_position)
	hp = value


# --- Çizim ---

func _draw() -> void:
	var r := radius
	var off := _lunge_dir * sin(_lunge_time / 0.2 * PI) * 10.0

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, r * 1.1, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if Monsters.has(enemy_type):
		_draw_monster(off, r)
	elif Rendered.has(enemy_type):
		_draw_rendered(off, r)

	var top := -r * 2.4 - 6.0
	var big_boss: bool = enemy_type == "boss" or _data.get("boss", false)
	var name_size := 15 if big_boss else 11
	if Rendered.has(enemy_type):
		top = -r * Rendered.top(enemy_type) - 6.0
	elif Monsters.has(enemy_type):
		top = -r * (Monsters.RECIPES[enemy_type].height + 0.15) - 6.0
	if hp < max_hp:
		var ratio := float(hp) / float(max_hp)
		draw_rect(Rect2(-r - 1, top - 1, r * 2 + 2, 6), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-r, top, r * 2 * ratio, 4), Color(0.9, 0.25, 0.2))
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(-50, top - 5), _data.name, HORIZONTAL_ALIGNMENT_CENTER, 100, name_size, 3, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(-50, top - 5), _data.name, HORIZONTAL_ALIGNMENT_CENTER, 100, name_size,
		Color(1.0, 0.55, 0.5) if angry else Color(1, 1, 1, 0.85))


## Parçalardan birleşen canavarlar (monsters.gd); boss'un yer sarsıntısı, lav parıltısı ve
## iblisin ateş topu burada üstüne çizilir.
func _draw_monster(off: Vector2, r: float) -> void:
	var lunge := 1.0 - _lunge_time / 0.2 if _lunge_time > 0.0 else -1.0
	if enemy_type == "boss" and lunge >= 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, BOSS_SLAM_RANGE * lunge, 0.0, TAU, 40, Color(1.0, 0.8, 0.4, 0.8 * (1.0 - lunge)), 5.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif enemy_type == "lava_slime":
		draw_circle(off + Vector2(0, -r * 0.8), r * 1.6, Color(1.0, 0.45, 0.1, 0.15 + 0.05 * sin(_anim * 4.0)))
	elif enemy_type == "goblin":
		_draw_goblin_sack(off, r)
	Monsters.draw(self, enemy_type, off, r, {
		"anim": _anim, "moving": _moving, "lunge": lunge, "face_x": _face_x,
		"flash": _flash, "angry": angry,
	})
	if enemy_type == "imp":
		var orb := off + Monsters.hand_pos(enemy_type, r, _face_x)
		draw_circle(orb, 6.0 + sin(_anim * 9.0), Color(1.0, 0.55, 0.1, 0.9))
		draw_circle(orb, 3.0, Color(1.0, 0.9, 0.5))


## Hazine Goblini: sırtında altın çuvalı, çevresinde parıltılar, yere düşen altınlar.
func _draw_goblin_sack(off: Vector2, r: float) -> void:
	draw_circle(off + Vector2(0, -r * 1.2), r * 2.2, Color(1.0, 0.85, 0.3, 0.12 + 0.05 * sin(_anim * 5.0)))
	var sack := off + Vector2(-_face_x * r * 0.9, -r * 2.0 + sin(_anim * 9.0) * (2.0 if _moving else 0.5))
	draw_circle(sack, r * 0.85, Color(0.55, 0.36, 0.18))
	draw_circle(sack + Vector2(-r * 0.2, -r * 0.25), r * 0.5, Color(0.65, 0.45, 0.24))
	draw_line(sack + Vector2(-r * 0.4, -r * 0.8), sack + Vector2(r * 0.4, -r * 0.8), Color(0.4, 0.25, 0.12), 3.0)
	for i in 3:
		draw_circle(sack + Vector2(-r * 0.3 + i * r * 0.3, -r * 0.95), 3.2, Color(1.0, 0.85, 0.25))
	for i in 5:
		var a := _anim * 2.4 + TAU * i / 5.0
		var p := off + Vector2(cos(a) * r * 1.5, -r * 1.3 + sin(a * 1.3) * r * 1.1)
		var tw := 0.5 + 0.5 * sin(_anim * 7.0 + i * 1.7)
		var col := Color(1.0, 0.92, 0.5, 0.85 * tw)
		draw_line(p + Vector2(-3.5, 0), p + Vector2(3.5, 0), col, 1.5)
		draw_line(p + Vector2(0, -3.5), p + Vector2(0, 3.5), col, 1.5)


## Blender'da render edilen canavarlar (blender_monsters.gd); krakenin su halkaları ve
## ejderhanın ateş nefesi burada çizilir.
func _draw_rendered(off: Vector2, r: float) -> void:
	if enemy_type == "kraken":
		draw_set_transform(off + Vector2(0, -r * 0.1), 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, r * 1.4 + sin(_anim * 2.0) * 6.0, 0.0, TAU, 32, Color(0.8, 0.9, 1.0, 0.4), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var lunge := 1.0 - _lunge_time / 0.2 if _lunge_time > 0.0 else -1.0
	Rendered.draw(self, enemy_type, off, r, {
		"anim": _anim, "moving": _moving, "lunge": lunge, "face_x": _face_x,
		"flash": _flash, "breath": _breath_time > 0.0,
		# Büyük boss'lar hep vurulur; tam parlama onları soluk gösterirdi
		"flash_k": 1.25 if _data.get("boss", false) else 1.8,
	})
	if enemy_type == "dragon":
		_draw_breath(off + Rendered.mouth(enemy_type, r, _face_x))


## Ejderha nefesi: ilk 0,45 sn ağızda kor, sonra koni.
func _draw_breath(mouth: Vector2) -> void:
	if _breath_time > 0.0:
		var age := 1.0 - _breath_time
		if age < 0.45:
			draw_circle(mouth, 6.0 + age * 20.0, Color(1.0, 0.6, 0.1, 0.7))
		else:
			var k := clampf((age - 0.45) / 0.25, 0.0, 1.0)
			var len := BREATH_RANGE * k
			var fade := clampf((1.0 - age) / 0.3, 0.0, 1.0)
			var a := _breath_dir.angle()
			var cone := PackedVector2Array([mouth])
			for i in 9:
				cone.append(mouth + Vector2.from_angle(a - BREATH_HALF_ANGLE + BREATH_HALF_ANGLE * 2.0 * i / 8.0) * len)
			draw_colored_polygon(cone, Color(1.0, 0.45, 0.08, 0.55 * fade))
			var inner := PackedVector2Array([mouth])
			for i in 7:
				inner.append(mouth + Vector2.from_angle(a - BREATH_HALF_ANGLE * 0.55 + BREATH_HALF_ANGLE * 1.1 * i / 6.0) * len * 0.8)
			draw_colored_polygon(inner, Color(1.0, 0.85, 0.3, 0.6 * fade))
