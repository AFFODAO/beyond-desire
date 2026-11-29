extends Node
## Check the same authored instances that are used during play.
const SIZES := {"protagonist_house": Vector2(180,159),
	"cafe": Vector2(174,151),
	"market": Vector2(218,92),
	"florist": Vector2(146,154),
	"arcade": Vector2(152,138),
	"restaurant": Vector2(178,149),
	"residential": Vector2(172,115),
	"yuna_house": Vector2(108,107),
	"reina_house": Vector2(116,113),
	"akira_house": Vector2(111,107)}

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var street := preload("res://scenes/world/test_street.tscn").instantiate()
	street.player_autosave_enabled = false
	add_child(street)
	var art_paths := []
	for id in SIZES:
		var building: PixelBuildingInstance = street.get_node("YSortedActors/" + id)
		assert(building.building_id == id)
		assert(building.facade.get_rect().size == SIZES[id])
		assert(not art_paths.has([building.facade.texture.resource_path, building.facade.region_rect]))
		art_paths.append([building.facade.texture.resource_path, building.facade.region_rect])
		var sill := building.door_position
		assert(Geometry2D.is_point_in_polygon(sill + Vector2.UP, building.footprint.polygon))
		assert(not Geometry2D.is_point_in_polygon(sill + Vector2.DOWN, building.footprint.polygon))
		assert(ResourceLoader.exists(building.entrance_trigger.destination_scene))
	print("Building facade checks passed for all ten authored thresholds and textures")
	get_tree().quit()
