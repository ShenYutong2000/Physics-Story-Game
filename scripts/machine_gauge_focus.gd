extends CanvasLayer
## A fixed dial and a matching notebook arc share one normalized scale.

const Type := preload("res://scripts/prologue_typography.gd")

signal record_requested
signal dismissed
signal comparison_revealed

const OLD_POS := (PI - 1.5) / PI
const CURRENT_POS := (PI - 1.22) / PI
const TOLERANCE := 0.06
const PAGE_CENTER := Vector2(1350, 572)
const PAGE_RADIUS := 177.0
const RECORD_RECT := Rect2(1148, 640, 404, 68)
const NIGHT_DIAL_CENTER := Vector2(479, 514)
const PENCIL_TIP := Vector2(150, 310)
const NIGHT_READING := preload("res://prologue-asset-pack-v1/props/machine-night-reading.png")
const PENCIL_HAND := preload("res://prologue-asset-pack-v1/props/kath-reading-pencil.png")
const FACE := preload("res://prologue-asset-pack-v1/props/gauge-face.png")
const BOOK := preload("res://prologue-asset-pack-v1/props/hall-notebook-front.png")
const RED_START := -0.99
const GRAPHITE := Color("443025")

var screen: Control
var drawing: Node2D
var record_label: Label
var instruction_label: Label
var marker := OLD_POS
var recorded := false
var transitioning := false
var dragging := false
var held_direction := 0.0
var held_seconds := 0.0
var tween: Tween
var comparing := false
var has_baseline := false
var live_angle := -0.72
var supply_stopped := false
var notebook_arrival := 1.0
var comparison_motion: Tween
var home_plate: Label
var dial_title: Label
var recorded_label: Label


func _ready() -> void:
	name = "MachineGaugeFocus"
	layer = 31
	screen = Control.new()
	screen.size = Vector2(1672, 941)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	drawing = Node2D.new()
	drawing.draw.connect(_draw_view)
	screen.add_child(drawing)
	var return_label := _label(Rect2(44, 28, 230, 44), "Esc  Return", Type.RETURN_SIZE, Color.WHITE)
	Type.control(return_label, Type.RETURN_SIZE)
	home_plate = _label(Rect2(240, 62, 500, 91), "HOME CONFIRMED", 45, Color("35221a"))
	dial_title = _label(Rect2(249, 615, 460, 55), "CASTLE AUXILIARY LOAD", 27, GRAPHITE)
	for label in [home_plate, dial_title]:
		label.add_theme_font_override("font", Type.ENGRAVING)
		label.add_theme_font_size_override("font_size", Type.fit(Type.ENGRAVING, label.text, label.size.x, label.get_theme_font_size("font_size")))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	record_label = _label(RECORD_RECT, "Record reading  ·  ENTER", 25, GRAPHITE)
	record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	instruction_label = _label(Rect2(1190, 723, 360, 35), "← / →  Move pencil  ·  Drag", 19, GRAPHITE)
	instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Type.control(record_label, Type.ACTION_SIZE, GRAPHITE)
	Type.control(instruction_label, Type.fit(Type.CONTROLS, instruction_label.text, instruction_label.size.x, Type.ACTION_SIZE), GRAPHITE)
	recorded_label = _label(Rect2(1168, 633, 330, 80), "Recorded  ✓", 49, GRAPHITE)
	recorded_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recorded_label.add_theme_font_override("font", Type.HANDWRITING)
	recorded_label.rotation = -0.075
	screen.visible = false


func _label(rect: Rect2, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(label)
	return label


func open_view(done: bool, saved_marker: float) -> void:
	comparing = false
	_open(done, saved_marker)


func open_comparison(saved: bool, saved_marker: float, angle: float, stopped: bool, animate_notebook: bool) -> void:
	comparing = true
	has_baseline = saved
	live_angle = angle
	supply_stopped = stopped
	notebook_arrival = 0.0 if animate_notebook else 1.0
	_open(true, saved_marker)


func update_live_angle(angle: float) -> void:
	if comparing and screen.visible and not is_equal_approx(angle, live_angle):
		live_angle = angle
		drawing.queue_redraw()


func _open(done: bool, saved_marker: float) -> void:
	_stop_tween()
	recorded = done
	marker = saved_marker if done else OLD_POS
	dragging = false
	held_direction = 0
	home_plate.visible = not comparing
	dial_title.visible = not comparing
	_refresh_night_labels()
	screen.visible = true
	screen.modulate.a = 0
	transitioning = true
	drawing.queue_redraw()
	tween = create_tween()
	tween.tween_property(screen, "modulate:a", 1.0, 0.24).set_delay(0.16)
	tween.tween_callback(_finish_opening)


func _finish_opening() -> void:
	transitioning = false
	if not comparing:
		return
	if notebook_arrival >= 1.0:
		comparison_revealed.emit()
		return
	comparison_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	comparison_motion.tween_method(_move_notebook, 0.0, 1.0, 0.42)
	comparison_motion.tween_callback(func() -> void: comparison_revealed.emit())


func _move_notebook(progress: float) -> void:
	notebook_arrival = progress
	drawing.queue_redraw()


func close_view() -> void:
	_stop_tween()
	dragging = false
	held_direction = 0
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
	if comparison_motion != null and comparison_motion.is_running():
		comparison_motion.kill()


func _process(delta: float) -> void:
	if screen.visible and not transitioning and not recorded and held_direction != 0:
		var previous_repeat := maxf(0.0, held_seconds - 0.18)
		held_seconds += delta
		var repeat_seconds := maxf(0.0, held_seconds - 0.18) - previous_repeat
		set_marker(marker + held_direction * repeat_seconds * 0.25)


func set_marker(value: float) -> void:
	marker = clampf(value, 0, 1)
	drawing.queue_redraw()


func set_recorded() -> void:
	recorded = true
	held_direction = 0
	dragging = false
	_refresh_night_labels()
	drawing.queue_redraw()


func _refresh_night_labels() -> void:
	record_label.visible = not comparing and not recorded
	instruction_label.visible = record_label.visible
	recorded_label.visible = not comparing and recorded


func handle_event(event: InputEvent) -> bool:
	if transitioning:
		return false
	if event.is_action_released("move_left") or event.is_action_released("move_right"):
		held_direction = 0
		return true
	if recorded:
		return false
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		held_direction = -1.0 if event.is_action_pressed("move_left") else 1.0
		held_seconds = 0.0
		set_marker(marker + held_direction * 0.01)
		return true
	if event.is_action_pressed("advance_dialogue"):
		record_requested.emit()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			dragging = false
			return true
		if RECORD_RECT.has_point(event.position):
			record_requested.emit()
			return true
		if event.position.y <= PAGE_CENTER.y + 30 and absf(event.position.distance_to(PAGE_CENTER) - PAGE_RADIUS) < 48:
			dragging = true
			_drag_marker(event.position)
			return true
	if event is InputEventMouseMotion and dragging:
		_drag_marker(event.position)
		return true
	return false


func _drag_marker(point: Vector2) -> void:
	var offset := point - PAGE_CENTER
	var angle := atan2(minf(offset.y, 0.0), offset.x)
	set_marker((angle + PI) / PI)


func _ray(center: Vector2, radius: float, value: float, color: Color, width: float, inner: float = 0.0) -> void:
	var direction := Vector2.from_angle(lerpf(-PI, 0, value))
	drawing.draw_line(center + direction * inner, center + direction * radius, color, width, true)


func _draw_view() -> void:
	if not comparing:
		_draw_night_reading()
		return
	drawing.draw_rect(Rect2(0, 0, 1672, 941), Color("30373b"))
	for x in [20, 500, 1000, 1650]:
		drawing.draw_line(Vector2(x, 0), Vector2(x, 941), Color("20272b"), 7)
		for y in [32, 900]:
			drawing.draw_circle(Vector2(x + 13, y), 7, Color("9c8458"))
	_draw_comparison()


func _draw_night_reading() -> void:
	var backdrop_left := Rect2(0, 0, 794, 941)
	var backdrop_top := Rect2(794, 0, 878, 272)
	drawing.draw_texture_rect_region(NIGHT_READING, backdrop_left, backdrop_left)
	drawing.draw_texture_rect_region(NIGHT_READING, backdrop_top, backdrop_top)
	drawing.draw_rect(Rect2(794, 272, 878, 607), Color("243249"))
	drawing.draw_texture_rect_region(NIGHT_READING, Rect2(794, 879, 878, 62), Rect2(236, 879, 500, 62))
	drawing.draw_texture_rect(BOOK, Rect2(665, 242, 1010, 660), false)
	var needle := Vector2.from_angle(lerpf(-PI, 0, CURRENT_POS))
	var side := needle.orthogonal()
	var stem := NIGHT_DIAL_CENTER + needle * 35.0
	var tip := NIGHT_DIAL_CENTER + needle * 222.0
	var outline := PackedVector2Array([stem - side * 13.0, tip, stem + side * 13.0])
	drawing.draw_colored_polygon(outline, Color("302018"))
	drawing.draw_polyline(outline, Color("302018"), 1.5, true)
	drawing.draw_line(stem - side * 6.0, tip - needle * 24.0, Color("a67750"), 4, true)

	drawing.draw_arc(PAGE_CENTER, PAGE_RADIUS, -PI, 0, 64, GRAPHITE, 3, true)
	for index in 7:
		_ray(PAGE_CENTER, PAGE_RADIUS + 12, index / 6.0, GRAPHITE, 3, PAGE_RADIUS - 12)
	_ray(PAGE_CENTER, PAGE_RADIUS + 25, OLD_POS, Color("ae9a7f"), 8, PAGE_RADIUS - 15)
	if recorded or not is_equal_approx(marker, OLD_POS):
		_ray(PAGE_CENTER, PAGE_RADIUS + 25, marker, GRAPHITE, 8, PAGE_RADIUS - 15)
	if not recorded:
		var point := PAGE_CENTER + Vector2.from_angle(lerpf(-PI, 0, marker)) * PAGE_RADIUS
		# Pivot on the pencil tip and keep the trailing sleeve beyond the frame.
		var wrist_angle := lerpf(-0.61, 0.06, smoothstep(0.12, 0.92, marker))
		drawing.draw_set_transform(point, wrist_angle, Vector2.ONE * lerpf(0.46, 0.27, marker))
		drawing.draw_texture(PENCIL_HAND, -PENCIL_TIP)
		drawing.draw_set_transform(Vector2.ZERO)


func _draw_comparison() -> void:
	var dial_center := Vector2(505, 340)
	var live := clampf((live_angle + PI) / PI, 0.0, 1.0)
	drawing.draw_texture_rect(FACE, Rect2(95, 16, 820, 662), false)
	_ray(dial_center, 203, live, Color("332b35"), 7)
	drawing.draw_circle(dial_center, 12, Color("b48c48"))
	_text(Vector2(284, 700), "CASTLE AUXILIARY LOAD", 29, Color("ead5ac"))
	var reading := "Over red" if live_angle > RED_START else "Below red"
	if supply_stopped:
		reading = "Archive supply stopped"
	_text(Vector2(284, 737), "Now  ·  " + reading, 23, Color("ead5ac"))

	var frame := Rect2(897, 100, 485, 154)
	drawing.draw_rect(frame, Color("976e44"))
	drawing.draw_rect(frame.grow(-5), Color("282934"))
	drawing.draw_circle(Vector2(930, 213), 10, Color("d87951"))
	_text(Vector2(926, 156), "CASTLE HOME STATUS", 24, Color("ead5ac"))
	_text(Vector2(956, 222), "UNCONFIRMED", 34, Color("ffc092"))

	# The saved arc settles beside the live dial like a notebook placed on the desk.
	var offset := Vector2(104, 92) * (1.0 - notebook_arrival)
	drawing.draw_set_transform(offset, 0.045 * (1.0 - notebook_arrival))
	drawing.draw_texture_rect(BOOK, Rect2(675, 282, 920, 548), false)
	drawing.draw_colored_polygon(PackedVector2Array([Vector2(1151, 432), Vector2(1433, 428), Vector2(1450, 687), Vector2(1151, 704)]), Color("ead4ad"))
	drawing.draw_rect(Rect2(1127, 430, 11, 84), Color("468783"))
	_text(Vector2(924, 455), "Evening round", 21, Color("76695b"))
	drawing.draw_line(Vector2(912, 473), Vector2(1086, 483), Color("c8ad82"), 1, true)
	_text(Vector2(1161, 469), "Last night", 26, Color("493b32"))
	_text(Vector2(1161, 503), "HOME CONFIRMED" if has_baseline else "No evening reading", 19, Color("493b32"))
	if has_baseline:
		var center := Vector2(1294, 668)
		drawing.draw_arc(center, 108, -PI, 0, 60, Color("7a7268"), 2, true)
		for index in 13:
			_ray(center, 114, index / 12.0, Color("766959"), 2, 103)
		drawing.draw_arc(center, 108, RED_START, 0, 16, Color("9d5148"), 3, true)
		_ray(center, 110, marker, Color("493b32"), 4, 85)
	drawing.draw_set_transform(Vector2.ZERO)


func _text(at: Vector2, value: String, size: int, color: Color) -> void:
	drawing.draw_string(Type.ENGRAVING if value == value.to_upper() else Type.HANDWRITING, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
