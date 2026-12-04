extends "res://tests/support/story_test.gd"

const HALL: PackedScene = preload("res://scenes/library_hall.tscn")


func _run() -> void:
	state.notes.clear()
	state.flags.clear()
	state.flags["hall_checklist_discovered"] = true
	state.pending_spawn_tag = &""
	var hall := HALL.instantiate()
	root.add_child(hall)
	current_scene = hall
	await process_frame
	hall._close_dialogue(false)

	# One key handles nearby context; F has no binding.
	hall.kath.position.x = hall.get_node("OldClock").approach_x
	hall._process(0.0)
	if not hall.interaction_icon.visible or hall.interaction_icon.kind != &"operate" or hall.ui.prompt.visible:
		_fail("The clock should show a hand.")
		return
	if not hall.interaction_icon.key_hint.is_visible_in_tree() or hall.interaction_icon.key_hint.text != "E  Interact":
		_fail("The first hand icon did not teach E.")
		return
	hall._unhandled_input(_key(KEY_F))
	if hall.mode != &"roam" or state.notes.size() != 0:
		_fail("F activated the inspect-only clock.")
		return
	hall._unhandled_input(_key(KEY_E))
	if hall.mode != &"focus" or not state.flags.get("hall_interact_key_learned", false):
		_fail("E did not focus the clock.")
		return
	hall._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout

	# An available doorway uses the same E key to enter.
	for note_id in state.HALL_NOTE_IDS:
		state.add_note_once(note_id, String(note_id), "Observation")
	state.flags["hall_round_filed"] = true
	hall._refresh_rounds()
	hall._refresh_world_latches(false)
	hall.clock_motion.set_wound(true)
	hall.key_rack_world.set_sorted(true, false)
	hall.kath.position.x = hall.archive_door.approach_x
	hall.kath.animated_sprite.flip_h = true
	hall._process(0.0)
	if not hall.interaction_icon.visible or hall.interaction_icon.kind != &"travel" or hall.ui.prompt.visible or hall.interaction_icon.key_hint.is_visible_in_tree():
		_fail("The available door did not show Kath's travel silhouette alone.")
		return
	if not await _capture("s01-05-near-machine-room-travel"):
		return
	var note_count: int = state.notes.size()
	hall.ui.hint.visible = false
	hall._unhandled_input(_key(KEY_F))
	if current_scene != hall or hall.mode != &"roam" or state.notes.size() != note_count or hall.ui.hint.visible:
		_fail("F at the open door should not travel or change progress.")
		return
	hall._unhandled_input(_key(KEY_E))
	await create_timer(0.4).timeout
	if current_scene == null or current_scene.name != "MachineRoom":
		_fail("E did not enter the machine room.")
		return
	var machine := current_scene
	machine._close_overlay()
	machine._set_walkway(true)
	machine.kath.position.x = machine.get_node("Gauge").approach_x
	machine._process(0.0)
	if not machine.roam_icon.visible or machine.roam_icon.kind != &"operate" or machine.roam_icon.key_hint.is_visible_in_tree() or machine.ui.prompt.visible:
		_fail("S02 did not inherit the completed S01 tutorial.")
		return
	state.flags.erase("hall_interact_key_learned")
	machine.kath.position.x = 815.0
	machine._process(0.0)
	machine._unhandled_input(_key(KEY_E))
	if machine.roam_icon.visible or state.flags.has("hall_interact_key_learned"):
		_fail("Pressing E away from a machine taught the shortcut.")
		return
	machine.kath.position.x = machine.get_node("Gauge").approach_x
	machine._process(0.0)
	if machine.roam_icon.key_hint.text != "E  Interact" or not await _capture("s02-first-interact"):
		_fail("S02 did not teach the key at the gauge.")
		return
	machine._unhandled_input(_mouse_button(machine.roam_icon.position, true))
	if machine.mode != &"gauge" or machine.roam_icon.visible or state.flags.has("hall_interact_key_learned"):
		_fail("Clicking the gauge icon did not open its close view or consumed the keyboard hint.")
		return
	await create_timer(FOCUS_IN).timeout
	if not machine.gauge_focus.record_label.is_visible_in_tree():
		_fail("The gauge close-up lost its record instruction.")
		return
	machine._unhandled_input(_key(KEY_ESCAPE))
	await create_timer(FOCUS_OUT).timeout
	machine._unhandled_input(_key(KEY_E))
	if machine.mode != &"gauge" or not state.flags.get("hall_interact_key_learned", false):
		_fail("The first keyboard activation in S02 did not complete the tutorial.")
		return
	machine.queue_free()
	await process_frame
	var bedroom := await _open_scene(load("res://scenes/kath_room.tscn"))
	bedroom.kath.position.x = bedroom.LAMP_X
	bedroom._process(0.0)
	if not bedroom.roam_icon.visible or bedroom.roam_icon.kind != &"operate" or bedroom.roam_icon.key_hint.is_visible_in_tree():
		_fail("S04 did not show an icon-only lamp action.")
		return
	if not await _capture("s04-lamp-proximity"):
		return
	bedroom.queue_free()
	await process_frame
	var road := await _open_scene(load("res://scenes/service_road.tscn"))
	road.kath.position.x = road.service_gate.approach_x
	road._process(0.0)
	if not road.roam_icon.visible or road.roam_icon.kind != &"operate" or road.roam_icon.key_hint.is_visible_in_tree():
		_fail("S06 did not show an icon-only gate action.")
		return
	if not await _capture("s06-gate-proximity"):
		return
	_pass("shared S01 lesson, nearby machine click and key, preserved close-up, room and road icons")
