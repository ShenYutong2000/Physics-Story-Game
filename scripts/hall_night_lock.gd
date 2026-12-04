extends Node2D
## Both scales use the same painted door and positions in its 1672 × 941 sheet.
const ART := preload("res://prologue-asset-pack-v1/hall-closeups-v2/night-lock.png")
const HARDWARE := Rect2(418, 314, 1104, 344)

var position_on_track := 0.0
var extension := 0.0:
	set(value):
		extension = value
		queue_redraw()
var spring: Tween


func reset(secured: bool) -> void:
	if spring:
		spring.kill()
	position_on_track = float(secured)
	extension = position_on_track


func slide(value: float) -> void:
	position_on_track = value
	queue_redraw()


func engage() -> void:
	slide(1.0)
	spring = create_tween()
	spring.tween_property(self, "extension", 1.0, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	paint(self, position_on_track, extension)


static func paint(canvas: CanvasItem, amount: float, reach: float) -> void:
	var umber := Color("311b17")
	canvas.draw_rect(Rect2(1167, 441, 12, 100), umber)
	if reach > 0:
		var tip := lerpf(1178, 1444, reach)
		var bevel := minf(36, tip - 1170)
		canvas.draw_rect(Rect2(1172, 449, tip - 1172, 94), Color(0.08, 0.04, 0.08, 0.6))
		canvas.draw_rect(Rect2(1171, 445, tip - 1171, 90), umber)
		# Sample the undisturbed brass between the two engravings.
		canvas.draw_texture_rect_region(ART, Rect2(1172, 450, tip - 1175, 79), Rect2(696, 377, 226, 98))
		canvas.draw_line(Vector2(1172, 452), Vector2(tip - 3, 452), Color("ffdf80"), 5)
		canvas.draw_line(Vector2(1172, 524), Vector2(tip - 3, 524), Color("884420"), 10)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(tip - bevel, 450), Vector2(tip - 3, 450), Vector2(tip - 3, 529), Vector2(tip - 8, 529)]), Color("f6bf58"))
	var center := Vector2(635 + 346 * amount, 514)
	canvas.draw_circle(center + Vector2(4, 9), 49, Color(0.09, 0.03, 0.04, 0.55), true, -1, true)
	canvas.draw_circle(center, 47, umber, true, -1, true)
	# Reuse the rounded cap on the stained glass so the moving thumbpiece
	# has the same brushwork and light direction as the fixed fittings.
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 48:
		var unit := Vector2.RIGHT.rotated(TAU * i / 48.0)
		points.append(center + unit * 43)
		uv.append((Vector2(426, 41) + unit * 30) / ART.get_size())
	canvas.draw_colored_polygon(points, Color.WHITE, uv, ART)
