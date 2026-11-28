extends CharacterBody2D
class_name PlayerCharacter

@export var walk_speed := 105.0
@export var run_speed := 165.0
var facing := Vector2.DOWN
var anim_time := 0.0
var save_timer := 0.0
var _last_saved_position := Vector2.ZERO

func _ready() -> void:
	add_to_group("player")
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
	if SaveManager.next_scene == get_tree().current_scene.scene_file_path:
		global_position = SaveManager.next_spawn
	_last_saved_position = global_position
	SaveManager.save_game(get_tree().current_scene.scene_file_path, global_position)

func _physics_process(delta: float) -> void:
	if get_tree().paused or GameManager.active_panel != "":
		velocity = Vector2.ZERO
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction.length_squared() > 0.01:
		facing = Vector2(sign(direction.x), sign(direction.y)) if absf(direction.x) > 0.1 and absf(direction.y) > 0.1 else direction.normalized()
		anim_time += delta * (13.0 if Input.is_action_pressed("run") else 9.0)
	else:
		anim_time = 0.0
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed
	velocity = direction * speed
	move_and_slide()
	queue_redraw()
	save_timer += delta
	if save_timer >= 5.0:
		save_timer = 0.0
		if global_position.distance_squared_to(_last_saved_position) >= 400.0:
			_last_saved_position = global_position
			SaveManager.save_game(get_tree().current_scene.scene_file_path, global_position)

func _draw() -> void:
	# A compact, deliberately blocky temporary sprite; the second frame moves the feet.
	var step := 0
	if velocity.length_squared() > 1.0:
		step = int(anim_time) % 2
	var bob := -1 if velocity.length_squared() > 1.0 and step == 1 else 0
	draw_rect(Rect2(-6, 7 + bob, 12, 4), Color("26313c")) # shadow
	draw_rect(Rect2(-4, -12 + bob, 8, 9), Color("e6b18c")) # face
	draw_rect(Rect2(-5, -15 + bob, 10, 5), Color("342b35"))
	draw_rect(Rect2(-6, -12 + bob, 3, 4), Color("342b35"))
	draw_rect(Rect2(-4, -5 + bob, 8, 8), Color("426d91"))
	draw_rect(Rect2(-6, -4 + bob, 2, 6), Color("e6b18c"))
	draw_rect(Rect2(4, -4 + bob, 2, 6), Color("e6b18c"))
	var leg_shift := 2 if step == 0 else -2
	draw_rect(Rect2(-4, 2 + bob, 3, 5 + (leg_shift if velocity.length_squared() > 1 else 0)), Color("30394c"))
	draw_rect(Rect2(1, 2 + bob, 3, 5 - (leg_shift if velocity.length_squared() > 1 else 0)), Color("30394c"))
	draw_rect(Rect2(-5, 6 + bob + (1 if step == 0 and velocity.length_squared() > 1 else 0), 4, 2), Color("392c2c"))
	draw_rect(Rect2(1, 6 + bob + (1 if step == 1 and velocity.length_squared() > 1 else 0), 4, 2), Color("392c2c"))
	# The pixel eyes turn with the facing direction.
	if facing.y <= 0.2:
		draw_rect(Rect2(-3, -9 + bob, 1, 1), Color("28303c"))
		draw_rect(Rect2(2, -9 + bob, 1, 1), Color("28303c"))
