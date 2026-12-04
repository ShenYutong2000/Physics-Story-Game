extends CanvasLayer
## Normal equipment is inspected without sending mechanism commands.

const Type := preload("res://scripts/prologue_typography.gd")

signal dismissed
signal operation_requested
signal viewed_route
signal response_requested(part: int)
signal bridge_warning_requested
signal tilt_observed
signal notes_requested
signal incident_record_requested

const ROUTE := preload("res://prologue-asset-pack-v1/props/machine-route-diagram.png")
const LEVERS := preload("res://prologue-asset-pack-v1/godot/frames/lever-states.tres")
const STOP := preload("res://prologue-asset-pack-v1/godot/frames/stop-switch-states.tres")
const CASTLE_LANDSCAPE := preload("res://prologue-asset-pack-v1/far/05-service-road-far.png")
const BridgeSpan := preload("res://scripts/castle_bridge_span.gd")
const NotebookPage := preload("res://scripts/incident_arrival_page.gd")
const PARTS := [Rect2(130, 180, 150, 260), Rect2(310, 180, 150, 260), Rect2(490, 180, 150, 260), Rect2(670, 180, 150, 260), Rect2(440, 490, 190, 190)]
const SEND_WARNING := Rect2(552, 512, 568, 76)
const WINDOW_NOTES := Rect2(1110, 15, 490, 52)
const SAVE_RECORD := NotebookPage.SAVE_RECORD

var screen: Control
var drawing: Node2D
var return_hint: Label
var incident_page := NotebookPage.new()
var selection: Label
var instructions: Label
var kind: StringName
const NAMES := ["LAMP TEST", "AUTO RETURN PERMIT", "BELL TEST", "CASTLE AUX FEED", "ARCHIVE LOCAL STOP"]
const GUIDE := ["Check the panel lamps.", "HOLD stops new return attempts.", "Check the alarm bell.", "ISOLATE cuts return-control power.", "Stops the Archive supply unit."]

var selected := 0
var pan := Vector2(-160, 0)
var dragging := false
var transitioning := false
var tween: Tween
var feedback_part := -1
var feedback_strength := 0.0
var bridge_ready := false
var live_load := -0.72
var window_air := 0.0
var window_pan := 1.0
var wing_angle := 0.0
var watching_tilt := false
var window_motion: Tween
var settings: Node
@onready var story := get_node("/root/PrologueState")


func _ready() -> void:
	name = "MachineObservation"
	layer = 31
	settings = get_node("/root/GameSettings")
	screen = Control.new()
	screen.size = Vector2(1672, 941)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	drawing = Node2D.new()
	drawing.draw.connect(_draw_view)
	screen.add_child(drawing)
	screen.add_child(incident_page)
	incident_page.hide()
	return_hint = _label(Rect2(44, 28, 300, 44), "Esc  Return", Type.RETURN_SIZE, Color.WHITE)
	selection = _label(Rect2(110, 705, 760, 44), "", Type.ACTION_SIZE, Color.WHITE)
	instructions = _label(Rect2(110, 760, 1450, 44), "", Type.ACTION_SIZE, Color.WHITE)
	screen.visible = false


func _label(rect: Rect2, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = text
	Type.control(label, font_size, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(label)
	return label


func open_view(view_kind: StringName, initial_part: int = 0) -> void:
	_stop_tween()
	kind = view_kind
	drawing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if kind == &"window" else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	selected = initial_part
	pan = Vector2(-160, 0)
	dragging = false
	_refresh()
	screen.visible = true
	screen.modulate.a = 0
	transitioning = true
	tween = create_tween()
	tween.tween_property(screen, "modulate:a", 1.0, 0.24).set_delay(0.16)
	tween.tween_callback(func() -> void:
		transitioning = false
		if kind == &"route":
			viewed_route.emit()
	)


func open_castle_window(animate_tilt: bool) -> void:
	open_view(&"window")
	wing_angle = story.castle_pose_angle_radians()
	window_pan = 0.0 if animate_tilt else 1.0
	watching_tilt = animate_tilt
	drawing.queue_redraw()
	if not animate_tilt:
		return
	window_motion = create_tween()
	window_motion.tween_interval(0.48)
	window_motion.tween_method(_set_window_pan, 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	var tilted: float = story.castle_pose_angle_radians(&"tilted")
	window_motion.parallel().tween_method(_set_wing_angle, wing_angle, tilted, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	window_motion.tween_interval(0.42)
	window_motion.tween_callback(func() -> void:
		watching_tilt = false
		tilt_observed.emit()
		drawing.queue_redraw()
	)


func _set_window_pan(value: float) -> void:
	window_pan = value
	drawing.queue_redraw()


func _set_wing_angle(value: float) -> void:
	wing_angle = value
	drawing.queue_redraw()


func show_incident_record(has_evening: bool, over_red: bool) -> void:
	incident_page.show_incident(has_evening, over_red)
	open_view(&"incident-record")


func mark_record_saved() -> void:
	incident_page.mark_saved()


func close_view() -> void:
	_stop_tween()
	dragging = false
	transitioning = true
	tween = create_tween()
	tween.tween_property(screen, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		screen.visible = false
		transitioning = false
		dismissed.emit()
	)


func _stop_tween() -> void:
	if tween != null and tween.is_running():
		tween.kill()
	if window_motion != null and window_motion.is_running():
		window_motion.kill()
	watching_tilt = false


func handle_event(event: InputEvent) -> bool:
	if transitioning:
		return false
	if kind == &"window":
		if story.flags.get("incident_tilt_observed", false) and not story.flags.get("incident_complete", false) and (
			event.is_action_pressed("interact") or _clicked(event, WINDOW_NOTES)
		):
			notes_requested.emit()
			return true
		return false
	if kind == &"incident-record":
		if event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue") or _clicked(event, SAVE_RECORD):
			incident_record_requested.emit()
			return true
		return false
	if kind == &"bridge":
		if event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue") or (
			event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and SEND_WARNING.has_point(event.position)
		):
			bridge_warning_requested.emit()
			return true
		return false
	if kind == &"route":
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			return true
		if event is InputEventMouseMotion and dragging:
			_move_map(event.relative)
			return true
	else:
		if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
			selected = posmod(selected + (-1 if event.is_action_pressed("move_left") else 1), 5)
			_refresh()
			return true
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for index in PARTS.size():
				if PARTS[index].has_point(event.position):
					selected = index
					_refresh()
					if kind == &"response":
						response_requested.emit(selected)
					return true
		if event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue"):
			if kind == &"response":
				response_requested.emit(selected)
			elif not story.flags.get("machine_incident_active", false):
				operation_requested.emit()
			return true
	return false


func _clicked(event: InputEvent, bounds: Rect2) -> bool:
	return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and bounds.has_point(event.position)


func _process(delta: float) -> void:
	if screen.visible and kind == &"window":
		var frame := floori(window_air * 12)
		window_air += delta
		if floori(window_air * 12) != frame:
			drawing.queue_redraw()
	if screen.visible and not transitioning and kind == &"route":
		var direction := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
		if direction != Vector2.ZERO:
			_move_map(-direction * delta * 310)
	if feedback_strength > 0.0:
		feedback_strength = move_toward(feedback_strength, 0.0, delta * 3.8)
		drawing.queue_redraw()


func show_response(part: int) -> void:
	feedback_part = part
	feedback_strength = 1.0
	_refresh()


func set_live_load(angle: float) -> void:
	if not is_equal_approx(angle, live_load):
		live_load = angle
		drawing.queue_redraw()


func _move_map(movement: Vector2) -> void:
	pan = (pan + movement).clamp(Vector2(-328, -100), Vector2(0, 100))
	drawing.queue_redraw()


func _refresh() -> void:
	incident_page.visible = kind == &"incident-record"
	return_hint.visible = not incident_page.visible
	selection.text = NAMES[selected] + " · " + GUIDE[selected]
	selection.visible = kind in [&"controls", &"response"]
	instructions.text = "← / →  Select     ·     %s / ENTER  Try operation" % settings.key_label("interact") if kind == &"controls" else "ARROW KEYS / DRAG  Follow the lines"
	if kind == &"controls" and story.flags.get("machine_incident_active", false):
		instructions.text = "← / → / CLICK  Read a fitting     ·     ESC  Return to the working controls"
	if kind == &"response":
		instructions.text = "← / →  Select     ·     %s / ENTER / CLICK  Operate     ·     TAB  Read guide" % settings.key_label("interact")
	instructions.visible = kind not in [&"window", &"bridge", &"incident-record"]
	drawing.queue_redraw()


func _draw_view() -> void:
	drawing.draw_rect(Rect2(0, 0, 1672, 941), Color("30373b"))
	if kind == &"window":
		_draw_window()
		return
	if kind == &"route":
		drawing.draw_set_transform(pan)
		_draw_route()
		drawing.draw_set_transform(Vector2.ZERO)
		return
	if kind == &"bridge":
		_draw_bridge_notice()
		return
	if kind == &"incident-record":
		return
	drawing.draw_rect(Rect2(90, 130, 780, 550), Color("424448"))
	for index in 4:
		var down: bool = (index == 1 and story.flags.get("incident_valve_two_open", false)) or (index == 3 and story.flags.get("incident_valve_four_open", false))
		drawing.draw_texture_rect(LEVERS.get_frame_texture(&"default", int(down)), _response_rect(index), false)
		_text(PARTS[index].position + Vector2(60, -15), str(index + 1), 33, Color("ead4a3"))
		if down:
			_text(PARTS[index].position + Vector2(22, 290), "HOLD" if index == 1 else "ISOLATED", 22, Color("ead4a3"))
	var stopped: bool = story.flags.get("incident_drive_stopped", false)
	drawing.draw_texture_rect(STOP.get_frame_texture(&"default", int(stopped)), _response_rect(4), false)
	_text(Vector2(130, 585), "ARCHIVE SUPPLY", 24, Color("ead4a3"))
	if stopped:
		_text(Vector2(130, 620), "STOPPED", 21, Color("ead4a3"))
	if kind == &"response":
		_draw_aux_load()
	drawing.draw_rect(PARTS[selected].grow(10), Color("e8c47d"), false, 3)
	drawing.draw_rect(Rect2(950, 110, 620, 595), Color("e6cba3"))
	drawing.draw_rect(Rect2(950, 110, 620, 22), Color("943d39"))
	_text(Vector2(980, 173), "CASTLE RETURN CONTROLS", 29)
	for index in 5:
		var at := Vector2(980, 222 + index * 67)
		if index == selected:
			drawing.draw_rect(Rect2(at - Vector2(8, 26), Vector2(560, 60)), Color("d7b97f"))
		_text(at, ("%d · " % (index + 1) if index < 4 else "") + NAMES[index], 22)
		_text(at + Vector2(0, 27), GUIDE[index], 21)
	_text(Vector2(980, 575), "IF LOAD IS OVER RED AND HOME IS UNCONFIRMED", 19, Color("943d39"))
	_text(Vector2(980, 610), "Hold return. Isolate feed. Stop supply.", 21)
	_text(Vector2(980, 642), "Keep clear of the Castle service bridge.", 21)
	_text(Vector2(980, 674), "Stop the supply first if needed.", 21)


func _response_rect(index: int) -> Rect2:
	var part: Rect2 = PARTS[index]
	if kind == &"response" and index == feedback_part:
		part.position.y += sin(feedback_strength * PI) * 7.0
	return part


func _draw_aux_load() -> void:
	var pivot := Vector2(719, 610)
	drawing.draw_arc(pivot, 64, -PI, 0, 36, Color("e6cba3"), 3, true)
	drawing.draw_arc(pivot, 64, -0.99, 0, 18, Color("cc6d58"), 5, true)
	drawing.draw_line(pivot, pivot + Vector2.from_angle(live_load) * 59, Color("f3deb4"), 4, true)
	drawing.draw_circle(pivot, 5, Color("e8c991"))
	_text(Vector2(667, 649), "AUX LOAD", 20, Color("ead4a3"))


func _draw_bridge_notice() -> void:
	var sent: bool = story.flags.get("incident_bridge_warning_sent", false) or story.flags.get("incident_complete", false)
	var panel := Rect2(480, 258, 712, 402)
	drawing.draw_rect(panel.grow(13), Color("312933"))
	drawing.draw_rect(panel.grow(8), Color("9f754e"))
	drawing.draw_rect(panel, Color("dfc39b"))
	drawing.draw_rect(Rect2(480, 258, 712, 16), Color("943d39"))
	for screw in [Vector2(487, 284), Vector2(1185, 284), Vector2(487, 653), Vector2(1185, 653)]:
		drawing.draw_circle(screw, 5, Color("71523b"), true, -1.0, true)
	_text(Vector2(552, 340), "CASTLE SERVICE BRIDGE", 34)
	_text(Vector2(552, 407), "KEEP CLEAR · HOME UNCONFIRMED", 25, Color("943d39"))
	drawing.draw_rect(SEND_WARNING.grow(3), Color("9f754e"))
	drawing.draw_rect(SEND_WARNING, Color("653f3b") if sent else Color("3c3540"))
	var action := "WARNING SENT"
	if not sent:
		action = "%s / ENTER / CLICK   SEND WARNING" % settings.key_label("interact") if bridge_ready else "SECURE THE LOCAL CONTROLS FIRST"
	_control_text(SEND_WARNING, action)
	var lamp := Vector2(1084, 404)
	drawing.draw_circle(lamp, 13, Color("98704a"), true, -1.0, true)
	drawing.draw_circle(lamp, 9, Color("ef9f65") if sent else Color("6b4547"), true, -1.0, true)


func _draw_window() -> void:
	# Frame the same fixed tower and movable wing used by the service road.
	var frame := Rect2(88, 86, 1496, 746)
	var start := Rect2(560, 0, 1112, 554)
	var end := Rect2(749, 0, 923, 460)
	var source := Rect2(start.position.lerp(end.position, window_pan), start.size.lerp(end.size, window_pan))
	var dawn: bool = story.weather_phase() == &"dawn"
	if not dawn:
		source = Rect2(570, 0, 1102, 550)
	drawing.draw_rect(frame.grow(20), Color("262839"))
	var tint := Color.WHITE if dawn else Color("b6bddc")
	drawing.draw_texture_rect_region(CASTLE_LANDSCAPE, frame, source, tint)
	# Use the exact crop on both axes so the moving parts stay registered
	# with the fixed rail even while the observation camera zooms.
	var zoom := frame.size / source.size
	var projection := Transform2D(Vector2.RIGHT * zoom, Vector2.DOWN * zoom, frame.position - source.position * zoom)
	drawing.draw_set_transform_matrix(projection)
	BridgeSpan.draw_fixed(drawing, tint)
	BridgeSpan.draw_steam(drawing, wing_angle, window_air, tint)
	drawing.draw_set_transform_matrix(projection * BridgeSpan.pose(wing_angle))
	BridgeSpan.draw_carriage(drawing, wing_angle, tint)
	var art := Rect2(BridgeSpan.ART_OFFSET * BridgeSpan.WING_SCALE, BridgeSpan.WING.get_size() * BridgeSpan.WING_SCALE)
	drawing.draw_texture_rect(BridgeSpan.WING, art, false, tint * BridgeSpan.DISTANCE_TINT)
	drawing.draw_set_transform(Vector2.ZERO)
	drawing.draw_rect(frame.grow(6), Color("736050"), false, 12)
	drawing.draw_rect(Rect2(68, 802, 1536, 44), Color("262839"))
	if story.flags.get("incident_tilt_observed", false) and not story.flags.get("incident_complete", false):
		drawing.draw_rect(WINDOW_NOTES, Color("3c3540"))
		_control_text(WINDOW_NOTES, "%s / Click  Open incident notes" % settings.key_label("interact"))


func _control_text(bounds: Rect2, words: String) -> void:
	var size := Type.fit(Type.CONTROLS, words, bounds.size.x - 36.0, Type.ACTION_SIZE)
	var at := bounds.position + Vector2(18.0, bounds.size.y * 0.5 + size * 0.32)
	drawing.draw_string(Type.CONTROLS, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)


func _text(at: Vector2, text: String, font_size: int, color := Color("3c3540"), width := 0.0) -> void:
	var font := Type.ENGRAVING if text == text.to_upper() and not "→" in text else Type.CONTROLS
	if width > 0.0:
		font_size = Type.fit(font, text, width, font_size)
	drawing.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _route_box(at: Vector2, size: Vector2, title: String) -> void:
	drawing.draw_rect(Rect2(at, size), Color("ddc399"))
	drawing.draw_rect(Rect2(at, size), Color("80613e"), false, 3)
	_text(at + Vector2(12, 32), title, 22, Color("3c3540"), size.x - 24.0)


func _route_arrow(start: Vector2, finish: Vector2, color: Color, width: float = 3.0) -> void:
	drawing.draw_line(start, finish, color, width, true)
	var back := (start - finish).normalized()
	drawing.draw_line(finish, finish + back.rotated(0.5) * 15, color, width, true)
	drawing.draw_line(finish, finish + back.rotated(-0.5) * 15, color, width, true)


func _draw_route() -> void:
	# Retain the original frame and building silhouettes, replace its ambiguous wire.
	drawing.draw_texture_rect(ROUTE, Rect2(0, -120, 2000, 1000), false)
	drawing.draw_rect(Rect2(225, 90, 1545, 600), Color("e6cfa6"))
	drawing.draw_texture_rect_region(ROUTE, Rect2(260, 95, 125, 105), Rect2(210, 300, 370, 340))
	drawing.draw_texture_rect_region(ROUTE, Rect2(1510, 95, 150, 100), Rect2(870, 260, 470, 450))
	_text(Vector2(400, 165), "GRAND ARCHIVE", 27)
	_text(Vector2(1170, 165), "OBSERVATORY CASTLE", 25, Color("3c3540"), 325.0)
	_route_box(Vector2(260, 240), Vector2(365, 80), "AUX LOAD METER / HOME STATUS")
	_route_box(Vector2(260, 355), Vector2(365, 60), "2 · AUTO RETURN PERMIT")
	_route_box(Vector2(260, 445), Vector2(365, 60), "SUPPLY → 4 · AUX FEED")
	_text(Vector2(275, 548), "ARCHIVE LOCAL STOP", 21)
	_route_box(Vector2(1240, 335), Vector2(440, 90), "RETURN CONTROL BOX")
	_route_box(Vector2(1240, 470), Vector2(440, 70), "LOCAL POWER → RING DRIVE")
	_route_arrow(Vector2(625, 382), Vector2(1240, 382), Color("6a5845"))
	_text(Vector2(710, 368), "AUTO RETURN PERMIT", 21)
	_route_arrow(Vector2(625, 475), Vector2(1175, 475), Color("976735"), 5)
	drawing.draw_line(Vector2(625, 485), Vector2(1175, 485), Color("976735"), 3)
	_route_arrow(Vector2(1175, 475), Vector2(1240, 405), Color("976735"), 4)
	_text(Vector2(760, 455), "CASTLE AUX FEED", 21)
	drawing.draw_dashed_line(Vector2(1450, 285), Vector2(625, 285), Color("466e78"), 4, 12)
	_route_arrow(Vector2(660, 285), Vector2(625, 285), Color("466e78"))
	_text(Vector2(760, 267), "HOME STATUS · CASTLE-POWERED", 21)
	_text(Vector2(1300, 315), "HOME POSITION CONTACT", 20)
	_route_arrow(Vector2(1450, 335), Vector2(1450, 290), Color("466e78"))
	_route_arrow(Vector2(1450, 425), Vector2(1450, 470), Color("6a5845"))
	_text(Vector2(300, 620), "Read load. Confirm home. Record both.", 23)
	_text(Vector2(740, 560), "→ SUPPLY / PERMIT     - - ← STATUS", 20)
	for index in 2:
		var x := 1110.0 + index * 315.0
		_text(Vector2(x, 580), "HOME CONFIRMED" if index == 0 else "HOME UNCONFIRMED", 20)
		drawing.draw_rect(Rect2(x, 595, 35, 60), Color("655f62"))
		drawing.draw_line(Vector2(x + 35, 620), Vector2(x + 100, 620), Color("80613e"), 6)
		var wing := Vector2(x + 165, 620 if index == 0 else 629)
		drawing.draw_circle(wing, 34, Color("a68754"), false, 4)
		drawing.draw_line(wing - Vector2(67, 0).rotated(0 if index == 0 else 0.21), wing + Vector2(67, 0).rotated(0 if index == 0 else 0.21), Color("655f62"), 18)
		_text(Vector2(x, 684), "BRIDGE ALIGNED / LOCKED" if index == 0 else "BRIDGE MISALIGNED · KEEP CLEAR", 16, Color("3c3540"), 303.0)
