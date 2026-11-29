extends Node
## Headless coverage for terrain layers, environment props and the beach shore.

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var town := (load("res://scenes/world/layers/town_terrain.tscn") as PackedScene).instantiate()
	add_child(town)
	await get_tree().process_frame
	var ground := town.get_node("Ground") as TileMapLayer
	var paths := town.get_node("Paths") as TileMapLayer
	var marks := town.get_node("RoadMarkings") as TileMapLayer
	var water := town.get_node("Water") as TileMapLayer
	assert(ground.tile_set.tile_size == Vector2i(16, 16), "Town terrain uses the 16 px TileSet standard")
	assert(ground.get_cell_atlas_coords(Vector2i(10, 20)).x == 4, "East-west road is paved asphalt")
	assert(ground.get_cell_atlas_coords(Vector2i(39, 5)).x == 4, "North-south avenue is continuous")
	assert(ground.get_cell_atlas_coords(Vector2i(10, 16)).x == 5, "Roadside sidewalks have dedicated paving")
	assert(ground.get_cell_atlas_coords(Vector2i(35, 12)).x == 6, "Town square uses plaza paving")
	assert(paths.get_cell_source_id(Vector2i(55, 21)) == 0, "Park paths have their own TileMapLayer")
	assert(marks.get_cell_source_id(Vector2i(38, 16)) == 0, "Pedestrian crossings use a separate marking layer")
	for entrance_cell in [Vector2i(9, 15), Vector2i(9, 40), Vector2i(23, 40), Vector2i(45, 40), Vector2i(56, 40), Vector2i(65, 40), Vector2i(73, 40)]:
		assert(paths.get_cell_source_id(entrance_cell) == 0, "Facade entrances connect to a walkable frontage path: %s" % entrance_cell)
	assert(ground.get_cell_atlas_coords(Vector2i(77, 12)).x == 9, "Beach transition has a shoreline tile")
	assert(water.get_cell_source_id(Vector2i(78, 12)) == 0, "Coastal water is painted and walk-blocked")
	var pond := town.get_node("GardenPond/Bank") as CollisionPolygon2D
	assert(pond.polygon.size() > 12 and Geometry2D.is_point_in_polygon(Vector2.ZERO, pond.polygon), "The garden pond has a shaped, solid bank")
	assert(water.get_cell_source_id(Vector2i(69, 24)) == -1, "Square water tiles do not protrude behind the pond")
	var first_water_frame := water.get_cell_atlas_coords(Vector2i(78, 12)).x
	await get_tree().create_timer(0.48).timeout
	assert(water.get_cell_atlas_coords(Vector2i(78, 12)).x != first_water_frame, "Coastal water animates at a throttled interval")

	for prop_id in ["tree_prop", "street_lamp", "bench", "trash_bin", "town_sign", "flowerbed", "shrub", "parked_car", "fence", "fountain", "mailbox", "hydrant", "parasol"]:
		var prop_scene := load("res://scenes/world/props/%s.tscn" % prop_id) as PackedScene
		assert(prop_scene != null, "Reusable environment prop scene loads: %s" % prop_id)
		var prop := prop_scene.instantiate() as Node2D
		add_child(prop)
		await get_tree().process_frame
		assert((prop.get_node("Sprite") as Sprite2D).texture != null, "Prop artwork loads: %s" % prop_id)
		prop.queue_free()
		await get_tree().process_frame

	var beach := (load("res://scenes/world/layers/beach_environment.tscn") as PackedScene).instantiate()
	add_child(beach)
	await get_tree().process_frame
	var beach_ground := beach.get_node("Sand") as TileMapLayer
	var beach_shore := beach.get_node("Shoreline") as TileMapLayer
	assert(beach_ground.get_cell_atlas_coords(Vector2i(20, 15)).x == 7, "Beach walkable area uses sand tiles")
	assert(beach_shore.get_cell_atlas_coords(Vector2i(20,18)).x == 28, "Boardwalk connects the return to town and the strand")
	var bank := beach.get_node("WaterBoundary/Sea") as CollisionPolygon2D
	assert(bank.polygon.size() > 12, "Curved beach shoreline builds a solid ocean")
	var phase: int = beach.phase
	await get_tree().create_timer(0.48).timeout
	assert(phase != beach.phase, "Foam and shallow water animate")
	town.queue_free()
	beach.queue_free()
	print("World environment checks passed: terrain, roads, paths, props, beach, and water animation")
	get_tree().quit(0)
