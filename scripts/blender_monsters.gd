extends RefCounted
## Blender'da modellenip sprite karesi olarak render edilen canavarlar (tools/make_monsters.py).
## Her türün idle (4), walk (6) ve attack (3) kareleri var; canavar sağa bakar, sola giderken aynalanır.
## Kare genişliği ORTHO yarıçap kadardır, ayak noktası karenin FOOT noktasına düşer.

const DIR := "res://assets/karakterler/blender_canavarlar/%s/%s%d.png"
const FOOT := Vector2(0.5, 0.85)
const COUNTS := {"idle": 4, "walk": 6, "attack": 3}

## tür: [ORTHO (yarıçap birimi), yürüme kare/sn, en üst nokta (yarıçap), saydamlık, çizim ölçeği]
## Çizim ölçeği: insan boyundaki canavarlar oyuncu sprite'larının yanında küçük kalmasın diye büyütülür.
const TYPES := {
	"wolf": [4.5, 12.0, 1.85, 1.0, 1.0],
	"snow_wolf": [4.5, 14.0, 1.85, 1.0, 1.0],
	"zombie": [4.5, 6.0, 2.5, 1.0, 1.2],
	"skeleton": [4.5, 9.0, 2.45, 1.0, 1.2],
	"ghost": [4.5, 6.0, 2.4, 0.8, 1.1],
	"crab": [4.5, 10.0, 1.3, 1.0, 1.15],
	"pirate": [4.5, 9.0, 2.6, 1.0, 1.2],
	"dragon": [6.5, 6.0, 3.7, 1.0, 1.0],
	"kraken": [6.0, 5.0, 1.95, 1.0, 1.0],
}
## Ejderhanın ağzı (attack1 karesi, yarıçap birimi, ayaklara göre; Blender betiği yazdırır).
const MOUTH := {"dragon": Vector2(1.99, -1.7)}

static var _tex := {}


static func has(type: String) -> bool:
	return TYPES.has(type)


## Ad ve can çubuğunun konacağı yükseklik (yarıçap birimi).
static func top(type: String) -> float:
	return TYPES[type][2] * TYPES[type][4]


static func frame(type: String, pose: String, i: int) -> Texture2D:
	var key := "%s/%s%d" % [type, pose, i]
	if not _tex.has(key):
		_tex[key] = load(DIR % [type, pose, i])
	return _tex[key]


## st: {anim, moving, lunge (0..1 ya da -1), face_x, flash, flash_k (parlama gücü), breath}
static func draw(ci: CanvasItem, type: String, origin: Vector2, r: float, st: Dictionary) -> void:
	var d: Array = TYPES[type]
	var anim: float = st.get("anim", 0.0)
	var lunge: float = st.get("lunge", -1.0)
	var face: float = st.get("face_x", 1.0)
	var pose := "idle"
	var i := 0
	if st.get("breath", false):
		pose = "attack"
		i = 1  # ağız açık
	elif lunge >= 0.0:
		pose = "attack"
		i = mini(int(lunge * 3.0), 2)
	elif st.get("moving", false):
		pose = "walk"
		i = int(anim * d[1]) % COUNTS.walk
	else:
		i = int(anim * 4.0) % COUNTS.idle
	var t := frame(type, pose, i)
	var size := t.get_size()
	var s: float = r * d[0] * d[4] / size.x
	var k: float = st.get("flash_k", 1.8) if st.get("flash", 0.0) > 0.0 else 1.0
	var tint := Color(k, k, k, d[3])
	ci.draw_set_transform(origin, 0.0, Vector2(s * face, s))
	ci.draw_texture(t, -size * FOOT, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Ağız noktası (ejderha nefesi için), ayaklara göre dünya birimi.
static func mouth(type: String, r: float, face: float) -> Vector2:
	var m: Vector2 = MOUTH.get(type, Vector2(1.0, -1.5)) * TYPES[type][4]
	return Vector2(m.x * face, m.y) * r
