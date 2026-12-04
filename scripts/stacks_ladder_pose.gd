extends Node2D
## Match the hands to the tilted rails while the boots stay on the floorboards.

const SHEET := preload("res://prologue-asset-pack-v1/characters/kath-ladder-push.png")
const ROLL := preload("res://prologue-asset-pack-v1/audio/bucket-slide.wav")
const STEP := preload("res://prologue-asset-pack-v1/audio/step-wood.wav")
const CELL := 512
const HEIGHT_SCALE := 0.66
const PIVOTS := [Vector2(255, 485), Vector2(233, 484), Vector2(236, 486),
	Vector2(246, 488), Vector2(239, 487), Vector2(248, 486)]
const PALM_X := [367.0, 369.0, 375.0, 370.0, 368.0, 372.0]

var actor: CharacterBody2D
var roll: AudioStreamPlayer
var facing := 1.0
var frame := 0
var distance := 0.0
var last_step := 0
var release_left := 0.0
var still_time := 0.0
var wheel_marks := Node2D.new()
var wheel_angle := 0.0
var brakes := true


func _ready() -> void:
	var loop := ROLL.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = loop.data.size() >> 1
	roll = get_parent().get_parent()._add_audio("LadderRoll", loop, -27.0)
	roll.pitch_scale = 0.76
	hide()


func begin(kath: CharacterBody2D, side: float, rail_x: float) -> void:
	actor = kath
	facing = side
	frame = 0
	distance = 0.0
	last_step = 0
	release_left = 0.0
	still_time = 0.0
	scale = Vector2(facing * HEIGHT_SCALE, HEIGHT_SCALE)
	actor.animated_sprite.flip_h = facing < 0.0
	actor.animated_sprite.hide()
	brakes = false
	wheel_marks.queue_redraw()
	show()
	_anchor_to_rail(rail_x)


func advance(delta: float, travel: float, rail_x: float) -> void:
	if not visible:
		return
	if release_left > 0.0:
		release_left -= delta
		if release_left <= 0.0 or actor.locomotion_mode != &"walk" or absf(actor.velocity.x) > 8.0:
			_stop()
		return
	if absf(travel) <= 0.05:
		still_time += delta
		# Render frames between physics ticks carry the current step.
		if still_time >= 0.065:
			if roll.playing:
				roll.stop()
			frame = 0
	else:
		still_time = 0.0
		if not roll.playing:
			roll.play()
		wheel_angle = fposmod(wheel_angle + travel / 11.0, TAU)
		wheel_marks.queue_redraw()
		distance += absf(travel)
		var step := floori(distance / 31.0)
		if step != last_step:
			last_step = step
			actor.get_parent()._play_effect(STEP, -22.0)
		frame = (1 if travel * facing > 0.0 else 3) + step % 2
	actor.animated_sprite.flip_h = facing < 0.0
	_anchor_to_rail(rail_x)


func release(animate: bool, rail_x: float) -> void:
	roll.stop()
	brakes = true
	wheel_marks.queue_redraw()
	if not animate:
		_stop()
		return
	release_left = 0.16
	frame = 5
	_anchor_to_rail(rail_x)


func _stop() -> void:
	hide()
	actor.animated_sprite.show()


func _anchor_to_rail(rail_x: float) -> void:
	position.x = rail_x - actor.position.x - facing * (PALM_X[frame] - PIVOTS[frame].x) * HEIGHT_SCALE
	queue_redraw()


func _draw() -> void:
	var region := Rect2(Vector2(frame % 3, floori(frame / 3.0)) * CELL, Vector2.ONE * CELL)
	draw_texture_rect_region(SHEET, Rect2(-PIVOTS[frame], region.size), region)


func attach_wheels(ladder: Sprite2D) -> void:
	ladder.add_child(wheel_marks)
	wheel_marks.draw.connect(_draw_wheels)


func _draw_wheels() -> void:
	for centre: Vector2 in [Vector2(-245, -50), Vector2(72, -50)]:
		for tooth in 4:
			var angle := wheel_angle + tooth * TAU / 4.0
			var inner := Vector2(cos(angle) * 11.0, sin(angle) * 20.0)
			wheel_marks.draw_line(centre + inner, centre + inner * 1.32, Color("4c5367"), 2.3, true)
		var brake := Vector2(42, -32) if brakes else Vector2(49, -48)
		wheel_marks.draw_line(centre + Vector2(27, -55), centre + brake, Color("a87749"), 6.0, true)
