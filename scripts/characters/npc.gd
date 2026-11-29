extends CharacterBody2D
class_name CityNPC

@export var character_name := "Morador"
@export var heroine_id := ""
@export var home_position := Vector2.ZERO
@export var work_position := Vector2.ZERO
@export var work_route: Array[Vector2] = []
@export var resident_appearance := ""
const RESIDENT_APPEARANCES := ["resident_auburn", "resident_mustard", "resident_plum"]
@export var dialogue := "Que bom encontrar você por aqui."
var heroine_data: Dictionary = {}
var indoor_anchor: Marker2D
var current_location_label := ""
var facing := Vector2.DOWN
var _route: Array[Vector2] = []
var _route_index := 0
var _schedule_mode := ""
var _indoors := false
var _world_sprite: Node2D
var _blocked_seconds := 0.0
var _last_route_position := Vector2.ZERO
@onready var _resident_sprite: CharacterSpriteAnimator = $CharacterSprite

func _ready() -> void:
	add_to_group("npcs")
	if heroine_id == "":
		if resident_appearance == "":
			var appearance_key := "%s:%d:%d" % [character_name, roundi(home_position.x), roundi(home_position.y)]
			resident_appearance = RESIDENT_APPEARANCES[posmod(appearance_key.hash(), RESIDENT_APPEARANCES.size())]
		_resident_sprite.configure("res://assets/characters/spritesheets/processed/%s.png" % resident_appearance, 3, false)
	if heroine_id != "":
		_resident_sprite.hide()
		heroine_data = HeroineRegistry.get_character(heroine_id)
		if not heroine_data.is_empty():
			character_name = str(heroine_data.get("name", character_name))
			home_position = HeroineRegistry.vector_from_data(heroine_data.get("home_position", []))
			var sprite_path := str(heroine_data.get("world_sprite_path", ""))
			var packed := load(sprite_path) as PackedScene
			if packed:
				_world_sprite = packed.instantiate()
				add_child(_world_sprite)
	if indoor_anchor:
		global_position = indoor_anchor.global_position
		current_location_label = GameManager.current_title
		_indoors = true
	elif heroine_id != "" and GameManager.current_location == "heroine_" + heroine_id:
		position = Vector2(358, 207)
		_indoors = true
	elif heroine_id != "" and get_tree().current_scene.get("exterior") != true:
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
		_update_sprite(false)
		return
	if _indoors:
		velocity = Vector2.ZERO
		_update_sprite(false)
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
	while _route_index < _route.size() and position.distance_to(_route[_route_index]) < 1.5:
		_route_index += 1
	if _route_index >= _route.size():
		velocity = Vector2.ZERO
		_update_sprite(false)
		return
	var offset := _route[_route_index] - position
	facing = Vector2.LEFT if absf(offset.x) > absf(offset.y) and offset.x < 0.0 else facing
	if absf(offset.x) > absf(offset.y) and offset.x > 0.0: facing = Vector2.RIGHT
	elif absf(offset.y) >= absf(offset.x): facing = Vector2.UP if offset.y < 0.0 else Vector2.DOWN
	var move_direction := offset.normalized()
	# Fixed schedule routes remain authoritative, but a local steering choice
	# lets an NPC slide around a prop or a crowded corner instead of wedging.
	if test_move(global_transform, move_direction * minf(12.0, offset.length())):
		var candidates := [move_direction.rotated(PI / 3.0), move_direction.rotated(-PI / 3.0), move_direction.rotated(PI / 2.0), move_direction.rotated(-PI / 2.0)]
		var best_score := INF
		for candidate in candidates:
			if test_move(global_transform, candidate * minf(12.0, offset.length())):
				continue
			var score: float = (position + candidate * 20.0).distance_squared_to(_route[_route_index])
			if score < best_score:
				best_score = score
				move_direction = candidate
		if best_score == INF:
			_blocked_seconds += delta
			if _blocked_seconds >= 4.0:
				# A stale point can remain inside a moved prop. Advance once so the
				# scheduled actor can resume its route instead of staying stuck.
				_route_index += 1
				_blocked_seconds = 0.0
			velocity = Vector2.ZERO
			_update_sprite(false)
			return
		_blocked_seconds += delta
	else:
		_blocked_seconds = 0.0
	velocity = move_direction * 42.0
	move_and_slide()
	_update_sprite(true)

func _update_sprite(moving: bool) -> void:
	if _world_sprite is CharacterSpriteAnimator:
		(_world_sprite as CharacterSpriteAnimator).update_actor_state(facing, moving)
	elif _resident_sprite != null:
		_resident_sprite.update_actor_state(facing, moving)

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
	var world := get_tree().current_scene
	if world and world.has_method("schedule_path") and world.exterior:
		_route = world.schedule_path(self, _route)
	_route_index = 0
	_blocked_seconds = 0.0

func get_debug_route_points() -> PackedVector2Array:
	var points := PackedVector2Array([global_position])
	for index in range(_route_index, _route.size()):
		points.append(get_parent().to_global(_route[index]))
	return points

func interact() -> void:
	if heroine_id != "" and EventManager.try_start_for_heroine(heroine_id, self): return
	if heroine_id != "": GameManager.start_heroine_dialogue(heroine_id)
	else: GameManager.show_dialogue(character_name, dialogue)
