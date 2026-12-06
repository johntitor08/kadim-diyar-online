extends RefCounted
## Oyunun ortak arayüz görünümü: koyu ahşap zemin, altın çerçeve. Oyun açılırken (Network
## autoload'unda, hiçbir arayüz düğümü oluşmadan önce) Godot'un varsayılan temasına uygulanır;
## böylece menü, HUD, market ve çantadaki düğme ve giriş kutuları tek tek ayar gerektirmez.

const GOLD := Color(0.9, 0.7, 0.35)
const GOLD_DIM := Color(0.62, 0.46, 0.22)
const WOOD := Color(0.24, 0.17, 0.1)
const TEXT := Color(0.96, 0.9, 0.78)


static func _box(bg: Color, border: Color, width := 2, radius := 7, margin := Vector2(14, 7)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin.x
	s.content_margin_right = margin.x
	s.content_margin_top = margin.y
	s.content_margin_bottom = margin.y
	s.anti_aliasing = true
	return s


static func apply(t: Theme) -> void:
	# Düğmeler: hafif gölgeli ahşap; üstüne gelince altın çerçeve, basınca içeri göçer.
	var normal := _box(WOOD, GOLD_DIM)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 3
	normal.shadow_offset = Vector2(0, 2)
	var hover := _box(Color(0.33, 0.23, 0.12), GOLD)
	hover.shadow_color = Color(1.0, 0.75, 0.3, 0.18)
	hover.shadow_size = 6
	var pressed := _box(Color(0.15, 0.1, 0.06), GOLD)
	pressed.content_margin_top += 2
	pressed.content_margin_bottom -= 2
	var disabled := _box(Color(0.17, 0.15, 0.13, 0.9), Color(0.33, 0.29, 0.24))
	var focus := _box(Color(0, 0, 0, 0), Color(1.0, 0.85, 0.5, 0.7), 2)
	focus.draw_center = false
	for type in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("hover_pressed", type, pressed)
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color(1.0, 0.93, 0.65))
		t.set_color("font_pressed_color", type, Color(1.0, 0.85, 0.5))
		t.set_color("font_hover_pressed_color", type, Color(1.0, 0.85, 0.5))
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, Color(0.55, 0.5, 0.45))
		t.set_color("font_outline_color", type, Color(0.12, 0.07, 0.02))
		t.set_constant("outline_size", type, 2)

	# Giriş kutuları: koyu oyuk, odaklanınca altın çerçeve.
	t.set_stylebox("normal", "LineEdit", _box(Color(0.06, 0.05, 0.04, 0.92), Color(0.4, 0.3, 0.17), 1, 6, Vector2(10, 7)))
	var le_focus := _box(Color(0, 0, 0, 0), GOLD, 2, 6)
	le_focus.draw_center = false
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_stylebox("read_only", "LineEdit", _box(Color(0.1, 0.09, 0.08, 0.8), Color(0.3, 0.26, 0.2), 1, 6, Vector2(10, 7)))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.75, 0.68, 0.56, 0.55))
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(0.9, 0.7, 0.35, 0.35))

	# Onay kutuları ve ipuçları.
	for type in ["CheckBox", "CheckButton"]:
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			t.set_stylebox(st, type, empty)
		t.set_color("font_color", type, Color(0.88, 0.82, 0.7))
		t.set_color("font_hover_color", type, Color(1.0, 0.93, 0.65))
		t.set_color("font_pressed_color", type, TEXT)
		t.set_color("font_hover_pressed_color", type, Color(1.0, 0.93, 0.65))
	t.set_stylebox("panel", "TooltipPanel", _box(Color(0.1, 0.08, 0.06, 0.96), GOLD_DIM, 1, 5, Vector2(9, 6)))
	t.set_color("font_color", "TooltipLabel", TEXT)

	# Ayraç: soluk altın çizgi.
	var line := StyleBoxLine.new()
	line.color = Color(0.72, 0.55, 0.28, 0.55)
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)

	# Kaydırma çubukları (sohbet, çanta): ince, altın tutamak.
	var grab := _box(Color(0.62, 0.46, 0.22, 0.75), Color(0, 0, 0, 0), 0, 4, Vector2(4, 4))
	var grab_hi := _box(GOLD, Color(0, 0, 0, 0), 0, 4, Vector2(4, 4))
	var track := _box(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 0, 4, Vector2(4, 4))
	for type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, track)
		t.set_stylebox("grabber", type, grab)
		t.set_stylebox("grabber_highlight", type, grab_hi)
		t.set_stylebox("grabber_pressed", type, grab_hi)
