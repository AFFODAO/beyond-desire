extends CharacterBody2D
class_name PlayerCharacter

@export var walk_speed := 105.0
@export var run_speed := 165.0
@export var autosave_enabled := true
var facing := Vector2.DOWN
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
	_last_saved_position = global_position
	if autosave_enabled:
		SaveManager.save_game(get_tree().current_scene.scene_file_path, global_position)

func _physics_process(delta: float) -> void:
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
