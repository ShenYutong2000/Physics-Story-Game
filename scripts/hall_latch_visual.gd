extends Node2D
## Small room-scale hardware that follows the same state as the close-up art.

const Lock := preload("res://scripts/hall_night_lock.gd")

enum Kind { DOOR, WINDOW }

@export var kind := Kind.DOOR

var secured := false
## While the player moves the part by hand in the close-up, the room copy follows.
var preview := 0.0
var progress := 0.0
var flutter_phase := 0.0


func _process(delta: float) -> void:
	progress = move_toward(progress, 1.0 if secured else preview, delta * 4.0)
	if kind == Kind.WINDOW and not secured:
		flutter_phase += delta * 6.2
	queue_redraw()


func set_preview(value: float) -> void:
	preview = clampf(value, 0.0, 1.0)


func set_secured(value: bool, animate: bool = true) -> void:
	secured = value
	preview = 0.0
	if not animate:
		progress = 1.0 if value else 0.0
	queue_redraw()


func _draw() -> void:
	var brass := Color("bd8743")
	var gold := Color("f0c57a")
	var shadow := Color("302540")
	if kind == Kind.DOOR:
		draw_set_transform(-Lock.HARDWARE.get_center() * 0.077, 0, Vector2.ONE * 0.077)
		draw_texture_rect_region(Lock.ART, Lock.HARDWARE, Lock.HARDWARE)
		Lock.paint(self, progress, float(secured))
	else:
		draw_rect(Rect2(-34, -17, 67, 34), shadow)
		draw_rect(Rect2(12, -13, 19, 26), brass)
		var hinge := Vector2(21, 0)
		var tip := hinge + Vector2(-40, 0).rotated(lerpf(-0.585 + sin(flutter_phase) * 0.045, 0.0, progress))
		draw_line(hinge, tip, brass, 10.0, true)
		draw_line(hinge - Vector2(0, 2), tip - Vector2(0, 2), gold, 3.0, true)
		draw_circle(hinge, 5.0, gold)
