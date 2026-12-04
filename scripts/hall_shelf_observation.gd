extends Node2D
## The shelf glance uses its own input outside the maintenance hotspots.

const PORTRAIT := preload("res://prologue-asset-pack-v1/characters/kath-idle.png")
const GLANCE_DURATION := 1.2
const Type := preload("res://scripts/prologue_typography.gd")
var elapsed := 0.0
var head: Node2D
var hall: Node2D


func _ready() -> void:
	hall = get_parent()
	z_index = -6
	for item in [["ART", 820, 235], ["BIOGRAPHY", 820, 330], ["HISTORY", 820, 425], ["LITERATURE", 1135, 235], ["POETRY", 1135, 330], ["TRAVEL", 1135, 465]]:
		var plate := Label.new()
		plate.text = item[0]
		plate.position = Vector2(item[1] - 71, item[2])
		plate.size = Vector2(142, 28)
		plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate.add_theme_font_size_override("font_size", 17)
		plate.add_theme_font_override("font", Type.ENGRAVING)
		plate.add_theme_color_override("font_color", Color("ead3a1"))
		var wood := StyleBoxFlat.new()
		wood.bg_color = Color("483024")
		wood.border_color = Color("b18a49")
		wood.set_border_width_all(2)
		plate.add_theme_stylebox_override("normal", wood)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plate)
	if hall.state.flags.get("hall_catalogue_flipped", false) or hall.state.has_note(&"catalogue-card"):
		hall.state.flags["hall_catalogue_flipped"] = true
		hall.state.flags["line_O06"] = true
		var note: Dictionary = hall.INSPECTIONS[&"catalogue-card"]
		hall.state.add_note_once(&"catalogue-card", note.title, note.body)
	queue_redraw()


func _draw() -> void:
	# Cover the existing book spines only within the vacated bay.
	draw_rect(Rect2(1060, 367, 160, 83), Color("352c30"))
	for y in [380, 396, 416, 435]:
		draw_line(Vector2(1062, y), Vector2(1218, y + 2), Color(0.5, 0.34, 0.22, 0.13), 1)
	draw_line(Vector2(1060, 450), Vector2(1220, 450), Color("a56b3d"), 7)
	for x in [1120, 1160]:
		draw_line(Vector2(x, 410), Vector2(x, 446), Color("b99455"), 4)
		draw_line(Vector2(x, 446), Vector2(x + (10 if x == 1120 else -10), 446), Color("b99455"), 4)
	draw_rect(Rect2(1086, 372, 110, 28), Color("685240"))
	draw_colored_polygon(PackedVector2Array([Vector2(1087, 374), Vector2(1146, 374), Vector2(1141, 382), Vector2(1147, 387), Vector2(1140, 392), Vector2(1144, 398), Vector2(1087, 398)]), Color("c7ad7c"))
	draw_string(Type.ENGRAVING, Vector2(1091, 392), "SCI...", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("342d29"))
	draw_circle(Vector2(1091, 377), 2, Color("b89761"))
	draw_circle(Vector2(1191, 377), 2, Color("302723"))


func try_start_glance() -> bool:
	# A second press during the glance must not restart its animation.
	if head != null:
		return true
	if not can_glance():
		return false
	_start_pose()
	return true


func can_glance() -> bool:
	return (
		hall.mode == &"roam"
		and hall.state.hall_checklist_discovered()
		and hall.kath.position.x >= 1080
		and hall.kath.position.x <= 1140
		and not hall.kath.is_walking
		and not Input.is_action_pressed("move_left")
		and not Input.is_action_pressed("move_right")
		and not hall.ui.caption_panel.visible
		and hall.pending_line_id.is_empty()
		and not hall.finish_line_pending
		and Time.get_ticks_msec() >= hall.finish_quiet_until
		and not hall.state.flags.get("hall_catalogue_flipped", false)
	)


func _process(delta: float) -> void:
	if head == null:
		return
	if not can_glance():
		cancel_glance()
		return
	elapsed += delta
	head.rotation = -0.24 * smoothstep(0.0, GLANCE_DURATION, elapsed)
	if elapsed >= GLANCE_DURATION:
		hall.state.flags["hall_catalogue_flipped"] = true
		var note: Dictionary = hall.INSPECTIONS[&"catalogue-card"]
		hall.state.add_note_once(&"catalogue-card", note.title, note.body)
		hall._say("O06")
		hall.state.save_checkpoint(hall.scene_file_path)
		cancel_glance()


func _start_pose() -> void:
	hall.kath.animated_sprite.visible = false
	head = Node2D.new()
	head.name = "ShelfHead"
	head.position = Vector2(6, -194)
	hall.kath.add_child(head)
	var face := Sprite2D.new()
	face.texture = PORTRAIT
	face.region_enabled = true
	face.region_rect = Rect2(75, 83, 329, 250)
	face.centered = false
	face.scale = Vector2.ONE * (hall.kath.DISPLAY_HEIGHT / 771.0)
	face.offset = Vector2(-190, -250)
	head.add_child(face)
	var body := Sprite2D.new()
	body.name = "ShelfBody"
	body.texture = PORTRAIT
	body.region_enabled = true
	body.region_rect = Rect2(75, 333, 329, 495)
	body.centered = false
	body.scale = face.scale
	body.position = Vector2(6 - 190 * face.scale.x, -194)
	hall.kath.add_child(body)


func _stop_pose() -> void:
	if head == null:
		return
	head.queue_free()
	head = null
	hall.kath.get_node("ShelfBody").queue_free()
	hall.kath.animated_sprite.visible = true


func cancel_glance() -> void:
	_stop_pose()
	elapsed = 0.0


func _exit_tree() -> void:
	if is_instance_valid(head) and is_instance_valid(hall.kath):
		_stop_pose()
