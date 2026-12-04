extends "res://tests/support/story_test.gd"

const ROAD := preload("res://scenes/service_road.tscn")


func _run() -> void:
	_reset_story()
	state.save_path_override = "user://road-observation-test-%d.json" % OS.get_process_id()
	state.persistence_enabled = true
	state.pending_spawn_tag = &"from-machine-room"
	state.castle_pose = &"tilted"
	state.flags["incident_complete"] = true
	var road := await _open_scene(ROAD)
	if road.mode != &"roam" or not road.kath.controls_enabled:
		_fail("The road does not accept movement on arrival.")
		return
	if not await _capture("01-rainwashed-arrival"):
		return
	Input.action_press("move_right")
	await create_timer(1.8).timeout
	Input.action_release("move_right")
	await create_timer(1.75).timeout
	if road.kath.position.x < 580.0 or road.details.haze_progress < 1.0 or road.mode != &"roam":
		_fail("Walking past the bridge reveal blocked movement or failed to clear the mist.")
		return
	if not await _capture("02-bridge-through-mist"):
		return
	road.kath.position.x = 900.0
	await _tap(KEY_E)
	await create_timer(0.22).timeout
	await _tap(KEY_ESCAPE)
	await create_timer(0.42).timeout
	if road.mode != &"roam" or state.has_note(&"road-gravity-observation"):
		_fail("Cancelling before the drop landed wrote a cable note.")
		return
	await _tap(KEY_E)
	Input.parse_input_event(_key(KEY_A))
	await create_timer(0.24).timeout
	Input.parse_input_event(_release(KEY_A))
	if road.mode != &"roam" or not road.kath.controls_enabled or road.kath.position.x >= 882.0 \
			or state.has_note(&"road-gravity-observation"):
		_fail("A new movement press did not interrupt the unfinished cable look and resume walking.")
		return
	road.kath.position.x = 1110.0
	road._unhandled_input(_mouse_button(road.get_canvas_transform() * Vector2(1250, 205), true))
	await create_timer(0.67).timeout
	if not state.has_note(&"road-wing-observation") or state.has_note(&"road-gravity-observation"):
		_fail("Clicking the castle lookout did not record the wing separately.")
		return
	if not road.ui.caption_panel.visible \
		or road.ui.caption_panel.get_global_rect().intersects(road.look_exit_hint.get_global_rect()):
		_fail("The lookout caption did not leave the movement and return controls clear.")
		return
	if not await _capture("03-fixed-tower-and-wing"):
		return
	await _tap(KEY_ESCAPE)
	await create_timer(0.44).timeout
	Input.parse_input_event(_key(KEY_D))
	await physics_frame
	road._unhandled_input(_mouse_button(road.get_canvas_transform() * Vector2(1250, 205), true))
	if road.mode != &"road-look":
		Input.parse_input_event(_release(KEY_D))
		_fail("Clicking the lookout while walking did not open the observation.")
		return
	await create_timer(0.83).timeout
	Input.parse_input_event(_release(KEY_D))
	if road.mode != &"roam" or not road.kath.controls_enabled or road.kath.position.x <= 1130.0:
		_fail("A direction already held did not resume walking after the lookout.")
		return
	road.kath.position.x = 900.0
	await _tap(KEY_E)
	await create_timer(0.88).timeout
	road.observation_motion.pause()
	if not await _capture("04-drop-from-cable"):
		return
	road.observation_motion.play()
	await create_timer(0.66).timeout
	await _tap(KEY_J)
	if road.mode != &"journal" or not state.has_note(&"road-gravity-observation") or not state.has_note(&"road-wing-observation"):
		_fail("J did not open the two saved road observations.")
		return
	if not road.ui.caption_panel.visible \
		or road.ui.caption_panel.get_global_rect().intersects(Rect2(578, 700, 505, 40)):
		_fail("The long cable caption did not leave the journal controls clear.")
		return
	if not await _capture("05-road-notes"):
		return
	if not state.resume_checkpoint():
		_fail("The road observations could not be read back immediately.")
		return
	await scene_changed
	road = current_scene
	road.kath.position.x = 900.0
	await _tap(KEY_E)
	await create_timer(0.68).timeout
	if road.details.watch_time >= 0.0 or road.details.haze_progress != 1.0 or state.notes.size() != 2:
		_fail("Reloading replayed the drip, the fog reveal or duplicated the notes.")
		return
	var cable_x: float = road.kath.position.x
	Input.parse_input_event(_key(KEY_RIGHT))
	await create_timer(1.55).timeout
	Input.parse_input_event(_release(KEY_RIGHT))
	if road.mode != &"roam" or not road.kath.controls_enabled or road.look_exit_hint.visible \
			or road.kath.position.x <= cable_x + 270.0 or state.notes.size() != 2:
		_fail("After the cable observation, holding Right left Kath unable to walk to the gate.")
		return
	if not await _capture("06-walking-to-gate"):
		return
	await _tap(KEY_E)
	if road.mode != &"gate-focus":
		_fail("Kath could not interact with the latch after leaving the cable observation.")
		return
	await _tap(KEY_ESCAPE)
	# Old checkpoints held the two facts in one note, without either flag.
	state.notes.clear()
	state.flags.erase("road_cable_noted")
	state.flags.erase("road_wing_noted")
	state.add_note_once(&"road-gravity-observation", "Cable and tilted wing", "Legacy combined observation.")
	road.queue_free()
	await process_frame
	road = await _open_scene(ROAD)
	if not state.flags.get("road_cable_noted", false) or not state.flags.get("road_wing_noted", false) or state.notes.size() != 1:
		_fail("A legacy combined entry lost an observation or gained duplicate notes.")
		return
	state.persistence_enabled = false
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(state.save_path_override + suffix)
	_pass("Free arrival, bridge reveal, independent looks, walking exits, gate access and legacy restore")
