extends Node
## Headless checks for sprite atlases, animation directions and movement input.

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	await get_tree().process_frame
	var player := load("res://scenes/characters/player.tscn").instantiate() as PlayerCharacter
	player.autosave_enabled = false
	player.position = Vector2(320, 180)
	add_child(player)
	await get_tree().process_frame
	var sprite := player.get_node("CharacterSprite") as CharacterSpriteAnimator
	assert(sprite.sprite_frames != null, "Protagonist runtime frames load")
	assert(sprite.sprite_frames.get_frame_count("idle_down") == 1, "Down idle animation exists")
	assert(sprite.sprite_frames.get_frame_count("walk_down") == 2, "Walking animation uses two stable frames")
	for test_direction in [
		{"input":"move_down", "facing":Vector2.DOWN, "animation":"walk_down"},
		{"input":"move_up", "facing":Vector2.UP, "animation":"walk_up"},
		{"input":"move_left", "facing":Vector2.LEFT, "animation":"walk_left"},
		{"input":"move_right", "facing":Vector2.RIGHT, "animation":"walk_right"}
	]:
		var start_position := player.global_position
		Input.action_press(str(test_direction.input))
		await get_tree().physics_frame
		await get_tree().physics_frame
		assert(player.global_position.distance_to(start_position) > 0.1, "Player moves for " + str(test_direction.input))
		assert(player.facing == test_direction.facing, "Player orientation updates for " + str(test_direction.input))
		assert(sprite.animation == test_direction.animation, "Player walk animation updates for " + str(test_direction.input))
		Input.action_release(str(test_direction.input))
		await get_tree().physics_frame
		assert(sprite.animation == "idle_%s" % str(test_direction.animation).trim_prefix("walk_"), "Player returns to directional idle")
	Input.action_press("move_right")
	Input.action_press("run")
	await get_tree().physics_frame
	assert(sprite.animation == "run_right", "Protagonist run animation is available")
	for direction_name in ["down", "up", "left", "right"]:
		sprite.update_actor_state(_direction_from_name(direction_name), true, true)
		assert(sprite.animation == "run_%s" % direction_name, "Protagonist has a %s run animation" % direction_name)
	Input.action_release("move_right")
	Input.action_release("run")
	player.queue_free()
	await get_tree().process_frame

	for heroine_id in ["yuna", "akira", "reina"]:
		var packed := load("res://scenes/characters/heroines/%s_world_sprite.tscn" % heroine_id) as PackedScene
		var heroine := packed.instantiate() as HeroineWorldSprite
		add_child(heroine)
		await get_tree().process_frame
		for direction_name in ["down", "up", "left", "right"]:
			heroine.update_actor_state(_direction_from_name(direction_name), false)
			assert(heroine.animation == "idle_%s" % direction_name, "%s has %s idle art" % [heroine_id, direction_name])
			heroine.update_actor_state(_direction_from_name(direction_name), true)
			assert(heroine.animation == "walk_%s" % direction_name, "%s has %s walk art" % [heroine_id, direction_name])
		assert(heroine.sprite_frames.get_frame_count("walk_down") == 2, "%s walk cycle has consistent frame count" % heroine_id)
		heroine.queue_free()
		await get_tree().process_frame

	for appearance in ["resident_auburn", "resident_mustard", "resident_plum"]:
		var resident := load("res://scenes/characters/npc.tscn").instantiate() as CityNPC
		resident.resident_appearance = appearance
		resident.character_name = appearance
		add_child(resident)
		await get_tree().process_frame
		var resident_sprite := resident.get_node("CharacterSprite") as CharacterSpriteAnimator
		assert(resident_sprite.sprite_frames.get_frame_count("walk_left") == 2, "Resident appearance %s has reusable directional walk art" % appearance)
		resident.queue_free()
		await get_tree().process_frame

	print("Character sprite checks passed")
	get_tree().quit(0)

func _direction_from_name(direction_name: String) -> Vector2:
	match direction_name:
		"up": return Vector2.UP
		"left": return Vector2.LEFT
		"right": return Vector2.RIGHT
		_: return Vector2.DOWN
