extends CanvasLayer

const Type := preload("res://scripts/prologue_typography.gd")

const Lines = preload("res://scripts/prologue_lines.gd")
const PROGRESS_FONT: Font = Type.CONTROLS

var label := Label.new()
var reason := Label.new()
var pencil := Node2D.new()
var count := -1
var tick: Tween
var ink_amount := 0.0:
	set(value):
		ink_amount = value
		pencil.queue_redraw()


func _ready() -> void:
	layer = 32
	label.position = Vector2(1330, 32)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", PROGRESS_FONT)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_constant_override("outline_size", 5)
	add_child(label)

	reason.text = Lines.text("D_ROUNDS_REASON")
	reason.position = Vector2(920, 64)
	reason.size = Vector2(680, 28)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reason.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reason.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reason.add_theme_font_override("font", PROGRESS_FONT)
	reason.add_theme_font_size_override("font_size", 20)
	reason.add_theme_color_override("font_color", Color("eee2c6"))
	reason.add_theme_constant_override("outline_size", 4)
	add_child(reason)
	add_child(pencil)
	pencil.draw.connect(_draw_check)


func update_rounds(active: bool, value: int) -> void:
	visible = active
	label.modulate.a = 1
	reason.modulate.a = 1
	pencil.modulate.a = 1
	var caption := "Evening Rounds · %d/3" % value
	label.text = caption
	if tick != null:
		tick.kill()
	ink_amount = 0.0
	label.position.x = 1330
	count = value


func mark(task: String) -> void:
	if count == 3:
		task = "Evening Rounds"
	label.position.x = 1330 if count == 3 else 1190
	label.text = "%s  ·  %d/3" % [task, count]
	tick = create_tween()
	tick.tween_property(self, "ink_amount", 1.0, 0.22)
	tick.tween_interval(1.18)
	if count == 3:
		tick.tween_property(label, "modulate:a", 0.0, 0.45)
		tick.parallel().tween_property(reason, "modulate:a", 0.0, 0.45)
		tick.parallel().tween_property(pencil, "modulate:a", 0.0, 0.45)
	tick.tween_callback(func() -> void:
		ink_amount = 0.0
		label.position.x = 1330
		label.text = "Evening Rounds · %d/3" % count
		visible = count < 3
	)



func _draw_check() -> void:
	if ink_amount <= 0.0:
		return
	var start := label.position + Vector2(-29, 17)
	var corner := start + Vector2(7, 7)
	var end := corner + Vector2(15, -19)
	var points := PackedVector2Array([start, start.lerp(corner, minf(ink_amount * 2.5, 1.0))])
	if ink_amount > 0.4:
		points.append(corner.lerp(end, (ink_amount - 0.4) / 0.6))
	pencil.draw_polyline(points, Color("45302a"), 7.0, true)
	pencil.draw_polyline(points, Color("f6dab0"), 3.5, true)


func dismiss() -> void:
	if tick != null:
		tick.kill()
	ink_amount = 0.0
	visible = false
