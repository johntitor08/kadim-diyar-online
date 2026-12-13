extends RefCounted
## Arayüz ikonları: game-icons.net'ten beyaz siluetler (CC BY 3.0, yazarlar assets/LISANSLAR.md'de).
## Beyaz oldukları için renk modulate ile verilir (ör. eşyada nadirlik rengi).

const DIR := "res://assets/arayuz/ikonlar/"


static func texture(icon: String) -> Texture2D:
	return load(DIR + icon + ".svg")


## Eşyanın ikon adı: silah için kılıç, zırh için göğüslük.
static func for_item(item: Dictionary) -> String:
	return "zirh" if item.get("slot", "weapon") == "armor" else "kilic"


## Kutu içinde ortalanmış, verilen renkte ikon.
static func rect(icon: String, color := Color.WHITE, px := 24.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture(icon)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.modulate = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
