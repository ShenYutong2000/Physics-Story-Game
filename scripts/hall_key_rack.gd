extends Sprite2D
## The hall and close shot share the painted board and key arrangement.

const Type := preload("res://scripts/prologue_typography.gd")

const SHEET := preload("res://prologue-asset-pack-v1/hall-closeups-v2/duty-keys-states.png")
const KEY_ART := preload("res://prologue-asset-pack-v1/hall-closeups-v2/layer-east-key.png")
const KIRI_FONT := Type.ENGRAVING
const DESTINATIONS := ["MACHINE ROOM", "KATH’S ROOM", "SERVICE ROAD"]
const HOOKS := [Vector2(201, 372), Vector2(441, 372), Vector2(681, 372)]
const TRAY := [Vector2(363, 743), Vector2(555, 743), Vector2(171, 743)]
const CLOSE_TRAY := [Vector2(365, 721), Vector2(565, 721), Vector2(165, 721)]
const CLOSE_REGION := Rect2(-115, 0, 1435, 946)
const TITLE := "GRAND ARCHIVE"
const TITLE_AREA := Rect2(331, 189, 225, 54)
const SHUFFLED := [2, 0, 1]
const EMPTY := [-1, -1, -1]
const SORTED := [0, 1, 2]
const PLATE := Color("d5a45e")
const INK := Color("4a3024")
const TAG_TINTS := [Color("ead0a3"), Color("efdbb5"), Color("d8b886")]
const TAG_ANGLES := [-0.05, 0.04, -0.12]
const TRAY_ANGLE := -1.38
const TRAY_TAG_AT := Vector2(53, -2)
const HUNG_TAG_AT := Vector2(16, 73)

var close_shot := false
var hook_points: Array = HOOKS
var tray_points: Array = TRAY
var tray_bounds := Rect2(110, 697, 666, 116)
var east_key_sorted := false
var keys: Array[Node2D] = []
var tags: Array[Node2D] = []
var hook_plates: Array[Node2D] = []
var brass: Array[Sprite2D] = []
var name_light: Sprite2D


func _ready() -> void:
	texture = SHEET
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	region_enabled = true
	if close_shot:
		tray_points = CLOSE_TRAY
		tray_bounds = Rect2(115, 696, 650, 67)
	region_rect = CLOSE_REGION if close_shot else Rect2(58, 88, 770, 646)
	offset = region_rect.position
	centered = false
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://scripts/keys_bare_nail.gdshader")
	wood.set_shader_parameter("close_shot", close_shot)
	wood.set_shader_parameter("hook_row", Vector2(HOOKS[0].x, HOOKS[1].x - HOOKS[0].x))
	material = wood
	name_light = _warm_light(Vector2(444, 216), Vector2(325, 88), 0.0)
	var title_size := 20
	while KIRI_FONT.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > TITLE_AREA.size.x - 10.0:
		title_size -= 1
	_label(self, TITLE, Rect2(TITLE_AREA.position + Vector2.DOWN, TITLE_AREA.size), title_size, Color("f3c788"))
	_label(self, TITLE, TITLE_AREA, title_size, INK)
	_draw_tray()
	for index in 3:
		var plaque := Node2D.new()
		plaque.position = Vector2(hook_points[index].x - 88.0, 543.0)
		add_child(plaque)
		hook_plates.append(plaque)
		_box(plaque, Rect2(0, 0, 176, 49), Color("704832"), 5)
		_box(plaque, Rect2(2, 2, 172, 44), PLATE, 4)
		_stamp(plaque, index, Vector2(17, 24), 1.22)
		_label(plaque, DESTINATIONS[index], Rect2(27, 3, 140, 43), 14, INK)
		var item := Node2D.new()
		add_child(item)
		keys.append(item)
		var metal := Sprite2D.new()
		metal.texture = KEY_ART
		metal.region_enabled = true
		metal.region_rect = Rect2(295, 80, 465, 1335)
		metal.centered = false
		metal.offset = Vector2(-205, -75)
		metal.scale = Vector2.ONE * 0.119
		metal.modulate = [Color.WHITE, Color("f6edda"), Color("dfc1a4")][index]
		var teeth := ShaderMaterial.new()
		teeth.shader = preload("res://scripts/hall_key_teeth.gdshader")
		teeth.set_shader_parameter("cut", index)
		metal.material = teeth
		item.add_child(metal)
		brass.append(metal)
		var tag := Node2D.new()
		item.add_child(tag)
		var cord := Line2D.new()
		cord.points = PackedVector2Array([Vector2(-15, -9), Vector2(-3, -5), Vector2(4, 8)])
		cord.width = 2.0
		cord.default_color = Color("a17044")
		cord.antialiased = true
		tag.add_child(cord)
		tags.append(tag)
		_box(tag, Rect2(0, 2, 45, 44), Color("51353a"), 6)
		_box(tag, Rect2(1, 0, 43, 43), TAG_TINTS[index], 6)
		_stamp(tag, index, Vector2(23, 24), 1.76)
	set_arrangement(EMPTY)


func set_sorted(value: bool, _animate: bool = true) -> void:
	set_arrangement(SORTED if value else EMPTY)


func set_arrangement(arrangement: Array) -> void:
	east_key_sorted = arrangement == SORTED
	for index in keys.size():
		pose_key(index, arrangement[index])


func pose_key(index: int, hook: int) -> void:
	var anchor: Vector2 = tray_points[index] if hook < 0 else hook_points[hook]
	keys[index].position = anchor
	keys[index].rotation = 0
	keys[index].z_index = 0
	brass[index].rotation = TRAY_ANGLE if hook < 0 else 0.0
	brass[index].position = Vector2(-2, 0) if hook < 0 else Vector2.ZERO
	tags[index].position = TRAY_TAG_AT if hook < 0 else HUNG_TAG_AT
	tags[index].rotation = TAG_ANGLES[index]


func _draw_tray() -> void:
	# Use the same wood and rim in both views, with a shallower projection in the close shot.
	var at := tray_bounds.position
	var extent := tray_bounds.size
	var inset := Vector2(13, 9) if close_shot else Vector2(18, 9)
	var inner := Rect2(at + inset, extent - inset * 2.0)
	_box(self, tray_bounds, Color("422831"), 10)
	_box(self, Rect2(at + Vector2(4, 1), extent - Vector2(8, 6)), Color("aa6f48"), 8)
	_box(self, inner, Color("51353a"), 5)
	var grain := Sprite2D.new()
	grain.texture = SHEET
	grain.region_enabled = true
	grain.region_rect = Rect2(128, 831, 630, 50)
	grain.centered = false
	grain.position = inner.position + Vector2(0, 2)
	grain.scale = (inner.size - Vector2(0, 5)) / grain.region_rect.size
	grain.modulate = Color(0.64, 0.53, 0.54, 0.73)
	add_child(grain)
	_warm_light(inner.get_center(), inner.size, 0.20)
	for anchor: Vector2 in tray_points:
		var wear := Line2D.new()
		wear.position = anchor + Vector2(6, 10)
		wear.points = PackedVector2Array([Vector2.ZERO, Vector2(38, 1), Vector2(80, 8), Vector2(129, 19)])
		wear.width = 3.0
		wear.default_color = Color(0.85, 0.58, 0.35, 0.18)
		wear.antialiased = true
		add_child(wear)
	_box(self, Rect2(inner.position.x, inner.end.y - 2, inner.size.x, 7), Color("c98a56"), 4)


func _warm_light(at: Vector2, extent: Vector2, opacity: float) -> Sprite2D:
	var soft_edge := Gradient.new()
	soft_edge.colors = PackedColorArray([Color(1.0, 0.68, 0.28, 1.0), Color(1.0, 0.68, 0.28, 0.0)])
	var texture_map := GradientTexture2D.new()
	texture_map.gradient = soft_edge
	texture_map.fill = GradientTexture2D.FILL_RADIAL
	texture_map.fill_from = Vector2(0.5, 0.5)
	texture_map.fill_to = Vector2(1.0, 0.5)
	var glow := Sprite2D.new()
	glow.texture = texture_map
	glow.position = at
	glow.scale = extent / texture_map.get_size()
	glow.modulate.a = opacity
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = paint
	add_child(glow)
	return glow


func _box(parent: Node, area: Rect2, tint: Color, rounding: int) -> void:
	var panel := Panel.new()
	panel.position = area.position
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := StyleBoxFlat.new()
	paint.bg_color = tint
	paint.set_corner_radius_all(rounding)
	panel.add_theme_stylebox_override("panel", paint)
	parent.add_child(panel)


func _label(parent: Node, caption: String, area: Rect2, point_size: int, tint: Color) -> void:
	var label := Label.new()
	label.text = caption
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", KIRI_FONT)
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)


func _stamp(parent: Node, index: int, at: Vector2, stamp_scale: float) -> void:
	var paths: Array = [
		[[Vector2(0,-8),Vector2(2,-2),Vector2(8,0),Vector2(2,2),Vector2(0,8),Vector2(-2,2),Vector2(-8,0),Vector2(-2,-2),Vector2(0,-8)]],
		[[Vector2(-7,6),Vector2(-3,6),Vector2(-3,2),Vector2(1,2),Vector2(1,-2),Vector2(5,-2),Vector2(5,-6),Vector2(8,-6)]],
		[[Vector2(-6,7),Vector2(-6,0),Vector2(-5,-4),Vector2(-2,-7),Vector2(2,-7),Vector2(5,-4),Vector2(6,0),Vector2(6,7)]]]
	for path: Array in paths[index]:
		var line := Line2D.new()
		line.points = PackedVector2Array(path)
		line.width = 2
		line.default_color = INK
		line.antialiased = true
		line.position = at
		line.scale = Vector2.ONE * stamp_scale
		parent.add_child(line)
