extends Node2D
## One drop, sampled from attachment through impact. The rim can intercept a
## falling drop only as it crosses the height of the water, never retroactively.

signal landed(in_bucket: bool)

const SEAM := Vector2(1410, 118)
const FLOOR_WATER_Y := 689.0
const BUCKET_WATER_Y := 590.0
const MOUTH_HALF_WIDTH := 56.0
const GROW_SECONDS := 1.24
const FALL_SECONDS := 0.82
const SPLASH_SECONDS := 0.48
const TRACE_FRACTIONS := [0.25, 0.55, 0.85]

@onready var drop: Sprite2D = $"../RainDrop"
@onready var ripple: AnimatedSprite2D = $"../Ripple"
@onready var bucket: Sprite2D = $"../Bucket"

var elapsed := 0.0
var splash_age := -1.0
var release_time := GROW_SECONDS
var probe_visible := false
var probe_contact := 0.0
var trace_time := 0.0
var trace_release := GROW_SECONDS
var caught := false
var ripple_offset_x := 0.0


func _ready() -> void:
	ripple.stop()
	ripple.visible = false
	drop.self_modulate = Color(0.82, 0.92, 1.0, 0.96)
	_update_drop()


func advance(delta: float) -> void:
	probe_contact = maxf(0.0, probe_contact - delta)
	trace_time = maxf(0.0, trace_time - delta)
	if splash_age >= 0.0:
		splash_age += delta
		if splash_age >= SPLASH_SECONDS:
			elapsed = 0.0
			release_time = GROW_SECONDS
			splash_age = -1.0
			ripple.visible = false
			_update_drop()
		else:
			_update_splash()
	else:
		var previous_y := drop.position.y
		elapsed += delta
		_update_drop()
		if over_mouth(bucket.position.x) and previous_y < BUCKET_WATER_Y and drop.position.y >= BUCKET_WATER_Y:
			_impact(true)
		elif drop.position.y >= FLOOR_WATER_Y:
			_impact(false)
	queue_redraw()


func over_mouth(bucket_x: float) -> bool:
	return absf(bucket_x - SEAM.x) <= MOUTH_HALF_WIDTH


func _update_drop() -> void:
	drop.visible = true
	var growth := smoothstep(0.0, GROW_SECONDS, minf(elapsed, release_time))
	drop.scale = Vector2.ONE * lerpf(0.018, 0.085, growth)
	if elapsed < release_time:
		drop.position = SEAM + Vector2(sin(elapsed * 20.0) * growth * 0.8, growth * 9.0)
	else:
		drop.position = fall_position((elapsed - release_time) / FALL_SECONDS, release_time)


func fall_position(fraction: float, release: float) -> Vector2:
	var start := SEAM.y + 9.0 * smoothstep(0.0, GROW_SECONDS, release)
	var t := clampf(fraction, 0.0, 1.0)
	return Vector2(SEAM.x, lerpf(start, FLOOR_WATER_Y, t * t))


func splash_offset(velocity: Vector2, fraction: float) -> Vector2:
	return Vector2(velocity.x * fraction, -4.0 * velocity.y * fraction * (1.0 - fraction))


func touch_small_drop() -> bool:
	if splash_age >= 0.0 or elapsed >= release_time or elapsed > GROW_SECONDS * 0.58:
		return false
	release_time = elapsed
	probe_contact = 0.32
	return true


func show_trace() -> void:
	trace_release = release_time
	trace_time = 2.5
	queue_redraw()


func _impact(in_bucket: bool) -> void:
	caught = in_bucket
	splash_age = 0.0
	ripple_offset_x = SEAM.x - bucket.position.x
	drop.visible = false
	ripple.visible = true
	_update_splash()
	landed.emit(caught)


func _update_splash() -> void:
	var t := splash_age / SPLASH_SECONDS
	var width := 0.14 if caught else 0.27
	ripple.scale = Vector2(width, width * 0.72)
	ripple.position = Vector2(bucket.position.x + ripple_offset_x, BUCKET_WATER_Y) if caught else Vector2(SEAM.x, FLOOR_WATER_Y)
	ripple.frame = mini(3, int(t * 4.0))
	ripple.modulate = Color(0.78, 0.9, 1.0, 1.0 - t * 0.8)


func _draw() -> void:
	# The bead detaches, but the lip stays wet until another bead forms.
	if elapsed >= release_time:
		draw_line(SEAM + Vector2(4, -5), SEAM + Vector2(1, -1), Color("#adcbd7"), 1.6, true)
		draw_circle(SEAM + Vector2(0, 1), 1.6, Color("#a2c5d4"))
	if probe_visible:
		# The tip withdraws along the same shaft after touching the bead.
		var tip := SEAM + Vector2(1, 4) + Vector2(9, 12) * (1.0 - probe_contact / 0.32)
		var shaft := Vector2(20, 24)
		draw_line(tip, tip + shaft * 1.5, Color("#4c3c37"), 3.6, true)
		draw_line(tip, tip + shaft, Color("#d8c69a"), 2.0, true)
		draw_line(tip + shaft, tip + shaft * 12.0, Color("#694735"), 7.0, true)
		draw_line(tip + shaft, tip + shaft * 12.0, Color("#ad7952"), 3.4, true)
		draw_line(tip + shaft, tip + shaft * 1.18, Color("#c59960"), 6.8, true)
	if trace_time > 0.0:
		var tint := Color(0.78, 0.91, 1.0, minf(trace_time * 2.0, 0.78))
		var scale_at_release := lerpf(0.018, 0.085, smoothstep(0.0, GROW_SECONDS, trace_release))
		var size_px := drop.texture.get_size() * scale_at_release
		for fraction: float in TRACE_FRACTIONS:
			var point := fall_position(fraction, trace_release)
			draw_texture_rect(drop.texture, Rect2(point - size_px * 0.5, size_px), false, tint)
	if splash_age < 0.0:
		return
	var t := splash_age / SPLASH_SECONDS
	if not caught:
		# A shallow highlight reaches the bottom book after the initial spray.
		var spread := smoothstep(0.0, 0.60, t)
		var tip := ripple.position + Vector2(73.0 * spread, -5.0 * spread)
		var glint := Color(0.73, 0.82, 0.88, 0.65 * sin(PI * t))
		draw_polyline(PackedVector2Array([tip + Vector2(-15, 2), tip, tip + Vector2(5, -2)]), glint, 2.0, true)
	for velocity: Vector2 in [Vector2(-33, 26), Vector2(19, 39), Vector2(38, 21)]:
		var offset := splash_offset(velocity, t)
		draw_circle(ripple.position + offset, lerpf(3.1, 1.2, t), Color("c4dded"))
