extends Control
## One held key and three physical hooks. Only settled placements reach the save.

signal maintenance_attempt
signal archive_name_seen
signal placement_settled(arrangement: Array)
signal key_contact(on_wood: bool, volume_db: float)
signal observation_finished

const Rack := preload("res://scripts/hall_key_rack.gd")
const VIEW_SCALE := 1.28
const VIEW_AT := Vector2(105, -165)
const KathReach := preload("res://scripts/hall_key_kath.gd")
const SWING_TIME := 1.2
const REACH_TIME := 0.25
const CONTACT_TIME := 0.49
const WITHDRAW_TIME := 0.32
const PICKUP_TIME := 0.22
const NAME_BEAT := 0.95

var world: Sprite2D
var kath_figure: KathReach
var ready_to_use := false
var completed := false
var swinging := false
var observing := false
var arrangement: Array = []
var carried := -1
var selected := 0
var swing_seconds := 0.0
var mismatch_seconds := 0.0
var _pending_hook := -1
var _clink_stage := 0
var _archive_known := false
var _name_seconds := NAME_BEAT
var _hovered := -1
var _candidate_hook := -1
var _held_point := Vector2.ZERO
var _pickup_grip := Vector2.ZERO
var _held_seconds := 0.0
var _idle_seconds := 0.0
var _starts_in_tray := false
var _landing_from := Vector2.ZERO
var _landing_angle := 0.0
var _approach_start := 0.0
var _hand_return_seconds := WITHDRAW_TIME
var _hand_return_from := Vector2.ZERO
var _mouse_down := false
var _dragging := false
var _press_point := Vector2.ZERO
var _keyboard_focus := false
var _move: Tween


func _ready() -> void:
	size = Vector2(1672, 941)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world = Rack.new()
	world.close_shot = true
	add_child(world)
	kath_figure = KathReach.new()
	add_child(kath_figure)
	visible = false


static func decode(saved: Variant) -> Array:
	if not saved is String:
		return Rack.EMPTY.duplicate()
	var fields: PackedStringArray = saved.split(",")
	if fields.size() != 3:
		return Rack.EMPTY.duplicate()
	var saved_hooks: Array = []
	for field: String in fields:
		if not field.is_valid_int():
			return Rack.EMPTY.duplicate()
		var slot := field.to_int()
		if slot < -1 or slot > 2 or (slot >= 0 and saved_hooks.has(slot)):
			return Rack.EMPTY.duplicate()
		saved_hooks.append(slot)
	return saved_hooks


func open_view(done: bool, saved: Variant = "", archive_known := false) -> void:
	stop()
	_archive_known = archive_known
	completed = done
	arrangement = Rack.SORTED.duplicate() if done else decode(saved)
	world.position = VIEW_AT
	world.scale = Vector2.ONE * VIEW_SCALE
	world.set_arrangement(arrangement)
	kath_figure.reset_pose()
	modulate.a = 0.0
	visible = true
	_move = create_tween()
	_move.tween_interval(0.20)
	_move.tween_property(self, "modulate:a", 1.0, 0.30)
	_move.tween_callback(func() -> void:
		ready_to_use = true
		if completed:
			_notice_archive_name()
	)


func _process(delta: float) -> void:
	if not ready_to_use:
		return
	# The look up at the nameplate is independent of input and the opening tween.
	if _name_seconds < NAME_BEAT:
		_name_seconds = minf(NAME_BEAT, _name_seconds + delta)
		var glance := smoothstep(0.0, 0.27, _name_seconds) * (1.0 - smoothstep(0.55, NAME_BEAT, _name_seconds))
		world.position = VIEW_AT + Vector2(0, 8) * glance
		world.name_light.modulate.a = 0.49 * glance
	_update_hand_action(delta)
	if mismatch_seconds > 0.0:
		mismatch_seconds = maxf(0.0, mismatch_seconds - delta)
	_pose_tray_keys(delta)
	_refresh_highlights()


func _update_hand_action(delta: float) -> void:
	if carried >= 0 and _held_seconds < REACH_TIME:
		if swinging:
			swing_seconds += delta
		_held_seconds = minf(REACH_TIME, _held_seconds + delta)
		var contact := _ring_at(carried)
		if _held_seconds < REACH_TIME:
			var approach := smoothstep(0.0, REACH_TIME, _held_seconds)
			kath_figure.pose(_pickup_grip.lerp(contact, approach), false)
			return
		_approach_start = swing_seconds
		key_contact.emit(_starts_in_tray, -12.0 if _starts_in_tray else -19.0)
		kath_figure.pose(contact, true)
		return
	if not swinging and carried >= 0:
		_move_carried_key(delta)
		kath_figure.pose(_ring_at(carried), true)
		return
	if swinging:
		_settle_motion(delta)
		if swinging and swing_seconds < CONTACT_TIME:
			return
	_hand_return_seconds = minf(WITHDRAW_TIME, _hand_return_seconds + delta)
	if _hand_return_seconds >= WITHDRAW_TIME:
		kath_figure.reset_pose()
		return
	var away := smoothstep(0.0, WITHDRAW_TIME, _hand_return_seconds)
	kath_figure.pose(_hand_return_from.lerp(KathReach.REST_GRIP, away), false)


func _ring_at(index: int) -> Vector2:
	var item: Node2D = world.keys[index]
	return world.transform * (item.transform * Vector2(0, 6))


func _pose_tray_keys(delta: float) -> void:
	var active := selected if _keyboard_focus else _hovered
	var ease := 1.0 - exp(-18.0 * delta)
	for index in arrangement.size():
		if index == carried or arrangement[index] >= 0:
			continue
		var lift := 8.0 if carried < 0 and index == active and not completed else 0.0
		var point: Vector2 = world.tray_points[index] - Vector2(0, lift)
		var item: Node2D = world.keys[index]
		item.position = item.position.lerp(point, ease)
		world.brass[index].rotation = lerpf(world.brass[index].rotation, Rack.TRAY_ANGLE - lift * 0.012, ease)
		world.tags[index].rotation = lerpf(world.tags[index].rotation, Rack.TAG_ANGLES[index] + lift * 0.01, ease * 0.58)


func _move_carried_key(delta: float) -> void:
	_held_seconds += delta
	_idle_seconds += delta
	var item: Node2D = world.keys[carried]
	var lift := smoothstep(REACH_TIME, REACH_TIME + PICKUP_TIME, _held_seconds)
	var target := _held_point - Vector2(0, 24.0 * lift)
	var follow := 1.0 - exp(-25.0 * delta)
	var drift := clampf((target.x - item.position.x) * 0.006, -0.29, 0.29)
	item.position = item.position.lerp(target, follow)
	item.rotation = lerpf(item.rotation, -drift, follow * 0.72)
	if _starts_in_tray:
		world.brass[carried].rotation = lerpf(Rack.TRAY_ANGLE, 0.0, lift)
		world.brass[carried].position = Vector2(-2, 0).lerp(Vector2.ZERO, lift)
		world.tags[carried].position = Rack.TRAY_TAG_AT.lerp(Rack.HUNG_TAG_AT, smoothstep(REACH_TIME + 0.035, REACH_TIME + PICKUP_TIME + 0.12, _held_seconds))
	var hint := sin(clampf((_idle_seconds - 2.65) / 0.78, 0.0, 1.0) * PI) * 0.12
	var paper_angle: float = Rack.TAG_ANGLES[carried] + drift * 1.3 + hint
	world.tags[carried].rotation = lerpf(world.tags[carried].rotation, paper_angle, follow * 0.52)


func _settle_motion(delta: float) -> void:
	swing_seconds = minf(SWING_TIME, swing_seconds + delta)
	var anchor: Vector2 = world.hook_points[_pending_hook]
	var item: Node2D = world.keys[carried]
	if swing_seconds < CONTACT_TIME:
		var elapsed := inverse_lerp(_approach_start, CONTACT_TIME, swing_seconds)
		var stride := smoothstep(0.0, 0.76, elapsed)
		var approach := smoothstep(0.16, 1.0, elapsed)
		item.position = Vector2(lerpf(_landing_from.x, anchor.x, stride), lerpf(_landing_from.y, anchor.y, approach))
		item.rotation = lerpf(_landing_angle, 0.16, approach)
		world.brass[carried].rotation = lerp_angle(world.brass[carried].rotation, 0.0, approach)
		world.tags[carried].position = world.tags[carried].position.lerp(Rack.HUNG_TAG_AT, approach)
		kath_figure.pose(_ring_at(carried), true)
		return
	if _clink_stage == 0:
		world.pose_key(carried, _pending_hook)
		kath_figure.pose(_ring_at(carried), false)
		_begin_withdrawal()
	var travel := (swing_seconds - CONTACT_TIME) / (SWING_TIME - CONTACT_TIME)
	var direction := -1.0 if _pending_hook == 2 else 1.0
	var decay := (1.0 - travel) ** 2.35
	var arc := travel * TAU * 2.5
	item.rotation = cos(arc) * 0.18 * decay * direction
	world.tags[carried].rotation = Rack.TAG_ANGLES[carried] - sin(arc - 0.45) * 0.15 * decay * direction
	var contact := 3 if travel >= 0.58 else (2 if travel >= 0.25 else 1)
	if contact > _clink_stage:
		_clink_stage = contact
		key_contact.emit(false, [-8.0, -18.0, -26.0][contact - 1])
	if swing_seconds >= SWING_TIME:
		swinging = false
		_commit_placement(_pending_hook)


func interaction_text(binding: String) -> String:
	if not ready_to_use or observing or swinging or _dragging:
		return ""
	if completed:
		return "%s  Look at wear" % binding
	if carried >= 0:
		return "← / →   ·   ↓ Tray   ·   %s Place" % binding
	return "← / →   ·   %s Pick up" % binding


func handle_event(event: InputEvent, allowed: bool) -> bool:
	if not ready_to_use or observing or swinging:
		return false
	if event is InputEventMouse:
		var at: Vector2 = world.get_global_transform().affine_inverse() * event.position
		if completed:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _key_at(at) >= 0:
				observe()
				return true
			return false
		return _mouse_input(event, at, allowed)
	var activate := event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue")
	if completed:
		if activate:
			observe()
		return activate
	var left := event.is_action_pressed("move_left")
	var right := event.is_action_pressed("move_right")
	var tray := event.is_action_pressed("move_down")
	var hooks := event.is_action_pressed("move_up")
	if left or right or tray or hooks:
		_keyboard_focus = true
		if left or right:
			var step := -1 if left else 1
			if carried < 0:
				var key_order := Rack.SHUFFLED.duplicate()
				key_order.sort_custom(func(first: int, second: int) -> bool:
					return world.keys[first].position.x < world.keys[second].position.x
				)
				selected = key_order[posmod(key_order.find(selected) + step, 3)]
			else:
				selected = posmod(maxi(selected, 0) + step, 3)
		elif carried >= 0:
			selected = -1 if tray else 0
		_refresh_highlights()
		if carried >= 0:
			_preview_keyboard()
		return true
	if activate:
		if not allowed:
			maintenance_attempt.emit()
			return true
		_keyboard_focus = true
		if carried < 0:
			_pick(selected)
			selected = 0
			_preview_keyboard()
		else:
			_place(selected)
		_refresh_highlights()
	return activate


func _mouse_input(event: InputEventMouse, at: Vector2, allowed: bool) -> bool:
	if event is InputEventMouseMotion:
		if carried < 0:
			_keyboard_focus = false
			_hovered = _key_at(at)
			return _hovered >= 0
		if _keyboard_focus:
			return false
		if _mouse_down and at.distance_to(_press_point) > 7.0:
			_dragging = true
		if _dragging or not _mouse_down:
			_candidate_hook = _hook_at(at)
			_preview_keyboard()
		return true
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if not event.pressed:
		if not _mouse_down:
			return false
		_mouse_down = false
		if _dragging:
			_dragging = false
			_drop_at(at, true)
		return true
	_keyboard_focus = false
	_refresh_highlights()
	if carried >= 0:
		_drop_at(at)
		return true
	var key_index := _key_at(at)
	if key_index < 0:
		return false
	if not allowed:
		maintenance_attempt.emit()
		return true
	_pick(key_index)
	_mouse_down = true
	_press_point = at
	return true


func _key_at(at: Vector2) -> int:
	for index in arrangement.size():
		var hook: int = arrangement[index]
		var area := Rect2(world.tray_points[index] - Vector2(23, 27), Vector2(179, 73))
		if hook >= 0:
			area = Rect2(world.hook_points[hook] - Vector2(44, 20), Vector2(160, 185))
		if area.has_point(at):
			return index
	return -1


func _drop_at(at: Vector2, dragged := false) -> void:
	var hook := _hook_at(at)
	if hook >= 0:
		_place(hook)
	elif world.tray_bounds.grow(5.0).has_point(at):
		_place(-1)
	elif dragged:
		_restore_held_key()


func _hook_at(at: Vector2) -> int:
	for hook in world.hook_points.size():
		if Rect2(world.hook_points[hook] - Vector2(100, 64), Vector2(200, 224)).has_point(at):
			return hook
	return -1


func _pick(index: int) -> void:
	carried = index
	mismatch_seconds = 0.0
	_starts_in_tray = arrangement[index] < 0
	_clink_stage = 0
	_held_seconds = 0.0
	_idle_seconds = 0.0
	_held_point = world.keys[index].position
	_pickup_grip = kath_figure.grip_at
	_candidate_hook = -1
	world.keys[index].z_index = 2


func _preview_keyboard() -> void:
	if _idle_seconds < 2.65:
		_idle_seconds = 0.0


func _place(hook: int) -> void:
	if (hook >= 0 and arrangement.has(hook)) or arrangement[carried] == hook:
		_restore_held_key()
		return
	if hook < 0:
		_begin_withdrawal()
		key_contact.emit(true, -17.0)
		_commit_placement(hook)
		return
	_landing_from = world.keys[carried].position
	_landing_angle = world.keys[carried].rotation
	_approach_start = 0.0
	_pending_hook = hook
	swinging = true
	swing_seconds = 0.0
	_clink_stage = 0


func _restore_held_key() -> void:
	if _clink_stage == 0 and _hand_return_seconds >= WITHDRAW_TIME:
		_begin_withdrawal()
	world.pose_key(carried, arrangement[carried])
	selected = carried
	carried = -1
	_refresh_highlights()


func _begin_withdrawal() -> void:
	_hand_return_from = kath_figure.grip_at
	_hand_return_seconds = 0.0


func _notice_archive_name() -> void:
	if not _archive_known:
		_archive_known = true
		_name_seconds = 0.0
		archive_name_seen.emit()


func _commit_placement(hook: int) -> void:
	arrangement[carried] = hook
	if hook >= 0:
		_notice_archive_name()
	_restore_held_key()
	completed = arrangement == Rack.SORTED
	if not completed and not arrangement.has(-1):
		mismatch_seconds = 1.8
	_refresh_highlights()
	placement_settled.emit(arrangement.duplicate())


func _refresh_highlights() -> void:
	var bright := Color(1.25, 1.18, 1.04)
	var pulse := Color.WHITE.lerp(bright * 1.22, sin(mismatch_seconds / 1.8 * TAU) ** 2.0)
	var current := selected if _keyboard_focus else _hovered
	for index in world.keys.size():
		var misplaced: bool = mismatch_seconds > 0.0 and arrangement[index] != index
		world.tags[index].modulate = pulse if misplaced else (bright if mismatch_seconds <= 0.0 and carried < 0 and current == index and not completed else Color.WHITE)
		var candidate := selected if _keyboard_focus else _candidate_hook
		world.hook_plates[index].modulate = bright if carried >= 0 and not swinging and candidate == index else Color.WHITE
	if mismatch_seconds > 0.0:
		for index in arrangement.size():
			if arrangement[index] != index:
				world.hook_plates[arrangement[index]].modulate = pulse


func observe() -> void:
	observing = true
	_name_seconds = NAME_BEAT
	world.name_light.modulate.a = 0.0
	_move = create_tween().set_trans(Tween.TRANS_SINE)
	var closer := VIEW_SCALE * 1.42
	_move.tween_property(world, "scale", Vector2.ONE * closer, 0.45)
	_move.parallel().tween_property(world, "position", Vector2(915, 492) - Vector2(681, 447) * closer, 0.45)
	_move.tween_interval(1.0)
	_move.tween_callback(func() -> void: observation_finished.emit())
	_move.tween_property(world, "scale", Vector2.ONE * VIEW_SCALE, 0.4)
	_move.parallel().tween_property(world, "position", VIEW_AT, 0.4)
	_move.finished.connect(func() -> void: observing = false)


func stop() -> void:
	if _move != null:
		_move.kill()
	swinging = false
	observing = false
	ready_to_use = false
	mismatch_seconds = 0.0
	carried = -1
	selected = Rack.SHUFFLED[0]
	_mouse_down = false
	_dragging = false
	_keyboard_focus = false
	_hovered = -1
	_candidate_hook = -1
	_name_seconds = NAME_BEAT
	_hand_return_seconds = WITHDRAW_TIME
	kath_figure.reset_pose()
	if world != null:
		world.name_light.modulate.a = 0.0
		_refresh_highlights()
