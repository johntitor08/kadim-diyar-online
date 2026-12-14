extends PanelContainer
## Başarımlar penceresi (K): tüm başarımlar iki sütunda; açılanlar altın madalya ile, kilitliler soluk.
## Açılmış bir başarıma tıklayınca adı unvan olur (bir daha tıklamak unvanı kaldırır).

const Achievements := preload("res://scripts/achievements.gd")

var player = null:
	set(value):
		if player == value:
			return
		if player != null and is_instance_valid(player) and player.achievements_changed.is_connected(_rebuild):
			player.achievements_changed.disconnect(_rebuild)
		player = value
		if player != null:
			player.achievements_changed.connect(_rebuild)
		_rebuild()
var _grid: GridContainer
var _info: Label
var _shown_title := ""


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.04, 0.94)
	style.border_color = Color(0.75, 0.58, 0.28)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel", style)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -390.0
	offset_right = 390.0
	offset_top = -250.0
	offset_bottom = 250.0
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	var title := Label.new()
	title.text = "Başarımlar ve unvanlar"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.4))
	top.add_child(title)
	var close := Button.new()
	close.text = " X "
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: visible = false)
	top.add_child(close)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 13)
	_info.add_theme_color_override("font_color", Color(0.85, 0.8, 0.65))
	vb.add_child(_info)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(_grid)


func toggle() -> void:
	visible = not visible
	if visible:
		_rebuild()


func _process(_delta: float) -> void:
	if visible and player != null and is_instance_valid(player) and player.title != _shown_title:
		_rebuild()


func _rebuild() -> void:
	if _grid == null:
		return
	for c in _grid.get_children():
		c.queue_free()
	if player == null or not is_instance_valid(player):
		return
	_shown_title = player.title
	var have: Array = player.client_achievements
	_info.text = "%d / %d açıldı   •   Unvanın: %s   •   Açılmış bir başarıma tıkla: unvan olur." % [
		have.size(), Achievements.ORDER.size(), player.title if player.title != "" else "yok"]
	for id in Achievements.ORDER:
		_grid.add_child(_card(id, id in have, Achievements.title_of(id) == player.title and player.title != ""))


func _card(id: String, open: bool, current: bool) -> Control:
	var row: Array = Achievements.LIST[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(362, 46)
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "        %s%s\n        %s" % [row[0], "   (unvanın)" if current else "", row[1]]
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4) if current else (Color(0.95, 0.92, 0.85) if open else Color(0.55, 0.53, 0.5)))
	b.disabled = not open
	b.tooltip_text = ("Unvanı kaldır" if current else "Unvan yap") if open else "Henüz açılmadı"
	b.pressed.connect(func() -> void:
		if player != null:
			player.try_set_title("" if current else id))
	var medal := _Medal.new()
	medal.open = open
	medal.position = Vector2(8, 9)
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(medal)
	return b


## Kodla çizilen madalya: açıksa altın, kilitliyse gri ve kilit işaretli.
class _Medal extends Control:
	var open := false

	func _init() -> void:
		custom_minimum_size = Vector2(28, 28)
		size = Vector2(28, 28)

	func _draw() -> void:
		var c := Vector2(14, 16)
		if open:
			draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(13, 0), Vector2(14, 9), Vector2(9, 9)]), Color(0.75, 0.2, 0.2))
			draw_colored_polygon(PackedVector2Array([Vector2(15, 0), Vector2(20, 0), Vector2(19, 9), Vector2(14, 9)]), Color(0.25, 0.4, 0.8))
			draw_circle(c, 10.0, Color(0.55, 0.38, 0.1))
			draw_circle(c, 8.5, Color(1.0, 0.8, 0.3))
			var star := PackedVector2Array()
			for i in 10:
				var r := 6.0 if i % 2 == 0 else 2.6
				star.append(c + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * r)
			draw_colored_polygon(star, Color(1.0, 0.95, 0.7))
		else:
			draw_circle(c, 10.0, Color(0.25, 0.24, 0.23))
			draw_circle(c, 8.5, Color(0.38, 0.37, 0.35))
			draw_rect(Rect2(c.x - 4, c.y - 1, 8, 6), Color(0.6, 0.58, 0.55))
			draw_arc(c + Vector2(0, -1), 3.0, PI, TAU, 8, Color(0.6, 0.58, 0.55), 1.6)
