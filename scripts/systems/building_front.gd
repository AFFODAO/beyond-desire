extends "res://scripts/systems/building_instance.gd"
class_name PixelBuildingFront
## Compatibility name for older callers. New street facades are authored as
## reusable scenes and should use PixelBuildingInstance directly.

@export var building_width := 180.0
@export var building_height := 150.0
@export var door_offset := 0.0
@export var wall_color := Color("d7b68a")
@export var roof_color := Color("76505b")

func _ready() -> void:
	building_size = Vector2(building_width, building_height)
	entrance_offset = door_offset
	super._ready()
