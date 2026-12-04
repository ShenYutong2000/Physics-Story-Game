extends Sprite2D
## Move the original over-the-shoulder pose as one piece about the key ring.

const REST_GRIP := Vector2(1326, 388)
const PORTRAIT_SCALE := 2.55 * 1.15
const GRIP := Vector2(372, 168)

var grip_at := REST_GRIP
var gripping := false


func _ready() -> void:
	texture = preload("res://prologue-asset-pack-v1/characters/kath-climb.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	region_enabled = true
	region_rect = Rect2(41, 80, 414, 737)
	centered = false
	offset = -GRIP
	scale = Vector2(-PORTRAIT_SCALE, PORTRAIT_SCALE)
	z_index = 1
	reset_pose()


func reset_pose() -> void:
	pose(REST_GRIP, false)


func pose(point: Vector2, holding_key: bool) -> void:
	grip_at = point
	position = point
	gripping = holding_key
