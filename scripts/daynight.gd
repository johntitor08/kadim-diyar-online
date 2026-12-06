extends CanvasModulate
## Gün/gece döngüsü: dünya katmanını saate ve bulunulan bölgeye göre boyar; gece kamp ateşi,
## portallar, lav gölleri ve oyuncuların çevresi ışık saçar. Saat herkeste aynıdır
## (Network.world_hour, sunucunun saatiyle eşitlenir). Arayüz CanvasLayer'da olduğu için etkilenmez.

const Zones := preload("res://scripts/zones.gd")

const DAY := Color(1, 1, 1)
const DAWN := Color(0.95, 0.8, 0.82)
const DUSK := Color(1.0, 0.76, 0.6)
const NIGHT := {
	"meadow": Color(0.36, 0.41, 0.66),
	"graveyard": Color(0.3, 0.33, 0.52),
	"glacier": Color(0.42, 0.5, 0.74),
	"volcano": Color(0.58, 0.4, 0.4),
	"ocean": Color(0.3, 0.36, 0.6),
}
## [saat, renk anahtarı]; aralar doğrusal karışır.
const KEYS := [[0.0, "night"], [5.0, "night"], [6.2, "dawn"], [7.5, "day"], [17.5, "day"], [19.0, "dusk"],
	[20.5, "night"], [24.0, "night"]]

static var _light_tex: Texture2D

var night := 0.0  ## 0 gündüz, 1 tam gece (ışıklar buna göre yanar)
var _last_night := -1.0


## Sahnedeki ışık kaynaklarına eklenen yumuşak ışık (gündüz kapalıdır, maliyeti yoktur).
static func add_light(parent: Node2D, radius: float, col: Color, energy := 1.0, offset := Vector2.ZERO) -> PointLight2D:
	if DisplayServer.get_name() == "headless":
		return null  # ekransız sunucu ve test botları çizmez
	if _light_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_light_tex = t
	var l := PointLight2D.new()
	l.texture = _light_tex
	l.texture_scale = radius / 64.0
	l.color = col
	l.position = offset
	l.enabled = false
	l.set_meta("energy", energy)
	l.add_to_group("night_lights")
	parent.add_child(l)
	return l


static func night_factor(hour: float) -> float:
	if hour < 5.0 or hour >= 20.5:
		return 1.0
	if hour < 7.0:
		return 1.0 - (hour - 5.0) / 2.0
	if hour < 18.0:
		return 0.0
	return (hour - 18.0) / 2.5


func _process(_delta: float) -> void:
	var hour := Network.world_hour()
	var zone := "meadow"
	var p = get_tree().get_first_node_in_group("local_player")
	if p != null:
		zone = Zones.zone_at(p.position)
	color = _color_at(hour, zone)
	night = night_factor(hour)
	if absf(night - _last_night) > 0.01:
		_last_night = night
		for l in get_tree().get_nodes_in_group("night_lights"):
			l.enabled = night > 0.02
			l.energy = float(l.get_meta("energy", 1.0)) * night


func _color_at(hour: float, zone: String) -> Color:
	for i in KEYS.size() - 1:
		var a: Array = KEYS[i]
		var b: Array = KEYS[i + 1]
		if hour >= a[0] and hour < b[0]:
			var t: float = (hour - a[0]) / (b[0] - a[0])
			return _named(a[1], zone).lerp(_named(b[1], zone), t)
	return _named("night", zone)


func _named(key: String, zone: String) -> Color:
	match key:
		"day": return DAY
		"dawn": return DAWN
		"dusk": return DUSK
	return NIGHT.get(zone, NIGHT.meadow)
