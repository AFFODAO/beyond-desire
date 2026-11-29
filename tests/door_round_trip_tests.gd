extends Node
## Exercise physical E events, CharacterBody motion, HUD selection, and actual scene swaps.
const EXPECTED := {
	"protagonist_house": ["house", "Casa do protagonista"],
	"cafe": ["cafe", "Café da Esquina"], "market": ["shop", "Mercado do Bairro"],
	"florist": ["shop", "Floricultura"], "restaurant": ["restaurant", "Restaurante"],
	"arcade": ["entertainment", "Distrito de entretenimento"], "residential": ["residential", "Distrito residencial"],
	"akira_house": ["heroine_akira", "Casa da Akira"], "yuna_house": ["heroine_yuna", "Casa da Yuna"],
	"reina_house": ["heroine_reina", "Casa da Reina"]
}
var slot := ""

func _ready() -> void:
	call_deferred("_run")

func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() > 9000:
		push_error("Door test timed out in " + GameManager.current_title)
		get_tree().quit(1)

func _run() -> void:
	reparent(get_tree().root)
	slot = "res://tests/.door-%s.json" % OS.get_process_id()
	SaveManager.save_path = slot
	GameManager.travel_to(GameManager.STREET_SCENE, Vector2(650, 258), "street", "Rua principal")
	await get_tree().scene_changed
	await _ticks(3)
	_key(KEY_F3, true)
	await _ticks(2)
	assert(get_tree().current_scene.get_node("CollisionDebugOverlay").visible)
	_key(KEY_F3, false)
	for id: String in EXPECTED:
		for visit in range(2):
			var player := _player()
			var building: PixelBuildingInstance = get_tree().current_scene.get_node("YSortedActors/" + id)
			var trigger := building.entrance_trigger
			var sill := trigger.global_position
			var outside := building.exterior_return_position
			var spawn := trigger.destination_spawn
			var target_scene := GameManager.HOUSE_SCENE if id == "protagonist_house" else GameManager.INTERIOR_SCENE
			# Stage the actor on the sidewalk. Both approach and threshold contact use normal movement.
			player.global_position = outside
			await _ticks(3)
			assert(not trigger.overlaps_body(player))
			_key(KEY_E, true)
			await _ticks(2)
			_key(KEY_E, false)
			await _ticks(2)
			assert(get_tree().current_scene.scene_file_path == GameManager.STREET_SCENE)
			var npc: CityNPC = get_tree().get_first_node_in_group("npcs")
			for offset: float in [-22.0, -12.0, 0.0, 12.0, 22.0]:
				var start := Transform2D(0, sill + Vector2(offset, 32))
				assert(player.test_move(start, Vector2(0, -43)), id + " facade/leaf seam")
				assert(npc.test_move(start, Vector2(0, -43)), id + " NPC wall")
			# Probe both sides and the back of this building's own static body.
			var outline := building.footprint.polygon
			var left_back := building.footprint.to_global(outline[0])
			var right_back := building.footprint.to_global(outline[1])
			for side: int in [-1, 1]:
				var edge := left_back if side < 0 else right_back
				var start := Transform2D(0, edge + Vector2(side * 12, 32))
				assert(player.test_move(start, Vector2(-side * 20, 0)), id + " side wall")
			var rear := (left_back + right_back) * 0.5
			assert(player.test_move(Transform2D(0, rear + Vector2(0, -18)), Vector2(0, 28)), id + " back wall")
			_key(KEY_W, true)
			await _ticks(34)
			assert(get_tree().current_scene.scene_file_path == GameManager.STREET_SCENE)
			assert(player.global_position.y > sill.y and player.global_position.y < sill.y + 12)
			assert(trigger.overlaps_body(player))
			assert(_prompt() == "[E] " + trigger.prompt, id + " entrance indicator")
			_key(KEY_E, true)
			await get_tree().scene_changed
			assert(get_tree().current_scene.scene_file_path == target_scene)
			assert(GameManager.current_location == EXPECTED[id][0] and GameManager.current_title == EXPECTED[id][1])
			player = _player()
			assert(player.global_position.is_equal_approx(spawn) and player.facing == Vector2.UP)
			assert(not _embedded(player), id + " interior spawn")
			await _ticks(4)
			assert(player.global_position.is_equal_approx(spawn), id + " arrival movement lock")
			var saved := SaveManager.load_game()
			assert(saved.get("return_building_id") == id)
			assert(Vector2(saved.return_x, saved.return_y).is_equal_approx(outside))
			if visit == 1:
				_key(KEY_W, false)
				GameManager.return_building_id = ""
				GameManager.continue_game()
				await get_tree().scene_changed
				assert(GameManager.return_building_id == id)
				player = _player()
			_key(KEY_W, false)
			_key(KEY_S, true)
			await _ticks(39)
			assert(get_tree().current_scene.scene_file_path == target_scene, id + " held E must not return")
			var exit_door: DoorController = get_tree().current_scene.get_node("RoomExit")
			assert(exit_door.overlaps_body(player))
			assert(player.global_position.y < exit_door.global_position.y)
			assert(_prompt() == "[E] " + exit_door.prompt)
			_key(KEY_E, false)
			await _ticks(2)
			_key(KEY_E, true)
			await get_tree().scene_changed
			assert(get_tree().current_scene.scene_file_path == GameManager.STREET_SCENE)
			player = _player()
			assert(player.global_position.is_equal_approx(outside) and player.facing == Vector2.DOWN)
			assert(not _embedded(player), id + " exterior return")
			_key(KEY_S, false)
			_key(KEY_E, false)
			await _ticks(16)
		print("PASS round trips x2: ", id)
	await _test_legacy_slots()
	get_tree().quit()

func _test_legacy_slots() -> void:
	# Old saves stored only street coordinates, and could save in the hollow facade.
	var record := SaveManager.build_save_data(GameManager.STREET_SCENE, Vector2(413, 195))
	record.erase("return_building_id")
	_load_record(record)
	await get_tree().scene_changed
	await _ticks(3)
	var cafe: PixelBuildingInstance = get_tree().current_scene.get_node("YSortedActors/cafe")
	assert(_player().global_position.is_equal_approx(cafe.exterior_return_position))
	var old_return := Vector2(413, 259)
	record.merge({"scene": GameManager.INTERIOR_SCENE, "location": "cafe", "title": "Café da Esquina",
		"x": 129, "y": 144, "return_x": old_return.x, "return_y": old_return.y}, true)
	_load_record(record)
	await get_tree().scene_changed
	await _ticks(3)
	assert(not _embedded(_player()), "Old furniture overlap corrected on load")
	_player().global_position = Vector2(320, 300)
	await _ticks(3)
	_key(KEY_E, true)
	await get_tree().scene_changed
	_key(KEY_E, false)
	assert(_player().global_position.is_equal_approx(old_return))
	print("PASS legacy slots: hollow facade, furniture, saved exterior return coordinates")

func _load_record(record: Dictionary) -> void:
	var file := FileAccess.open(slot, FileAccess.WRITE)
	file.store_string(JSON.stringify(record))
	file.close()
	GameManager.continue_game()

func _exit_tree() -> void:
	if slot != "" and FileAccess.file_exists(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))

func _ticks(count: int) -> void:
	for tick in range(count):
		await get_tree().physics_frame

func _key(code: Key, pressed: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func _player() -> PlayerCharacter:
	return get_tree().get_first_node_in_group("player")

func _prompt() -> String:
	return get_tree().get_first_node_in_group("game_hud").prompt.text

func _embedded(player: PlayerCharacter) -> bool:
	var collider: CollisionShape2D = player.get_node("CollisionShape2D")
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.transform = collider.global_transform
	query.collision_mask = player.collision_mask
	return not player.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
