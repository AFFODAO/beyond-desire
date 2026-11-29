extends Node2D
class_name EnvironmentProp

const PROP_ATLAS := preload("res://assets/world/props/environment_props.png")
@export var prop_id := "prop"
@export var sprite_region := Rect2(0, 0, 16, 16)
@export var collision_size := Vector2.ZERO
@export var collision_offset := Vector2.ZERO

@onready var sprite: Sprite2D = $Sprite
@onready var hitbox: CollisionShape2D = $StaticBody2D/CollisionShape2D

func _ready() -> void:
	name = prop_id
	add_to_group("environment_props")
	sprite.texture = PROP_ATLAS
	sprite.region_enabled = true
	sprite.region_rect = sprite_region
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = Vector2(0, -sprite_region.size.y / 2.0)
	if collision_size.x > 0.0 and collision_size.y > 0.0:
		var rectangle := RectangleShape2D.new()
		rectangle.size = collision_size
		hitbox.shape = rectangle
		hitbox.position = collision_offset
	else:
		hitbox.disabled = true
