extends CharacterBody2D
class_name CityNPC

@export var character_name := "Morador"
@export var heroine_id := ""
@export var home_position := Vector2.ZERO
@export var work_position := Vector2.ZERO
@export var work_route: Array[Vector2] = []
@export var dialogue := "Que bom encontrar você por aqui."
var heroine_data: Dictionary = {}
var current_location_label := ""
var facing := Vector2.DOWN
var _route: Array[Vector2] = []
var _route_index := 0
var _schedule_mode := ""
var _walk_clock := 0.0
var _idle_clock := 0.0
var _step := 0
var _indoors := false
var _world_sprite: Node2D

func _ready() -> void:
	add_to_group("npcs")
	if heroine_id != "":
		heroine_data = HeroineRegistry.get_character(heroine_id)
		if not heroine_data.is_empty():
			character_name = str(heroine_data.get("name", character_name))
			home_position = HeroineRegistry.vector_from_data(heroine_data.get("home_position", []))
			var sprite_path := str(heroine_data.get("world_sprite_path", ""))
			var packed := load(sprite_path) as PackedScene
			if packed:
				_world_sprite = packed.instantiate()
				add_child(_world_sprite)
	if heroine_id != "" and GameManager.current_location == "heroine_" + heroine_id:
		position = Vector2(358, 207)
		_indoors = true
	elif heroine_id != "" and not bool(get_tree().current_scene.get("exterior")):
		var schedule := HeroineRegistry.get_schedule_entry(heroine_id, GameManager.minute_of_day)
		if str(schedule.get("place_id", "")) == _interior_place_id():
			current_location_label = str(schedule.get("location", ""))
			var roster: Array = HeroineRegistry.characters.keys()
			var slot := maxi(0, roster.find(heroine_id))
			position = Vector2(270.0 + float((slot % 6) * 28), 207.0 + float(floori(float(slot) / 6.0) * 22))
			_indoors = true
	elif heroine_id != "":
		_apply_schedule(HeroineRegistry.get_schedule_entry(heroine_id, GameManager.minute_of_day), true)
	else:
		position = home_position
		_update_schedule()

func _interior_place_id() -> String:
	match GameManager.current_location:
		"cafe": return "cafe"
		"shop": return "florist" if GameManager.current_title == "Floricultura" else "shop"
		"restaurant": return "restaurant"
		"residential": return "residential"
		"entertainment": return "entertainment"
		"square": return "square"
		"park": return "park"
		_: return ""

func _physics_process(delta: float) -> void:
	if get_tree().paused or GameManager.active_panel != "":
		velocity = Vector2.ZERO
		return
	if _indoors:
		velocity = Vector2.ZERO
		return
	if heroine_id != "":
		var schedule := HeroineRegistry.get_schedule_entry(heroine_id, GameManager.minute_of_day)
		var schedule_key := "%s:%s" % [schedule.get("from", ""), schedule.get("location", "")]
		if schedule_key != _schedule_mode: _apply_schedule(schedule)
	else:
		var wanted_mode := "work" if GameManager.minute_of_day >= 9 * 60 and GameManager.minute_of_day < 17 * 60 else "home"
		if wanted_mode != _schedule_mode:
			_schedule_mode = wanted_mode
			_update_schedule()
	while _route_index < _route.size() and position.distance_to(_route[_route_index]) < 6.0:
		_route_index += 1
	if _route_index >= _route.size():
		velocity = Vector2.ZERO
		_step = 0
		_idle_clock += delta
		if _idle_clock >= 0.3:
			_idle_clock = 0.0
			queue_redraw()
		return
	var offset := _route[_route_index] - position
	facing = Vector2.LEFT if absf(offset.x) > absf(offset.y) and offset.x < 0.0 else facing
	if absf(offset.x) > absf(offset.y) and offset.x > 0.0: facing = Vector2.RIGHT
	elif absf(offset.y) >= absf(offset.x): facing = Vector2.UP if offset.y < 0.0 else Vector2.DOWN
	velocity = offset.normalized() * 42.0
	move_and_slide()
	_walk_clock += delta * 9.0
	_step = int(_walk_clock) % 2
	queue_redraw()

func _update_schedule() -> void:
	_route.clear()
	if _schedule_mode == "work":
		_route.append_array(work_route)
		_route.append(work_position)
	else:
		var home_path := work_route.duplicate()
		home_path.reverse()
		_route.append_array(home_path)
		_route.append(home_position)
	_route_index = 0

func _apply_schedule(entry: Dictionary, place_immediately := false) -> void:
	if entry.is_empty(): return
	_schedule_mode = "%s:%s" % [entry.get("from", ""), entry.get("location", "")]
	current_location_label = str(entry.get("location", ""))
	var target := HeroineRegistry.vector_from_data(entry.get("position", []))
	if place_immediately:
		position = target
		_route.clear()
		_route_index = 0
		return
	_route = HeroineRegistry.vector_array_from_data(entry.get("route", []))
	_route.append(target)
	_route_index = 0

func interact() -> void:
	if heroine_id != "" and EventManager.try_start_for_heroine(heroine_id, self): return
	if heroine_id != "": GameManager.start_heroine_dialogue(heroine_id)
	else: GameManager.show_dialogue(character_name, dialogue)

func _draw() -> void:
	if _world_sprite != null: return
	var coat := Color("a95c67") if character_name == "Yuna" else (Color("638b87") if character_name == "Reina" else Color("6b709d"))
	var walk_bob := -1 if velocity.length_squared() > 1.0 and _step == 1 else 0
	var idle_bob := -1 if velocity.length_squared() < 1.0 and int(_walk_clock * 2.0) % 4 == 0 else 0
	var bob := walk_bob if velocity.length_squared() > 1.0 else idle_bob
	draw_rect(Rect2(-6, 7, 12, 3), Color(0.1, 0.13, 0.12, 0.35))
	draw_rect(Rect2(-4, -12 + bob, 8, 8), Color("e8b18d"))
	if facing.y < -0.5:
		draw_rect(Rect2(-5, -15 + bob, 10, 8), coat.darkened(0.35))
	else:
		draw_rect(Rect2(-5, -15 + bob, 10, 5), coat.darkened(0.35))
	draw_rect(Rect2(-5, -4 + bob, 10, 9), coat)
	draw_rect(Rect2(-7, -3 + bob, 2, 6), Color("e8b18d")); draw_rect(Rect2(5, -3 + bob, 2, 6), Color("e8b18d"))
	var leg_left := 2 if _step == 0 else -1
	var leg_right := -1 if _step == 0 else 2
	draw_rect(Rect2(-4, 4 + bob, 3, 4 + (leg_left if velocity.length_squared() > 1.0 else 0)), Color("45414a"))
	draw_rect(Rect2(1, 4 + bob, 3, 4 + (leg_right if velocity.length_squared() > 1.0 else 0)), Color("45414a"))
	if facing.y >= -0.5:
		if facing.x < -0.5: draw_rect(Rect2(-3, -9 + bob, 1, 1), Color("30303a"))
		elif facing.x > 0.5: draw_rect(Rect2(2, -9 + bob, 1, 1), Color("30303a"))
		else:
			draw_rect(Rect2(-3, -9 + bob, 1, 1), Color("30303a")); draw_rect(Rect2(2, -9 + bob, 1, 1), Color("30303a"))
