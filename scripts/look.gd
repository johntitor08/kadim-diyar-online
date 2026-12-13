extends RefCounted
## Karakter görünümü: seçilebilir karakterler ve çizim.
## Oyundaki karakter de menüdeki önizleme de buradaki draw() ile çizilir.
## Karakterler hazır sprite'tır (Kenney Toon Characters 1, CC0); kılıç nadirlik rengiyle üstüne kodla çizilir.
## Ayaklar (0, 0) noktasındadır; karakter yukarı (eksi y) doğru uzanır.

const DIR := "res://assets/karakterler/toon_characters/%s/PNG/Poses/character_%s_%s.png"
## [klasör, dosya öneki, ten (kılıcı tutan el), iz rengi (atılma)]
const CHARACTERS := [
	["Female_adventurer", "femaleAdventurer", Color(1.0, 0.84, 0.69), Color(0.42, 0.6, 0.7)],
	["Male_adventurer", "maleAdventurer", Color(1.0, 0.84, 0.69), Color(0.2, 0.66, 0.42)],
	["Female_person", "femalePerson", Color(0.75, 0.47, 0.35), Color(0.45, 0.35, 0.7)],
	["Male_person", "malePerson", Color(0.75, 0.47, 0.35), Color(0.93, 0.6, 0.3)],
]
const CHARACTER_NAMES := ["Maceracı Kız", "Maceracı Delikanlı", "Kasabalı Kız", "Kasabalı Delikanlı"]

## Alan adı -> [başlık, seçenek adları]
const FIELDS := {
	"character": ["Karakter", CHARACTER_NAMES],
}
## Eşya nadirliğine göre zırh ve kılıç renkleri: sıradan, nadir, efsanevi.
const GEAR_COLORS := [Color(0.72, 0.74, 0.79), Color(0.36, 0.6, 1.0), Color(1.0, 0.66, 0.2)]
## Sprite karesi 96x128; karakter bu ölçekle ~50 px boyunda görünür.
const SPRITE_SCALE := 0.5
const SWING_FRAMES := ["attack0", "attack1", "attack2"]
## Kılıcı tutan (öndeki) elin 96x128 karedeki yeri, poz başına. Dört karakter aynı iskeleti paylaşır.
const HAND := {
	"idle": Vector2(72, 103), "back": Vector2(72, 104), "hit": Vector2(84, 83),
	"attack0": Vector2(80, 84), "attack1": Vector2(68, 62), "attack2": Vector2(81, 101),
	"walk0": Vector2(70, 96), "walk1": Vector2(65, 101), "walk2": Vector2(64, 99), "walk3": Vector2(66, 96),
	"walk4": Vector2(70, 95), "walk5": Vector2(65, 102), "walk6": Vector2(63, 99), "walk7": Vector2(66, 96),
}
## Duruşta kılıç: sağa bakarken öne-aşağı.
const REST_ANGLE := 1.15

static var _tex := {}


## Ağdan ya da diskten gelen görünümü güvenli hale getirir. Eski (ten/saç/kıyafet) kayıtlar
## kaybolmasın diye o alanlardan sabit bir karakter türetilir.
static func sanitize(value) -> Dictionary:
	var src: Dictionary = value if value is Dictionary else {}
	var v = src.get("character", null)
	if not (v is int or v is float):
		v = 0
		for old in ["skin", "hair", "hair_color", "outfit"]:
			var o = src.get(old, 0)
			v += int(o) if (o is int or o is float) else 0
	return {"character": posmod(int(v), CHARACTERS.size())}


static func random_look() -> Dictionary:
	return {"character": randi() % CHARACTERS.size()}


static func character(look: Dictionary) -> Array:
	return CHARACTERS[sanitize(look).character]


static func trail_color(look: Dictionary) -> Color:
	return character(look)[3]


static func pose_texture(look: Dictionary, pose: String) -> Texture2D:
	var c := character(look)
	var path := DIR % [c[0], c[1], pose]
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]


## s: {facing, walk, moving, flash, dead, armor (-1..2), weapon (-1..2), sword_angle, swing (0..1, -1 = yok),
##     show_sword, origin, scale}  sword_angle yalnızca vuruşta kullanılır; duruşta kılıç öne-aşağı tutulur.  origin/scale: önizleme gibi büyütülmüş çizimler için.
static func draw(ci: CanvasItem, look: Dictionary, s: Dictionary) -> void:
	var o: Vector2 = s.get("origin", Vector2.ZERO)
	var k: float = s.get("scale", 1.0)
	var facing: Vector2 = s.get("facing", Vector2(0.3, 1.0)).normalized()
	var walk: float = s.get("walk", 0.0)
	var moving: bool = s.get("moving", false)
	var flash: float = s.get("flash", 0.0)
	var dead: bool = s.get("dead", false)
	var armor: int = s.get("armor", -1)
	var swing: float = s.get("swing", -1.0)
	var skin: Color = character(look)[2]
	var back := facing.y < -0.55
	var flip := -1.0 if facing.x < 0.0 else 1.0

	# Poz seçimi
	var pose := "idle"
	if dead:
		pose = "down"
	elif flash > 0.0:
		pose = "hit"
	elif swing >= 0.0:
		pose = SWING_FRAMES[clampi(int(swing * SWING_FRAMES.size()), 0, SWING_FRAMES.size() - 1)]
	elif moving:
		pose = "walk%d" % (int(fposmod(walk, TAU) / TAU * 8.0) % 8)
	elif back:
		pose = "back"

	ci.draw_set_transform(o, 0.0, Vector2(k, k))
	# Gölge
	ci.draw_set_transform(o, 0.0, Vector2(k, k * 0.38))
	ci.draw_circle(Vector2.ZERO, 15.0, Color(0, 0, 0, 0.3))
	# Nadir ve efsanevi zırh: karakterin arkasında hafif renkli parıltı
	if armor >= 1 and not dead:
		var g: Color = GEAR_COLORS[armor]
		ci.draw_set_transform(o + Vector2(0, -20.0) * k, 0.0, Vector2(k, k * 1.25))
		ci.draw_circle(Vector2.ZERO, 19.0, Color(g.r, g.g, g.b, 0.16))
		ci.draw_circle(Vector2.ZERO, 14.0, Color(g.r, g.g, g.b, 0.14))
	ci.draw_set_transform(o, 0.0, Vector2(k, k))

	var show_sword: bool = s.get("show_sword", true) and not dead
	var sword_behind := facing.y < -0.2
	var sword_angle: float = s.get("sword_angle", 0.0)
	if swing < 0.0:
		sword_angle = REST_ANGLE if flip > 0.0 else PI - REST_ANGLE
	var hand_px: Vector2 = HAND.get(pose, HAND.idle)
	var hand := Vector2((hand_px.x - 48.0) * flip, hand_px.y - 128.0) * SPRITE_SCALE
	if show_sword and sword_behind:
		draw_sword(ci, hand, sword_angle, s.get("weapon", -1), skin)

	var t := pose_texture(look, pose)
	var size := t.get_size() * SPRITE_SCALE
	var tint := Color.WHITE
	if dead:
		tint = Color(0.6, 0.6, 0.6)
	elif flash > 0.0:
		tint = Color(1.0 + flash, 1.0 + flash * 0.6, 1.0 + flash * 0.6)
	ci.draw_set_transform(o, 0.0, Vector2(k * flip, k))
	ci.draw_texture_rect(t, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, tint)
	ci.draw_set_transform(o, 0.0, Vector2(k, k))

	if show_sword and not sword_behind:
		draw_sword(ci, hand, sword_angle, s.get("weapon", -1), skin)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Kabza elde (hand); bıçak angle yönünde uzanır, el kabzanın üstüne çizilir.
static func draw_sword(ci: CanvasItem, hand: Vector2, angle: float, rarity: int, skin: Color) -> void:
	var d := Vector2.from_angle(angle)
	var tip := hand + d * (34.0 if rarity >= 1 else 31.0)
	var blade := Color(0.85, 0.88, 0.95)
	if rarity >= 0:
		blade = GEAR_COLORS[rarity].lerp(Color.WHITE, 0.45)
	if rarity >= 1:
		var glow: Color = GEAR_COLORS[rarity]
		ci.draw_line(hand, tip, Color(glow.r, glow.g, glow.b, 0.28), 9.0)
	ci.draw_line(hand, tip, blade.darkened(0.15), 4.2)
	ci.draw_line(hand + d * 6.0, tip, Color(1, 1, 1, 0.75), 1.5)
	var guard := Color(0.55, 0.4, 0.15) if rarity < 2 else Color(0.95, 0.75, 0.25)
	var guard_at := hand + d * 4.0
	ci.draw_line(hand - d * 4.0, guard_at, Color(0.35, 0.22, 0.12), 3.0)  # sap
	ci.draw_line(guard_at - d.orthogonal() * 5.5, guard_at + d.orthogonal() * 5.5, guard, 3.0)
	ci.draw_circle(hand, 3.2, skin)
