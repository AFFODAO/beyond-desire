extends Node2D
class_name PixelBuildingInstance

@export var building_id := "building"
@export var display_name := "Building"
@onready var facade: Sprite2D = $Facade
@onready var entrance_trigger: DoorController = $EntranceTrigger
@onready var footprint: CollisionPolygon2D = $CollisionBody/Footprint

var door_position: Vector2:
	get: return entrance_trigger.position
var exterior_return_position: Vector2:
	get: return $EntranceTrigger/ExteriorReturnPosition.global_position
