extends PanelContainer
## Demirci penceresi (Demirci'nin yanında F): kuşanılan silahı ve zırhı +1..+7 güçlendirir.
## Her kademe eşyanın gücünü %15 artırır; yüksek kademelerde şans düşer, başarısız denemede
## yalnızca altın gider (eşya bozulmaz). Uzaklaşınca kapanır.

const Items := preload("res://scripts/items.gd")
const UiIcons := preload("res://scripts/ui_icons.gd")

var player = null
var _gold: Label
var _list: VBoxContainer
var _dirty := true


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(400, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(UiIcons.rect("kilic", Color(1.0, 0.65, 0.35), 26.0))
	var title := Label.new()
	title.text = "Demirci"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.65, 0.35))
	top.add_child(title)
	_gold = Label.new()
	_gold.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	top.add_child(_gold)
	var close := Button.new()
	close.text = " X "
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: visible = false)
	top.add_child(close)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	vb.add_child(_list)
	var foot := Label.new()
	foot.text = "Her kademe gücü %%%d artırır (en çok +%d). Tutmazsa yalnızca altın gider." % [
		int(Items.PLUS_POWER * 100), Items.MAX_PLUS]
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.85, 0.8, 0.65))
	vb.add_child(foot)


func set_player(p) -> void:
	if p == player:
		return
	if player != null and is_instance_valid(player) and player.inventory_changed.is_connected(_mark_dirty):
		player.inventory_changed.disconnect(_mark_dirty)
	player = p
	if p != null:
		p.inventory_changed.connect(_mark_dirty)
	_dirty = true


func open() -> void:
	visible = true
	_dirty = true


func _mark_dirty() -> void:
	_dirty = true


var _last_gold := -1


func _process(_delta: float) -> void:
	if not visible or player == null or not is_instance_valid(player):
		return
	if not player.near_smith() or player.dead:
		visible = false
		return
	if player.gold != _last_gold:
		_last_gold = player.gold
		_gold.text = "Altın %d   " % player.gold
		_dirty = true
	if _dirty:
		_dirty = false
		_rebuild()


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	_list.add_child(_row("weapon", player.client_weapon))
	_list.add_child(HSeparator.new())
	_list.add_child(_row("armor", player.client_armor))


func _row(slot: String, item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var col := Items.color_of(item)
	row.add_child(UiIcons.rect("zirh" if slot == "armor" else "kilic", col, 30.0))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	var name_label := Label.new()
	name_label.clip_text = true
	name_label.add_theme_color_override("font_color", col)
	info.add_child(name_label)
	var sub := Label.new()
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.8, 0.8, 0.75))
	info.add_child(sub)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(112, 0)
	btn.focus_mode = Control.FOCUS_NONE
	row.add_child(btn)
	if item.is_empty():
		name_label.text = "Kuşanılmış %s yok" % ("silah" if slot == "weapon" else "zırh")
		sub.text = "Çantadan (I) bir eşya kuşan."
		btn.text = "Güçlendir"
		btn.disabled = true
		return row
	name_label.text = Items.display_name(item)
	var plus := Items.plus_of(item)
	if plus >= Items.MAX_PLUS:
		sub.text = "%s   •   en üst kademe" % Items.stat_text(item)
		btn.text = "+%d  tamam" % plus
		btn.disabled = true
		return row
	var next := Items.power_of(item.slot, int(item.rarity), int(item.ilvl), plus + 1)
	var unit := "hasar" if slot == "weapon" else "can"
	sub.text = "+%d → +%d %s   •   şans %%%d" % [int(item.power), next, unit,
		int(round(Items.upgrade_chance(item) * 100))]
	var cost := Items.upgrade_cost(item)
	btn.text = "+%d   %d altın" % [plus + 1, cost]
	btn.disabled = player.gold < cost
	btn.tooltip_text = "" if player.gold >= cost else "Altın yetmiyor"
	btn.pressed.connect(func() -> void: player.try_upgrade(slot))
	return row
