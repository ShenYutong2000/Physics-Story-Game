extends "res://tests/support/story_test.gd"

const MACHINE: PackedScene = preload("res://scenes/machine_room.tscn")


func _run() -> void:
	state.notes.clear()
	state.flags.clear()
	state.flags["dawn_reached"] = true
	var machine := MACHINE.instantiate()
	root.add_child(machine)
	current_scene = machine
	await process_frame
	machine.kath.position.x = machine.service_road_exit.approach_x
	machine._unhandled_input(_mouse_button(Vector2(1565, 640), true))
	if current_scene != machine or machine.mode != &"roam" or machine.ui.caption_text.text != machine.Lines.text("D_MACHINE_RESPONSE_FIRST"):
		_fail("The Service Road must remain locked until the incident is complete.")
		return
	state.flags["incident_complete"] = true
	if not state.transition_castle_pose(&"tilted"):
		_fail("The completed prologue could not enter the shared tilted castle pose.")
		return
	machine._unhandled_input(_mouse_button(Vector2(1565, 640), true))
	await scene_changed
	var road = current_scene
	if road == null or road.name != "ServiceRoad" or road.kath.position.x != 150.0:
		_fail("The completed incident did not open the road at its left entrance.")
		return
	if not is_equal_approx(road.castle_wing_pivot.rotation, state.castle_pose_angle_radians()):
		_fail("The Service Road wing did not read its angle from shared castle pose state.")
		return
	const Rail := preload("res://scripts/castle_bridge_span.gd")
	var wing: Sprite2D = road.castle_wing_pivot.get_node("WingSprite")
	if wing.texture != Rail.WING or wing.offset != Rail.ART_OFFSET or wing.scale != Vector2.ONE * Rail.WING_SCALE \
		or road.castle_wing_pivot.position != Rail.CENTER:
		_fail("The road and machine window no longer share the same wing and rail registration.")
		return
	if not is_equal_approx(road.kath.position.y, road.kath.floor_height_at(150.0)):
		_fail("Kath did not spawn on the sloped road floor.")
		return
	if is_equal_approx(road.kath.floor_height_at(150.0), road.kath.floor_height_at(1500.0)):
		_fail("The Service Road floor did not change height along its slope.")
		return
	if road.mode != &"roam" or not road.kath.controls_enabled:
		_fail("Arriving on the road held movement for dialogue.")
		return
	road.kath.position.x = 482.0
	road._inspect(road.get_node("RoadSign"))
	road._advance_dialogue()
	road._advance_dialogue()
	if not state.has_note(&"service-road-sign"):
		_fail("Inspecting the road sign did not add its note.")
		return
	road.kath.position.x = 900.0
	road._inspect(road.get_node("SlackCable"))
	await create_timer(1.52).timeout
	if not state.has_note(&"road-gravity-observation") or state.has_note(&"road-wing-observation"):
		_fail("The hanging cable should record itself independently of the wing.")
		return
	road._unhandled_input(_key(KEY_ESCAPE))
	road.kath.position.x = 1210.0
	road._unhandled_input(_key(KEY_E))
	await _hold_on(road, KEY_E, 0.82)
	await create_timer(1.28).timeout
	if not state.flags.get("service_gate_open", false) or road.gate.frame != 1 or road.kath.right_limit < 1570.0:
		_fail("Opening the service gate did not persist or clear the road boundary.")
		return
	road.kath.position.x = 1580.0
	road._process(0.016)
	if road.mode != &"roam" or state.flags.get("prologue_complete", false):
		_fail("The first castle arrival missed its free-moving vista beat.")
		return
	road._process(road.END_BEAT)
	if road.mode != &"chapter_end" or not road.ui.chapter_end.visible or not state.flags.get("prologue_complete", false) or not state.has_note(&"service-road-arrival"):
		_fail("Reaching the road end did not display the chapter handoff card.")
		return
	road._unhandled_input(_key(KEY_ESCAPE))
	if road.mode != &"roam" or not is_equal_approx(road.kath.position.x, 1510.0):
		_fail("Esc did not place Kath safely left of the chapter card trigger.")
		return
	road._process(0.016)
	if road.mode != &"roam":
		_fail("The chapter card reopened immediately after Esc.")
		return
	road.kath.position.x = 1580.0
	road._process(0.016)
	road._unhandled_input(_key(KEY_ENTER))
	await scene_changed
	var control = current_scene
	if control == null or control.name != "CastleControlWalkway" \
		or not state.flags.get("control_walkway_intro_seen", false):
		_fail("Enter on the chapter card did not load the control walkway.")
		return
	if not is_equal_approx(control.kath.position.y, control.kath.floor_height_at(control.kath.position.x)) \
		or control.kath.left_limit >= control.kath.right_limit:
		_fail("Kath did not spawn on the control walkway's walkable floor.")
		return
	control._close_overlay()
	control.kath.position.x = 370.0
	control._unhandled_input(_key(KEY_E))
	if current_scene != control or control.mode != &"roam":
		_fail("A walkway hotspot worked while Kath was out of range.")
		return
	control._unhandled_input(_key(KEY_J))
	if control.mode != &"journal":
		_fail("The control walkway did not preserve the Notes input.")
		return
	control._unhandled_input(_key(KEY_ESCAPE))
	control._unhandled_input(_key(KEY_ESCAPE))
	if control.mode != &"paused":
		_fail("The control walkway could not pause after closing Notes.")
		return
	control._unhandled_input(_key(KEY_ENTER))
	if control.mode != &"roam":
		_fail("The control walkway did not resume after pausing.")
		return
	control.kath.position.x = 150.0
	control._unhandled_input(_key(KEY_E))
	await scene_changed
	road = current_scene
	if road == null or road.name != "ServiceRoad" \
		or not is_equal_approx(road.kath.position.x, 1510.0):
		_fail("The control walkway exit did not return Kath beside the road end.")
		return
	road._process(0.016)
	if road.mode != &"roam":
		_fail("Returning from the control walkway reopened the chapter card immediately.")
		return
	road.kath.position.x = 100.0
	road._inspect(road.get_node("MachineDoor"))
	await scene_changed
	machine = current_scene
	if machine == null or machine.name != "MachineRoom" or not is_equal_approx(machine.kath.position.x, 1510.0):
		_fail("The road return did not place Kath beside the Machine Room exit.")
		return
	machine._inspect(machine.service_road_exit)
	await scene_changed
	road = current_scene
	if road == null or road.name != "ServiceRoad" or not is_equal_approx(road.kath.position.x, 150.0):
		_fail("The Machine Room exit did not return Kath to the road entrance.")
		return
	if road.gate.frame != 1 or road.kath.right_limit < 1570.0:
		_fail("The opened gate state did not survive a second road visit.")
		return
	road.kath.position.x = 1580.0
	road._process(0.016)
	if road.mode != &"chapter_end" or not road.ui.chapter_end.visible or not state.has_note(&"service-road-arrival"):
		_fail("Returning to the road should reopen the card without repeating the first-arrival dialogue or note.")
		return
	road._unhandled_input(_key(KEY_ENTER))
	await scene_changed
	control = current_scene
	if control == null or control.name != "CastleControlWalkway" or control.mode != &"roam":
		_fail("Re-entering the control walkway replayed its first-arrival dialogue.")
		return
	control.kath.position.x = 150.0
	control._unhandled_input(_key(KEY_E))
	await scene_changed
	road = current_scene
	if road == null or road.name != "ServiceRoad" or road.mode != &"roam":
		_fail("Repeated control walkway travel did not restore the road.")
		return
	if state.notes.size() != 3:
		_fail("Repeated travel or inspection duplicated Service Road notes.")
		return
	if not state.transition_castle_pose(&"inverted") or state.castle_pose != &"inverted" \
		or not is_equal_approx(state.castle_pose_angle_radians(), PI):
		_fail("The shared castle pose did not advance to the 180-degree inverted stage.")
		return
	if not state.transition_castle_pose(&"restored") or state.castle_pose != &"restored" \
		or not is_zero_approx(state.castle_pose_angle_radians()):
		_fail("The shared castle pose did not advance to the restored stage.")
		return
	print("WEEK6_SMOKE_OK: gated exit, slope spawn, tilted observations, chapter card Escape, control walkway entry/return, persistent gate and notes")
	road.queue_free()
	state.queue_free()
	for i in 4:
		await process_frame
	quit(0)
