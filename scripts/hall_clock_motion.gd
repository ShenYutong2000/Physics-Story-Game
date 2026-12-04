extends Node2D
## The room owns the timebase. Winding only changes the suspended weight.

signal beat
const BEAT_SECONDS := 1.0
var wound := false
var winding_progress := 0.0
var phase := 0.0
var works := preload("res://scripts/hall_clock_works.gd").new()


func _ready() -> void:
	works.position = Vector2(-86, -143)
	works.scale = Vector2.ONE * 0.31
	add_child(works)


func _process(delta: float) -> void:
	var previous := floori(phase / PI)
	phase += delta * PI / BEAT_SECONDS
	if floori(phase / PI) != previous:
		beat.emit()
	works.pose(winding_progress, phase)


func set_wound(value: bool) -> void:
	wound = value
	if value:
		set_winding_progress(1.0)


func set_winding_progress(value: float) -> void:
	winding_progress = clampf(value, 0.0, 1.0)
	works.pose(winding_progress, phase)
