extends Sprite2D
## The proximity cue used while exploring S01.

const Type := preload("res://scripts/prologue_typography.gd")

const SIZE := 46.0 * 1.2
const OPACITY := 0.85
const KEY_GAP := 8.0
const PROMPT_FONT := Type.CONTROLS
const ART := "res://prologue-asset-pack-v1/ui/interaction-icons/"
const TEXTURES := {
	&"observe": preload(ART + "observe.png"),
	&"operate": preload(ART + "operate.png"),
	&"travel": preload(ART + "travel.png"),
	&"talk": preload(ART + "talk.png"),
}
const VERBS := {
	&"observe": "Observe",
	&"operate": "Interact",
	&"travel": "Enter",
	&"talk": "Talk",
}

var kind: StringName = &""
var key_hint: Label


func _ready() -> void:
	scale = Vector2.ONE * (SIZE / 128.0)
	self_modulate.a = OPACITY
	key_hint = Label.new()
	key_hint.add_theme_font_override("font", PROMPT_FONT)
	key_hint.add_theme_font_size_override("font_size", 26)
	key_hint.add_theme_color_override("font_color", Color.WHITE)
	key_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_hint.scale = Vector2.ONE / scale.x
	key_hint.position = Vector2(SIZE * 0.5 + KEY_GAP, -SIZE * 0.5) / scale.x
	key_hint.size.y = SIZE
	add_child(key_hint)
	hide()


func present(next_kind: StringName, anchor: Vector2, key_label := "") -> void:
	if kind != next_kind:
		kind = next_kind
		texture = TEXTURES[kind]
	var margin := Vector2.ONE * (SIZE * 0.5)
	key_hint.text = "%s  %s" % [key_label, VERBS[kind]] if not key_label.is_empty() else ""
	key_hint.visible = not key_label.is_empty()
	var far_edge := get_viewport_rect().size - margin
	if key_hint.visible:
		far_edge.x -= KEY_GAP + key_hint.get_combined_minimum_size().x
	position = anchor.clamp(margin, far_edge)
	show()


func hit(point: Vector2) -> bool:
	return visible and position.distance_squared_to(point) <= pow(SIZE * 0.6, 2.0)
