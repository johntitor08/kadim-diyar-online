extends RefCounted
## 1–9 emojilerinin kodla çizimi (yazı tipi ya da dışarıdan görsel yok).
## Her simge (0,0) merkezli, yaklaşık 14 px yarıçaplı bir alana çizilir.

const NAMES := ["el sallama", "gülümseme", "gülmekten ağlama", "aşık", "ağlama", "kızgın",
	"beğeni", "ateş", "kutlama"]

const FACE := Color(1.0, 0.82, 0.25)
const FACE_EDGE := Color(0.62, 0.42, 0.1)
const ANGRY_FACE := Color(0.96, 0.42, 0.26)
const DARK := Color(0.3, 0.17, 0.07)
const SKIN := Color(1.0, 0.8, 0.45)
const SKIN_EDGE := Color(0.7, 0.47, 0.18)
const TEAR := Color(0.35, 0.7, 1.0)
const HEART := Color(0.92, 0.16, 0.25)


## `age`: emojinin açılmasından bu yana geçen süre (küçük canlandırmalar için),
## `base`: balonun merkezi ve ölçeği, `a`: saydamlık.
static func draw(ci: CanvasItem, index: int, base: Transform2D, age: float, a: float) -> void:
	ci.draw_set_transform_matrix(base)
	match index:
		0: _wave(ci, base, age, a)
		1: _smile(ci, a)
		2: _joy(ci, age, a)
		3: _love(ci, age, a)
		4: _cry(ci, age, a)
		5: _angry(ci, age, a)
		6: _thumbs(ci, a)
		7: _fire(ci, age, a)
		8: _party(ci, age, a)


static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * a)


static func _face(ci: CanvasItem, col: Color, a: float) -> void:
	ci.draw_circle(Vector2.ZERO, 14.0, _c(FACE_EDGE, a), true, -1.0, true)
	ci.draw_circle(Vector2.ZERO, 12.8, _c(col, a), true, -1.0, true)


static func _eyes(ci: CanvasItem, a: float, y := -3.0) -> void:
	for x in [-4.5, 4.5]:
		ci.draw_circle(Vector2(x, y), 1.9, _c(DARK, a), true, -1.0, true)


## Ağzı açık gülüş: alt yarım daire, üstünde diş şeridi.
static func _grin(ci: CanvasItem, a: float, center: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(center + Vector2.from_angle(PI * i / 12.0) * r)
	ci.draw_colored_polygon(pts, _c(DARK, a))
	ci.draw_rect(Rect2(center.x - r + 0.9, center.y, (r - 0.9) * 2.0, r * 0.3), _c(Color.WHITE, a))


static func _frown(ci: CanvasItem, a: float) -> void:
	ci.draw_arc(Vector2(0, 11), 6.0, PI * 1.2, PI * 1.8, 10, _c(DARK, a), 1.8, true)


static func _drop(ci: CanvasItem, pos: Vector2, r: float, a: float) -> void:
	ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-r * 0.9, 0), pos + Vector2(0, -r * 2.3),
		pos + Vector2(r * 0.9, 0)]), _c(TEAR, a))
	ci.draw_circle(pos, r, _c(TEAR, a), true, -1.0, true)


static func _heart(ci: CanvasItem, pos: Vector2, r: float, a: float) -> void:
	var col := _c(HEART, a)
	ci.draw_circle(pos + Vector2(-r * 0.9, 0), r, col, true, -1.0, true)
	ci.draw_circle(pos + Vector2(r * 0.9, 0), r, col, true, -1.0, true)
	ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-1.85 * r, 0.35 * r),
		pos + Vector2(1.85 * r, 0.35 * r), pos + Vector2(0, 2.2 * r)]), col)


## Kalın, uçları yuvarlak çizgi (parmaklar için).
static func _stick(ci: CanvasItem, from: Vector2, to: Vector2, w: float, col: Color) -> void:
	ci.draw_line(from, to, col, w, true)
	ci.draw_circle(from, w * 0.5, col, true, -1.0, true)
	ci.draw_circle(to, w * 0.5, col, true, -1.0, true)


static func _wave(ci: CanvasItem, base: Transform2D, age: float, a: float) -> void:
	var motion := _c(Color(0.55, 0.4, 0.2), a * 0.8)
	ci.draw_arc(Vector2.ZERO, 15.5, -PI * 0.42, -PI * 0.12, 8, motion, 1.5, true)
	ci.draw_arc(Vector2.ZERO, 15.5, -PI * 0.88, -PI * 0.58, 8, motion, 1.5, true)
	# El bileğin etrafında sallanır.
	var pivot := Vector2(0, 11)
	var rot := sin(age * 11.0) * 0.32
	ci.draw_set_transform_matrix(base * Transform2D(rot, pivot) * Transform2D(0.0, -pivot))
	var edge := _c(SKIN_EDGE, a)
	var skin := _c(SKIN, a)
	var fingers := [[Vector2(-5, 1), Vector2(-8, -8)], [Vector2(-2, 0), Vector2(-3, -11)],
		[Vector2(1.5, 0), Vector2(2, -11.5)], [Vector2(4.5, 1), Vector2(6.5, -8.5)],
		[Vector2(5, 6), Vector2(11, 1)]]
	for f in fingers:
		_stick(ci, f[0], f[1], 4.6, edge)
	ci.draw_circle(Vector2(0, 5), 7.6, edge, true, -1.0, true)
	for f in fingers:
		_stick(ci, f[0], f[1], 3.0, skin)
	ci.draw_circle(Vector2(0, 5), 6.6, skin, true, -1.0, true)


static func _smile(ci: CanvasItem, a: float) -> void:
	_face(ci, FACE, a)
	_eyes(ci, a, -4.0)
	_grin(ci, a, Vector2(0, 2.5), 7.0)


static func _joy(ci: CanvasItem, age: float, a: float) -> void:
	_face(ci, FACE, a)
	for x in [-5.0, 5.0]:   # kısılmış gözler: ∩
		ci.draw_arc(Vector2(x, -2.5), 3.0, PI * 1.1, PI * 1.9, 8, _c(DARK, a), 1.8, true)
	_grin(ci, a, Vector2(0, 2.5), 7.5)
	var fall := fmod(age * 9.0, 7.0)
	_drop(ci, Vector2(-12.5, 1.0 + fall), 2.6, a)
	_drop(ci, Vector2(12.5, 1.0 + fall), 2.6, a)


static func _love(ci: CanvasItem, age: float, a: float) -> void:
	_face(ci, FACE, a)
	var beat := 1.0 + 0.15 * absf(sin(age * 7.0))
	_heart(ci, Vector2(-5, -5), 2.3 * beat, a)
	_heart(ci, Vector2(5, -5), 2.3 * beat, a)
	ci.draw_arc(Vector2(0, 1.5), 6.5, PI * 0.15, PI * 0.85, 10, _c(DARK, a), 1.8, true)


static func _cry(ci: CanvasItem, age: float, a: float) -> void:
	_face(ci, FACE, a)
	ci.draw_line(Vector2(-8.5, -6.5), Vector2(-3, -9), _c(DARK, a), 1.6, true)
	ci.draw_line(Vector2(8.5, -6.5), Vector2(3, -9), _c(DARK, a), 1.6, true)
	_eyes(ci, a, -3.0)
	_frown(ci, a)
	_drop(ci, Vector2(-5.5, 2.5 + fmod(age * 6.0, 6.0)), 2.4, a)


static func _angry(ci: CanvasItem, age: float, a: float) -> void:
	var shake := Vector2(sin(age * 40.0) * 0.6, 0)
	_face(ci, ANGRY_FACE, a)
	ci.draw_line(Vector2(-9, -9) + shake, Vector2(-2, -5.5) + shake, _c(DARK, a), 2.2, true)
	ci.draw_line(Vector2(9, -9) + shake, Vector2(2, -5.5) + shake, _c(DARK, a), 2.2, true)
	_eyes(ci, a, -2.0)
	_frown(ci, a)


static func _thumbs(ci: CanvasItem, a: float) -> void:
	var edge := _c(SKIN_EDGE, a)
	var skin := _c(SKIN, a)
	_stick(ci, Vector2(-2.5, -1), Vector2(-1, -11), 6.2, edge)
	ci.draw_rect(Rect2(-7.5, -2.5, 14.0, 13.0), edge)
	_stick(ci, Vector2(-2.5, -1), Vector2(-1, -11), 4.2, skin)
	ci.draw_rect(Rect2(-6.5, -1.5, 12.0, 11.0), skin)
	for y in [1.5, 4.5, 7.5]:
		ci.draw_line(Vector2(-0.5, y), Vector2(5.5, y), edge, 1.1, true)
	ci.draw_rect(Rect2(-12, -2, 4.5, 13.0), _c(Color(0.25, 0.45, 0.85), a))


static func _fire(ci: CanvasItem, age: float, a: float) -> void:
	var f := sin(age * 14.0) * 1.5
	var outer := PackedVector2Array([Vector2(-9, 5), Vector2(-7.5, -5), Vector2(-3, -1),
		Vector2(-1 + f, -14), Vector2(4, -4), Vector2(7.5 - f * 0.5, -9), Vector2(9, 5)])
	ci.draw_colored_polygon(outer, _c(Color(0.95, 0.35, 0.1), a))
	ci.draw_circle(Vector2(0, 5), 9.0, _c(Color(0.95, 0.35, 0.1), a), true, -1.0, true)
	var inner := PackedVector2Array([Vector2(-5, 7), Vector2(-3.5, -1), Vector2(-0.5, 2),
		Vector2(1 - f * 0.6, -6), Vector2(5, 7)])
	ci.draw_colored_polygon(inner, _c(Color(1.0, 0.85, 0.25), a))
	ci.draw_circle(Vector2(0, 7.5), 5.0, _c(Color(1.0, 0.85, 0.25), a), true, -1.0, true)


static func _party(ci: CanvasItem, age: float, a: float) -> void:
	# Konfeti ağızdan dışarı saçılır.
	var spread := 1.0 + minf(age, 1.0) * 0.35
	var bits := [[Vector2(1, -10), Color(0.95, 0.25, 0.3)], [Vector2(7, -9), Color(0.3, 0.75, 1.0)],
		[Vector2(10, -3), Color(0.45, 0.85, 0.35)], [Vector2(5, -14), Color(1.0, 0.85, 0.2)],
		[Vector2(12, -10), Color(0.85, 0.4, 1.0)], [Vector2(-3, -13), Color(0.3, 0.75, 1.0)]]
	for b in bits:
		var p: Vector2 = Vector2(-4, 2) + (b[0] - Vector2(-4, 2)) * spread
		ci.draw_rect(Rect2(p - Vector2(1.4, 1.4), Vector2(2.8, 2.8)), _c(b[1], a))
	ci.draw_arc(Vector2(4, -4), 7.0, PI * 1.05, PI * 1.5, 8, _c(Color(0.95, 0.25, 0.3), a), 1.6, true)
	ci.draw_arc(Vector2(1, 0), 9.0, PI * 1.55, PI * 1.95, 8, _c(Color(0.3, 0.75, 1.0), a), 1.6, true)
	var cone := PackedVector2Array([Vector2(-12, 12), Vector2(-6, -4), Vector2(4, 6)])
	ci.draw_colored_polygon(cone, _c(Color(1.0, 0.72, 0.15), a))
	ci.draw_line(Vector2(-8.5, 3), Vector2(-3, 8.5), _c(Color(0.9, 0.25, 0.3), a), 1.8, true)
	ci.draw_line(Vector2(-10.5, 8), Vector2(-7.5, 11), _c(Color(0.9, 0.25, 0.3), a), 1.8, true)
	ci.draw_line(Vector2(-6, -4), Vector2(4, 6), _c(Color(0.75, 0.45, 0.05), a), 1.6, true)
