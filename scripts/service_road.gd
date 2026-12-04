extends StoryRoom
## Walkable dawn route from the Archive machinery to the Observatory Castle.

const Type := preload("res://scripts/prologue_typography.gd")

const MACHINE_SCENE := "res://scenes/machine_room.tscn"
const CONTROL_WALKWAY_SCENE := "res://scenes/castle_control_walkway.tscn"
const AMBIENCE: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-road.wav")
const GATE_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/gate-latch.wav")
const ROOM_TONE: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-room.wav")
const WET_STEP: AudioStream = preload("res://prologue-asset-pack-v1/audio/step-stone.wav")
const WATER_DROP: AudioStream = preload("res://prologue-asset-pack-v1/audio/water-drop.wav")
const RoadDetails := preload("res://scripts/service_road_details.gd")
const BridgeSpan := preload("res://scripts/castle_bridge_span.gd")
const GateMotion := preload("res://scripts/service_gate_motion.gd")
const Gesture := preload("res://scripts/focus_gesture.gd")
const NotebookPage := preload("res://scripts/incident_arrival_page.gd")

const FLOOR_REFERENCE_X := 880.0
const FLOOR_REFERENCE_Y := 824.0
const FLOOR_SLOPE := 0.145
const ROAD_LEFT := 54.0
const ROAD_RIGHT := 1616.0
const CLOSED_GATE_LIMIT := 1210.0
const END_CARD_X := 1570.0
const END_BEAT := 0.72

const ROAD_NOTES := {
	&"service-road-sign": {
		"title": "Castle service sign",
		"body": "The maintenance way leads east from the Archive to the Observatory Castle."
	},
	&"road-gravity-observation": {
		"title": "Hanging service cable",
		"body": "A loose service cable hangs toward the paving. A drop fell from its lowest end onto the wet stone."
	},
	&"road-wing-observation": {
		"title": "Fixed tower and tilted wing",
		"body": "The fixed tower is upright. The supported wing remains tilted about 12° and the bridge ends do not line up. The cause remains unknown."
	},
	&"road-inverted-wing": {
		"title": "Cable and inverted wing",
		"body": "Back on the road after the return test, the loose cable still hangs toward the paving. The supported wing is now inverted inside the fixed ring."
	}
}

@onready var gate: AnimatedSprite2D = $ServiceGate/AnimatedSprite2D
var air_time := 0.0
var chimney_air := Node2D.new()
@onready var castle_wing_pivot: Node2D = $CastleWingPivot
@onready var machine_door: Node2D = $MachineDoor
@onready var road_sign: Node2D = $RoadSign
@onready var slack_cable: Node2D = $SlackCable
@onready var service_gate: Node2D = $ServiceGate
@onready var wing_lookout: Node2D = $WingLookout
@onready var camera: Camera2D = $Camera2D

var details := RoadDetails.new()
var haze_motion: Tween
var observation_motion: Tween
var watched_part: StringName
var step_audio: AudioStreamPlayer
var stride := 0.0
var last_step_x := 0.0
var checkpoint_entry: StringName = &"from-machine-room"
var look_exit_hint := Label.new()
var gate_motion := GateMotion.new()
var gate_gesture: RefCounted
var gate_show: Tween
var hinge_audio: AudioStreamPlayer
var end_dwell := 0.0


func _ready() -> void:
	var arrival_page := NotebookPage.new()
	arrival_page.arrival = true
	ui.chapter_end.add_child(arrival_page)
	hotspots = [machine_door, road_sign, slack_cable, wing_lookout, service_gate]
	castle_wing_pivot.position = BridgeSpan.CENTER
	# Preserve the story's positive half-turn on the inverted return.
	castle_wing_pivot.rotation = state.castle_pose_angle_radians()
	var wing: Sprite2D = castle_wing_pivot.get_node("WingSprite")
	wing.offset = BridgeSpan.ART_OFFSET
	wing.scale = Vector2.ONE * BridgeSpan.WING_SCALE
	wing.modulate = BridgeSpan.DISTANCE_TINT
	var spawn_tag: StringName = state.take_spawn_tag()
	if spawn_tag in [&"from-control-walkway", &"from-service-gate"]:
		checkpoint_entry = spawn_tag
	kath.floor_anchor_x = FLOOR_REFERENCE_X
	kath.floor_y = FLOOR_REFERENCE_Y
	kath.floor_slope = FLOOR_SLOPE
	kath.left_limit = ROAD_LEFT
	kath.right_limit = ROAD_RIGHT if _gate_open() else CLOSED_GATE_LIMIT
	if spawn_tag == &"from-machine-room":
		kath.position.x = 150.0
	elif spawn_tag == &"from-control-walkway":
		kath.position.x = 1510.0
	elif _gate_open() and (spawn_tag == &"from-service-gate" or spawn_tag == &""):
		kath.position.x = 1510.0 if state.flags.get("prologue_complete", false) else 1200.0
	kath.position.y = kath.floor_height_at(kath.position.x)
	gate.frame = 1 if _gate_open() else 0
	service_gate.add_child(gate_motion)
	gate_motion.released = _gate_open()
	details.z_index = -3
	add_child(details)
	var tilted: bool = state.castle_pose == &"tilted"
	_add_bridge_spans()
	details.set_haze(1.0 if not tilted or _gate_open() or state.flags.get("road_haze_cleared", false) else 0.0)
	if state.has_note(&"road-gravity-observation") and not state.flags.has("road_cable_noted"):
		# Older notebooks combined both facts under one entry.
		state.flags["road_cable_noted"] = true
		state.flags["road_wing_noted"] = true
	_set_arrival_audio(spawn_tag == &"from-machine-room")
	step_audio = _add_audio("WetStoneSteps", WET_STEP, -18.0)
	hinge_audio = _add_audio("GateHinge", GATE_SOUND, -21.0)
	hinge_audio.pitch_scale = 0.66
	look_exit_hint.text = "Esc  Return"
	look_exit_hint.position = Vector2(44, 28)
	look_exit_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Type.control(look_exit_hint, Type.RETURN_SIZE)
	ui.add_child(look_exit_hint)
	look_exit_hint.hide()
	last_step_x = kath.position.x
	state.flags["service_road_intro_seen"] = true


func _add_bridge_spans() -> void:
	var fixed := Node2D.new()
	fixed.z_index = -19
	add_child(fixed)
	fixed.draw.connect(BridgeSpan.draw_fixed.bind(fixed))
	fixed.add_child(chimney_air)
	chimney_air.draw.connect(func() -> void:
		BridgeSpan.draw_steam(chimney_air, castle_wing_pivot.rotation, air_time)
	)
	var moving := Node2D.new()
	castle_wing_pivot.add_child(moving)
	castle_wing_pivot.move_child(moving, 0)
	moving.draw.connect(BridgeSpan.draw_carriage.bind(moving, castle_wing_pivot.rotation))


func _set_arrival_audio(from_machine: bool) -> void:
	var air := _add_audio("ServiceRoadAmbience", AMBIENCE, -23.0 if from_machine else -15.0, true)
	if not from_machine:
		return
	var interior := _add_audio("MachineDoorRoomTone", ROOM_TONE, -28.0, true)
	var fade := create_tween().set_parallel()
	fade.tween_property(air, "volume_db", -15.0, 0.75)
	fade.tween_property(interior, "volume_db", -55.0, 0.75)
	fade.chain().tween_callback(interior.stop)


func _gate_open() -> bool:
	return bool(state.flags.get("service_gate_open", false))


func _at_castle_entrance() -> bool:
	return _gate_open() and kath.position.x >= END_CARD_X


func _castle_entrance_open() -> bool:
	return state.castle_pose == &"inverted" or state.castle_pose == &"restored"


func _is_hotspot_available(hotspot: Node) -> bool:
	return hotspot != wing_lookout or state.castle_pose == &"tilted"


func _update_walk_cues() -> void:
	var moved := absf(kath.position.x - last_step_x)
	last_step_x = kath.position.x
	if mode != &"roam":
		return
	if kath.is_walking:
		stride += moved
		if stride >= 94.0:
			stride = fposmod(stride, 94.0)
			step_audio.play()
	else:
		stride = 0.0
	if kath.position.x >= 580.0 and details.haze_progress < 1.0 and haze_motion == null:
		haze_motion = create_tween().set_trans(Tween.TRANS_SINE)
		haze_motion.tween_method(details.set_haze, details.haze_progress, 1.0, 1.65)
		haze_motion.tween_callback(func() -> void:
			state.flags["road_haze_cleared"] = true
			state.save_checkpoint(scene_file_path, checkpoint_entry)
		)


func _process(delta: float) -> void:
	var air_frame := floori(air_time * 12)
	air_time += delta
	if floori(air_time * 12) != air_frame:
		chimney_air.queue_redraw()
	if mode == &"gate-focus":
		gate_gesture.process(delta)
	elif mode == &"road-look" and not observation_motion.is_running() \
			and not is_zero_approx(Input.get_axis("move_left", "move_right")):
		# A direction already held when the look opened can continue after the beat.
		_close_road_look()
	_update_walk_cues()
	_update_proximity_icon()
	if mode != &"roam":
		return
	if _at_castle_entrance() and not _castle_entrance_open():
		end_dwell += delta
		if end_dwell >= END_BEAT or state.flags.get("service_road_end_card_seen", false):
			_show_chapter_end()
	else:
		end_dwell = 0.0


func _proximity_target() -> Dictionary:
	if _at_castle_entrance():
		return {"kind": &"travel", "anchor": Vector2(END_CARD_X, kath.position.y - 210.0)} if _castle_entrance_open() else {}
	var closest := nearest_hotspot(kath.position.x)
	if closest == null:
		return {}
	var kind: StringName = &"observe"
	var anchor: Vector2 = closest.marker_position() + Vector2(0, -36)
	if closest == machine_door:
		kind = &"travel"
		anchor = Vector2(closest.approach_x, kath.position.y - 470.0)
	elif closest == service_gate:
		kind = &"observe" if _gate_open() else &"operate"
		anchor.y += 78.0
	return {"kind": kind, "anchor": anchor}


func _room_input(event: InputEvent) -> bool:
	if mode == &"gate-focus":
		if event is InputEventMouse:
			var pointer := event.duplicate() as InputEventMouse
			pointer.position = gate_motion.get_global_transform_with_canvas().affine_inverse() * event.position
			return gate_gesture.handle_event(pointer)
		return gate_gesture.handle_event(event)
	if mode == &"road-look":
		if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
			_close_road_look()
			return true
		if event.is_action_pressed("toggle_journal"):
			_close_road_look()
			_open_journal()
			return true
	if mode == &"roam" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		return _click_road(get_canvas_transform().affine_inverse() * event.position)
	if mode == &"chapter_end":
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if event.is_action_pressed("ui_cancel") or (click and NotebookPage.RETURN_ROAD.has_point(event.position)):
			_return_from_chapter_card()
			return true
		if event.is_action_pressed("advance_dialogue") or (click and NotebookPage.ENTER_CASTLE.has_point(event.position)):
			_travel(CONTROL_WALKWAY_SCENE, &"from-service-road")
			return true
	return false


func _click_road(point: Vector2) -> bool:
	for target in [
		[Rect2(0, 280, 142, 415), machine_door], [Rect2(360, 600, 264, 160), road_sign],
		[Rect2(855, 440, 79, 250), slack_cable], [Rect2(1060, 0, 612, 386), wing_lookout],
		[Rect2(1195, 590, 295, 295), service_gate],
	]:
		var hotspot: Node2D = target[1]
		if target[0].has_point(point) and hotspot.is_reachable(kath.position.x) and _is_hotspot_available(hotspot):
			_inspect(hotspot)
			return true
	return false


func _cancel() -> void:
	if mode == &"road-look":
		_close_road_look()
	elif mode == &"gate-focus":
		if gate_gesture.settling:
			_unlock_gate()
			_finish_gate_opening()
		else:
			_exit_gate_focus()
	elif mode == &"gate-opening":
		_finish_gate_opening()
	else:
		super()


func _interact() -> void:
	if _at_castle_entrance() and _castle_entrance_open():
		_travel(CONTROL_WALKWAY_SCENE, &"from-service-road")
	else:
		super()


func _inspect(hotspot: Node) -> void:
	if hotspot == machine_door:
		state.travel_to(MACHINE_SCENE, &"from-service-road")
	elif hotspot == road_sign:
		_start_road_note(&"service-road-sign", ["CASTLE SERVICE WAY →", "The old sign still points toward the Observatory."])
	elif hotspot == slack_cable:
		if state.castle_pose == &"inverted":
			wick.react_to(BridgeSpan.CENTER.x, BridgeSpan.CENTER.y)
			_start_road_note(&"road-inverted-wing", [Lines.text("D_ROAD_INVERTED_CABLE"), Lines.text("D_ROAD_INVERTED_WING")])
		else:
			_open_road_look(&"cable")
	elif hotspot == wing_lookout and _is_hotspot_available(hotspot):
		_open_road_look(&"wing")
	elif hotspot == service_gate:
		if _gate_open():
			_say("D_ROAD_GATE_OPEN", false)
		else:
			_open_gate_focus()


func _open_gate_focus() -> void:
	_set_mode(&"gate-focus")
	ui.hide_prompt()
	kath.position.y = kath.floor_height_at(kath.position.x)
	kath.reach_toward(service_gate.position.x)
	camera.focus_on(Vector2(1295, 700), 1.46, 0.29)
	look_exit_hint.text = "Hold %s / Drag left  ·  Esc Return" % settings.key_label("interact")
	look_exit_hint.show()
	gate_gesture = Gesture.new()
	gate_gesture.track = GateMotion.THROW
	gate_gesture.hold_seconds = 0.48
	gate_gesture.stick_seconds = 0.13
	gate_gesture.stick_pixels = 5.0
	gate_gesture.arm()
	_update_gate_latch(0.0)
	gate_gesture.progress_changed.connect(_update_gate_latch)
	gate_gesture.committed.connect(_unlock_gate)


func _update_gate_latch(value: float) -> void:
	gate_motion.set_latch(value)
	gate_gesture.handle = Rect2(GateMotion.HANDLE + GateMotion.THROW * value - Vector2(20, 18), Vector2(54, 36))


func _exit_gate_focus() -> void:
	gate_gesture = null
	gate_motion.set_latch(0.0)
	kath.stop_reaching()
	look_exit_hint.hide()
	camera.release()
	_set_mode(&"roam")


func _unlock_gate() -> void:
	if mode != &"gate-focus" or _gate_open():
		return
	_set_mode(&"gate-opening")
	state.flags["service_gate_open"] = true
	checkpoint_entry = &"from-service-gate"
	state.save_checkpoint(scene_file_path, checkpoint_entry)
	look_exit_hint.text = "Esc  Return"
	_play_effect(GATE_SOUND)
	gate_show = create_tween()
	gate_show.tween_interval(0.28)
	gate_show.tween_callback(func() -> void:
		gate_motion.released = true
		gate.visible = false
		hinge_audio.play()
	)
	gate_show.tween_method(gate_motion.set_swing, 0.0, 1.0, 0.74).set_trans(Tween.TRANS_SINE)
	gate_show.parallel().tween_callback(func() -> void:
		wick.react_to(1435, 694)
	).set_delay(0.48)
	gate_show.tween_interval(0.20)
	gate_show.tween_callback(_finish_gate_opening)


func _finish_gate_opening() -> void:
	if gate_show != null:
		gate_show.kill()
	hinge_audio.stop()
	gate_motion.released = true
	gate_motion.set_swing(1.0)
	gate.visible = true
	gate.frame = 1
	kath.right_limit = ROAD_RIGHT
	_exit_gate_focus()
	_say("D36")
	state.save_checkpoint(scene_file_path, checkpoint_entry)


func _open_road_look(part: StringName) -> void:
	if watched_part != part and ui.caption_text.text in [Lines.text("D34"), Lines.text("D35")]:
		ui.caption_panel.hide()
	watched_part = part
	_set_mode(&"road-look")
	ui.hide_prompt()
	look_exit_hint.text = "A / D or ← / →  Walk  ·  Esc Return"
	var cable := part == &"cable"
	camera.focus_on(Vector2(1170, 425) if cable else Vector2(1300, 357), 1.10 if cable else 1.22, 0.52)
	look_exit_hint.show()
	observation_motion = create_tween()
	if cable and not state.flags.get("road_cable_noted", false):
		wick.react_to(819, 627)
		observation_motion.tween_method(details.set_cable_watch, 0.0, 0.32, 0.32)
		observation_motion.tween_callback(wick.react_to.bind(932, 628))
		observation_motion.tween_method(details.set_cable_watch, 0.32, RoadDetails.LAND_TIME, RoadDetails.LAND_TIME - 0.32)
		observation_motion.tween_callback(_play_effect.bind(WATER_DROP, -18.0))
		observation_motion.tween_method(details.set_cable_watch, RoadDetails.LAND_TIME, 1.4, 0.28)
	else:
		observation_motion.tween_interval(0.58)
	observation_motion.tween_callback(_record_road_look)


func _close_road_look() -> void:
	if observation_motion != null:
		observation_motion.kill()
	details.set_cable_watch(-1.0)
	wick.reaction_time = 0.0
	look_exit_hint.hide()
	camera.release()
	_set_mode(&"roam")


func _record_road_look() -> void:
	var cable := watched_part == &"cable"
	var flag := "road_cable_noted" if cable else "road_wing_noted"
	if state.flags.get(flag, false):
		return
	var id := &"road-gravity-observation" if cable else &"road-wing-observation"
	var note: Dictionary = ROAD_NOTES[id]
	state.flags[flag] = true
	state.add_note_once(id, note["title"], note["body"])
	_say("D35" if cable else "D34")
	state.save_checkpoint(scene_file_path, checkpoint_entry)


func _start_road_note(note_id: StringName, lines: Array[String]) -> void:
	var note: Dictionary = ROAD_NOTES[note_id]
	_start_note_dialogue(note_id, note["title"], note["body"], lines)


func _show_chapter_end() -> void:
	state.flags["service_road_end_reached"] = true
	if not state.flags.get("service_road_end_card_seen", false):
		state.flags["service_road_end_card_seen"] = true
		state.add_note_once(
			&"service-road-arrival",
			"At the Castle entrance",
			"The supported wing is %s inside the ring. The control walkway is just ahead. The cause is still unknown." % String(state.castle_pose)
		)
	state.flags["prologue_complete"] = true
	state.save_checkpoint(scene_file_path, &"from-service-gate")
	_set_mode(&"chapter_end")
	ui.show_chapter_end()


func _return_from_chapter_card() -> void:
	ui.hide_modals()
	kath.position.x = 1510.0
	kath.position.y = kath.floor_height_at(kath.position.x)
	_set_mode(&"roam")
