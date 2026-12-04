extends Node2D
## Weather and a slack offshoot anchored to the painted lamp post.

const CABLE := preload("res://prologue-asset-pack-v1/props/cable-segment.png")
const ANCHOR := Vector2(913, 452)
const ROAD_WATER_Y := 824.0
const RELEASE_TIME := 0.62
const LAND_TIME := 1.12

var watch_time := -1.0
var drop_start := Vector2.ZERO
var haze_progress := 0.0
var haze := Node2D.new()
var soft_mist := GradientTexture2D.new()


func _ready() -> void:
	haze.z_index = -18
	add_child(haze)
	haze.draw.connect(_draw_haze)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("c1bbe2"), Color(0.76, 0.73, 0.89, 0)])
	soft_mist.gradient = fade
	soft_mist.width = 128
	soft_mist.height = 64
	soft_mist.fill = GradientTexture2D.FILL_RADIAL
	soft_mist.fill_from = Vector2(0.5, 0.5)
	soft_mist.fill_to = Vector2(0.0, 0.5)


func set_haze(progress: float) -> void:
	haze_progress = progress
	haze.queue_redraw()


func set_cable_watch(seconds: float) -> void:
	if seconds >= RELEASE_TIME and watch_time < RELEASE_TIME:
		drop_start = _cable_tip(RELEASE_TIME)
	watch_time = seconds
	queue_redraw()


func _cable_tip(seconds: float) -> Vector2:
	var sway := 0.0
	if seconds >= 0.0:
		sway = sin(seconds * 8.5) * exp(-seconds * 2.8) * 14.0
	return ANCHOR + Vector2(-62 + sway, 220)


func _draw() -> void:
	var tip := _cable_tip(watch_time)
	var curve := Curve2D.new()
	curve.add_point(ANCHOR, Vector2.ZERO, Vector2(-14, 57))
	curve.add_point(tip, Vector2(-12, -64))
	var points := curve.get_baked_points()
	draw_polyline(points, Color("222336"), 8.0, true)
	draw_polyline(points, Color("534458"), 3.0, true)
	draw_texture_rect_region(CABLE, Rect2(901, 439, 25, 28), Rect2(25, 145, 250, 285))
	if watch_time < 0.0:
		return
	if watch_time < RELEASE_TIME:
		draw_circle(tip + Vector2(0, 6), 3.0, Color("abc9e1"), true, -1.0, true)
	elif watch_time < LAND_TIME:
		var elapsed := (watch_time - RELEASE_TIME) / (LAND_TIME - RELEASE_TIME)
		var drop := Vector2(drop_start.x, lerpf(drop_start.y, ROAD_WATER_Y, elapsed * elapsed))
		draw_line(drop - Vector2(0, 6), drop, Color("dbe8f6"), 3.6, true)
	else:
		var ring := clampf((watch_time - LAND_TIME) / 0.26, 0.0, 1.0)
		draw_set_transform(Vector2(drop_start.x, ROAD_WATER_Y), -0.08, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, 3.0 + ring * 21.0, 0, TAU, 30, Color(0.76, 0.83, 0.89, 0.65 * (1.0 - ring)), 2, true)
		draw_set_transform(Vector2.ZERO)


func _draw_haze() -> void:
	var shift := haze_progress * 150
	var opacity := lerpf(0.44, 0.07, haze_progress)
	haze.draw_texture_rect(soft_mist, Rect2(1000 + shift, 173, 595, 175), false, Color(1, 1, 1, opacity))
	haze.draw_texture_rect(soft_mist, Rect2(1110 + shift, 230, 640, 150), false, Color(1, 1, 1, opacity * 0.65))
