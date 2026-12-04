extends StoryRoom
## Archive maintenance room: record the gauge baseline, later handle the alarm.

const Type := preload("res://scripts/prologue_typography.gd")

const HALL_SCENE := "res://scenes/library_hall.tscn"
const ROUTE_NOTE := {
	"title": "Service route diagram",
	"body": "Lever 2 permits automatic return attempts. Lever 4 isolates the auxiliary supply to the Castle return controls. A Castle-powered status wire reports home independently. The Castle local ring drive turns the wing; the bridge is usable only after home is confirmed."
}
const AMBIENCE: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-machine.wav")
const ROOM_TONE: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-room.wav")
const FlywheelMotion := preload("res://scripts/machine_flywheel_motion.gd")
const LEVER_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/lever-click.wav")
const STOP_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/stop-switch.wav")
const STEP_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/step-stone.wav")
const PAGE_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/page-turn.wav")
const MACHINE_SOUND_DB := -8.0
const NEEDLE_RISING := -0.72
const NEEDLE_HELD := -0.84
const NEEDLE_UNLOADED := -2.24
const NEEDLE_RESTED := -2.78
const COAST_SECONDS := 1.8
const DECK_Y := 649.0
const FLOOR_Y := 820.0
const ENTRY_X := 186.0
const ROAD_ENTRY_X := 1510.0
const STEPS := [
	Vector2(1180, FLOOR_Y), Vector2(1200, 774), Vector2(1220, 747),
	Vector2(1237, 719), Vector2(1254, 694), Vector2(1272, 670),
	Vector2(1318, DECK_Y),
]
const LEVER_HIT := Rect2(982, 432, 144, 42)
const DIAL_HIT := Rect2(937, 295, 262, 134)
const ROAD_DOOR_HIT := Rect2(1475, 430, 186, 360)
const LEFT_STAIRS_HIT := Rect2(20, 350, 196, 444)
const WINDOW_HIT := Rect2(1438, 0, 234, 404)
const STOP_HIT := Rect2(1165, 425, 86, 59)
const MAP_HIT := Rect2(1122, 496, 61, 68)
const PLATFORM_STEPS_HIT := Rect2(1173, 629, 228, 163)
const BRIDGE_HIT := Rect2(1370, 425, 70, 62)

@onready var return_exit: Node2D = $ReturnToHall
@onready var service_road_exit: Node2D = $ServiceRoadExit
@onready var stop_hotspot: Node2D = $StopHotspot
@onready var far: Sprite2D = $Far
@onready var rain_streaks: Node2D = $RainStreaks
@onready var needle: Node2D = $Gauge/Needle
@onready var lever_two: Node2D = $LeverTwo
@onready var lever_four: Node2D = $LeverFour
@onready var stop_switch: Node2D = $EmergencyStop

const GaugeFocus := preload("res://scripts/machine_gauge_focus.gd")
var observation: CanvasLayer
var gauge_focus: CanvasLayer
var camera: Camera2D
var pending_gauge_line := ""
var on_platform := false
var relay: AudioStreamPlayer2D
var relay_delay := 0.18
var relay_second_click := false
var return_window: Node2D
var return_glow := 0.0
var flywheel: Node2D
var motor_audio: AudioStreamPlayer
var motor_speed := 1.0
var coast_remaining := 0.0
var needle_motion: Tween


func _ready() -> void:
	# Existing notebook entries retain their IDs and the player's actual mark.
	for note in state.notes:
		if note["id"] == &"machine-reading":
			note["body"] = "Castle auxiliary load was below red at the evening reading. Castle home status was CONFIRMED. My actual pencil mark is kept beside the previous reading."
		elif note["id"] == &"service-route":
			note["body"] = ROUTE_NOTE["body"]
	observation = preload("res://scripts/machine_observation.gd").new()
	add_child(observation)
	observation.dismissed.connect(func() -> void:
		if mode == &"gauge_closing":
			_set_mode(&"roam")
	)
	observation.operation_requested.connect(func() -> void: _queue_gauge_line("D10_IDLE"))
	observation.response_requested.connect(_operate_response)
	observation.bridge_warning_requested.connect(_send_bridge_warning)
	observation.tilt_observed.connect(_confirm_tilt_observation)
	observation.notes_requested.connect(_open_incident_record)
	observation.incident_record_requested.connect(_save_incident_record)
	observation.viewed_route.connect(_record_route)
	camera = $Camera2D
	gauge_focus = GaugeFocus.new()
	add_child(gauge_focus)
	gauge_focus.record_requested.connect(_confirm_gauge_reading)
	gauge_focus.comparison_revealed.connect(_record_alarm_comparison)
	gauge_focus.dismissed.connect(func() -> void:
		kath.stop_reaching()
		_set_mode(&"roam")
	)
	if _flag("machine_baseline_recorded") and not state.flags.has("machine_baseline_pos"):
		state.flags["machine_baseline_pos"] = GaugeFocus.CURRENT_POS
		state.flags["line_D09"] = true
		state.save_checkpoint(scene_file_path)
	if _flag("machine_baseline_recorded") and not _flag("line_D09") and not _flag("dawn_reached"):
		pending_gauge_line = "D09"
	hotspots = [$Gauge, $RouteDiagram, return_exit, stop_hotspot, service_road_exit, $NormalControls, $PlatformSteps, $WatchWindow, $BridgeWarning]
	return_exit.exit_requested.connect(_on_exit_requested)
	service_road_exit.exit_requested.connect(_on_exit_requested)
	var spawn_tag: StringName = state.take_spawn_tag()
	if _flag("incident_tilt_observed") and state.castle_pose == &"upright":
		state.transition_castle_pose(&"tilted")
	if not _flag("dawn_reached"):
		state.flags["hall_rain_started"] = true
	_apply_archive_weather(far, rain_streaks)
	if _flag("dawn_reached"):
		_add_dawn_window()
	motor_speed = 0.0 if _flag("incident_drive_stopped") or _flag("incident_complete") else 1.0
	motor_audio = _add_audio("MachineRoomAmbience", AMBIENCE, -14.0, true, motor_speed > 0.0)
	kath.position.x = ROAD_ENTRY_X if spawn_tag == &"from-service-road" else ENTRY_X
	if spawn_tag == &"from-hall" and not _flag("machine_intro_seen"):
		state.flags["machine_intro_seen"] = true
		wick.react_to(1110, 281)
		state.save_checkpoint(scene_file_path)
	_set_incident_visuals()
	if _incident_active() or _flag("incident_complete"):
		_add_audio("BasementRoomTone", ROOM_TONE, -28.0, true)
		flywheel = FlywheelMotion.new()
		flywheel.position = Vector2(350, 535)
		flywheel.z_index = -6
		add_child(flywheel)
		return_window = Node2D.new()
		return_window.z_index = -5
		add_child(return_window)
		return_window.draw.connect(_draw_return_window)
		relay = AudioStreamPlayer2D.new()
		relay.position = Vector2(976, 386)
		relay.max_distance = 1600.0
		relay.attenuation = 0.5
		relay.volume_db = -13.0
		relay.bus = &"Effects"
		relay.stream = LEVER_SOUND
		add_child(relay)
		if not _flag("machine_incident_intro_seen"):
			state.flags["machine_incident_intro_seen"] = true
			wick.look_toward(976)
			state.save_checkpoint(scene_file_path, spawn_tag)


func _flag(key: String) -> bool:
	return bool(state.flags.get(key, false))


func _exit_tree() -> void:
	if is_instance_valid(relay):
		relay.stop()
	super()


func _incident_active() -> bool:
	return _flag("machine_incident_active") and not _flag("incident_complete")


func _draw_return_window() -> void:
	return_window.draw_rect(Rect2(945, 367, 57, 45), Color("b08450"))
	return_window.draw_rect(Rect2(950, 372, 47, 35), Color("402d38"))
	return_window.draw_circle(Vector2(973, 389), 22, Color(0.96, 0.33, 0.16, 0.11 * return_glow))
	return_window.draw_circle(Vector2(973, 389), 8, Color("a95042").lerp(Color("ffac71"), return_glow))
	if _flag("incident_valve_two_open"):
		_draw_state_plate(Rect2(1004, 475, 55, 18), "HOLD", Color("e8c991"))
	if _flag("incident_valve_four_open"):
		_draw_state_plate(Rect2(1075, 475, 73, 18), "ISOLATED", Color("e8c991"))
	_draw_state_plate(Rect2(1374, 432, 61, 45), "BRIDGE", Color("e8c991"))
	return_window.draw_circle(Vector2(1405, 456), 7, Color("f9a46b") if _warning_sent() else Color("754b48"))


func _draw_state_plate(rect: Rect2, caption: String, ink: Color) -> void:
	return_window.draw_rect(rect, Color("a57b51"))
	return_window.draw_rect(rect.grow(-2), Color("38303b"))
	return_window.draw_string(Type.ENGRAVING, rect.position + Vector2(0, 13), caption, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10, ink)


func _add_dawn_window() -> void:
	# The room painting includes wet glass. Replace only the glass, keeping the original ironwork.
	var panes := [
		PackedVector2Array([Vector2(1465, 99), Vector2(1476, 75), Vector2(1493, 51), Vector2(1517, 25), Vector2(1540, 5), Vector2(1546, 0), Vector2(1546, 104), Vector2(1536, 93), Vector2(1522, 85), Vector2(1504, 81), Vector2(1488, 84), Vector2(1475, 90)]),
		PackedVector2Array([Vector2(1557, 0), Vector2(1618, 0), Vector2(1618, 37), Vector2(1599, 45), Vector2(1583, 57), Vector2(1569, 73), Vector2(1558, 93)]),
		PackedVector2Array([Vector2(1630, 0), Vector2(1672, 0), Vector2(1672, 54), Vector2(1660, 44), Vector2(1647, 39), Vector2(1630, 36)]),
		PackedVector2Array([Vector2(1451, 164), Vector2(1457, 142), Vector2(1466, 123), Vector2(1479, 107), Vector2(1491, 98), Vector2(1506, 94), Vector2(1521, 96), Vector2(1535, 103), Vector2(1548, 119), Vector2(1555, 138), Vector2(1557, 165)]),
		PackedVector2Array([Vector2(1568, 163), Vector2(1568, 129), Vector2(1574, 102), Vector2(1585, 76), Vector2(1601, 58), Vector2(1621, 47), Vector2(1641, 45), Vector2(1661, 53), Vector2(1672, 63), Vector2(1672, 159)]),
		PackedVector2Array([Vector2(1450, 181), Vector2(1557, 173), Vector2(1557, 293), Vector2(1450, 302)]),
		PackedVector2Array([Vector2(1568, 172), Vector2(1672, 166), Vector2(1672, 283), Vector2(1568, 292)]),
		PackedVector2Array([Vector2(1450, 314), Vector2(1557, 304), Vector2(1557, 401), Vector2(1450, 401)]),
		PackedVector2Array([Vector2(1568, 303), Vector2(1672, 294), Vector2(1672, 401), Vector2(1568, 401)]),
	]
	for outline: PackedVector2Array in panes:
		var glass := Polygon2D.new()
		glass.polygon = outline
		var coordinates := PackedVector2Array()
		for point in outline:
			coordinates.append(Vector2(1120, 60) + (point - Vector2(1450, 0)) * 1.4)
		glass.uv = coordinates
		glass.texture = DAWN_CITY
		glass.color = Color("d1c1c9")
		glass.z_index = -9
		add_child(glass)


func _update_relay(delta: float) -> void:
	if not is_instance_valid(relay) or mode in [&"paused", &"cutscene"]:
		return
	if _incident_active() and not _flag("incident_drive_stopped") and not _flag("incident_valve_two_open") and not _flag("incident_valve_four_open"):
		relay_delay -= delta
		if relay_delay <= 0.0:
			relay.pitch_scale = 0.86 if relay_second_click else 1.0
			relay.play()
			return_glow = 0.9
			relay_delay = 2.35 if relay_second_click else 0.24
			relay_second_click = not relay_second_click
	if return_glow > 0.0:
		return_glow = move_toward(return_glow, 0.0, delta * 2.2)
		return_window.queue_redraw()


func _is_hotspot_available(hotspot: Node) -> bool:
	match hotspot.content_key:
		&"return", &"service-road":
			return not on_platform
		&"stairs":
			return true
		&"stop":
			return on_platform and not _flag("incident_complete")
		&"bridge-warning":
			return on_platform and (_incident_active() or _flag("incident_complete"))
		_:
			return on_platform


func _set_walkway(raised: bool) -> void:
	on_platform = raised
	kath.floor_y = DECK_Y if raised else FLOOR_Y
	kath.left_limit = 815.0 if raised else 56.0
	kath.right_limit = 1385.0 if raised else 1616.0
	kath.position.y = kath.floor_y
	$PlatformSteps.approach_x = 1306.0 if raised else 1240.0
	$PlatformSteps.reach_radius = 52.0 if raised else 100.0


func _cross_platform_steps() -> void:
	var going_up := not on_platform
	_set_mode(&"stairs")
	ui.hide_prompt()
	kath.velocity = Vector2.ZERO
	kath.animated_sprite.flip_h = not going_up
	# Hold the walking animation while the authored treads drive both axes.
	kath.reaching = true
	kath._set_animation(true)
	var path := STEPS.duplicate()
	if not going_up:
		path.reverse()
	var climb := create_tween()
	climb.tween_property(kath, "position", path[0], 0.17)
	for index in range(1, path.size()):
		climb.tween_callback(_play_effect.bind(STEP_SOUND, -15.0))
		climb.tween_property(kath, "position", path[index], 0.13)
	await climb.finished
	_set_walkway(going_up)
	kath.reaching = false
	kath._set_animation(false)
	_set_mode(&"roam")


func _process(delta: float) -> void:
	_update_relay(delta)
	_update_motor(delta)
	if mode == &"gauge":
		gauge_focus.update_live_angle(needle.rotation)
	elif mode == &"console":
		observation.set_live_load(needle.rotation)
	if not pending_gauge_line.is_empty() and not ui.caption_panel.visible and mode in [&"roam", &"gauge", &"observation", &"console", &"bridge", &"window", &"incident-record"]:
		var line_id := pending_gauge_line
		pending_gauge_line = ""
		_say(line_id, line_id not in ["D08_RETRY", "D10_IDLE"])
		state.save_checkpoint(scene_file_path)
	_update_proximity_icon()


func _proximity_target() -> Dictionary:
	var closest := nearest_hotspot(kath.position.x)
	if closest == null:
		return {}
	var kind: StringName = &"observe"
	var offset := Vector2(0, -44)
	match closest.content_key:
		&"return", &"stairs":
			kind = &"travel"
		&"service-road":
			kind = &"travel" if _flag("incident_complete") else &"observe"
		&"gauge":
			kind = &"operate" if not _flag("machine_baseline_recorded") and not _incident_active() else &"observe"
			offset.y = -97.0
		&"controls", &"stop":
			kind = &"operate" if _incident_active() else &"observe"
		&"bridge-warning":
			kind = &"operate" if _local_response_ready() and not _warning_sent() else &"observe"
	return {"kind": kind, "anchor": closest.marker_position() + offset}


func _room_input(event: InputEvent) -> bool:
	match mode:
		&"roam":
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				return _click_room(get_global_transform_with_canvas().affine_inverse() * event.position)
			if (not on_platform and event.is_action_pressed("move_up")) or (on_platform and event.is_action_pressed("move_down")):
				if $PlatformSteps.is_reachable(kath.position.x):
					_cross_platform_steps()
					return true
		&"stairs":
			return true
		&"console":
			if event is InputEventKey and event.keycode == KEY_TAB and event.pressed:
				_open_incident_guide()
				return true
			return observation.handle_event(event)
		&"gauge":
			return gauge_focus.handle_event(event)
		&"incident-record":
			if event.is_action_pressed("toggle_journal"):
				_cancel()
				return true
			return observation.handle_event(event)
		&"observation", &"bridge", &"window":
			if event.is_action_pressed("toggle_journal"):
				_cancel()
				_open_journal()
				return true
			return observation.handle_event(event)

	return false


func _click_room(point: Vector2) -> bool:
	if LEVER_HIT.has_point(point):
		var part := clampi(floori((point.x - LEVER_HIT.position.x) / 36.0), 0, 3)
		if not on_platform or absf(kath.position.x - (999 + part * 36)) > 112.0:
			return false
		if _incident_active():
			if part in [1, 3]:
				_open_incident_console(part + 1)
			else:
				_open_observation(&"controls", part)
		else:
			_open_observation(&"controls", part)
		return true
	var targets := [
		[DIAL_HIT, $Gauge], [STOP_HIT, stop_hotspot],
		[MAP_HIT, $RouteDiagram], [WINDOW_HIT, $WatchWindow],
		[BRIDGE_HIT, $BridgeWarning],
		[PLATFORM_STEPS_HIT, $PlatformSteps], [LEFT_STAIRS_HIT, return_exit],
		[ROAD_DOOR_HIT, service_road_exit],
	]
	for target in targets:
		var bounds: Rect2 = target[0]
		var hotspot: Node2D = target[1]
		if not bounds.has_point(point) or not _is_hotspot_available(hotspot) or not hotspot.is_reachable(kath.position.x):
			continue
		_inspect(hotspot)
		return true
	return false


func _inspect(hotspot: Node) -> void:
	if hotspot == return_exit:
		return_exit.request_exit()
		return
	if hotspot == service_road_exit:
		if _flag("incident_complete"):
			service_road_exit.request_exit()
		elif not _flag("dawn_reached"):
			ui.show_caption(Lines.text("D10"))
		else:
			if _flag("incident_tilt_observed"):
				_queue_gauge_line("D_MACHINE_NOTES_FIRST")
			elif _warning_sent():
				_queue_gauge_line("D_MACHINE_WINDOW_FIRST")
			else:
				_queue_gauge_line("D_MACHINE_RESPONSE_FIRST")
		return
	match hotspot.content_key:
		&"stairs":
			_cross_platform_steps()
		&"window":
			_set_mode(&"window")
			camera.focus_on(Vector2(1520, 300), 1.48, 0.35)
			var first_observation: bool = _incident_active() and _warning_sent() and not _flag("incident_tilt_observed") and state.castle_pose in [&"upright", &"tilted"]
			if first_observation:
				wick.look_toward(1520)
			observation.open_castle_window(first_observation)
		&"gauge":
			_set_mode(&"gauge")
			kath.reach_toward(1105, $Gauge.approach_x)
			camera.focus_on(Vector2(1105, 400), 1.5, 0.4)
			var marker := float(state.flags.get("machine_baseline_pos", GaugeFocus.OLD_POS))
			if _incident_active() or _flag("incident_complete"):
				var first_look := not _flag("machine_alarm_gauge_compared")
				gauge_focus.open_comparison(_flag("machine_baseline_recorded"), marker, needle.rotation, _flag("incident_drive_stopped"), first_look)
				if first_look:
					wick.look_toward(1105)
					_play_effect(PAGE_SOUND, -14.0)
			else:
				wick.react_to(1110, 281)
				gauge_focus.open_view(_flag("machine_baseline_recorded"), marker)
				if not _flag("machine_baseline_recorded"):
					_queue_gauge_line("D08")
		&"route":
			_open_observation(&"route")
		&"controls":
			if _incident_active():
				_open_incident_console(4 if _flag("incident_valve_two_open") else 2)
			else:
				_open_observation(&"controls")
		&"stop":
			if _incident_active():
				_operate_emergency_stop()
			else:
				_open_observation(&"controls", 4)
		&"bridge-warning":
			_set_mode(&"bridge")
			camera.focus_on(Vector2(1405, 448), 1.35, 0.35)
			observation.bridge_ready = _local_response_ready()
			observation.open_view(&"bridge")


func _open_incident_console(part: int) -> void:
	_set_mode(&"console")
	camera.focus_on(Vector2(1080, 458), 1.35, 0.4)
	observation.set_live_load(needle.rotation)
	observation.open_view(&"response", part - 1)


func _open_incident_guide() -> void:
	_open_observation(&"controls", observation.selected)


func _record_alarm_comparison() -> void:
	if _flag("machine_alarm_gauge_compared") or mode != &"gauge":
		return
	state.flags["machine_alarm_gauge_compared"] = true
	state.flags["machine_alarm_reading_angle"] = needle.rotation
	if needle.rotation > GaugeFocus.RED_START:
		state.flags["incident_over_red_seen"] = true
		if _flag("machine_baseline_recorded"):
			ui.caption_panel.hide()
			_queue_gauge_line("D28")
	state.save_checkpoint(scene_file_path)


func _open_observation(kind: StringName, part: int = 0) -> void:
	_set_mode(&"observation")
	camera.focus_on(Vector2(1153, 535) if kind == &"route" else Vector2(1060, 453), 1.35, 0.4)
	observation.open_view(kind, part)


func _record_route() -> void:
	state.add_note_once(&"service-route", ROUTE_NOTE.title, ROUTE_NOTE.body)
	if not _flag("machine_incident_active") and not _flag("incident_complete"):
		_queue_gauge_line("D10")
	state.save_checkpoint(scene_file_path)


func _cancel() -> void:
	if mode == &"stairs":
		return
	if mode in [&"observation", &"window", &"console", &"bridge", &"incident-record"]:
		_set_mode(&"gauge_closing")
		observation.close_view()
		camera.release(0.35)
		return
	if mode == &"gauge_closing":
		return
	if mode == &"gauge":
		_set_mode(&"gauge_closing")
		gauge_focus.close_view()
		camera.release(0.35)
	else:
		super()


func _queue_gauge_line(line_id: String) -> void:
	if ui.caption_panel.visible and ui.caption_text.text == Lines.text(line_id):
		return
	if line_id not in ["D08_RETRY", "D10_IDLE"] and _flag("line_" + line_id):
		return
	if ui.caption_panel.visible:
		pending_gauge_line = line_id
	else:
		_say(line_id, line_id not in ["D08_RETRY", "D10_IDLE"])
		state.save_checkpoint(scene_file_path)


func _confirm_gauge_reading() -> void:
	if mode != &"gauge" or gauge_focus.transitioning or _flag("machine_baseline_recorded"):
		return
	if absf(gauge_focus.marker - GaugeFocus.CURRENT_POS) > GaugeFocus.TOLERANCE + 0.000001:
		_queue_gauge_line("D08_RETRY")
		return
	state.flags["machine_baseline_pos"] = gauge_focus.marker
	state.flags["machine_baseline_recorded"] = true
	state.add_note_once(&"machine-reading", "Machine-room reading", "Castle auxiliary load: today's pencil mark is a little higher than the last reading, still below red. Castle home status was CONFIRMED at this reading.")
	gauge_focus.set_recorded()
	_play_effect(PENCIL_SOUND, MACHINE_SOUND_DB)
	state.save_checkpoint(scene_file_path)
	_queue_gauge_line("D09")


func _set_incident_visuals() -> void:
	lever_two.frame = 1 if _flag("incident_valve_two_open") else 0
	lever_four.frame = 1 if _flag("incident_valve_four_open") else 0
	stop_switch.frame = 1 if _flag("incident_drive_stopped") else 0
	if _incident_active() or _flag("incident_complete"):
		needle.rotation = _response_needle_angle()


func _response_needle_angle() -> float:
	if _flag("incident_drive_stopped") or _flag("incident_complete"):
		return NEEDLE_RESTED
	if _flag("incident_valve_four_open"):
		return NEEDLE_UNLOADED
	if _flag("incident_valve_two_open"):
		return NEEDLE_HELD
	return NEEDLE_RISING


func _move_needle(duration: float) -> void:
	if needle_motion != null:
		needle_motion.kill()
	needle_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	needle_motion.tween_property(needle, "rotation", _response_needle_angle(), duration)


func _operate_response(part: int) -> void:
	if not _incident_active() or mode != &"console":
		return
	if part == 4:
		_operate_emergency_stop()
		return
	if part == 1:
		_latch_response("incident_valve_two_open", lever_two, part)
	elif part == 3:
		_latch_response("incident_valve_four_open", lever_four, part)


func _latch_response(flag: String, lever: Node2D, part: int) -> void:
	if _flag(flag):
		return
	state.flags[flag] = true
	state.flags["incident_valves_complete"] = _flag("incident_valve_two_open") and _flag("incident_valve_four_open")
	lever.latch()
	if not _flag("incident_drive_stopped"):
		_move_needle(0.48)
	relay.stop()
	observation.show_response(part)
	return_window.queue_redraw()
	state.save_checkpoint(scene_file_path)
	_play_effect(LEVER_SOUND, MACHINE_SOUND_DB)


func _operate_emergency_stop() -> void:
	if _flag("incident_drive_stopped"):
		return
	state.flags["incident_drive_stopped"] = true
	stop_switch.latch()
	_move_needle(0.62)
	relay.stop()
	coast_remaining = COAST_SECONDS
	if mode == &"console":
		observation.show_response(4)
	state.save_checkpoint(scene_file_path)
	_play_effect(STOP_SOUND, MACHINE_SOUND_DB)


func _update_motor(delta: float) -> void:
	if not is_instance_valid(flywheel) or mode == &"paused":
		return
	if coast_remaining > 0.0:
		coast_remaining = maxf(0.0, coast_remaining - delta)
		motor_speed = pow(coast_remaining / COAST_SECONDS, 1.5)
		motor_audio.pitch_scale = lerpf(0.48, 1.0, motor_speed)
		motor_audio.volume_db = lerpf(-52, -14, sqrt(motor_speed))
		if coast_remaining == 0.0:
			motor_audio.stop()
			if not _warning_sent():
				_queue_gauge_line("D30")
	flywheel.advance(delta, motor_speed)


func _local_response_ready() -> bool:
	return _flag("incident_valve_two_open") and _flag("incident_valve_four_open") and _flag("incident_drive_stopped")


func _warning_sent() -> bool:
	return _flag("incident_bridge_warning_sent") or _flag("incident_complete")


func _send_bridge_warning() -> void:
	if mode != &"bridge" or not _local_response_ready() or _warning_sent():
		return
	state.flags["incident_bridge_warning_sent"] = true
	observation.show_response(-1)
	return_window.queue_redraw()
	_play_effect(LEVER_SOUND, MACHINE_SOUND_DB)
	if pending_gauge_line == "D30":
		pending_gauge_line = ""
	_say("D31")
	state.save_checkpoint(scene_file_path)


func _confirm_tilt_observation() -> void:
	if mode != &"window" or _flag("incident_tilt_observed") or not state.transition_castle_pose(&"tilted"):
		return
	state.flags["incident_tilt_started"] = true
	state.flags["incident_tilt_observed"] = true
	_say("D32")
	state.save_checkpoint(scene_file_path)


func _remembered_over_red() -> bool:
	return _flag("incident_over_red_seen") or _flag("line_D28")


func _incident_facts() -> PackedStringArray:
	var previous := "Last night\nAuxiliary load below red. Home confirmed." if _flag("machine_baseline_recorded") else "Last night\nNo evening reading in the notebook."
	var morning := "This morning\nAuxiliary load over red. Home unconfirmed."
	if not _remembered_over_red():
		morning = "This morning\nNo reading taken before isolation.\nHome unconfirmed after the stop."
	return PackedStringArray([
		previous,
		morning,
		"At the duty station\nReturn held. Feed isolated. Supply stopped.\nBridge warning sent.",
		"The fixed tower stayed upright.\nThe wing stopped about 12° off level.\nThe bridge did not line up.",
	])


func _open_incident_record() -> void:
	if not _flag("incident_tilt_observed") or _flag("incident_complete"):
		return
	_set_mode(&"incident-record")
	_play_effect(PAGE_SOUND, -14.0)
	observation.show_incident_record(_flag("machine_baseline_recorded"), _remembered_over_red())
	_queue_gauge_line("D33")


func _save_incident_record() -> void:
	if mode != &"incident-record" or not _flag("incident_tilt_observed") or _flag("incident_complete"):
		return
	var body := "\n\n".join(_incident_facts())
	body += "\n\nThe Castle has its own ring drive. I do not yet know whether these failures share a cause."
	state.add_note_once(&"castle-alarm", "Remote tilt observed", body)
	state.flags["incident_complete"] = true
	observation.mark_record_saved()
	_play_effect(PENCIL_SOUND, -10.0)
	state.save_checkpoint(scene_file_path)


func _on_exit_requested(destination_scene: String, spawn_tag: String) -> void:
	state.flags["returned_from_machine_room"] = true
	var destination := HALL_SCENE if destination_scene.is_empty() else destination_scene
	if destination == HALL_SCENE and _flag("machine_baseline_recorded") and not _flag("dawn_reached"):
		state.flags["hall_rain_heavy"] = true
	state.travel_to(destination, StringName(spawn_tag))
