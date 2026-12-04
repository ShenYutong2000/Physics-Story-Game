extends Node2D
## Moving pieces on the background's painted pivots and brass sockets.

@export var is_stop := false
@export var is_needle := false

var frame := 0:
	set(value):
		frame = value
		travel = float(frame)
var travel := 0.0:
	set(value):
		travel = value
		queue_redraw()
var movement: Tween


func latch() -> void:
	var start := travel
	frame = 1
	travel = start
	movement = create_tween()
	movement.tween_property(self, "travel", 1.08, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	movement.tween_property(self, "travel", 1.0, 0.09)


func _draw() -> void:
	if is_needle:
		draw_line(Vector2(9, 1.5), Vector2(68, 1.5), Color(0.35, 0.21, 0.16, 0.42), 4, true)
		draw_colored_polygon(PackedVector2Array([Vector2(7, -2), Vector2(70, 0), Vector2(7, 2)]), Color("492f30"))
		return
	if is_stop:
		var cap_y := lerpf(-17.0, -7.0, travel)
		draw_line(Vector2.ZERO, Vector2(0, cap_y), Color("80302c"), 18, true)
		draw_set_transform(Vector2(0, cap_y), 0.0, Vector2(1, 0.49))
		draw_circle(Vector2.ZERO, 15, Color("ab362b"), true, -1, true)
		draw_arc(Vector2.ZERO, 14.5, PI, TAU, 16, Color("e9794f"), 1.6, true)
		return
	var grip := Vector2(4, -17).lerp(Vector2(-8, -15), travel)
	draw_line(Vector2.ZERO, grip, Color("9a592d"), 5, true)
	draw_line(Vector2(-0.8, 0), grip - Vector2(0.8, 0), Color("edac55"), 2, true)
	draw_circle(grip, 4.6, Color("d6893d"), true, -1, true)
	draw_circle(grip + Vector2(-1, -1.2), 2.4, Color("ffd88a"), true, -1, true)
