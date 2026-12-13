extends SceneTree
## Arayüz temasını üretir ve assets/arayuz/tema.res olarak kaydeder (project.godot: gui/theme/custom).
## Kenney "Fantasy UI Borders" beyaz maskeleri oyunun renklerine boyanır ve temanın içine gömülür;
## maskede alfa ~1 kenar çizgisi, ~0.5 iç dolgu, 0 boşluktur. Renkleri değiştirip yeniden çalıştır:
##   godot --headless --path . --script res://tools/make_ui_theme.gd

const MASK := "res://assets/arayuz/fantasy_borders/PNG/Default/Transparent_center/panel-transparent-center-%s.png"
const OUT := "res://assets/arayuz/tema.res"

const GOLD := Color(0.95, 0.78, 0.40)
const DIM_GOLD := Color(0.72, 0.55, 0.28)

## ad: [maske no, kenar rengi, dolgu rengi, doku köşe payı, içerik payı (yatay, dikey)]
const BOXES := {
	"panel": ["000", Color(0.78, 0.60, 0.30, 0.95), Color(0.08, 0.07, 0.06, 0.93), 14, Vector2(14, 12)],
	"hud": ["000", Color(0.70, 0.54, 0.28, 0.90), Color(0.08, 0.07, 0.06, 0.78), 14, Vector2(14, 11)],
	"quest": ["000", Color(0.50, 0.60, 0.85, 0.90), Color(0.08, 0.07, 0.06, 0.74), 14, Vector2(10, 6)],
	"menu": ["000", Color(0.88, 0.68, 0.32, 1.00), Color(0.10, 0.085, 0.07, 0.96), 14, Vector2(30, 26)],
	"tooltip": ["015", Color(0.72, 0.55, 0.28, 1.00), Color(0.06, 0.05, 0.04, 0.96), 6, Vector2(8, 5)],
	"button": ["009", DIM_GOLD, Color(0.22, 0.17, 0.11, 0.95), 10, Vector2(10, 5)],
	"button_hover": ["009", GOLD, Color(0.32, 0.25, 0.15, 0.97), 10, Vector2(10, 5)],
	"button_pressed": ["009", GOLD, Color(0.13, 0.10, 0.06, 0.97), 10, Vector2(10, 5)],
	"button_disabled": ["009", Color(0.36, 0.33, 0.29, 0.9), Color(0.12, 0.11, 0.10, 0.80), 10, Vector2(10, 5)],
	"input": ["015", Color(0.45, 0.38, 0.25), Color(0.04, 0.035, 0.03, 0.90), 6, Vector2(9, 5)],
	"input_focus": ["015", GOLD, Color(0.05, 0.045, 0.035, 0.92), 6, Vector2(9, 5)],
	"slot": ["009", Color(0.45, 0.40, 0.32), Color(0.08, 0.07, 0.06, 0.85), 10, Vector2(0, 0)],
	"slot_ready": ["009", GOLD, Color(0.08, 0.07, 0.06, 0.85), 10, Vector2(0, 0)],
}


func _init() -> void:
	var b := {}
	for key in BOXES:
		b[key] = _box(BOXES[key])
	var t := Theme.new()
	for type in ["PanelContainer", "Panel"]:
		t.set_stylebox("panel", type, b.panel)
	for v in [["HudPanel", "hud"], ["QuestPanel", "quest"], ["MenuPanel", "menu"]]:
		t.set_type_variation(v[0], "PanelContainer")
		t.set_stylebox("panel", v[0], b[v[1]])
	t.set_stylebox("panel", "TooltipPanel", b.tooltip)

	t.set_stylebox("normal", "Button", b.button)
	t.set_stylebox("hover", "Button", b.button_hover)
	t.set_stylebox("pressed", "Button", b.button_pressed)
	t.set_stylebox("hover_pressed", "Button", b.button_pressed)
	t.set_stylebox("disabled", "Button", b.button_disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(1.0, 0.9, 0.7))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.85))
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_hover_pressed_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", Color(1.0, 0.9, 0.7))
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.52, 0.48))

	t.set_stylebox("normal", "LineEdit", b.input)
	t.set_stylebox("focus", "LineEdit", b.input_focus)
	t.set_stylebox("read_only", "LineEdit", b.input)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(0.72, 0.55, 0.28, 0.45))

	# Yetenek çubuğu yuvaları (skillbar.gd get_theme_stylebox ile okur)
	t.set_stylebox("normal", "SkillSlot", b.slot)
	t.set_stylebox("ready", "SkillSlot", b.slot_ready)

	var err := ResourceSaver.save(t, OUT, ResourceSaver.FLAG_COMPRESS)
	print("tema kaydedildi: ", OUT, " (hata kodu %d)" % err)
	quit(err)


func _box(spec: Array) -> StyleBoxTexture:
	var img := Image.load_from_file(ProjectSettings.globalize_path(MASK % spec[0]))
	img.convert(Image.FORMAT_RGBA8)
	var edge: Color = spec[1]
	var fill: Color = spec[2]
	for y in img.get_height():
		for x in img.get_width():
			var a := img.get_pixel(x, y).a
			img.set_pixel(x, y, edge if a > 0.8 else (fill if a > 0.0 else Color(0, 0, 0, 0)))
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(spec[3])
	var pad: Vector2 = spec[4]
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	return sb
