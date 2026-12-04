extends Node
## Optional acting on top of normal locomotion. Kath's input stays live.

const RUN_SHEET := preload("res://prologue-asset-pack-v1/characters/kath-stacks-run.png")
const VOICE := preload("res://prologue-asset-pack-v1/audio/kath-d12.wav")
const FOOTSTEP := preload("res://prologue-asset-pack-v1/audio/step-wood.wav")
const CELL := 512
# Pelvis x and ground y in each cel; the flight pose floats above the baseline.
const PIVOTS := [Vector2(275, 484), Vector2(242, 484), Vector2(245, 484),
	Vector2(261, 475), Vector2(245, 475), Vector2(231, 475)]
const DRY_EDGE := 1352.0
const MAX_APPROACH := 360.0
const RUN_SPEED := 425.0

enum Phase { OFF, WATCH, SPLASH, NOTICE, RUN, SETTLE, WALK_TO_BOOKS }

var phase := Phase.OFF
var elapsed := 0.0
var start_x := 0.0
var stop_x := 0.0
var player_running := false
var allow_assist := true
var framing := false
var normal_speed := 0.0
var last_step := -1
var pose := Sprite2D.new()
var voice: AudioStreamPlayer
var footfalls: AudioStreamPlayer
@onready var room := get_parent()
@onready var kath: CharacterBody2D = $"../Kath"


func _ready() -> void:
	pose.name = "FirstDropPose"
	pose.texture = RUN_SHEET
	pose.region_enabled = true
	pose.centered = false
	pose.scale = Vector2.ONE * (kath.DISPLAY_HEIGHT / 455.0)
	pose.hide()
	kath.add_child(pose)


func arm() -> void:
	phase = Phase.WATCH
	normal_speed = kath.walk_speed
	voice = room._add_audio("KathD12", VOICE, -3.0)
	footfalls = room._add_audio("FirstDropSteps", FOOTSTEP, -12.0)
	room.camera.focus_on(Vector2(room.LEAK_X, 540), 1.08, 0.55)
	framing = true
	room.wick.react_to(room.LEAK_X + 84.0, 550.0)


func impact(caught: bool) -> void:
	if phase not in [Phase.WATCH, Phase.SPLASH]:
		return
	if caught:
		_mark_seen()
		_stop()
	elif phase == Phase.WATCH and room.mode == &"roam":
		phase = Phase.SPLASH
		elapsed = 0.0


func _mark_seen() -> void:
	room.state.flags.erase("stacks_intro_pending")
	room.state.flags["stacks_intro_seen"] = true
	room.state.save_checkpoint(room.scene_file_path)


func _physics_process(delta: float) -> void:
	if phase < Phase.SPLASH:
		return
	if room.mode != &"roam" or kath.locomotion_mode != &"walk":
		if phase == Phase.SPLASH:
			phase = Phase.WATCH
		else:
			_stop()
		return
	elapsed += delta
	match phase:
		Phase.SPLASH:
			if elapsed >= 0.22 and not room.ui.caption_panel.visible:
				if room._say("D12"):
					voice.play()
				_mark_seen()
				if allow_assist and not Input.is_action_pressed("move_left"):
					player_running = Input.is_action_pressed("move_right")
					phase = Phase.NOTICE
					elapsed = 0.0
				else:
					_stop()
		Phase.NOTICE:
			if player_running and not Input.is_action_pressed("move_right"):
				_stop()
				return
			if elapsed >= 0.28:
				start_x = kath.position.x
				stop_x = clampf(DRY_EDGE, start_x, start_x + MAX_APPROACH)
				if player_running:
					kath.walk_speed = RUN_SPEED
				phase = Phase.RUN
				elapsed = 0.0
				_show_pose(0)
		Phase.RUN:
			var direction := Input.get_axis("move_left", "move_right")
			if (player_running and direction <= 0.0) or (not player_running and direction != 0.0):
				_stop()
				return
			if not player_running:
				var speed := RUN_SPEED * smoothstep(0.0, 0.18, elapsed)
				kath.position.x = move_toward(kath.position.x, stop_x, speed * delta)
			var distance := maxf(0.0, kath.position.x - start_x)
			var step := int(distance / 123.0)
			if distance > 2.0 and step != last_step:
				last_step = step
				footfalls.play()
			if kath.position.x >= stop_x - 0.1:
				if player_running:
					_wait_for_player_approach()
				else:
					phase = Phase.SETTLE
					elapsed = 0.0
					_show_pose(4)
			elif distance > 6.0:
				_show_pose(1 + int(fposmod(distance, 123.0) / 41.0))
		Phase.SETTLE:
			if elapsed >= 0.18:
				# At the distant stairs she looks ahead; only lean over nearby books.
				_show_pose(5 if kath.position.x >= DRY_EDGE - 45.0 else 0)
			if elapsed >= 0.94:
				if kath.position.x < DRY_EDGE - 45.0:
					_wait_for_player_approach()
				else:
					_stop()
		Phase.WALK_TO_BOOKS:
			# From the stairs she only takes a few involuntary steps. The
			# player covers the distance; settling here never moves her feet.
			if kath.position.x >= DRY_EDGE - 45.0 and not kath.is_walking and Input.get_axis("move_left", "move_right") == 0.0:
				phase = Phase.SETTLE
				elapsed = 0.18
				_show_pose(5)


func _show_pose(index: int) -> void:
	pose.offset = -PIVOTS[index]
	pose.region_rect = Rect2((index % 3) * CELL, floori(index / 3.0) * CELL, CELL, CELL)
	pose.scale.x = absf(pose.scale.y) * (-1 if kath.position.x > 1500.0 else 1)
	kath.animated_sprite.flip_h = pose.scale.x < 0.0
	kath.animated_sprite.hide()
	pose.show()


func take_input(event: InputEvent) -> void:
	if phase == Phase.WALK_TO_BOOKS and event.is_action("move_right"):
		return
	if player_running and phase >= Phase.NOTICE and event.is_action_released("move_right"):
		_stop()
		return
	if phase == Phase.OFF or not event.is_pressed() or event.is_echo():
		return
	# Already heading toward the leak: the existing held direction may carry
	# into the jog. Any new command during the performance owns this frame.
	if phase <= Phase.SPLASH and event.is_action_pressed("move_right"):
		return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventAction:
		allow_assist = false
		_release_framing()
		if phase >= Phase.NOTICE:
			_stop()


func _input(event: InputEvent) -> void:
	# H and settings may be consumed by a HUD before room unhandled input runs.
	take_input(event)


func _stop() -> void:
	phase = Phase.OFF
	kath.walk_speed = normal_speed
	pose.hide()
	kath.animated_sprite.show()
	_release_framing()


func _wait_for_player_approach() -> void:
	_stop()
	player_running = false
	phase = Phase.WALK_TO_BOOKS


func _release_framing() -> void:
	if framing:
		framing = false
		room.camera.release()
