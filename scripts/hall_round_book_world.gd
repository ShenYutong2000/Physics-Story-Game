extends Node2D
## Closed personal notebook at Kath's waist. The room owns input and the one-time cue.

const Type := preload("res://scripts/prologue_typography.gd")

const NOTEBOOK_ICON: Texture2D = preload("res://prologue-asset-pack-v1/ui/notebook-opening-icon.png")
const PROMPT_FONT: Font = Type.CONTROLS
const OUTLINE: Shader = preload("res://scripts/hall_notebook_cue.gdshader")
const CATCH_AT := 0.4
const CUE_ENTRANCE_SECONDS := 0.3
const ICON_Y := 40.0

var elapsed := 1.5
var cue_intro_age := CUE_ENTRANCE_SECONDS
var prompting := false
var in_hand := false
var cue := Control.new()
var prompt := RichTextLabel.new()
var icon := TextureRect.new()


func _ready() -> void:
	z_index = 3
	var hud := CanvasLayer.new()
	hud.layer = 34
	add_child(hud)
	hud.add_child(cue)
	cue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cue.offset_left = -290.0
	cue.offset_top = -210.0
	cue.offset_right = -8.0
	cue.offset_bottom = -6.0
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue.modulate.a = 0.0
	cue.hide()

	prompt.position = Vector2.ZERO
	prompt.size = Vector2(270, 40)
	prompt.bbcode_enabled = true
	prompt.scroll_active = false
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.add_theme_font_override("normal_font", PROMPT_FONT)
	prompt.add_theme_font_size_override("normal_font_size", 25)
	prompt.add_theme_color_override("default_color", Color.WHITE)
	cue.add_child(prompt)

	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = NOTEBOOK_ICON
	# Keep the previous screen-space center as the icon grows.
	icon.position = Vector2(124, ICON_Y)
	icon.size = Vector2(156, 156)
	var ink := ShaderMaterial.new()
	ink.shader = OUTLINE
	icon.material = ink
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate.a = 0.85
	cue.add_child(icon)


func begin_intro() -> void:
	elapsed = 0.0
	cue_intro_age = 0.0


func pose(delta: float, facing_left: bool, walking: bool, finishing: bool = false) -> void:
	elapsed = 1.5 if walking else minf(1.5, elapsed + delta)
	var lift := smoothstep(CATCH_AT, 1.0, elapsed)
	var side := -1.0 if facing_left else 1.0
	in_hand = (prompting or finishing) and not walking and elapsed >= CATCH_AT
	position = Vector2(side * (18 + 37 * lift), -106 - 65 * lift) if in_hand else Vector2(side * 22, -106)
	queue_redraw()


func update_cue(delta: float, roaming: bool, key: String) -> void:
	var caption := "[right][font_size=34]%s[/font_size] · Open notebook[/right]" % key
	if prompt.text != caption:
		prompt.text = caption
	var show_cue := roaming and prompting and elapsed >= CATCH_AT
	if show_cue:
		cue_intro_age = minf(cue_intro_age + delta, CUE_ENTRANCE_SECONDS)
	var entrance := smoothstep(0.0, CUE_ENTRANCE_SECONDS, cue_intro_age)
	icon.position.y = ICON_Y + (1.0 - entrance) * 8.0
	cue.modulate.a = move_toward(cue.modulate.a, entrance if show_cue else 0.0, delta / 0.16)
	cue.visible = cue.modulate.a > 0.0
	prompt.visible = cue_intro_age >= CUE_ENTRANCE_SECONDS


func hit(canvas_point: Vector2) -> bool:
	if prompting and cue.visible:
		if icon.get_global_rect().has_point(canvas_point) or (prompt.visible and prompt.get_global_rect().has_point(canvas_point)):
			return true
	var local := get_global_transform_with_canvas().affine_inverse() * canvas_point
	return Rect2(-29, -31, 60, 64).has_point(local)


func _draw() -> void:
	# The reading frame already paints the notebook between her hands.
	if in_hand:
		draw_line(Vector2(0, 8), Vector2(-4, 21), Color("468783"), 3.0)
		return
	draw_rect(Rect2(-20,-16,41,37), Color("ddc8a3"))
	draw_rect(Rect2(-22,-19,41,37), Color("573948"))
	draw_rect(Rect2(-17,-15,31,29), Color("ba9568"), false, 1.0)
	draw_rect(Rect2(6,-19,5,42), Color("468783"))
	var flutter := sin(minf(elapsed,0.4) * PI / 0.4) * 13.0
	draw_colored_polygon(PackedVector2Array([Vector2(3,-19), Vector2(16,-25-flutter), Vector2(18,-19)]), Color("ffe7af"))
