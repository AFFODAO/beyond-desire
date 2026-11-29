extends CharacterBody2D
class_name PlayerCharacter

@export var walk_speed := 105.0
@export var run_speed := 165.0
@export var autosave_enabled := true
var facing := Vector2.DOWN
var arrival_lock := 0.0
var _check_spawn := true
var save_timer := 0.0
var _last_saved_position := Vector2.ZERO
@onready var character_sprite: CharacterSpriteAnimator = $CharacterSprite

func _ready() -> void:
	add_to_group("player")
	character_sprite.configure("res://assets/characters/spritesheets/processed/protagonist.png", 5, true)
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera and get_tree().current_scene.get("exterior") == true:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = 1280
		camera.limit_bottom = 720
	else:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = 640
		camera.limit_bottom = 360
	if camera:
		camera.zoom = Vector2.ONE
		camera.limit_smoothed = false
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	if SaveManager.next_scene == get_tree().current_scene.scene_file_path:
		global_position = SaveManager.next_spawn
	if camera:
		camera.reset_smoothing()
	if GameManager.door_facing != Vector2.ZERO:
		facing = GameManager.door_facing
		GameManager.door_facing = Vector2.ZERO
		arrival_lock = 0.18
		character_sprite.update_actor_state(facing, false)
	_last_saved_position = global_position

func _physics_process(delta: float) -> void:
	if _check_spawn:
		_check_spawn = false
		_settle_spawn()
	if arrival_lock > 0.0:
		arrival_lock = maxf(0, arrival_lock - delta)
		velocity = Vector2.ZERO
		return
	if get_tree().paused or GameManager.active_panel != "":
		velocity = Vector2.ZERO
		character_sprite.update_actor_state(facing, false)
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction.length_squared() > 0.01:
		facing = Vector2(sign(direction.x), sign(direction.y)) if absf(direction.x) > 0.1 and absf(direction.y) > 0.1 else direction.normalized()
	var moving := direction.length_squared() > 0.01
	var running := moving and Input.is_action_pressed("run")
	var speed := run_speed if running else walk_speed
	velocity = direction * speed
	move_and_slide()
	character_sprite.update_actor_state(facing, moving, running)
	if autosave_enabled:
		save_timer += delta
	if autosave_enabled and save_timer >= 5.0:
		save_timer = 0.0
		if global_position.distance_squared_to(_last_saved_position) >= 400.0:
			_last_saved_position = global_position
			SaveManager.save_game(get_tree().current_scene.scene_file_path, global_position)

# A save made before a furniture footprint changed can put the player inside
# a solid. Query the registered bodies once, before the first arrival autosave.
func _settle_spawn() -> void:
	var collider: CollisionShape2D = $CollisionShape2D
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collider.shape
	query.collision_mask = collision_mask
	query.transform = collider.global_transform
	if not space.intersect_shape(query, 1).is_empty():
		var bounds := Rect2(44, 52, 552, 257)
		if GameManager.current_location == "street":
			bounds = Rect2(6, 11, 1268, 700)
		elif GameManager.current_location == "beach":
			bounds = Rect2(6, 100, 628, 258)
		var start := global_position
		for distance in range(4, 193, 4):
			for direction in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var candidate: Vector2 = start + direction * distance
				if not bounds.has_point(candidate) or (get_tree().current_scene.has_method("contains_floor") and not get_tree().current_scene.contains_floor(candidate)):
					continue
				query.transform = Transform2D(0, candidate + collider.position)
				if space.intersect_shape(query, 1).is_empty():
					global_position = candidate
					break
			if global_position != start:
				break
	_last_saved_position = global_position
	if SaveManager.preserve_slot_on_arrival:
		SaveManager.preserve_slot_on_arrival = false
	elif autosave_enabled:
		SaveManager.save_game(get_tree().current_scene.scene_file_path, global_position)
