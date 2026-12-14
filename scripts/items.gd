extends RefCounted
## Eşyalar: silah ve zırh. Her eşya JSON'a yazılabilen bir sözlüktür:
##   {"id": int, "slot": "weapon"|"armor", "rarity": 0-2, "ilvl": int, "power": int, "name": String, "plus": 0-7}
## Silahın gücü hasara, zırhın gücü azami cana eklenir. Demirci eşyayı +1..+7 güçlendirir (her kademe %15).

const INV_MAX := 12
const RARITY_NAMES := ["Sıradan", "Nadir", "Efsanevi"]
const RARITY_COLORS := [Color(0.86, 0.87, 0.9), Color(0.42, 0.67, 1.0), Color(1.0, 0.64, 0.2)]
const NAMES := {
	"weapon": [["Demir Kılıç", "Kısa Kılıç", "Asker Kılıcı"],
		["Çelik Kılıç", "Avcı Kılıcı", "Muhafız Kılıcı"],
		["Ejder Dişi", "Kadim Kılıç", "Şafak Kılıcı"]],
	"armor": [["Deri Zırh", "Pullu Yelek", "Keçe Zırh"],
		["Zincir Zırh", "Muhafız Zırhı", "Gümüş Zırh"],
		["Ejder Pulu", "Kadim Zırh", "Altın Zırh"]],
}
const POWER_MULT := [1.0, 1.5, 2.2]
const SELL_MULT := [1.0, 2.5, 6.0]
## Canavar türü -> [düşme şansı (katılan her oyuncu için), en düşük, en yüksek eşya seviyesi]
const LOOT := {
	"slime": [0.06, 1, 3], "wolf": [0.10, 3, 6], "orc": [0.18, 6, 10], "boss": [1.0, 10, 15],
	"zombie": [0.14, 5, 8], "skeleton": [0.15, 6, 9], "ghost": [0.15, 6, 9],
	"snow_wolf": [0.15, 9, 12], "yeti": [0.18, 10, 13], "ice_golem": [0.2, 11, 14],
	"lava_slime": [0.18, 13, 16], "imp": [0.2, 14, 17], "dragon": [1.0, 17, 22],
	"crab": [0.15, 8, 11], "pirate": [0.2, 9, 12], "kraken": [1.0, 15, 20],
}
const BOSSES := ["boss", "dragon", "kraken"]
## Demirci: en yüksek kademe, kademe başına güç artışı ve bir sonraki kademeye çıkma şansı.
## Başarısız denemede yalnızca altın gider, eşya bozulmaz.
const MAX_PLUS := 7
const PLUS_POWER := 0.15
const UPGRADE_CHANCE := [1.0, 1.0, 0.9, 0.75, 0.6, 0.45, 0.3]


static func power_of(slot: String, rarity: int, ilvl: int, plus := 0) -> int:
	var k: float = POWER_MULT[rarity] * (1.0 + PLUS_POWER * plus)
	if slot == "weapon":
		return int(round((2.0 + ilvl * 1.3) * k))
	return int(round((10.0 + ilvl * 6.0) * k))


static func make(slot: String, rarity: int, ilvl: int, plus := 0) -> Dictionary:
	rarity = clampi(rarity, 0, 2)
	ilvl = clampi(ilvl, 1, 99)
	plus = clampi(plus, 0, MAX_PLUS)
	return {
		"id": 0, "slot": slot, "rarity": rarity, "ilvl": ilvl, "plus": plus,
		"power": power_of(slot, rarity, ilvl, plus), "name": NAMES[slot][rarity].pick_random(),
	}


static func random_item(rarity: int, ilvl: int) -> Dictionary:
	return make("weapon" if randf() < 0.5 else "armor", rarity, ilvl)


static func roll_rarity(boss: bool) -> int:
	var r := randf()
	if boss:
		return 2 if r < 0.35 else 1
	if r < 0.03:
		return 2
	return 1 if r < 0.22 else 0


static func _base_price(item: Dictionary) -> int:
	return int((5 + int(item.get("ilvl", 1)) * 4) * SELL_MULT[clampi(int(item.get("rarity", 0)), 0, 2)])


## Güçlendirilmiş eşya daha pahalıya satılır (her kademe +%50).
static func sell_price(item: Dictionary) -> int:
	return int(_base_price(item) * (1.0 + 0.5 * plus_of(item)))


static func plus_of(item: Dictionary) -> int:
	return clampi(int(item.get("plus", 0)), 0, MAX_PLUS)


## Bir sonraki kademenin altın bedeli (eşya zaten +7 ise 0).
static func upgrade_cost(item: Dictionary) -> int:
	var plus := plus_of(item)
	if item.is_empty() or plus >= MAX_PLUS:
		return 0
	return int(round(_base_price(item) * 0.8 * (plus + 1))) + 20 * (plus + 1)


static func upgrade_chance(item: Dictionary) -> float:
	var plus := plus_of(item)
	return UPGRADE_CHANCE[plus] if plus < MAX_PLUS else 0.0


static func stat_text(item: Dictionary) -> String:
	if item.is_empty():
		return "-"
	return ("+%d hasar" if item.slot == "weapon" else "+%d can") % int(item.power)


static func display_name(item: Dictionary) -> String:
	if item.is_empty():
		return "Yok"
	var plus := plus_of(item)
	return "%s%s (Sv %d)" % [("+%d " % plus) if plus > 0 else "", item.name, int(item.ilvl)]


static func color_of(item: Dictionary) -> Color:
	return RARITY_COLORS[clampi(int(item.get("rarity", 0)), 0, 2)] if not item.is_empty() else Color(0.6, 0.6, 0.6)


## Kayıttan ya da ağdan gelen değeri doğrular; geçersizse {} döner. Güç yeniden hesaplanır.
static func sanitize(value) -> Dictionary:
	if not value is Dictionary:
		return {}
	var slot = value.get("slot")
	if slot != "weapon" and slot != "armor":
		return {}
	var rarity = value.get("rarity", 0)
	var ilvl = value.get("ilvl", 1)
	if not (rarity is int or rarity is float) or not (ilvl is int or ilvl is float):
		return {}
	var plus = value.get("plus", 0)
	var item := make(slot, int(rarity), int(ilvl), int(plus) if (plus is int or plus is float) else 0)
	var item_name = value.get("name", "")
	if item_name is String and item_name in NAMES[slot][item.rarity]:
		item.name = item_name
	return item
