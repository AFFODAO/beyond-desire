extends Node
## Photograph identical playable world views for visual review. The save slot is isolated.
const VIEWS := [
	["house","Casa do protagonista",190,205],["street","Rua principal",320,247],
	["street","Rua principal",990,640],["street","Rua principal",1000,380],
	["cafe","Café da Esquina",320,279],["shop","Mercado do Bairro",320,279],
	["shop","Floricultura",320,279],["restaurant","Restaurante",320,279],
	["entertainment","Distrito de entretenimento",320,279],["heroine_akira","Casa da Akira",320,279],
	["heroine_yuna","Casa da Yuna",320,279],["heroine_reina","Casa da Reina",320,279],
	["residential","Distrito residencial",320,279],["beach","Praia",320,285],["park","Parque",320,279]
]

var failures := 0
func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	reparent(get_tree().root)
	var slot := OS.get_environment("TEMP").path_join("district-%s.json" % OS.get_process_id())
	SaveManager.save_path = slot
	var directory := OS.get_environment("BD_CAPTURE")
	if directory != "": DirAccess.make_dir_recursive_absolute(directory)
	var index := 0
	for view in VIEWS:
		GameManager.current_location = view[0]
		GameManager.current_title = view[1]
		var scene := GameManager.STREET_SCENE if view[0] == "street" else GameManager.INTERIOR_SCENE
		if view[0] == "house": scene = GameManager.HOUSE_SCENE
		GameManager.change_scene(scene, Vector2(view[2],view[3]))
		await get_tree().scene_changed
		for tick in 5: await get_tree().physics_frame
		var player: PlayerCharacter = get_tree().get_first_node_in_group("player")
		var collider: CollisionShape2D = player.get_node("CollisionShape2D")
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = collider.shape
		query.transform = collider.global_transform
		query.collision_mask = 1
		_check(player.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty(), str(view))
		if directory != "":
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			assert(img.save_png(directory.path_join("%02d-%s.png" % [index,view[0]])) == OK)
		if index not in [2,3]:
			_check_access(player, str(view[1]))
		if index == 1: await _check_schedules()
		index += 1
	await _check_beach_trip()
	await _check_indoor_visits()
	DirAccess.remove_absolute(slot)
	print("Reviewed ", index, " district views")
	get_tree().quit(1 if failures else 0)

# Flood from the player's actual feet using swept capsule motions, including the
# final step into a prompt's range. Isolated pockets cannot satisfy this test.
func _check_access(player: PlayerCharacter, title: String) -> void:
	var street: bool = get_tree().current_scene.exterior == true
	var bounds := Rect2(Vector2.ZERO, Vector2(1280,720) if street else Vector2(640,360))
	var start := player.global_position
	var visited := {Vector2i.ZERO:true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var targets: Array[Vector2] = []
	var radii: Array[float] = []
	var names: Array[String] = []
	for item: WorldInteractable in get_tree().get_nodes_in_group("interactables"):
		targets.append(item.global_position)
		radii.append(item.interaction_radius)
		names.append(item.prompt)
	for door: DoorController in get_tree().get_nodes_in_group("door_triggers"):
		targets.append(door.to_global(Vector2(0,13)))
		radii.append(11.0)
		names.append(door.prompt)
	for npc: CityNPC in get_tree().get_nodes_in_group("npcs"):
		targets.append(npc.global_position)
		radii.append(28.0)
		names.append(npc.character_name)
	var head := 0
	while head < queue.size() and not targets.is_empty():
		var cell := queue[head]
		head += 1
		var at := start + Vector2(cell)*8
		for i in range(targets.size()-1,-1,-1):
			if at.distance_to(targets[i]) < radii[i]:
				targets.remove_at(i)
				radii.remove_at(i)
				names.remove_at(i)
		for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next := cell+d
			var step := Vector2(d)*8
			if visited.has(next) or not bounds.has_point(at+step): continue
			if player.test_move(Transform2D(0,at),step): continue
			visited[next] = true
			queue.append(next)
	_check(head >= 2, "No walkable space at " + title)
	_check(targets.is_empty(), title + ": unreachable " + str(names))

func _check_schedules() -> void:
	for minute: int in [0,480,570,660,840,960,1120,1330,1150]:
		if minute == 1150: GameManager.heroine_event_flags["yuna"] = {"partner_commitment":true}
		GameManager.minute_of_day = minute
		await get_tree().physics_frame
		for npc: CityNPC in get_tree().get_nodes_in_group("npcs"):
			var entry := HeroineRegistry.get_schedule_entry(npc.heroine_id,minute)
			var goal := HeroineRegistry.vector_from_data(entry.position)
			for tick in 4300:
				npc._physics_process(1.0/60)
				if npc._route_index >= npc._route.size(): break
			_check(npc.position.distance_to(goal)<8, "%s at %d stopped at %s on route to %s" % [npc.character_name,minute,npc.position,goal])
	GameManager.minute_of_day = 480

func _check_beach_trip() -> void:
	GameManager.current_location = "street"
	GameManager.current_title = "Rua principal"
	GameManager.change_scene(GameManager.STREET_SCENE,Vector2(1234,350))
	await get_tree().scene_changed
	for tick in 4: await get_tree().physics_frame
	await _press_interact()
	_check(GameManager.current_location == "beach", "Beach access from the promenade")
	var player := get_tree().get_first_node_in_group("player") as PlayerCharacter
	player.global_position = Vector2(320,303)
	for tick in 3: await get_tree().physics_frame
	await _press_interact()
	_check(GameManager.current_location == "street", "Boardwalk return to town")
	var returned := get_tree().get_first_node_in_group("player") as PlayerCharacter
	_check(returned.position.distance_to(Vector2(1234,386)) < 8, "Beach returns to the coastal promenade")

func _check_indoor_visits() -> void:
	for visit in [
		["cafe", "Café da Esquina", 660, ["yuna"]],
		["shop", "Mercado do Bairro", 660, ["akira"]],
		["shop", "Floricultura", 660, ["reina"]],
		["heroine_akira", "Casa da Akira", 390, ["akira"]],
		["heroine_yuna", "Casa da Yuna", 390, ["yuna"]],
		["heroine_reina", "Casa da Reina", 390, ["reina"]],
		["park", "Parque", 1050, ["akira", "yuna", "reina"]]
	]:
		GameManager.current_location = visit[0]
		GameManager.current_title = visit[1]
		GameManager.minute_of_day = visit[2]
		GameManager.change_scene(GameManager.INTERIOR_SCENE, Vector2(320,279))
		await get_tree().scene_changed
		for tick in 4: await get_tree().physics_frame
		var npcs := get_tree().get_nodes_in_group("npcs")
		var expected: Array = visit[3].duplicate()
		for npc: CityNPC in npcs:
			_check(npc.indoor_anchor != null, "Missing visitor marker for " + npc.character_name)
			var collider: CollisionShape2D = npc.get_node("CollisionShape2D")
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = collider.shape
			query.transform = collider.global_transform
			query.collision_mask = 1
			_check(npc.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty(), "Obstructed visitor in " + str(visit[1]))
			expected.erase(npc.heroine_id)
		_check(expected.is_empty() and npcs.size() == visit[3].size(), "Scheduled visitors in " + str(visit[1]))
		_check_access(get_tree().get_first_node_in_group("player"), visit[1])
		if visit[0] == "cafe":
			GameManager.advance_time(420)
			for tick in 3: await get_tree().physics_frame
			_check(get_tree().get_nodes_in_group("npcs").is_empty(), "Yuna leaves after her shift")
			GameManager.advance_time(15*60)
			for tick in 3: await get_tree().physics_frame
			_check(get_tree().get_nodes_in_group("npcs").size() == 1, "Yuna returns for the next shift")

func _press_interact() -> void:
	Input.action_press("interact")
	for tick in 3: await get_tree().physics_frame
	Input.action_release("interact")
	for tick in 3: await get_tree().physics_frame
