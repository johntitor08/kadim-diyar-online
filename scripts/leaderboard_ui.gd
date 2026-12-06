extends PanelContainer
## Sıralama tablosu (L): seviye, avlanan canavar ve PvP galibiyeti için ilk 10. Açıkken birkaç
## saniyede bir sunucudan yenilenir. Çevrimiçi oyuncular yeşil nokta, sen altın renkle gösterilirsin.

const COLUMNS := [["level", "Seviye", "Sv %d"], ["kills", "Av", "%d canavar"], ["pvp", "PvP", "%d galibiyet"]]
const REFRESH := 5.0

var player = null:
	set(value):
		if player == value:
			return
		if player != null and is_instance_valid(player) and player.leaderboard_changed.is_connected(queue_redraw):
			player.leaderboard_changed.disconnect(queue_redraw)
		player = value
		if player != null:
			player.leaderboard_changed.connect(queue_redraw)
var _refresh := 0.0


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.04, 0.94)
	style.border_color = Color(0.75, 0.58, 0.28)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	add_theme_stylebox_override("panel", style)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -380.0
	offset_right = 380.0
	offset_top = -230.0
	offset_bottom = 230.0
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh = 0.0


func _process(delta: float) -> void:
	if not visible or player == null:
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = REFRESH
		player.try_leaderboard()


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	draw_string(font, Vector2(0, 40), "Sıralama", HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color(1.0, 0.82, 0.4))
	var data: Dictionary = player.client_leaderboard if player != null else {}
	if data.is_empty():
		draw_string(font, Vector2(0, 220), "Yükleniyor…", HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color(0.8, 0.8, 0.75))
		return
	var col_w := (w - 40.0) / COLUMNS.size()
	for c in COLUMNS.size():
		var x := 20.0 + c * col_w
		var spec: Array = COLUMNS[c]
		draw_string(font, Vector2(x, 82), spec[1], HORIZONTAL_ALIGNMENT_CENTER, col_w, 18, Color(0.95, 0.88, 0.7))
		draw_line(Vector2(x + 14, 92), Vector2(x + col_w - 14, 92), Color(0.6, 0.47, 0.25, 0.8), 1.0)
		var rows: Array = data.get(spec[0], [])
		if rows.is_empty():
			draw_string(font, Vector2(x, 124), "henüz kimse yok", HORIZONTAL_ALIGNMENT_CENTER, col_w, 13,
				Color(0.6, 0.6, 0.55))
		for i in rows.size():
			var r: Array = rows[i]
			var y := 118.0 + i * 30.0
			var mine: bool = player != null and str(r[0]) == player.player_name and bool(r[2])
			var col := Color(1.0, 0.85, 0.35) if mine else Color(0.92, 0.92, 0.88)
			if i < 3:
				draw_circle(Vector2(x + 26, y - 5), 10.0, [Color(0.95, 0.78, 0.25), Color(0.8, 0.82, 0.85),
					Color(0.8, 0.52, 0.3)][i])
			draw_string(font, Vector2(x + 14, y), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, 24, 14,
				Color(0.15, 0.1, 0.05) if i < 3 else Color(0.7, 0.7, 0.65))
			if bool(r[2]):
				draw_circle(Vector2(x + 46, y - 5), 3.5, Color(0.4, 0.95, 0.4))
			draw_string(font, Vector2(x + 54, y), str(r[0]), HORIZONTAL_ALIGNMENT_LEFT, col_w - 150, 15, col)
			draw_string(font, Vector2(x + col_w - 110, y), spec[2] % int(r[1]), HORIZONTAL_ALIGNMENT_RIGHT, 96,
				14, col.darkened(0.1))
	draw_string(font, Vector2(0, size.y - 18), "%d oyuncu kayıtlı  •  yeşil: çevrimiçi  •  L / Esc: kapat" % int(data.get("total", 0)),
		HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(0.7, 0.68, 0.6))
