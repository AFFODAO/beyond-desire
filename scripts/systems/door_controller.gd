class_name DoorController
extends Area2D
## The Area covers the walkable side of the sill. The facade/room supplies the solid.
@export var prompt := "Entrar"
@export_file("*.tscn") var destination_scene := "res://scenes/world/interior.tscn"
@export var destination_spawn := Vector2(320, 279)
@export var is_exit := false

func use(player: PlayerCharacter) -> void:
	if player.arrival_lock > 0.0 or GameManager.door_facing != Vector2.ZERO or not overlaps_body(player):
		return
	var building := get_parent() as PixelBuildingInstance
	var title := "Rua principal" if is_exit else building.display_name
	var target := destination_scene
	var spawn := GameManager.return_position if is_exit else destination_spawn
	var building_id := ""
	var outside := Vector2.ZERO
	if not is_exit:
		building_id = building.building_id
		outside = building.exterior_return_position
	var heading := player.facing
	if GameManager.travel_to(target, spawn, "", title, true):
		GameManager.door_facing = heading
		if is_exit:
			GameManager.arriving_at_building = GameManager.return_building_id
		else:
			GameManager.return_building_id = building_id
			GameManager.return_scene = GameManager.STREET_SCENE
			GameManager.return_position = outside
