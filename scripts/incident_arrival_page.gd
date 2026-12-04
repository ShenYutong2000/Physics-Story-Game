extends Node2D
## The two final prologue spreads share the same handwriting and navigation scale.

const Type := preload("res://scripts/prologue_typography.gd")

const INCIDENT := preload("res://prologue-asset-pack-v1/props/notebook-incident.png")
const ARRIVAL := preload("res://prologue-asset-pack-v1/props/notebook-arrival.png")
const BOOK := preload("res://prologue-asset-pack-v1/props/hall-notebook-front.png")
const TILT_DRAWING := Rect2(865, 216, 615, 470)
const GATE_DRAWING := Rect2(139, 323, 650, 446)
const PAGE := Rect2(0, 0, 1672, 941)
const SAVE_RECORD := Rect2(1202, 26, 328, 70)
const RETURN_ROAD := Rect2(245, 886, 455, 55)
const ENTER_CASTLE := Rect2(982, 886, 455, 55)
const INK := Color("392820")
const FOOTER := Color("f5dfb9")

var arrival := false
var has_evening_reading := false
var saw_over_red := false
var saved := false
var handwriting := Type.HANDWRITING
@onready var settings := get_node("/root/GameSettings")


func show_incident(has_evening: bool, over_red: bool) -> void:
	has_evening_reading = has_evening
	saw_over_red = over_red
	saved = false
	queue_redraw()


func mark_saved() -> void:
	saved = true
	queue_redraw()


func _draw() -> void:
	draw_rect(PAGE, Color("242637"))
	draw_texture_rect(BOOK, PAGE, false)
	if arrival:
		_draw_arrival()
	else:
		_draw_incident()


func _draw_incident() -> void:
	draw_texture_rect_region(INCIDENT, Rect2(911, 235, 535, 409), TILT_DRAWING)
	_heading(Vector2(354, 184), "Last night", 280.0)
	if has_evening_reading:
		_write(Vector2(357, 262), "Below red /", 40)
		_write(Vector2(357, 326), "Home confirmed", 40)
	else:
		_write(Vector2(357, 262), "No evening reading", 40)
	_heading(Vector2(354, 430), "This morning", 350.0)
	if saw_over_red:
		_write(Vector2(357, 513), "Over red /", 40)
		_write(Vector2(357, 575), "Home unconfirmed", 40)
	else:
		_write(Vector2(357, 513), "No reading before", 40)
		_write(Vector2(357, 568), "isolation", 40)
		_write(Vector2(357, 623), "Home unconfirmed", 40)
	_write(Vector2(357, 741), "Warning sent", 41)
	_write(Vector2(1353, 307), "12°", 43)
	_centered(SAVE_RECORD, "✓ Notes saved" if saved else "Save notes", handwriting, 30, FOOTER)
	_footer(RETURN_ROAD, "Esc / %s  Close" % settings.key_label("toggle_journal"))
	if not saved:
		_footer(ENTER_CASTLE, "%s / Enter / click  Save notes" % settings.key_label("interact"))


func _draw_arrival() -> void:
	draw_texture_rect_region(ARRIVAL, Rect2(929, 310, 513, 352), GATE_DRAWING)
	_heading(Vector2(354, 157), "Castle entrance", 402.0)
	_write(Vector2(354, 232), "The gate is open", 41)
	_write(Vector2(958, 164), "Chapter I", 31)
	_write(Vector2(958, 225), "Upside-Down Castle", 44)
	_footer(RETURN_ROAD, "Esc / click  Return to service road")
	_footer(ENTER_CASTLE, "Enter / click  Continue to control walkway")


func _footer(bounds: Rect2, text: String) -> void:
	# The dialogue caption ends at y=916, above the notebook actions.
	var size := Type.fit(Type.CONTROLS, text, bounds.size.x, Type.RETURN_SIZE)
	_centered(Rect2(bounds.position.x, 917, bounds.size.x, 24), text, Type.CONTROLS, size, Color.WHITE)


func _heading(at: Vector2, words: String, width: float) -> void:
	_write(at, words, 46)
	var rule := PackedVector2Array([at + Vector2(-2, 17), at + Vector2(width * 0.48, 10), at + Vector2(width, 14)])
	draw_polyline(rule, INK, 3.0, true)


func _write(at: Vector2, words: String, font_size: int) -> void:
	draw_string(handwriting, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, INK)


func _centered(rect: Rect2, words: String, font: Font, font_size: int, color: Color) -> void:
	var offset := (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var baseline := Vector2(rect.position.x, rect.get_center().y + offset)
	draw_string(font, baseline, words, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, color)

