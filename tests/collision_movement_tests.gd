extends Node
## Headless physics regression coverage. The world export disables player autosave.

const STREET_SCENE := preload("res://scenes/world/test_street.tscn")
const INTERIOR_SCENE := preload("res://scenes/world/interior.tscn")
const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const NPC_SCENE := preload("res://scenes/characters/npc.tscn")

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var street := STREET_SCENE.instantiate()
	street.set("exterior", true)
	street.set("player_autosave_enabled", false)
	add_child(street)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var actors := street.get_node("YSortedActors") as Node2D
	var player := actors.get_node("Player") as PlayerCharacter
	assert(player.collision_layer == 2 and player.collision_mask == 1, "Player collides with world solids, not NPCs")
	player.global_position = Vector2(70, 180)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(-100, 0)), "Town perimeter blocks the player")

	var expected_buildings := ["protagonist_house", "cafe", "market", "florist", "residential", "restaurant", "arcade", "yuna_house", "reina_house", "akira_house"]
	for building_id in expected_buildings:
		var building := actors.get_node(building_id) as PixelBuildingInstance
		var door := building.get_node("Doorway") as Marker2D
		player.global_position = door.global_position + Vector2(0, 28)
		await get_tree().physics_frame
		assert(not player.test_move(player.global_transform, Vector2(0, -24)), "%s doorway gap remains traversable" % building_id)
		player.global_position = door.global_position + Vector2(32, 28)
		await get_tree().physics_frame
		assert(player.test_move(player.global_transform, Vector2(0, -80)), "%s facade blocks beside its doorway" % building_id)
	var car := actors.get_node("parked_car") as EnvironmentProp
	player.global_position = car.global_position + Vector2(0, 14)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(0, -16)), "Parked car blocks its visible footprint")
	var tree := _find_prop(actors, "tree")
	player.global_position = tree.global_position + Vector2(0, 20)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(0, -24)), "Tree trunk blocks its ground footprint")
	var bench := _find_prop(actors, "bench")
	player.global_position = bench.global_position + Vector2(0, 14)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(0, -16)), "Park bench blocks its ground footprint")
	street.queue_free()
	await get_tree().process_frame

	GameManager.current_location = "cafe"
	GameManager.current_title = "CafÃ© da Esquina"
	var cafe := INTERIOR_SCENE.instantiate()
	cafe.set("player_autosave_enabled", false)
	add_child(cafe)
	await get_tree().physics_frame
	await get_tree().physics_frame
	actors = cafe.get_node("YSortedActors") as Node2D
	player = actors.get_node("Player") as PlayerCharacter
	player.global_position = Vector2(320, 303)
	await get_tree().physics_frame
	assert(not player.test_move(player.global_transform, Vector2(0, 24)), "Interior exit opening is unobstructed")
	player.global_position = Vector2(50, 180)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(-30, 0)), "Interior side wall matches room boundary")
	player.global_position = Vector2(522, 276)
	await get_tree().physics_frame
	assert(not player.test_move(player.global_transform, Vector2(0, 1)), "Cafe shop interaction point is reachable")
	assert(player.test_move(player.global_transform, Vector2(0, -14)), "Cafe counter blocks movement behind the counter")
	var npc := NPC_SCENE.instantiate() as CityNPC
	npc.position = player.position + Vector2(0, 20)
	actors.add_child(npc)
	await get_tree().physics_frame
	assert(not player.test_move(player.global_transform, Vector2(0, 16)), "NPC body does not form a blocking crowd wall")
	cafe.queue_free()
	await get_tree().process_frame

	GameManager.current_location = "shop"
	GameManager.current_title = "Mercado do Bairro"
	var market := INTERIOR_SCENE.instantiate()
	market.set("player_autosave_enabled", false)
	add_child(market)
	await get_tree().physics_frame
	await get_tree().physics_frame
	actors = market.get_node("YSortedActors") as Node2D
	player = actors.get_node("Player") as PlayerCharacter
	player.global_position = Vector2(180, 281)
	await get_tree().physics_frame
	assert(not player.test_move(player.global_transform, Vector2(0, 1)), "Market work interaction point is reachable")
	player.global_position = Vector2(319, 281)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(0, -14)), "Market counter has a solid collision")
	assert(not player.test_move(player.global_transform, Vector2(0, 1)), "Market checkout interaction point is reachable")
	market.queue_free()
	await get_tree().process_frame

	GameManager.current_location = "house"
	var home: Node = load("res://scenes/world/starting_house.tscn").instantiate()
	home.set("player_autosave_enabled", false)
	add_child(home)
	await get_tree().physics_frame
	await get_tree().physics_frame
	actors = home.get_node("YSortedActors") as Node2D
	player = actors.get_node("Player") as PlayerCharacter
	player.global_position = Vector2(117, 219)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(0, 1)), "House bed has a compact furniture blocker")
	player.global_position = Vector2(190, 205)
	await get_tree().physics_frame
	assert(not player.test_move(player.global_transform, Vector2(0, 1)), "Sleep interaction remains accessible beside the bed")
	assert(not player.test_move(player.global_transform, Vector2(0, -2)), "New Game house spawn is clear of furniture")
	home.queue_free()
	await get_tree().process_frame

	for location in ["restaurant", "entertainment", "residential", "heroine_yuna", "park"]:
		GameManager.current_location = location
		GameManager.current_title = "Mercado do Bairro" if location == "shop" else location
		var interior: Node = INTERIOR_SCENE.instantiate()
		interior.set("player_autosave_enabled", false)
		add_child(interior)
		await get_tree().physics_frame
		await get_tree().physics_frame
		actors = interior.get_node("YSortedActors") as Node2D
		player = actors.get_node("Player") as PlayerCharacter
		var spawn := Vector2(320, 300) if location == "residential" else Vector2(320, 285)
		player.global_position = spawn
		await get_tree().physics_frame
		assert(not player.test_move(player.global_transform, Vector2(0, 2)), "%s entrance spawn has no furniture overlap" % location)
		interior.queue_free()
		await get_tree().process_frame

	GameManager.current_location = "beach"
	GameManager.current_title = "Praia"
	var beach: Node = INTERIOR_SCENE.instantiate()
	beach.set("player_autosave_enabled", false)
	add_child(beach)
	await get_tree().physics_frame
	await get_tree().physics_frame
	actors = beach.get_node("YSortedActors") as Node2D
	player = actors.get_node("Player") as PlayerCharacter
	player.global_position = Vector2(320, 285)
	await get_tree().physics_frame
	assert(not player.test_move(player.global_transform, Vector2(0, 24)), "Beach sand path is not blocked by indoor boundaries")
	player.global_position = Vector2(320, 50)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(0, 25)), "Beach ocean edge blocks entry into the water")
	player.global_position = Vector2(12, 200)
	await get_tree().physics_frame
	assert(player.test_move(player.global_transform, Vector2(-20, 0)), "Beach left edge prevents leaving the map")
	beach.queue_free()
	await get_tree().process_frame

	await _test_npc_obstacle_avoidance()

	print("Collision and movement checks passed: perimeter, 10 facade doors, props, house spawn, all interior spawns, beach shoreline and edges, reachable interactions, actor masks, and NPC obstacle avoidance")
	get_tree().quit(0)

func _find_prop(parent: Node, requested_id: String) -> EnvironmentProp:
	for node in parent.find_children("*", "EnvironmentProp", true, false):
		var prop := node as EnvironmentProp
		if prop.prop_id == requested_id:
			return prop
	assert(false, "Environment prop exists: %s" % requested_id)
	return null

func _test_npc_obstacle_avoidance() -> void:
	var wall := StaticBody2D.new()
	wall.position = Vector2(130, 100)
	var wall_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(20, 44)
	wall_shape.shape = rectangle
	wall.add_child(wall_shape)
	add_child(wall)
	var npc := NPC_SCENE.instantiate() as CityNPC
	npc.resident_appearance = "resident_auburn"
	npc.character_name = "Path test resident"
	add_child(npc)
	await get_tree().process_frame
	npc.position = Vector2(100, 100)
	npc._schedule_mode = "work"
	npc._route = [Vector2(160, 100)]
	npc._route_index = 0
	for _frame in range(90):
		await get_tree().physics_frame
	assert(npc.position.distance_to(Vector2(100, 100)) > 20.0, "NPC steering makes progress around a solid obstacle")
	npc.queue_free()
	wall.queue_free()
	await get_tree().process_frame
