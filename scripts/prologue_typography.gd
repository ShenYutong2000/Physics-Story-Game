extends RefCounted
## The Hall's three lettering roles, shared by prologue rooms.

const CONTROLS := preload("res://prologue-asset-pack-v1/fonts/connection-ii/ConnectionII.otf")
const HANDWRITING := preload("res://prologue-asset-pack-v1/fonts/architects-daughter/ArchitectsDaughter.ttf")
const ENGRAVING := preload("res://prologue-asset-pack-v1/fonts/kiri-font/KiriFont.ttf")
const ACTION_SIZE := 26
const RETURN_SIZE := 24
const CAPTION_SIZE := 33


static func control(label: Label, size := ACTION_SIZE, color := Color.WHITE) -> void:
	CONTROLS.set_fallbacks([ThemeDB.fallback_font])
	label.add_theme_font_override("font", CONTROLS)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)


static func fit(font: Font, words: String, width: float, preferred: int) -> int:
	var size := preferred
	while size > 12 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size
