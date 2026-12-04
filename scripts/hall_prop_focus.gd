extends CanvasLayer
## Close view of a hall prop. The room's camera pushes in first, then one of two
## presentations takes over:
##   * a close shot ("shot" in the view config): the prop fills the whole screen,
##     with Kath seen from behind reaching for it — no frame, no dimming, no captions;
##   * a framed detail picture that grows out of the prop's place on screen.
## The hall owns progress and input.

const Type := preload("res://scripts/prologue_typography.gd")

signal glass_touched
signal dismissed
signal gesture_progress(value: float)
signal gesture_committed(action: StringName)
## A gust knocked the unlatched door; `strength` fades as the bolt nears home.
signal rattled(strength: float)
signal broke_free

const Gesture = preload("res://scripts/focus_gesture.gd")
const PROMPT_FONT: Font = Type.CONTROLS

const CANVAS_SIZE := Vector2(1672, 941)
const IMAGE_RECT := Rect2(486, 109, 700, 700)
const CREAM := Color("fff4db")
const GOLD := Color("f5dba6")
const SHADE_ALPHA := 0.5
## The camera leads; the picture follows after this many seconds.
const OPEN_LEAD := 0.2
const OPEN_GROW := 0.3
const CLOSE_SECONDS := 0.36
const RATTLE_EVERY := 3.5
const RATTLE_SECONDS := 0.28
const GLASS_FOG_SECONDS := 1.25
const GLASS_CLEAR_SECONDS := 4.5
const TAP_MIST := 0.19

var keys_view: Control
var clock_view: Control
var screen: Control
var shade: ColorRect
var vignette: TextureRect
var frame: Panel
## Everything painted on the prop itself; it drifts, shakes and breathes as one.
var stage: Control
var picture: TextureRect
var light_gap: ColorRect
var figure: Sprite2D
var title_label: Label
var detail_label: Label
var parts_label: Label
var hold_label: Label
var hold_track: ColorRect
var hold_fill: ColorRect
var inscription_label: Label
var controls_row: HBoxContainer
var primary_prompt: Label
var alternate_prompt: Label
var exit_prompt: Label
@onready var settings: Node = get_node("/root/GameSettings")
var config: Dictionary = {}
var selected_part := 0
var completed := false
var transitioning := false
## True while the current view is a full-screen close shot.
var shot := false
var gesture: RefCounted
var view_rect := IMAGE_RECT
var _tween: Tween
var _drift_tween: Tween
var _figure_tween: Tween
var _changed_image: TextureRect
var _hold_preview: TextureRect
var night_lock := preload("res://scripts/hall_night_lock.gd").new()
var _strain := 0.0
var _progress := 0.0
var _rattle_wait := RATTLE_EVERY * 0.5
var _rattle_left := 0.0
var lever: Sprite2D
var glass_glint: Sprite2D
var glass_selected := false
var glass_point := Vector2.ZERO
var touch_weight := 0.0
enum Touch { NONE, KEY, POINTER, TAP }
var _touch := Touch.NONE
# Sheet position and moisture for the current touch and three fading traces.
var _traces := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var mist_amount: float:
	get:
		return _traces[0].z
var _figure_ready := false
var _figure_release := Vector2.ZERO


func _ready() -> void:
	# Connection II does not contain directional arrows. Reuse Godot's UI font for those glyphs only.
	PROMPT_FONT.set_fallbacks([ThemeDB.fallback_font])
	layer = 30
	screen = Control.new()
	screen.name = "FocusCanvas"
	screen.size = CANVAS_SIZE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	shade = ColorRect.new()
	shade.name = "Backdrop"
	shade.size = CANVAS_SIZE
	shade.color = Color("0b1024")
	shade.modulate.a = 0.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	vignette = TextureRect.new()
	vignette.name = "Vignette"
	vignette.texture = _vignette_texture()
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.size = CANVAS_SIZE
	vignette.modulate.a = 0.0
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(vignette)
	frame = Panel.new()
	frame.name = "DetailFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color("0b1024")
	frame_style.border_color = Color(GOLD, 0.6)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(10)
	frame_style.shadow_color = Color(0.0, 0.0, 0.03, 0.55)
	frame_style.shadow_size = 26
	frame.add_theme_stylebox_override("panel", frame_style)
	screen.add_child(frame)
	stage = Control.new()
	stage.name = "Stage"
	stage.size = CANVAS_SIZE
	stage.pivot_offset = CANVAS_SIZE / 2.0
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(stage)
	picture = TextureRect.new()
	picture.name = "PropImage"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(picture)
	picture.add_child(night_lock)
	light_gap = ColorRect.new()
	light_gap.name = "LightGap"
	light_gap.color = Color(0.74, 0.86, 1.0, 0.42)
	light_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light_gap.z_index = 2
	light_gap.visible = false
	stage.add_child(light_gap)
	figure = Sprite2D.new()
	figure.name = "ShotFigure"
	figure.centered = false
	figure.region_enabled = true
	figure.z_index = 3
	figure.visible = false
	screen.add_child(figure)
	inscription_label = _label("Inscription", Rect2(625, 390, 425, 220), 26, Color("33273b"))
	inscription_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inscription_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	# The room itself names the prop now; the large heading stays out of the way.
	title_label = _label("Title", Rect2(92, 30, 1488, 62), 36, GOLD)
	title_label.visible = false
	detail_label = _label("Observation", Rect2(180, 818, 1312, 44), 24, CREAM)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parts_label = _label("Parts", Rect2(1200, 218, 360, 240), 21, CREAM)
	parts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hold_label = _label("HoldStatus", Rect2(1200, 505, 360, 38), 21, GOLD)
	hold_track = ColorRect.new()
	hold_track.name = "HoldTrack"
	hold_track.position = Vector2(1200, 556)
	hold_track.size = Vector2(328, 16)
	hold_track.color = Color("39374e")
	hold_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(hold_track)
	hold_fill = ColorRect.new()
	hold_fill.name = "HoldFill"
	hold_fill.position = hold_track.position
	hold_fill.size = Vector2(0, hold_track.size.y)
	hold_fill.color = GOLD
	hold_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(hold_fill)
	clock_view = preload("res://scripts/hall_clock_focus.gd").new()
	screen.add_child(clock_view)
	keys_view = preload("res://scripts/hall_keys_focus.gd").new()
	screen.add_child(keys_view)
	controls_row = HBoxContainer.new()
	controls_row.position = Vector2(44, 700)
	controls_row.size = Vector2(CANVAS_SIZE.x - 88, 44)
	controls_row.alignment = BoxContainer.ALIGNMENT_END
	controls_row.add_theme_constant_override("separation", 28)
	controls_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_row.z_index = 6
	screen.add_child(controls_row)
	primary_prompt = _prompt("PrimaryPrompt", controls_row, Type.ACTION_SIZE)
	alternate_prompt = _prompt("AlternatePrompt", controls_row, Type.ACTION_SIZE)
	exit_prompt = _prompt("ExitPrompt", screen, Type.RETURN_SIZE)
	exit_prompt.position = Vector2(44, 28)
	exit_prompt.text = "Esc  Return"
	screen.visible = false


func _process(delta: float) -> void:
	if not screen.visible:
		return
	if keys_view.visible or clock_view.visible:
		transitioning = not (keys_view.ready_to_use if keys_view.visible else clock_view.ready_to_use)
		_refresh_close_controls()
		return
	_refresh_close_controls()
	if shot:
		_process_shot(delta)
	else:
		# The frame is the picture's shadow and rim, so it follows every transition.
		frame.position = picture.position - Vector2(5, 5)
		frame.size = picture.size + Vector2(10, 10)
		frame.modulate.a = picture.modulate.a
	if gesture == null:
		return
	gesture.process(delta)


## The close shot is never a still picture: the frame breathes with the mouse,
## and an unlatched door knocks in the draught until the bolt is home.
func _process_shot(delta: float) -> void:
	var sway := ((screen.get_local_mouse_position() / CANVAS_SIZE) - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	if not sway.is_finite():
		# No pointer to follow (a minimised or resizing window).
		sway = Vector2.ZERO
	var knock := Vector2.ZERO
	var loose := 1.0 - _progress
	if bool((config["shot"] as Dictionary).get("rattle", false)) and not completed and not transitioning:
		_rattle_wait -= delta
		if _rattle_wait <= 0.0:
			_rattle_wait = RATTLE_EVERY
			_rattle_left = RATTLE_SECONDS
			rattled.emit(loose)
		if _rattle_left > 0.0:
			_rattle_left -= delta
			knock = Vector2(sin(_rattle_left * 78.0) * 2.4 * loose * (_rattle_left / RATTLE_SECONDS), 0.0)
	stage.position = -sway * 10.0 + knock
	_place_light_gap(loose + (0.5 if _rattle_left > 0.0 else 0.0) * loose)
	if lever != null and not transitioning:
		_update_glass_touch(delta)
	if _figure_ready:
		figure.position = _figure_home()


## `screen_source` is where the prop sits on screen once the camera has settled.
## `switching` swaps the picture inside an already open close-up.
func open_view(prop_config: Dictionary, already_completed: bool, screen_source := Vector2(-1.0, -1.0), switching := false) -> void:
	_stop_tween()
	_clear_changed_image()
	_clear_hold_preview()
	_clear_gesture()
	_clear_shot()
	controls_row.hide()
	exit_prompt.hide()
	config = prop_config
	completed = already_completed
	if config.get("keys", false):
		for item: CanvasItem in screen.get_children():
			item.visible = false
		shot = true
		screen.visible = true
		screen.modulate.a = 1.0
		keys_view.open_view(completed, config.get("key_hooks", ""), config.get("archive_name_known", false))
		transitioning = true
		return
	if config.get("clock", false):
		for item: CanvasItem in screen.get_children():
			item.visible = false
		shot = true
		screen.visible = true
		screen.modulate.a = 1.0
		clock_view.open_view(completed, 1.0 if completed else 0.0)
		transitioning = true
		return
	stage.visible = true
	picture.visible = true
	night_lock.visible = config.get("night_lock", false)
	night_lock.reset(completed)
	shot = config.has("shot")
	selected_part = 0
	_progress = 1.0 if completed else 0.0
	var fresh := not screen.visible or not switching
	screen.visible = true
	screen.modulate.a = 1.0
	if fresh:
		shade.modulate.a = 0.0
		vignette.modulate.a = 0.0
	view_rect = Rect2(Vector2.ZERO, CANVAS_SIZE) if shot else IMAGE_RECT
	picture.stretch_mode = TextureRect.STRETCH_SCALE if shot else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture = _state_texture(completed or (shot and config["shot"].has("glass")))
	picture.modulate.a = 0.0
	picture.scale = Vector2.ONE
	picture.pivot_offset = Vector2.ZERO
	stage.position = Vector2.ZERO
	stage.scale = Vector2.ONE
	frame.visible = not shot
	_refresh_labels()
	inscription_label.visible = config.has("inscription_before") or config.has("inscription_after")
	parts_label.visible = not shot and not bool(config.get("hide_parts", false)) and (config.get("parts", []) as Array).size() > 1
	hold_label.visible = bool(config.get("has_hold_progress", false))
	hold_track.visible = hold_label.visible
	hold_fill.visible = hold_label.visible
	detail_label.visible = not shot
	_set_labels_alpha(0.0)
	transitioning = true
	var lead := OPEN_LEAD if fresh else 0.0
	_tween = create_tween().set_parallel(true)
	if shot:
		if config["shot"].has("glass"):
			_prepare_window()
		# One continuous push: the room's camera starts it, the close shot finishes it.
		picture.position = Vector2.ZERO
		picture.size = CANVAS_SIZE
		stage.scale = Vector2.ONE * 0.94
		_tween.tween_property(shade, "modulate:a", 0.0, 0.15)
		_tween.tween_property(vignette, "modulate:a", 0.0, 0.15)
		_tween.tween_property(stage, "scale", Vector2.ONE * 1.03, lead + OPEN_GROW).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(picture, "modulate:a", 1.0, OPEN_GROW).set_delay(lead)
	else:
		var source: Vector2 = screen_source if screen_source.x >= 0.0 else config.get("source", Vector2(836, 470))
		picture.position = source - Vector2(90, 90)
		picture.size = Vector2(180, 180)
		_tween.tween_property(shade, "modulate:a", SHADE_ALPHA, lead + OPEN_GROW)
		_tween.tween_property(vignette, "modulate:a", 1.0, lead + OPEN_GROW)
		_tween.tween_property(picture, "position", IMAGE_RECT.position, OPEN_GROW).set_delay(lead).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(picture, "size", IMAGE_RECT.size, OPEN_GROW).set_delay(lead).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(picture, "modulate:a", 1.0, OPEN_GROW * 0.7).set_delay(lead)
		for label in _labels():
			_tween.tween_property(label, "modulate:a", 1.0, 0.18).set_delay(lead + OPEN_GROW - 0.18)
	_tween.finished.connect(func() -> void:
		transitioning = false
		if shot:
			_enter_shot()
		_start_gesture()
	)


func set_hold_progress(value: float) -> void:
	if clock_view.visible:
		clock_view.set_progress(value)
		return
	if not screen.visible or not bool(config.get("has_hold_progress", false)):
		return
	var amount := clampf(value, 0.0, 1.0)
	hold_fill.size.x = hold_track.size.x * amount
	hold_label.text = "SPRING WOUND  %d%%" % roundi(amount * 100.0)
	if completed or amount <= 0.0:
		_clear_hold_preview()
		return
	if _hold_preview == null:
		_hold_preview = TextureRect.new()
		_hold_preview.name = "WindingPreview"
		_hold_preview.texture = _state_texture(true)
		_hold_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hold_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hold_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hold_preview.position = IMAGE_RECT.position
		_hold_preview.size = IMAGE_RECT.size
		screen.add_child(_hold_preview)
	_hold_preview.modulate.a = amount * 0.9


func select_part(direction: int) -> void:
	if not screen.visible or transitioning:
		return
	var parts: Array = config.get("parts", [])
	if parts.size() < 2:
		return
	selected_part = posmod(selected_part + direction, parts.size())
	_refresh_labels()


func selected_action() -> StringName:
	if not screen.visible or transitioning or completed:
		return &""
	if clock_view.visible:
		return &"open_clock_handle" if clock_view.phase == &"overview" else &"wind_clock"
	var parts: Array = config.get("parts", [])
	if parts.is_empty():
		return &""
	return StringName(parts[selected_part].get("action", ""))


## True when this view is operated by hand rather than by one key press.
func uses_gesture() -> bool:
	return config.has("gesture")


## Offer an input event to the hands-on gesture. Returns true when it was used.
func handle_event(event: InputEvent) -> bool:
	if gesture == null or transitioning or completed:
		return false
	if shot and event is InputEventMouse:
		return gesture.handle_event(event.xformed_by(stage.get_global_transform().affine_inverse()))
	return gesture.handle_event(event)


func lock_contains(point: Vector2) -> bool:
	return night_lock.visible and night_lock.HARDWARE.has_point(night_lock.get_global_transform().affine_inverse() * point)


func can_grab(point: Vector2) -> bool:
	if gesture == null:
		return false
	if shot:
		point = stage.get_global_transform().affine_inverse() * point
	return gesture.can_grab(point)


func _prepare_window() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/window_sash.gdshader")
	material.set_shader_parameter("traces", _traces)
	picture.material = material
	lever = Sprite2D.new()
	lever.texture = preload("res://prologue-asset-pack-v1/hall-closeups-v2/layer-window-catch.png")
	lever.centered = false
	lever.offset = -Vector2(948, 414)
	lever.scale = Vector2.ONE * 0.51
	lever.position = config["gesture"]["pivot"]
	stage.add_child(lever)
	var bloom := GradientTexture2D.new()
	bloom.fill = GradientTexture2D.FILL_RADIAL
	bloom.fill_from = Vector2(0.5, 0.5)
	bloom.fill_to = Vector2(1, 0.65)
	bloom.gradient = Gradient.new()
	bloom.gradient.colors = PackedColorArray([Color(0.77, 0.86, 0.93, 0.55), Color(0.78, 0.85, 0.95, 0)])
	glass_glint = Sprite2D.new()
	glass_glint.texture = bloom
	glass_glint.position = Vector2(979, 336)
	glass_glint.scale = Vector2(0.46, 0.17)
	glass_glint.rotation = -0.55
	glass_glint.modulate.a = 0.45
	stage.add_child(glass_glint)
	_set_window_pose()
	lever.modulate.a = 0
	create_tween().tween_property(lever, "modulate:a", 1.0, OPEN_GROW).set_delay(OPEN_LEAD)


func _set_window_pose() -> void:
	glass_glint.visible = completed and _touch == Touch.NONE and mist_amount == 0.0
	lever.rotation = float(config["gesture"]["sweep"]) * _progress
	(picture.material as ShaderMaterial).set_shader_parameter("closure", _progress)


func window_input(event: InputEvent) -> bool:
	if event.is_action_pressed("move_down") or event.is_action_pressed("move_up"):
		glass_selected = event.is_action_pressed("move_down")
		if not glass_selected and not completed:
			_touch = Touch.NONE
		if gesture != null:
			gesture.let_go()
		return true
	# Clickable prompts arrive as synthetic actions, including their button-up.
	var pointer: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var source := Touch.POINTER if pointer or event is InputEventAction else Touch.KEY
	if _touch == source and (event.is_action_released("interact") or (pointer and not event.pressed)):
		# A quick mouse click still reaches the pane. The key always releases immediately.
		_touch = Touch.TAP if source == Touch.POINTER and mist_amount < TAP_MIST else Touch.NONE
		return true
	if _touch in [Touch.KEY, Touch.POINTER] and (pointer or event.is_action_pressed("interact")):
		return true
	if (glass_selected or completed) and event.is_action_pressed("interact"):
		_touch_glass(glass_glint.position, source)
		return true
	if pointer and event.pressed:
		var point: Vector2 = stage.get_global_transform().affine_inverse() * event.position
		for pane: Rect2 in config["shot"]["glass"]:
			if pane.has_point(point):
				_touch_glass(point, Touch.POINTER)
				return true
		if can_grab(event.position):
			_touch = Touch.NONE
			glass_selected = false
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touch = Touch.NONE


func _touch_glass(point: Vector2, source: Touch) -> void:
	if gesture != null:
		gesture.let_go()
	glass_selected = true
	glass_glint.visible = false
	if point != glass_point:
		if mist_amount > 0.0:
			for i in range(_traces.size() - 1, 0, -1):
				_traces[i] = _traces[i - 1]
		var crop: Rect2 = config["shot"]["crop"]
		var contact := crop.position + point / CANVAS_SIZE * crop.size
		_traces[0] = Vector3(contact.x, contact.y, 0.0)
		touch_weight = 0.0
	glass_point = point
	_touch = source


func _dry_glass(amount: float, delta: float) -> float:
	var remaining := move_toward(sqrt(amount), 0.0, delta / GLASS_CLEAR_SECONDS)
	return remaining * remaining


func _update_glass_touch(delta: float) -> void:
	var reaching := _touch != Touch.NONE
	var target := 1.0 if reaching else 0.0
	var drying := false
	for i in range(1, _traces.size()):
		if _traces[i].z > 0.0:
			_traces[i].z = _dry_glass(_traces[i].z, delta)
			drying = true
	if not drying and touch_weight == target and mist_amount == target:
		return
	var was_touching := touch_weight == 1.0
	touch_weight = move_toward(touch_weight, target, delta / (0.22 if reaching else 0.27))
	if touch_weight == 1.0 and not was_touching:
		glass_touched.emit()
	if touch_weight == 1.0:
		_traces[0].z = move_toward(mist_amount, 1.0, delta / GLASS_FOG_SECONDS)
		if _touch == Touch.TAP and mist_amount >= TAP_MIST:
			_touch = Touch.NONE
	elif not reaching:
		_traces[0].z = _dry_glass(mist_amount, delta)
	glass_glint.visible = completed and not reaching and mist_amount == 0.0
	(picture.material as ShaderMaterial).set_shader_parameter("traces", _traces)


func _refresh_close_controls() -> void:
	exit_prompt.visible = not transitioning
	controls_row.visible = not transitioning
	if transitioning:
		return
	controls_row.position = Vector2(-120.0, 673.0) if keys_view.visible else Vector2(44.0, 700.0)
	controls_row.alignment = BoxContainer.ALIGNMENT_CENTER if keys_view.visible else BoxContainer.ALIGNMENT_END
	if clock_view.visible:
		controls_row.position = Vector2(36, 714)
		controls_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var binding: String = settings.key_label("interact")
	var primary := ""
	var alternate: String = config.get("alternate_text", "")
	if keys_view.visible:
		primary = keys_view.interaction_text(binding)
	elif clock_view.visible:
		primary = clock_view.interaction_text(binding)
	elif lever != null:
		if glass_selected or completed:
			primary = "Hold %s to touch glass" % binding
			alternate = "" if completed else "↑  Catch"
		else:
			primary = "Drag the catch upward or hold %s" % binding
			alternate = "↓  Glass"
	elif not completed:
		var action_text: String = config.get("action_text", "")
		primary = action_text % binding if not action_text.is_empty() else ""
	primary_prompt.text = primary
	primary_prompt.visible = not primary.is_empty()
	alternate_prompt.text = alternate
	alternate_prompt.visible = not alternate.is_empty()


func prompt_at(point: Vector2) -> StringName:
	if transitioning or not screen.visible:
		return &""
	if exit_prompt.is_visible_in_tree() and exit_prompt.get_global_rect().has_point(point):
		return &"exit"
	if primary_prompt.is_visible_in_tree() and primary_prompt.get_global_rect().has_point(point):
		return &"primary"
	if alternate_prompt.is_visible_in_tree() and alternate_prompt.get_global_rect().has_point(point):
		return &"alternate"
	return &""


func _prompt(node_name: String, parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size.y = 44
	label.z_index = 6
	label.add_theme_font_override("font", PROMPT_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	parent.add_child(label)
	return label


## True for a click that lands on the hall around a framed detail picture.
## A close shot fills the screen, so nothing is outside it.
func is_outside_picture(point: Vector2) -> bool:
	return not shot and not IMAGE_RECT.grow(40.0).has_point(point)


## The other view a click at `point` leads to (the nameplate beside the bolt), or &"".
func link_at(point: Vector2) -> StringName:
	if not shot or transitioning or clock_view.visible or keys_view.visible:
		return &""
	for link: Dictionary in (config["shot"] as Dictionary).get("links", []):
		if (link["rect"] as Rect2).has_point(point):
			return link["view"]
	return &""


func set_completed() -> void:
	if completed or not screen.visible:
		return
	completed = true
	if keys_view.visible:
		return
	if clock_view.visible:
		clock_view.finish()
		return
	_progress = 1.0
	if night_lock.visible:
		night_lock.engage()
		_clear_gesture()
		_finish_shot()
		return
	if lever != null:
		_set_window_pose()
		_clear_gesture()
		_finish_shot()
		return
	_stop_tween()
	_clear_hold_preview()
	set_hold_progress(1.0)
	if config.get("transition", "") == "flip" and not shot:
		transitioning = true
		picture.pivot_offset = view_rect.size / 2.0
		_tween = create_tween()
		_tween.tween_property(picture, "scale:x", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC)
		_tween.tween_callback(func() -> void:
			picture.texture = _state_texture(true)
			_refresh_labels()
		)
		_tween.tween_property(picture, "scale:x", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC)
		_tween.finished.connect(func() -> void: transitioning = false)
		return
	# A part the player moved by hand is already in place: settle into the
	# finished art without the sideways drift used for one-press changes.
	var by_hand := uses_gesture()
	if by_hand:
		# A small knock along the travel gives the part weight as it seats.
		var knock: Vector2 = (config["gesture"] as Dictionary).get("track", Vector2.RIGHT).normalized() * 6.0
		var thunk := create_tween()
		thunk.tween_property(screen, "position", knock, 0.04)
		thunk.tween_property(screen, "position", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_changed_image = TextureRect.new()
	_changed_image.name = "ChangedImage"
	_changed_image.texture = _state_texture(true)
	_changed_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_changed_image.stretch_mode = picture.stretch_mode
	_changed_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_changed_image.position = view_rect.position + (Vector2.ZERO if by_hand or shot else Vector2(-28, 0))
	_changed_image.size = view_rect.size
	_changed_image.modulate.a = 0.0
	stage.add_child(_changed_image)
	transitioning = true
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_changed_image, "position", view_rect.position, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_changed_image, "modulate:a", 1.0, 0.24)
	if shot:
		_finish_shot()
	_tween.finished.connect(func() -> void:
		_clear_changed_image()
		_clear_gesture()
		transitioning = false
		_refresh_labels()
		if config.get("optional", false):
			inscription_label.modulate.a = 1.0
	)


func close_view() -> void:
	if not screen.visible:
		return
	_stop_tween()
	_clear_changed_image()
	_clear_hold_preview()
	_clear_gesture()
	clock_view.stop()
	keys_view.stop()
	transitioning = true
	_touch = Touch.NONE
	# The room's camera eases back over the same time; control returns when both are done.
	_tween = create_tween()
	_tween.tween_property(screen, "modulate:a", 0.0, CLOSE_SECONDS * 0.6)
	_tween.tween_interval(CLOSE_SECONDS * 0.4)
	_tween.finished.connect(func() -> void:
		screen.visible = false
		screen.modulate.a = 1.0
		screen.position = Vector2.ZERO
		_clear_shot()
		transitioning = false
		dismissed.emit()
	)


func is_open() -> bool:
	return screen.visible


# --- Close shot ----------------------------------------------------------------

## The picture is in place: bring Kath into the frame and let the shot keep drifting in.
func _enter_shot() -> void:
	if config.get("optional", false):
		inscription_label.modulate.a = 1.0
	var settings: Dictionary = config["shot"]
	_drift_tween = create_tween()
	_drift_tween.tween_property(stage, "scale", Vector2.ONE * 1.05, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	light_gap.visible = settings.has("light_gap") and not completed
	if settings.has("figure"):
		var who: Dictionary = settings["figure"]
		figure.texture = who["texture"]
		figure.region_rect = who["region"]
		figure.offset = -(who["grip"] as Vector2)
		figure.scale = Vector2.ONE * float(who.get("scale", 1.2))
		figure.rotation = float(who.get("rotation", 0.0))
		figure.modulate = Color(0.9, 0.88, 0.94, 0.0)
		figure.visible = true
		_figure_release = _release_offset() if completed else Vector2.ZERO
		_figure_ready = false
		figure.position = _figure_home() + Vector2(-30, 130)
		_figure_tween = create_tween().set_parallel(true)
		_figure_tween.tween_property(figure, "position", _figure_home(), 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_figure_tween.tween_property(figure, "modulate:a", 1.0, 0.2)
		_figure_tween.finished.connect(func() -> void: _figure_ready = true)


## Where Kath's hand rests: on the part, moving with it, straining when it sticks.
func _figure_home() -> Vector2:
	var who: Dictionary = (config["shot"] as Dictionary)["figure"]
	var at: Vector2 = who["at"]
	var travel: Vector2 = who.get("travel", Vector2.ZERO)
	if lever != null:
		var pivot: Vector2 = config["gesture"]["pivot"]
		at = pivot + (at - pivot).rotated(lever.rotation)
		return (stage.get_transform() * at + _figure_release).lerp(stage.get_transform() * glass_point, smoothstep(0.0, 1.0, touch_weight))
	# Keep the grip on the painted metal as the door drifts and rattles.
	return stage.get_transform() * (at + travel * _progress + Vector2(_strain * 2.0, 0.0)) + _figure_release


func _release_offset() -> Vector2:
	return Vector2(-230, 145) if night_lock.visible else Vector2(-46, 30)


func _finish_shot() -> void:
	light_gap.visible = false
	# Kath lets go of the bolt once it is home.
	if figure.visible:
		var release := create_tween()
		release.tween_interval(0.3)
		release.tween_property(self, "_figure_release", _release_offset(), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A sliver of light at the door's edge that closes as the bolt goes home.
func _place_light_gap(open: float) -> void:
	if not light_gap.visible:
		return
	var gap: Dictionary = (config["shot"] as Dictionary)["light_gap"]
	var width := float(gap.get("width", 7.0)) * clampf(open, 0.0, 1.5)
	light_gap.position = Vector2(float(gap["x"]) - width * 0.5, float(gap.get("top", 0.0)))
	light_gap.size = Vector2(width, float(gap.get("bottom", CANVAS_SIZE.y)) - light_gap.position.y)


func _clear_shot() -> void:
	keys_view.stop()
	keys_view.visible = false
	clock_view.stop()
	clock_view.visible = false
	if lever != null:
		lever.queue_free()
		glass_glint.queue_free()
		lever = null
		picture.material = null
		glass_selected = false
		_touch = Touch.NONE
		glass_point = Vector2.ZERO
		_traces.fill(Vector3.ZERO)
		touch_weight = 0.0
	for tween in [_drift_tween, _figure_tween]:
		if tween != null and tween.is_running():
			tween.kill()
	figure.visible = false
	light_gap.visible = false
	detail_label.position = Vector2(180, 818)
	_figure_ready = false
	_figure_release = Vector2.ZERO
	_strain = 0.0
	_rattle_wait = RATTLE_EVERY * 0.5
	_rattle_left = 0.0


# --- Hands-on gesture ----------------------------------------------------------

func _start_gesture() -> void:
	if completed or not config.has("gesture"):
		return
	var settings: Dictionary = config["gesture"]
	gesture = Gesture.new()
	gesture.handle = settings.get("handle", view_rect)
	gesture.track = settings.get("track", Vector2(80, 0))
	gesture.stick_pixels = float(settings.get("stick_pixels", 0.0))
	gesture.stick_seconds = float(settings.get("stick_seconds", 0.0))
	gesture.sweep = settings.get("sweep", 0.0)
	gesture.pivot = settings.get("pivot", Vector2.ZERO)
	gesture.grip = settings.get("grip", Vector2.ZERO)
	gesture.arm()
	gesture.progress_changed.connect(_on_gesture_progress)
	gesture.strained.connect(_on_gesture_strained)
	gesture.broke_free.connect(func() -> void: broke_free.emit())
	gesture.committed.connect(_on_gesture_committed)


func _on_gesture_progress(value: float) -> void:
	_progress = value
	if lever != null:
		_set_window_pose()
	if night_lock.visible:
		night_lock.slide(value)
	gesture_progress.emit(value)


## A stiff part only shivers until it gives.
func _on_gesture_strained(value: float) -> void:
	_strain = value


func _on_gesture_committed() -> void:
	var parts: Array = config.get("parts", [])
	if not parts.is_empty():
		gesture_committed.emit(StringName(parts[0].get("action", "")))


func _clear_gesture() -> void:
	gesture = null
	_strain = 0.0


# --- Helpers -------------------------------------------------------------------

func _state_texture(is_done: bool) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = config["texture"]
	var state: Rect2 = config["after_region"] if is_done else config["before_region"]
	if config.has("shot"):
		var crop: Rect2 = (config["shot"] as Dictionary)["crop"]
		state = Rect2(state.position + crop.position, crop.size)
	atlas.region = state
	return atlas


func _vignette_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(0.02, 0.03, 0.08, 0.0), Color(0.02, 0.03, 0.08, 0.0), Color(0.02, 0.03, 0.08, 0.72)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	texture.width = 256
	texture.height = 144
	return texture


func _refresh_labels() -> void:
	title_label.text = config.get("title", "INSPECT")
	inscription_label.text = config.get("inscription_after", "") if completed else config.get("inscription_before", "")
	inscription_label.position = config.get("inscription_position", Vector2(625, 390))
	inscription_label.size = config.get("inscription_size", Vector2(425, 220))
	inscription_label.add_theme_font_size_override("font_size", int(config.get("inscription_font_size", 26)))
	inscription_label.add_theme_color_override("font_color", config.get("inscription_color", Color("33273b")))
	if shot:
		return
	detail_label.text = config.get("after_text", "") if completed else config.get("before_text", "")
	var parts: Array = config.get("parts", [])
	var lines := PackedStringArray()
	for index in parts.size():
		lines.append(("› " if index == selected_part else "  ") + String(parts[index].get("label", "")))
	parts_label.text = "\n".join(lines)


func _labels() -> Array:
	return [title_label, detail_label, parts_label, hold_label, inscription_label]


func _set_labels_alpha(alpha: float) -> void:
	for label in _labels():
		label.modulate.a = alpha


func _stop_tween() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()


func _clear_changed_image() -> void:
	if _changed_image != null:
		if completed:
			picture.texture = _state_texture(true)
		_changed_image.queue_free()
		_changed_image = null


func _clear_hold_preview() -> void:
	if _hold_preview != null:
		_hold_preview.queue_free()
		_hold_preview = null


func _label(node_name: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = rect.position
	label.size = rect.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Type.ENGRAVING if node_name == "Inscription" else Type.CONTROLS)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("071022"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(label)
	return label
