extends Node
## Headless checks for distinct facade scenes, doorway clearance and destinations.

const BUILDING_DATA := [
	["protagonist_house", 188, 150, -1.0, "res://scenes/world/starting_house.tscn"],
	["cafe", 174, 150, 6.0, "res://scenes/world/interior.tscn"],
	["market", 178, 150, 4.0, "res://scenes/world/interior.tscn"],
	["florist", 228, 150, -14.0, "res://scenes/world/interior.tscn"],
	["residential", 178, 142, -3.0, "res://scenes/world/interior.tscn"],
	["restaurant", 176, 142, 1.0, "res://scenes/world/interior.tscn"],
	["arcade", 174, 142, 0.0, "res://scenes/world/interior.tscn"],
	["yuna_house", 72, 142, 0.0, "res://scenes/world/interior.tscn"],
	["reina_house", 72, 142, 0.0, "res://scenes/world/interior.tscn"],
	["akira_house", 72, 142, 0.0, "res://scenes/world/interior.tscn"]
]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var street_packed := load("res://scenes/world/test_street.tscn") as PackedScene
	assert(street_packed != null, "Street scene and world builder script load")
	assert(load("res://scenes/world/starting_house.tscn") is PackedScene, "Protagonist interior loads")
	assert(load("res://scenes/world/interior.tscn") is PackedScene, "Shared interior scene loads")
	var street := street_packed.instantiate()
	street.set("exterior", true)
	var sorted_actors := Node2D.new()
	sorted_actors.y_sort_enabled = true
	street.add_child(sorted_actors)
	street.set("_actors", sorted_actors)
	street.call("_build_exterior_props")
	street.call("_build_district_interactions")
	var expected_doors := {
		"Casa do protagonista": ["res://scenes/world/starting_house.tscn", Vector2(190, 205)],
		"Café da Esquina": ["res://scenes/world/interior.tscn", Vector2(320, 285)],
		"Mercado do Bairro": ["res://scenes/world/interior.tscn", Vector2(320, 285)],
		"Floricultura": ["res://scenes/world/interior.tscn", Vector2(320, 285)],
		"Distrito residencial": ["res://scenes/world/interior.tscn", Vector2(320, 300)],
		"Restaurante": ["res://scenes/world/interior.tscn", Vector2(320, 285)],
		"Distrito de entretenimento": ["res://scenes/world/interior.tscn", Vector2(320, 285)],
		"Casa da Yuna": ["res://scenes/world/interior.tscn", Vector2(320, 285)],
		"Casa da Reina": ["res://scenes/world/interior.tscn", Vector2(320, 285)],
		"Casa da Akira": ["res://scenes/world/interior.tscn", Vector2(320, 285)]
	}
	var found_doors: Dictionary = {}
	for node in street.get_children():
		if node is WorldInteractable and node.action == "travel" and expected_doors.has(node.title):
			found_doors[node.title] = node
	assert(found_doors.size() == expected_doors.size(), "All ten facade entrances create a route interaction")
	for title in expected_doors:
		var door := found_doors[title] as WorldInteractable
		assert(door.destination_scene == expected_doors[title][0], "%s routes to the existing interior" % title)
		assert(door.destination_spawn == expected_doors[title][1], "%s retains its original interior spawn" % title)
	street.free()
	var art_paths: Array[String] = []
	for spec in BUILDING_DATA:
		var scene_path := "res://scenes/world/buildings/%s.tscn" % spec[0]
		assert(ResourceLoader.exists(scene_path), "Building scene exists: %s" % spec[0])
		assert(ResourceLoader.exists(spec[4]), "Door destination exists: %s" % spec[4])
		var packed := load(scene_path) as PackedScene
		var building := packed.instantiate() as PixelBuildingInstance
		add_child(building)
		await get_tree().process_frame
		assert(building.building_size == Vector2(spec[1], spec[2]), "Footprint uses the established town scale")
		assert(is_instance_valid(building.facade.texture), "Facade art loads: %s" % spec[0])
		assert(building.facade.texture.get_width() == int(spec[1]) and building.facade.texture.get_height() == int(spec[2]), "Facade art matches its footprint")
		assert(not art_paths.has(building.facade.texture.resource_path), "Every building uses distinct art")
		art_paths.append(building.facade.texture.resource_path)
		assert(building.doorway.position == Vector2(spec[3], -5.0), "Doorway marker is centered on the visible entrance")
		var top_shape := building.get_node("CollisionBody/TopWall") as CollisionShape2D
		var left_shape := building.get_node("CollisionBody/LeftWall") as CollisionShape2D
		var right_shape := building.get_node("CollisionBody/RightWall") as CollisionShape2D
		assert(top_shape.shape is RectangleShape2D and (top_shape.shape as RectangleShape2D).size == Vector2(spec[1], spec[2] - 58), "Upper facade collision follows the building footprint")
		assert(absf((left_shape.position.x + (left_shape.shape as RectangleShape2D).size.x / 2.0) - (spec[3] - 16.0)) < 0.01, "Left collision leaves 32 px doorway clearance")
		assert(absf((right_shape.position.x - (right_shape.shape as RectangleShape2D).size.x / 2.0) - (spec[3] + 16.0)) < 0.01, "Right collision leaves 32 px doorway clearance")
		building.queue_free()
		await get_tree().process_frame
	print("Building facade checks passed: %d unique scenes, art, collision gaps, and destinations" % BUILDING_DATA.size())
	get_tree().quit(0)
