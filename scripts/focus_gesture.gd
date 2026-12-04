extends RefCounted
## A hands-on gesture inside a close-up. Mouse and keyboard reach the same result.
##
## SLIDE: drag the handle along `track`, or hold one of `hold_actions`.
## A stiff part first resists (`stick_pixels` / `stick_seconds`), then gives.
## Progress stays where the player leaves it; past `commit_at` the part
## settles home by itself and `committed` fires once.
## PICK & PLACE: carry one object, release within its receiver, or return home.

signal progress_changed(value: float)
## 0..1 while the player leans on a part that has not given yet.
signal strained(value: float)
signal broke_free
signal committed
signal picked_up
signal carried(point: Vector2)
signal placed
signal returned

const SETTLE_SPEED := 5.0

## Screen-space area that starts a drag.
var handle := Rect2()
## Screen-space drag that carries the part the whole way.
var track := Vector2(80, 0)
## With a pivot, travel is measured by angle instead of projected distance.
var pivot := Vector2.ZERO
var grip := Vector2.ZERO
var sweep := 0.0
var hold_actions: Array[StringName] = [&"interact"]
## Seconds of holding a key for the full travel.
var hold_seconds := 0.6
## A single key press nudges a free part, so a tap is never silently ignored.
var press_nudge := 0.12
var commit_at := 0.9
## Drag distance, and key-hold time, before a stiff part starts to move.
var stick_pixels := 0.0
var stick_seconds := 0.0

var pick_place := false
var source := Vector2.ZERO
var receiver := Rect2()
var destinations: Array[Vector2] = []
var carried_position := Vector2.ZERO
var picked := false
var returning := false
var _destination := 0
var _pick_offset := Vector2.ZERO
var _pointer_moved := false

var progress := 0.0
var dragging := false
var settling := false
var done := false
var stuck := false
var _held := false
var _held_seconds := 0.0
var _drag_origin := Vector2.ZERO
var _drag_base := 0.0


## Call once after setting the stick values.
func arm() -> void:
	stuck = stick_pixels > 0.0 or stick_seconds > 0.0


## Returns true when the event belonged to the gesture.
func can_grab(point: Vector2) -> bool:
	if sweep != 0.0:
		return point.distance_to(pivot + (grip - pivot).rotated(sweep * progress)) <= handle.size.x * 0.5
	return handle.has_point(point)


func handle_event(event: InputEvent) -> bool:
	if pick_place:
		return _pick_event(event)
	if done or settling:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and can_grab(event.position):
			dragging = true
			_drag_origin = event.position
			_drag_base = progress
			return true
		if not event.pressed and dragging:
			dragging = false
			_relax()
			return true
		return false
	if event is InputEventMouseMotion and dragging:
		if sweep != 0.0:
			var ray: Vector2 = event.position - pivot
			if ray.length() > grip.distance_to(pivot) * 0.3:
				_set_progress(_drag_base + (_drag_origin - pivot).angle_to(ray) / sweep)
			return true
		var pull: float = (event.position - _drag_origin).dot(track.normalized())
		if stuck:
			if pull < stick_pixels:
				strained.emit(clampf(pull / stick_pixels, 0.0, 1.0))
				return true
			# It gives: measure the rest of the drag from here.
			_drag_origin += track.normalized() * stick_pixels
			pull -= stick_pixels
			_break_free()
		_set_progress(_drag_base + pull / track.length())
		return true
	for action in hold_actions:
		if event.is_action_pressed(action):
			_held = true
			_held_seconds = 0.0
			if stuck:
				strained.emit(0.5)
			else:
				_set_progress(progress + press_nudge)
			return true
		if event.is_action_released(action) and _held:
			_held = false
			_relax()
			return true
	return false


func process(delta: float) -> void:
	if returning:
		carried_position = carried_position.move_toward(source, delta * 720.0)
		carried.emit(carried_position)
		if carried_position.is_equal_approx(source):
			returning = false
			returned.emit()
		return
	if pick_place:
		return
	if done:
		return
	if settling:
		progress = move_toward(progress, 1.0, delta * SETTLE_SPEED)
		progress_changed.emit(progress)
		if progress >= 1.0:
			settling = false
			done = true
			committed.emit()
		return
	if not _held:
		return
	if stuck:
		_held_seconds += delta
		if _held_seconds < stick_seconds:
			strained.emit(clampf(_held_seconds / stick_seconds, 0.0, 1.0))
			return
		_break_free()
	_set_progress(progress + delta / hold_seconds)


## True while the player is actively moving the part.
func is_active() -> bool:
	return picked or returning or dragging or _held or settling


## Stop a drag or key hold without losing the progress made so far.
func let_go() -> void:
	dragging = false
	_held = false
	_relax()


func _break_free() -> void:
	stuck = false
	strained.emit(0.0)
	broke_free.emit()


func _relax() -> void:
	if stuck:
		strained.emit(0.0)


func _set_progress(value: float) -> void:
	var next := clampf(value, 0.0, 1.0)
	if is_equal_approx(next, progress):
		return
	progress = next
	progress_changed.emit(progress)
	if progress >= commit_at:
		dragging = false
		_held = false
		settling = true



func _pick_event(event: InputEvent) -> bool:
	if done or returning:
		return false
	if event is InputEventMouseMotion and picked and dragging:
		_pointer_moved = _pointer_moved or event.position.distance_to(_drag_origin) > 4.0
		carried_position = event.position + _pick_offset
		carried.emit(carried_position)
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if picked:
				carried_position = event.position
				_drop()
				return true
			if handle.has_point(event.position):
				_pick()
				dragging = true
				_pointer_moved = false
				_drag_origin = event.position
				_pick_offset = source - Vector2(0, 28) - event.position
				return true
		elif picked and dragging:
			dragging = false
			if _pointer_moved:
				_drop()
			return true
		return false
	if picked and (event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
		_destination = clampi(_destination + (-1 if event.is_action_pressed("move_left") else 1), 0, destinations.size() - 1)
		carried_position = destinations[_destination] - Vector2(0, 28)
		carried.emit(carried_position)
		return true
	if event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue"):
		if picked:
			_drop()
		else:
			_pick()
		return true
	return false


func _pick() -> void:
	picked = true
	_destination = destinations.size() - 1
	carried_position = source - Vector2(0, 28)
	picked_up.emit()
	carried.emit(carried_position)


func _drop() -> void:
	picked = false
	dragging = false
	if receiver.has_point(carried_position):
		done = true
		placed.emit()
	else:
		returning = true
