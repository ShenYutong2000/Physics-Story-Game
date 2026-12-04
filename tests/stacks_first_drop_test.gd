extends "res://tests/support/story_test.gd"

const UPPER := preload("res://scenes/upper_stacks.tscn")


func _fresh() -> Node2D:
	if current_scene != null:
		current_scene.queue_free()
		await process_frame
	_reset_story()
	state.pending_spawn_tag = &"from-hall"
	return await _open_scene(UPPER)


func _run() -> void:
	var room: Node2D = await _fresh()
	if room.ui.caption_panel.visible or room.first_drop.pose.visible:
		_fail("Entry preempted the first visible splash.")
		return
	await room.leak.landed
	if state.flags.get("line_D12", false) or room.first_drop.voice.playing or not room.leak.ripple.visible:
		_fail("The splash must be visible before D12.")
		return
	await create_timer(0.32).timeout
	if not state.flags.get("line_D12", false) or not room.first_drop.voice.playing or room.mode != &"roam":
		_fail("D12 audio and caption did not follow impact in free roam.")
		return
	await create_timer(0.45).timeout
	if not room.first_drop.pose.visible or room.kath.position.x <= room.RETURN_X:
		_fail("Kath did not take her first running step.")
		return
	var interrupted_x: float = room.kath.position.x
	await _tap(KEY_J)
	if room.mode != &"journal" or room.first_drop.pose.visible or not room.kath.animated_sprite.visible:
		_fail("Opening the notebook did not immediately hand Kath back.")
		return
	await create_timer(0.25).timeout
	if absf(room.kath.position.x - interrupted_x) > 9:
		_fail("Scripted motion continued after opening the notebook.")
		return
	var old_room: Node2D = room
	old_room.queue_free()
	await process_frame
	state.pending_spawn_tag = &"from-hall"
	room = await _open_scene(UPPER)
	await create_timer(2.55).timeout
	if room.first_drop.pose.visible or room.ui.caption_panel.visible or room.kath.position.x != room.RETURN_X:
		_fail("Revisiting replayed the discovery.")
		return
	room = await _fresh()
	room.kath.position.x = 1100
	await room.leak.landed
	await create_timer(0.76).timeout
	if not capture_dir.is_empty():
		room.first_drop.set_physics_process(false)
		if not await _capture("running-to-books"):
			return
		room.first_drop.set_physics_process(true)
	await create_timer(0.79).timeout
	if room.first_drop.phase != room.first_drop.Phase.SETTLE or room.first_drop.pose.region_rect.position != Vector2(1024, 512):
		_fail("A nearby approach did not end in the approved inspection pose.")
		return
	if not capture_dir.is_empty():
		room.first_drop.set_physics_process(false)
		if not await _capture("stopping-to-look"):
			return
		room.first_drop.set_physics_process(true)
	await _tap(KEY_LEFT)
	if room.first_drop.pose.visible or room.kath.walk_speed != room.first_drop.normal_speed:
		_fail("A direction key did not interrupt the held inspection pose.")
		return
	room = await _fresh()
	room.bucket.position.x = room.LEAK_X
	room.placed_x = room.LEAK_X
	await room.leak.landed
	await create_timer(0.6).timeout
	if state.flags.get("line_D12", false) or room.first_drop.pose.visible or not state.flags.get("stacks_bucket_moved", false):
		_fail("An early catch incorrectly played the wet-books performance.")
		return
	room = await _fresh()
	Input.parse_input_event(_key(KEY_RIGHT))
	await room.leak.landed
	await create_timer(0.69).timeout
	if not room.first_drop.player_running or room.kath.walk_speed <= room.first_drop.normal_speed:
		_fail("An existing rightward walk did not flow into the jog.")
		return
	Input.parse_input_event(_release(KEY_RIGHT))
	await physics_frame
	await process_frame
	if room.first_drop.pose.visible or room.kath.walk_speed != room.first_drop.normal_speed:
		_fail("Releasing the held direction did not hand locomotion back.")
		return
	room = await _fresh()
	await room.leak.landed
	await create_timer(0.78).timeout
	# The click that interrupts the jog must still reach the pail.
	room.kath.position.x = room.placed_x - 60
	var click_at: Vector2 = room.get_canvas_transform() * (room.bucket.position + Vector2(0, -30))
	room._unhandled_input(_mouse_button(click_at, true))
	if room.mode != &"bucket" or not room.mouse_dragging or room.first_drop.pose.visible:
		_fail("The takeover click was swallowed before the bucket could be grabbed.")
		return
	room._unhandled_input(_key(KEY_ESCAPE))
	if room.mode != &"roam" or not room.kath.controls_enabled:
		_fail("Esc did not restore free movement after the takeover drag.")
		return
	room = await _fresh()
	await room.leak.landed
	await create_timer(2.8).timeout
	var far_x: float = room.kath.position.x
	if room.first_drop.phase != room.first_drop.Phase.WALK_TO_BOOKS or absf(far_x - room.RETURN_X - room.first_drop.MAX_APPROACH) > 1:
		_fail("An idle entrance should take only a few steps from the distant stairs.")
		return
	await create_timer(0.2).timeout
	if room.kath.position.x != far_x:
		_fail("Automatic movement resumed before the player approached the books.")
		return
	Input.parse_input_event(_key(KEY_RIGHT))
	await create_timer(1.8).timeout
	Input.parse_input_event(_release(KEY_RIGHT))
	await create_timer(0.35).timeout
	if not room.first_drop.pose.visible or room.first_drop.phase != room.first_drop.Phase.SETTLE:
		_fail("Stopping at the dry edge after walking there did not complete the glance.")
		return
	_pass("impact before voice, jog and inspect, early catch, revisit, keyboard/journal/mouse takeover and release")
