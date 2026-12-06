extends PanelContainer
## Grup paneli (sol, görev kutusunun altında): grup arkadaşlarının adı, seviyesi, canı ve başka
## bölgedeyse bölgesi. Altında grubu bırakma düğmesi. Grup yoksa gizlidir.
## Ayrıca grup çağrısı gelince ekranın üst ortasında kabul / ret kutusu (invite_box) gösterir.

const Zones := preload("res://scripts/zones.gd")

var player = null
var blocked := false  ## HUD: market açıkken aynı yerde durduğu için gizlenir
var invite_box: PanelContainer
var _invite_label: Label
var _invite_left := 0.0
var _rows: VBoxContainer
var _title: Label
var _members: Array = []


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.06, 0.78)
	style.border_color = Color(0.45, 0.8, 0.45, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	custom_minimum_size = Vector2(230, 0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	_title.add_theme_font_size_override("font_size", 14)
	head.add_child(_title)
	var leave := Button.new()
	leave.text = "Ayrıl"
	leave.focus_mode = Control.FOCUS_NONE
	leave.tooltip_text = "Gruptan ayrıl (/ayril)"
	leave.add_theme_font_size_override("font_size", 12)
	leave.pressed.connect(func() -> void: Network.send_chat("/ayril"))
	head.add_child(leave)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 2)
	box.add_child(_rows)
	visible = false
	_build_invite_box()
	Network.party_invited.connect(_on_invited)


func _build_invite_box() -> void:
	invite_box = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.05, 0.92)
	style.border_color = Color(0.85, 0.68, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	invite_box.add_theme_stylebox_override("panel", style)
	invite_box.anchor_left = 0.5
	invite_box.anchor_right = 0.5
	invite_box.offset_left = -190.0
	invite_box.offset_right = 190.0
	invite_box.offset_top = 70.0
	invite_box.visible = false
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	invite_box.add_child(box)
	_invite_label = Label.new()
	_invite_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_invite_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_invite_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for b in [["Kabul et", "/kabul"], ["Reddet", "/red"]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(110, 0)
		var cmd: String = b[1]
		btn.pressed.connect(func() -> void:
			Network.send_chat(cmd)
			invite_box.visible = false)
		row.add_child(btn)


func _on_invited(from_name: String) -> void:
	_invite_label.text = "%s seni grubuna çağırıyor.\nGrup avı paylaşır, kişi başı %%10 fazla XP verir." % from_name
	_invite_left = Network.PARTY_INVITE_TIME
	invite_box.visible = not Network.bot_mode


func _process(delta: float) -> void:
	if invite_box.visible:
		_invite_left -= delta
		if _invite_left <= 0.0 or player == null or player.party_id != 0:
			invite_box.visible = false
	var mates: Array = []
	if player != null and player.party_id != 0:
		for p in get_tree().get_nodes_in_group("players"):
			if p != player and p.party_id == player.party_id and not p.is_queued_for_deletion():
				mates.append(p)
	visible = not mates.is_empty() and not blocked
	if not visible:
		return
	_title.text = "Grup (%d/%d)" % [mates.size() + 1, Network.PARTY_MAX]
	if mates != _members:
		_members = mates
		for c in _rows.get_children():
			c.queue_free()
		for m in mates:
			_rows.add_child(_Row.new(m))
	for r in _rows.get_children():
		r.queue_redraw()


## Bir grup arkadaşının satırı: isim + seviye, can çubuğu; başka bölgedeyse bölge adı.
class _Row extends Control:
	const Z := preload("res://scripts/zones.gd")
	var mate

	func _init(m) -> void:
		mate = m
		custom_minimum_size = Vector2(0, 30)

	func _draw() -> void:
		if not is_instance_valid(mate):
			return
		var font := get_theme_default_font()
		var me = get_tree().get_first_node_in_group("local_player")
		var text := "%s  Sv %d" % [mate.player_name, mate.level]
		var away: bool = me != null and mate.net_zone != Z.zone_at(me.position)
		if away:
			text += "  •  " + Z.ZONES[mate.net_zone].name
		var col := Color(0.9, 1.0, 0.9) if not mate.dead else Color(0.6, 0.6, 0.6)
		draw_string(font, Vector2(0, 13), text, HORIZONTAL_ALIGNMENT_LEFT, size.x, 13, col)
		var bar := Rect2(0, 18, size.x, 8)
		draw_rect(bar, Color(0.15, 0.05, 0.05, 0.9))
		var ratio := clampf(float(mate.hp) / maxf(mate.max_hp, 1), 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)),
			Color(0.35, 0.85, 0.35) if ratio > 0.35 else Color(0.9, 0.3, 0.25))
		draw_rect(bar, Color(0, 0, 0, 0.6), false, 1.0)
