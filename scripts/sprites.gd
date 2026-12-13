extends RefCounted
## Hazır sprite'lar (Kenney, CC0): engeller, çayır süsleri ve kamp evleri.
## Hangi engel türünün hangi görselleri kullandığı burada; kodla çizilen türler listede yoktur.

const FOLIAGE := "res://assets/ortam/foliage/PNG/Default_size/foliagePack_%03d.png"
const HOUSE := "res://assets/ortam/medieval_rts/PNG/Default_size/Structure/medievalStructure_%02d.png"

## Engel türü -> [foliage numaraları, ölçü ("h": yükseklik / "w": genişlik), boyut çarpanı]
const OBSTACLES := {
	"pine": [[4, 5, 36], "h", 3.6],
	"round": [[6, 7, 8, 9, 10], "h", 3.1],
	"autumn": [[12, 13, 14, 15, 16], "h", 3.1],
	"deadtree": [[22, 23, 24], "h", 3.3],
	"snowpine": [[27, 28, 29, 30, 31, 32], "h", 3.6],
	"rock": [[53, 54, 55, 56, 57, 58], "w", 2.5],
	"snowrock": [[59, 60, 61], "w", 2.5],
	"basalt": [[53, 54, 55], "w", 2.5],
}
## Bazalt, kaya sprite'ının koyulaştırılmış hâli.
const TINTS := {"basalt": Color(0.42, 0.33, 0.31)}

## Çayır süsleri: [foliage numaraları, ekrandaki yükseklik aralığı]
const DECOR := {
	"bush": [[49, 50, 51, 52], Vector2(22, 30)],
	"flower": [[1, 2, 3, 62], Vector2(14, 19)],
	"grass": [[18, 19, 20, 21], Vector2(12, 18)],
}

## Kamp evleri (Structure numaraları).
const HOUSES := [17, 20, 21, 18, 19, 9]
const HOUSE_SCALE := 1.75

static var _cache := {}


static func tex(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func foliage(n: int) -> Texture2D:
	return tex(FOLIAGE % n)


## Engel için sprite adı; kodla çizilen türlerde "".
static func obstacle_set(kind: String, variant: int) -> String:
	if kind == "tree":
		if variant % 3 == 0:
			return "pine"
		return "autumn" if variant % 7 == 0 else "round"
	return kind if OBSTACLES.has(kind) else ""


## Sprite'ı tabanı (0,0)'da olacak şekilde çizer; tek varyantlar yatay aynalanır.
static func draw_obstacle(ci: CanvasItem, set_name: String, size: float, variant: int, tint := Color.WHITE) -> void:
	var row: Array = OBSTACLES[set_name]
	var ids: Array = row[0]
	var t := foliage(ids[(variant / 2) % ids.size()])
	var ts := t.get_size()
	var k: float = (size * row[2]) / (ts.y if row[1] == "h" else ts.x)
	var w := ts * k
	if variant % 2 == 1:
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	ci.draw_texture_rect(t, Rect2(Vector2(-w.x * 0.5, -w.y), w), false, tint * TINTS.get(set_name, Color.WHITE))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func house(n: int) -> Texture2D:
	return tex(HOUSE % n)

