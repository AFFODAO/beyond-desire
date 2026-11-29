extends "res://scripts/systems/environment_prop.gd"
class_name PixelTreeProp

func _ready() -> void:
	prop_id = "tree"
	sprite_region = Rect2(208, 48, 32, 48)
	collision_size = Vector2(10, 12)
	collision_offset = Vector2(0, -6)
	super._ready()
