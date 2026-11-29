extends Node2D
class_name PixelBuildingInstance

@export var building_id := "building"
@export var display_name := "Building"
@export var building_size := Vector2(160, 144)
@export var facade_texture: Texture2D
@export var entrance_offset := 0.0

@onready var facade: Sprite2D = $Facade
@onready var doorway: Marker2D = $Doorway
@onready var top_wall: CollisionShape2D = $CollisionBody/TopWall
@onready var left_wall: CollisionShape2D = $CollisionBody/LeftWall
@onready var right_wall: CollisionShape2D = $CollisionBody/RightWall

func _ready() -> void:
	name = building_id
	add_to_group("building_facades")
	doorway.add_to_group("door_markers")
	facade.texture = facade_texture
	facade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	facade.position = Vector2(entrance_offset, -building_size.y / 2.0)
	if facade.texture:
		facade.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	doorway.position = Vector2(entrance_offset, -5.0)
	_update_wall(top_wall, Vector2(building_size.x, building_size.y - 58.0), Vector2(0, -(building_size.y + 58.0) / 2.0))
	var wall_left := -building_size.x / 2.0
	var wall_right := building_size.x / 2.0
	var gap_left := entrance_offset - 16.0
	var gap_right := entrance_offset + 16.0
	_update_wall(left_wall, Vector2(maxf(0.0, gap_left - wall_left), 58.0), Vector2((wall_left + gap_left) / 2.0, -29.0))
	_update_wall(right_wall, Vector2(maxf(0.0, wall_right - gap_right), 58.0), Vector2((gap_right + wall_right) / 2.0, -29.0))

func _update_wall(shape_node: CollisionShape2D, size: Vector2, at: Vector2) -> void:
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape_node.shape = rectangle
	shape_node.position = at
