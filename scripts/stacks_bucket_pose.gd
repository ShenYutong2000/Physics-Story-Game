extends Node2D
## The pail uses its own low stance; ladder movement keeps Kath's usual pose.

const SHEET := preload("res://prologue-asset-pack-v1/characters/kath-bucket-push.png")
const CELL := 512
const PIVOTS := [Vector2(255, 486), Vector2(222, 486), Vector2(256, 486),
	Vector2(218, 484), Vector2(218, 484), Vector2(242, 484)]
const HANDS := [0.0, 352.0, 399.0, 398.0, 396.0, 399.0]
const STEP_SOUND := preload("res://prologue-asset-pack-v1/audio/step-wood.wav")
const SLIDE_SOUND := preload("res://prologue-asset-pack-v1/audio/bucket-slide.wav")

var actor: CharacterBody2D
var elapsed := 0.0
var distance := 0.0
var last_step := -1
var held := false
var facing := 1.0
var frame := 0
var scrape: AudioStreamPlayer


func _ready() -> void:
	var stream := SLIDE_SOUND.duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = stream.data.size() >> 1
	scrape = get_parent().get_parent()._add_audio("BucketSlide", stream, -22.0)


func begin(kath: CharacterBody2D, approach: float) -> void:
	actor = kath
	held = true
	elapsed = 0.0
	distance = 0.0
	last_step = -1
	facing = signf(approach)
	frame = 0
	scale = Vector2(facing * 0.65, 0.65)
	position = Vector2.ZERO
	show()
	actor.animated_sprite.hide()
	queue_redraw()


func advance(delta: float, travel: float, prop_offset: float) -> void:
	if not visible:
		return
	if held and absf(travel) > 0.05:
		scrape.volume_db = lerpf(-30.0, -18.0, clampf(absf(travel) / maxf(delta * 160.0, 0.1), 0.0, 1.0))
		if not scrape.playing:
			scrape.play()
	elif scrape.playing:
		scrape.stop()
	elapsed += delta
	if not held:
		if elapsed >= 0.18 or not actor.velocity.is_zero_approx() or actor.locomotion_mode != &"walk":
			_stop()
			return
		frame = 1 if elapsed < 0.10 else 0
	elif elapsed < 0.18:
		frame = 1 if elapsed > 0.045 else 0
	elif absf(travel) > 0.05:
		distance += travel * facing
		var step := floori(distance / 34.0)
		if last_step != step:
			last_step = step
			actor.get_parent()._play_effect(STEP_SOUND, -21.0)
		frame = 3 + posmod(step, 2)
	else:
		frame = 2 if distance == 0.0 else 5
	var grip_frame := maxi(frame, 2)
	var reach: float = (HANDS[grip_frame] - PIVOTS[grip_frame].x) * 0.65
	var grip := maxf(0.0, absf(prop_offset) - 43.0)
	var settle := smoothstep(0.0, 0.18, elapsed)
	position.x = facing * (grip - reach) * (settle if held else 1.0 - settle)
	scale = Vector2(facing * 0.65, 0.76 if frame >= 2 else 0.65)
	queue_redraw()


func release(animate: bool) -> void:
	held = false
	elapsed = 0.0
	scrape.stop()
	if not animate:
		_stop()


func _stop() -> void:
	hide()
	if is_instance_valid(actor):
		actor.animated_sprite.show()


func _draw() -> void:
	var region := Rect2(Vector2(frame % 3, floori(frame / 3.0)) * CELL, Vector2(CELL, CELL))
	draw_texture_rect_region(SHEET, Rect2(-PIVOTS[frame], region.size), region)

