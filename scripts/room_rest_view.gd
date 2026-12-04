extends CanvasLayer
## Bedside choice and the room's dawn dissolve.

const Type := preload("res://scripts/prologue_typography.gd")

const YES := Rect2(653, 491, 172, 58)
const NO := Rect2(847, 491, 172, 58)

var drawing := Node2D.new()
var choosing := false
var yes_selected := false
var darkness := 0.0:
	set(value):
		darkness = value
		drawing.queue_redraw()


func _ready() -> void:
	layer = 32
	add_child(drawing)
	drawing.draw.connect(_draw_view)


func show_choice(value: bool) -> void:
	choosing = value
	yes_selected = false
	drawing.queue_redraw()


func select(value: bool) -> void:
	yes_selected = value
	drawing.queue_redraw()


func _draw_view() -> void:
	var screen := Rect2(0, 0, 1672, 941)
	if darkness > 0:
		drawing.draw_rect(screen, Color(0.065, 0.079, 0.126, darkness))
	if not choosing:
		return
	drawing.draw_rect(screen, Color(0.065, 0.079, 0.126, 0.45))
	var card := Rect2(595, 361, 482, 229)
	drawing.draw_rect(card, Color("272635"))
	drawing.draw_rect(card, Color("ac845a"), false, 2.0)
	_label(Rect2(595, 393, 482, 50), "Rest until morning?", 31, Color("f4e1bc"))
	for option: Rect2 in [YES, NO]:
		var selected := (option == YES) == yes_selected
		drawing.draw_rect(option, Color("e0bf8a") if selected else Color("41384a"))
		_label(option, "Yes" if option == YES else "No", 24, Color("272635") if selected else Color("f4e1bc"))


func _label(rect: Rect2, title: String, size: int, color: Color) -> void:
	drawing.draw_string(Type.HANDWRITING if size == 31 else Type.CONTROLS, rect.position + Vector2(0, 37), title, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, color)
