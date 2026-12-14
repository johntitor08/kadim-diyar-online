extends RefCounted
## Parçalardan birleştirilen canavarlar (Kenney Monster Builder, CC0).
## Her tarif kaynak piksel biriminde, gövde merkezine göre yazılır; çizimde canavarın yarıçapına ölçeklenir.
## Kol ve bacaklar eklem topundan döner: yürürken karşılıklı sallanır, saldırıda kollar kalkar.

const DIR := "res://assets/karakterler/monster_builder/PNG/Default/%s.png"

## Kol/bacak türüne göre eklem noktası (görseldeki yuvarlak top).
const PIVOTS := {
	"armD": Vector2(33, 33), "armE": Vector2(36, 26), "armB": Vector2(18, 14),
	"legA": Vector2(25, 22), "legC": Vector2(20, 18), "legD": Vector2(20, 18), "legE": Vector2(24, 20),
}

## body: [doku, kaynak boyu]; legs/arms: [doku, eklem türü, x, y] (sağ taraf; sol aynalanır)
## eyes/mouth/details: [doku, x, y, ölçek]; details aynalı çift olarak çizilir (x > 0 ise).
## height: canavarın toplam boyu = yarıçap * height. slime: bacaksız, esneyerek zıplar.
const RECIPES := {
	"slime": {
		"body": ["body_greenD", 182.0], "slime": true, "height": 1.9,
		"eyes": [["eye_cute_dark", -34, -10, 0.85], ["eye_cute_dark", 34, -10, 0.85]],
		"mouth": ["mouth_closed_happy", 0, 42, 0.8],
	},
	"lava_slime": {
		"body": ["body_redD", 182.0], "slime": true, "height": 2.0,
		"eyes": [["eye_yellow", -36, -14, 0.8], ["eye_yellow", 36, -14, 0.8]],
		"mouth": ["mouthJ", 0, 40, 0.9],
	},
	"orc": {
		"body": ["body_greenA", 165.0], "height": 2.6,
		"legs": ["leg_greenC", "legC", 42, 62], "arms": ["arm_greenD", "armD", 70, -30],
		"details": [["detail_green_ear", 70, -84, 1.0]],
		"eyes": [["eye_human_red", -34, -28, 0.75], ["eye_human_red", 34, -28, 0.75]],
		"mouth": ["mouthJ", 0, 36, 1.0],
	},
	"yeti": {
		"body": ["body_whiteF", 236.0], "height": 2.5,
		"legs": ["leg_whiteD", "legD", 44, 100], "arms": ["arm_whiteE", "armE", 72, -40],
		"details": [["detail_white_ear_round", 62, -112, 0.9]],
		"eyes": [["eye_human_blue", -30, -50, 0.7], ["eye_human_blue", 30, -50, 0.7]],
		"mouth": ["mouthF", 0, 10, 1.0],
	},
	"ice_golem": {
		"body": ["body_blueA", 165.0], "height": 2.5,
		"legs": ["leg_blueD", "legD", 46, 62], "arms": ["arm_blueE", "armE", 80, -36],
		"details": [["detail_blue_horn_small", 48, -88, 1.1]],
		"eyes": [["eye_angry_blue", -34, -24, 0.8], ["eye_angry_blue", 34, -24, 0.8]],
		"mouth": ["mouth_closed_teeth", 0, 34, 1.0],
	},
	"imp": {
		"body": ["body_redC", 194.0], "height": 2.7,
		"legs": ["leg_redA", "legA", 30, 78], "arms": ["arm_redB", "armB", 60, -10],
		"details": [["detail_red_horn_large", 42, -100, 1.0]],
		"eyes": [["eye_yellow", -28, -36, 0.75], ["eye_yellow", 28, -36, 0.75]],
		"mouth": ["mouthE", 0, 22, 0.9],
	},
	"goblin": {
		"body": ["body_yellowC", 194.0], "height": 2.3,
		"legs": ["leg_yellowA", "legA", 30, 78], "arms": ["arm_yellowB", "armB", 60, -10],
		"details": [["detail_yellow_ear", 74, -60, 1.3]],
		"eyes": [["eye_human_green", -28, -36, 0.75], ["eye_human_green", 28, -36, 0.75]],
		"mouth": ["mouthH", 0, 26, 0.8],
	},
	"boss": {
		"body": ["body_darkD", 182.0], "height": 2.7,
		"legs": ["leg_darkE", "legE", 46, 70], "arms": ["arm_darkD", "armD", 78, -20],
		"details": [["detail_white_horn_large", 52, -96, 1.4]],
		"eyes": [["eye_yellow", -36, -26, 0.85], ["eye_yellow", 36, -26, 0.85]],
		"angry_eyes": "eye_red",
		"mouth": ["mouthI", 0, 40, 1.2],
	},
}

static var _tex := {}


static func has(type: String) -> bool:
	return RECIPES.has(type)


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(DIR % name)
	return _tex[name]


## Kaynak piksel -> dünya ölçeği.
static func scale_of(type: String, r: float) -> float:
	var rec: Dictionary = RECIPES[type]
	return r * rec.height / _total_height(rec)


static func _total_height(rec: Dictionary) -> float:
	var body_h: float = rec.body[1]
	if rec.has("legs"):
		var leg: Array = rec.legs
		var t := tex(leg[0])
		var leg_len: float = t.get_height() - PIVOTS[leg[1]].y
		return body_h * 0.5 + leg[3] + leg_len
	return body_h


## Gövde merkezinin ayaklara göre yüksekliği (kaynak piksel, pozitif).
static func _body_lift(rec: Dictionary) -> float:
	if rec.has("legs"):
		var leg: Array = rec.legs
		return float(leg[3]) + tex(leg[0]).get_height() - PIVOTS[leg[1]].y
	return rec.body[1] * 0.5


## Tek parça: pos noktasına pivot'u gelecek şekilde, rot kadar dönmüş, flip ile aynalı.
static func _part(ci: CanvasItem, base: Transform2D, name: String, pos: Vector2, pivot: Vector2,
		rot := 0.0, flip := false, k := 1.0, tint := Color.WHITE) -> void:
	var t := tex(name)
	var xf := base * Transform2D(rot, Vector2(-k if flip else k, k), 0.0, pos)
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture(t, -pivot, tint)


## Gövde merkezli ve kendi merkezinden çizilen parça (göz, ağız, kulak).
static func _centered(ci: CanvasItem, base: Transform2D, name: String, pos: Vector2, k: float,
		flip := false, tint := Color.WHITE) -> void:
	var t := tex(name)
	_part(ci, base, name, pos, t.get_size() * 0.5, 0.0, flip, k, tint)


## st: {anim, moving, lunge (0..1 ya da -1), face_x, flash, angry}
static func draw(ci: CanvasItem, type: String, origin: Vector2, r: float, st: Dictionary) -> void:
	var rec: Dictionary = RECIPES[type]
	var s := scale_of(type, r)
	var anim: float = st.get("anim", 0.0)
	var moving: bool = st.get("moving", false)
	var lunge: float = st.get("lunge", -1.0)
	var face: float = st.get("face_x", 1.0)
	var tint := Color(1.8, 1.8, 1.8) if st.get("flash", 0.0) > 0.0 else Color.WHITE
	var phase := anim * 9.0
	var swing := sin(phase) * 0.38 if moving else 0.0
	var bob := -absf(sin(phase)) * 6.0 if moving else sin(anim * 2.2) * 2.0
	var hit := sin(clampf(lunge, 0.0, 1.0) * PI) if lunge >= 0.0 else 0.0

	var base := Transform2D(0.0, Vector2(s, s), 0.0, origin)
	if rec.get("slime", false):
		# Balçık: zıplarken uzar, yere inince yayılır
		var sq := sin(anim * (9.0 if moving else 5.0)) * 0.1 + hit * 0.18
		base = Transform2D(0.0, Vector2(s * (1.05 + sq), s * (0.95 - sq)), 0.0, origin)
	var center := Vector2(0, -_body_lift(rec) + bob)
	var feat := center + Vector2(face * 8.0, 0)  # yüz baktığı yöne hafif kayar

	# Kulak ve boynuzlar (gövdenin arkasında)
	for d in rec.get("details", []):
		var p := Vector2(d[1], d[2])
		_centered(ci, base, d[0], center + p, d[3], false, tint)
		if d[1] != 0:
			_centered(ci, base, d[0], center + Vector2(-p.x, p.y), d[3], true, tint)
	# Bacaklar
	if rec.has("legs"):
		var leg: Array = rec.legs
		var piv: Vector2 = PIVOTS[leg[1]]
		var hip := Vector2(0, -_body_lift(rec) + leg[3])
		# Önden yürüyüş: bacaklar sırayla kalkar, ayak baktığı yöne hafif döner
		var lift := sin(phase) * 10.0 if moving else 0.0
		var turn := swing * 0.4 * face
		_part(ci, base, leg[0], hip + Vector2(leg[2], -maxf(lift, 0.0)), piv, turn, false, 1.0, tint)
		_part(ci, base, leg[0], hip + Vector2(-leg[2], minf(lift, 0.0)), piv, turn, true, 1.0, tint)
	# Kollar: yürürken bacaklara ters sallanır; saldırıda öne/yukarı kalkar
	if rec.has("arms"):
		var arm: Array = rec.arms
		var piv: Vector2 = PIVOTS[arm[1]]
		var sh := center + Vector2(arm[2], arm[3])
		var raise := hit * 1.3
		var idle := sin(anim * 2.2) * 0.06
		# Kollar sırayla dışa açılır (içe dönen kol gövdenin arkasında kaybolurdu)
		var out_r := maxf(swing, 0.0) * 1.3
		var out_l := maxf(-swing, 0.0) * 1.3
		_part(ci, base, arm[0], sh, piv, -out_r - idle - raise * (1.0 if face > 0 else 0.4), false, 1.0, tint)
		_part(ci, base, arm[0], Vector2(-sh.x, sh.y), piv, out_l + idle + raise * (1.0 if face < 0 else 0.4), true, 1.0, tint)
	# Gövde
	var body := tex(rec.body[0])
	_part(ci, base, rec.body[0], center, body.get_size() * 0.5, 0.0, false, 1.0, tint)
	# Yüz
	var eye_name: String = rec.get("angry_eyes", "") if st.get("angry", false) else ""
	for e in rec.get("eyes", []):
		_centered(ci, base, eye_name if eye_name != "" else e[0], feat + Vector2(e[1], e[2]), e[3], false, tint)
	if rec.has("mouth"):
		var m: Array = rec.mouth
		_centered(ci, base, m[0], feat + Vector2(m[1], m[2]), m[3], false, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Elin dünya konumu (iblisin ateş topu için), ayaklara göre.
static func hand_pos(type: String, r: float, face: float) -> Vector2:
	var rec: Dictionary = RECIPES[type]
	var s := scale_of(type, r)
	var arm: Array = rec.arms
	var t := tex(arm[0])
	var center := Vector2(0, -_body_lift(rec))
	var hand := center + Vector2(arm[2] + t.get_width() * 0.4, arm[3] + t.get_height() - PIVOTS[arm[1]].y - 10.0)
	return Vector2(hand.x * face, hand.y) * s
