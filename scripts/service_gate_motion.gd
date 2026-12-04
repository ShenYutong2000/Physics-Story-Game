extends Node2D
## The painted leaves turn around their hinges while the fixed posts stay put.

const ART := preload("res://prologue-asset-pack-v1/props/service-gate-states.png")
const ART_SCALE := 0.45
const ART_ORIGIN := Vector2(-379, -519) * ART_SCALE
const HANDLE := Vector2(-35, -190)
const THROW := Vector2(-35, 0)

var latch := 0.0
var swing := -1.0
var released := false


func set_latch(value: float) -> void:
	latch = value
	queue_redraw()


func set_swing(value: float) -> void:
	swing = value
	queue_redraw()


func _draw() -> void:
	if swing >= 0.0 and swing < 1.0:
		_draw_panel(42, 165, 42, 1.0)
		_draw_panel(705, 832, 705, 1.0)
		var projection := lerpf(1.0, 0.58, swing)
		_draw_panel(165, 436, 165, projection)
		_draw_panel(436, 705, 705, projection)
		draw_set_transform(Vector2.ZERO)
	if released:
		return
	var at := HANDLE + THROW * latch
	draw_rect(Rect2(HANDLE - Vector2(16, 9), Vector2(48, 18)), Color("332937"))
	draw_rect(Rect2(HANDLE - Vector2(14, 7), Vector2(44, 14)), Color("ad7950"))
	draw_line(at - Vector2(9, 0), at + Vector2(25, 0), Color("e5b773"), 7.0, true)
	draw_circle(at, 7.0, Color("ebbd75"), true, -1.0, true)


func _draw_panel(left: int, right: int, hinge: int, projection: float) -> void:
	var origin := ART_ORIGIN + Vector2(hinge - 42, 0) * ART_SCALE
	draw_set_transform(origin, 0.0, Vector2(projection, 1))
	var source := Rect2(left, 177, right - left, 527)
	var target := Rect2(Vector2(left - hinge, 0) * ART_SCALE, source.size * ART_SCALE)
	draw_texture_rect_region(ART, target, source)
