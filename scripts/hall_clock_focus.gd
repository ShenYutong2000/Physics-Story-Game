extends Control
## The cover, winding train and optional observation share one physical clock.

signal winding_changed(held: bool)
signal turned(amount: float)
signal blocked
signal maintenance_attempt
signal cover_released
signal observation_finished

const ART := "res://prologue-asset-pack-v1/hall-closeups-v2/"
const Works := preload("res://scripts/hall_clock_works.gd")
const OVERVIEW_SCALE := 0.77
const OVERVIEW_AT := Vector2(620, -26)
const DETAIL_SCALE := 1.45
const DETAIL_AT := Vector2(315, -488)
const OPEN_ANGLE := 2.04
const REST_HAND := Vector2(80, 48)

var world: Node2D
var works := Works.new()
var timebase: Node2D
var figure: Sprite2D
var phase := &"overview"
var progress := 0.0
var completed := false
var held := false
var dragging := false
var busy := false
var ready_to_use := false
var _move: Tween
var _spring_back: Tween
var _release := REST_HAND
var _reach_seconds := 0.0
var _hand_at := Vector2.ZERO
var _ray := Vector2.ZERO
var _backlash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1672, 941)
	var background := ColorRect.new()
	background.size = size
	background.color = Color("111322")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	world = Node2D.new()
	add_child(world)
	var body := Sprite2D.new()
	body.texture = preload(ART + "hall-clock-states.png")
	body.region_enabled = true
	body.region_rect = Rect2(0, 0, 599, 1312)
	body.centered = false
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://scripts/hall_clock_face.gdshader")
	body.material = shader
	world.add_child(body)
	world.add_child(works)
	figure = Sprite2D.new()
	figure.texture = preload("res://prologue-asset-pack-v1/characters/kath-climb.png")
	figure.region_enabled = true
	figure.region_rect = Rect2(41, 80, 414, 737)
	figure.centered = false
	figure.offset = -Vector2(396, 169)
	figure.rotation = 0.1
	figure.modulate = Color(0.90, 0.88, 0.94)
	add_child(figure)
	visible = false


func open_view(done: bool, amount: float) -> void:
	stop()
	completed = done
	progress = amount
	phase = &"overview"
	world.position = OVERVIEW_AT
	world.scale = Vector2.ONE * OVERVIEW_SCALE
	works.lid_angle = 0.0
	works.play = 0.0
	figure.hide()
	_release = REST_HAND
	modulate.a = 0
	world.modulate.a = 0
	show()
	_move = create_tween()
	# Finish the reach in the hall. Conceal the small clock before revealing
	# the larger one so a second pendulum never passes through Kath.
	_move.tween_interval(0.23)
	_move.tween_property(self, "modulate:a", 1.0, 0.135)
	_move.tween_property(world, "modulate:a", 1.0, 0.135)
	_move.tween_callback(func() -> void: ready_to_use = true)


func _process(delta: float) -> void:
	if not visible:
		return
	works.guide = phase == &"detail" and not completed and not busy and progress < 0.045
	works.overnight = timebase.works.overnight if timebase != null else false
	works.pose(progress, timebase.phase if timebase != null else 0.0)
	_hand_at = works.grip()
	if not busy:
		_release = _release.lerp(Vector2.ZERO if held or dragging else REST_HAND, 1.0 - exp((-39.0 if held or dragging else -15.0) * delta))
	figure.scale = Vector2(-2.54, 2.54) * (world.scale.x / DETAIL_SCALE)
	figure.rotation = 0.1 - (_hand_at.y - Works.AXLE.y) * 0.0013
	figure.position = world.transform * _hand_at + _release


func interaction_text(binding: String) -> String:
	if not ready_to_use or busy:
		return ""
	if phase == &"overview":
		return "%s  Open clock" % binding
	if completed:
		return "%s  Watch the pendulum" % binding
	return "Clockwise / hold %s" % binding


func handle_event(event: InputEvent, allowed: bool) -> bool:
	if not ready_to_use or busy:
		return false
	var pointer: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if (held and event.is_action_released("interact")) or (pointer and not event.pressed and dragging):
		release()
		return true
	if dragging and event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag(world.to_local(event.position))
		return true
	var key := event.is_action_pressed("interact")
	var click: bool = pointer and event.pressed
	var local := world.to_local(event.position) if click else Vector2.ZERO
	if phase == &"overview":
		if key or (click and Rect2(100, 70, 490, 1150).has_point(local)):
			approach()
			return true
		return false
	if completed:
		if key or (click and Rect2(147, 438, 253, 540).has_point(local)):
			observe()
			return true
		return false
	var nearest := Geometry2D.get_closest_point_to_segment(local, _hand_at, _hand_at + Vector2(46, 0))
	if key or (click and local.distance_to(nearest) <= 32.0):
		if not allowed:
			maintenance_attempt.emit()
		elif not held and not dragging:
			held = key
			dragging = click
			_ray = local - Works.AXLE
			_backlash = 0.0
			if held:
				_reach_seconds = 0.085
				winding_changed.emit(true)
		return true
	return false


func _drag(point: Vector2) -> void:
	var ray := point - Works.AXLE
	# Crossing the spindle has no reliable angle. Re-grip on the other side.
	if ray.length() < 19.0:
		_ray = Vector2.ZERO
		return
	var angle := _ray.angle_to(ray) if _ray != Vector2.ZERO else 0.0
	_ray = ray
	if absf(angle) > PI * 0.65:
		return
	if angle < 0.0 and _backlash > -0.09 and _backlash + angle <= -0.09:
		blocked.emit()
		if _spring_back != null:
			_spring_back.kill()
		works.play = -0.06
		_spring_back = create_tween()
		_spring_back.tween_property(works, "play", 0.0, 0.14)
	# Recover the blocked arc before counting forward travel. Wiggling in
	# place must not raise the weight.
	var travel := _backlash + angle
	_backlash = fmod(minf(0.0, travel), TAU)
	if travel > 0:
		_release = Vector2.ZERO
		turned.emit(travel / (Works.TURNS * TAU))


func _camera(at: Vector2, zoom: float, seconds: float) -> void:
	_move.tween_property(world, "position", at, seconds).set_trans(Tween.TRANS_SINE)
	_move.parallel().tween_property(world, "scale", Vector2.ONE * zoom, seconds).set_trans(Tween.TRANS_SINE)


func approach() -> void:
	release()
	busy = true
	cover_released.emit()
	figure.visible = not completed
	figure.modulate.a = 0.0
	_move = create_tween()
	_camera(DETAIL_AT, DETAIL_SCALE, 0.39)
	_move.parallel().tween_property(works, "lid_angle", OPEN_ANGLE, 0.36).set_trans(Tween.TRANS_SINE)
	_move.parallel().tween_property(figure, "modulate:a", 1.0, 0.32)
	_move.finished.connect(_detail_ready)


func _detail_ready() -> void:
	phase = &"detail"
	busy = false
	figure.visible = not completed
	figure.modulate.a = 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()


func release() -> void:
	if held or dragging:
		held = false
		dragging = false
		winding_changed.emit(false)


func keyboard_turn_time(delta: float) -> float:
	# Finish reaching before the first tooth moves, even on a slow frame.
	var reach := minf(delta, _reach_seconds)
	_reach_seconds -= reach
	if delta > reach:
		_release = Vector2.ZERO
	return delta - reach


func set_progress(value: float) -> void:
	progress = clampf(value, 0.0, 1.0)


func finish() -> void:
	completed = true
	progress = 1.0
	release()
	busy = true
	_move = create_tween()
	_move.tween_interval(0.12)
	_move.tween_property(self, "_release", REST_HAND, 0.27).set_trans(Tween.TRANS_SINE)
	_move.parallel().tween_property(figure, "modulate:a", 0.0, 0.34)
	_move.finished.connect(_detail_ready)


func observe() -> void:
	busy = true
	phase = &"observe"
	figure.hide()
	_move = create_tween()
	_camera(Vector2(365, -643), 1.56, 0.43)
	_move.tween_interval(0.62)
	_camera(Vector2(-220, -1190), 3.25, 0.55)
	_move.tween_interval(2.15)
	_camera(DETAIL_AT, DETAIL_SCALE, 0.55)
	_move.tween_callback(func() -> void: observation_finished.emit())
	_move.tween_interval(0.4)
	_move.finished.connect(_detail_ready)


func stop() -> void:
	if _move != null:
		_move.kill()
	if _spring_back != null:
		_spring_back.kill()
	release()
	busy = false
	ready_to_use = false
	if visible:
		_move = create_tween()
		_move.tween_property(works, "lid_angle", 0.0, 0.20)
