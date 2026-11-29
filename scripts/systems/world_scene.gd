extends Node2D

@export var exterior := false
@export var collision_debug_mode := false
@export var player_autosave_enabled := true
const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/game_hud.tscn")
const TOWN_TERRAIN_SCENE := preload("res://scenes/world/layers/town_terrain.tscn")
const BEACH_ENVIRONMENT_SCENE := preload("res://scenes/world/layers/beach_environment.tscn")
const COLLISION_DEBUG_SCENE := preload("res://scenes/world/collision_debug_overlay.tscn")
const ROOM_SCENES := {
	"park": preload("res://scenes/world/interiors/park.tscn"),
	"house": preload("res://scenes/world/interiors/house.tscn"),
	"cafe": preload("res://scenes/world/interiors/cafe.tscn"),
	"market": preload("res://scenes/world/interiors/market.tscn"),
	"florist": preload("res://scenes/world/interiors/florist.tscn"),
	"restaurant": preload("res://scenes/world/interiors/restaurant.tscn"),
	"arcade": preload("res://scenes/world/interiors/arcade.tscn"),
	"residential": preload("res://scenes/world/interiors/residential.tscn"),
	"heroine_akira": preload("res://scenes/world/interiors/heroine_akira.tscn"),
	"heroine_yuna": preload("res://scenes/world/interiors/heroine_yuna.tscn"),
	"heroine_reina": preload("res://scenes/world/interiors/heroine_reina.tscn"),
}
const StreetNavigation := preload("res://scripts/systems/street_navigation.gd")
var pedestrian_grid: StreetNavigation
var layout: Node2D
const MAP_SIZE := Vector2(1280, 720)
var _actors: Node2D
@onready var lighting: CanvasModulate = $CanvasModulate

func _ready() -> void:
	if exterior:
		GameManager.current_location = "street"
		GameManager.current_title = "Rua principal"
		GameManager.discover_location("Rua principal")
		add_child(TOWN_TERRAIN_SCENE.instantiate())
	elif GameManager.current_location == "beach":
		add_child(BEACH_ENVIRONMENT_SCENE.instantiate())
	_build_boundaries()
	_actors = get_node_or_null("YSortedActors")
	if not _actors:
		_actors = Node2D.new()
		_actors.name = "YSortedActors"
		_actors.y_sort_enabled = true
		add_child(_actors)
	if not exterior and GameManager.current_location == "beach":
		$RoomExit.free()
		_actors.add_child(preload("res://scenes/world/layers/beach_walk.tscn").instantiate())
	if not exterior and GameManager.current_location != "beach":
		var room_id := GameManager.current_location
		if room_id == "shop": room_id = "florist" if GameManager.current_title == "Floricultura" else "market"
		if room_id == "entertainment": room_id = "arcade"
		layout = ROOM_SCENES.get(room_id, ROOM_SCENES.residential).instantiate()
		_actors.add_child(layout)
		if layout.has_node("GardenGate"):
			$RoomExit/Threshold.hide()
	_build_district_interactions()
	_build_npcs()
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	SaveManager.next_spawn = _resolve_spawn(SaveManager.next_spawn)
	player.position = SaveManager.next_spawn
	player.autosave_enabled = player_autosave_enabled
	_actors.add_child(player)
	add_child(HUD_SCENE.instantiate())
	var collision_debug: CollisionDebugOverlay = COLLISION_DEBUG_SCENE.instantiate()
	collision_debug.name = "CollisionDebugOverlay"
	add_child(collision_debug)
	collision_debug.set_enabled(collision_debug_mode)
	queue_redraw()

func _resolve_spawn(requested: Vector2) -> Vector2:
	# Resolve old saves made in the former hollow door corridor.
	if exterior:
		var return_id := GameManager.arriving_at_building
		GameManager.arriving_at_building = ""
		for actor in _actors.get_children():
			if actor is PixelBuildingInstance:
				if actor.building_id == return_id:
					return actor.exterior_return_position
		for actor in _actors.get_children():
			if actor is PixelBuildingInstance:
				var relative: Vector2 = actor.entrance_trigger.to_local(requested)
				if absf(relative.x) <= 21 and relative.y >= -62 and relative.y < 10:
					return actor.exterior_return_position
	elif has_node("RoomExit"):
		if layout and not contains_floor(requested): return Vector2(320, 279)
		var from_exit: Vector2 = $RoomExit.to_local(requested)
		if requested.y > 326 or (absf(from_exit.x) < 26 and from_exit.y <= 8):
			return $RoomExit.to_global(Vector2(0, 27))
	return requested

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		var overlay := get_node_or_null("CollisionDebugOverlay") as CollisionDebugOverlay
		if overlay:
			overlay.set_enabled(not overlay.visible)
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	var shade := Color.WHITE
	if GameManager.minute_of_day < 6 * 60 or GameManager.minute_of_day >= 20 * 60:
		shade = Color(0.58, 0.65, 0.84)
	elif GameManager.minute_of_day >= 17 * 60:
		shade = Color(0.88, 0.78, 0.70)
	elif GameManager.minute_of_day >= 12 * 60:
		shade = Color(0.95, 0.98, 1.0)
	else:
		shade = Color(1.0, 0.97, 0.86)
	lighting.color = shade

func schedule_path(actor: CharacterBody2D, stops: Array[Vector2]) -> Array[Vector2]:
	if not pedestrian_grid:
		pedestrian_grid = StreetNavigation.new(get_world_2d().direct_space_state, MAP_SIZE)
	var result: Array[Vector2] = []
	for p in stops: pedestrian_grid.append_leg(actor,result,p)
	return result

func contains_floor(point: Vector2) -> bool:
	if not layout: return true
	var floor_shape: CollisionPolygon2D = layout.get_node("Shell/Floor")
	return Geometry2D.is_point_in_polygon(floor_shape.to_local(point), floor_shape.polygon)

func _build_boundaries() -> void:
	if exterior:
		_create_wall(Vector2(MAP_SIZE.x / 2, -8), Vector2(MAP_SIZE.x, 16)); _create_wall(Vector2(MAP_SIZE.x / 2, MAP_SIZE.y + 8), Vector2(MAP_SIZE.x, 16))
		_create_wall(Vector2(-8, MAP_SIZE.y / 2), Vector2(16, MAP_SIZE.y)); _create_wall(Vector2(MAP_SIZE.x + 8, MAP_SIZE.y / 2), Vector2(16, MAP_SIZE.y))
	elif GameManager.current_location == "beach":
		# The beach is an open shoreline, not a walled room. Water is blocked by
		# BeachEnvironment; only the dry map edges need boundary colliders.
		_create_wall(Vector2(-8, 184), Vector2(16, 368))
		_create_wall(Vector2(648, 184), Vector2(16, 368))
		_create_wall(Vector2(320, 376), Vector2(640, 16))

func _create_wall(at: Vector2, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var body := StaticBody2D.new(); body.position = at; body.collision_layer = 1; body.collision_mask = 0
	body.add_to_group("world_collision")
	var shape := CollisionShape2D.new(); var rectangle := RectangleShape2D.new(); rectangle.size = size; shape.shape = rectangle
	body.add_child(shape); add_child(body)

func _add_interactable(at: Vector2, text: String, action: String, title: String, body: String, scene: String = "", spawn: Vector2 = Vector2.ZERO, radius: float = 28.0) -> void:
	if action == "collect":
		var item_id := EconomyManager.item_id_from_name(title)
		if item_id != "" and EconomyManager.quantity(item_id) > 0: return
	var item := WorldInteractable.new(); item.position = at; item.prompt = text; item.action = action; item.title = title; item.description = body; item.destination_scene = scene; item.destination_spawn = spawn; item.interaction_radius = radius; add_child(item)
	if action.begins_with("shop_"):
		item.set_meta("shop_id", action.trim_prefix("shop_"))
		item.action = "shop"
	if action.begins_with("job_"):
		item.set_meta("job_id", action.trim_prefix("job_"))
		item.action = "job"

func _build_district_interactions() -> void:
	if not exterior:
		if GameManager.current_location == "house":
			_add_interactable(layout.get_node("Sleep").global_position, "Dormir até amanhã", "sleep", "Descanso", "Você dormiu bem. Um novo dia começa.", "", Vector2.ZERO, 30.0)
			_add_interactable(layout.get_node("Television").global_position, "Ligar a televisão", "dialogue", "Televisão", "As notícias locais falam sobre a inauguração da praça.")
			_add_interactable(layout.get_node("Computer").global_position, "Usar o computador", "dialogue", "Computador", "Sua caixa de entrada está vazia. Talvez alguém escreva em breve.")
		elif GameManager.current_location == "shop":
			var shop_id := "florist" if GameManager.current_title == "Floricultura" else "market"
			_add_interactable(layout.get_node("Register").global_position, "Comprar ou vender itens", "shop_" + shop_id, "Caixa", "Browse the shop inventory.")
			if shop_id == "market": _add_interactable(layout.get_node("Work").global_position, "Trabalhar um turno", "job_market_shift", "Turno no mercado", "Complete a part-time shift for pay.")
		elif GameManager.current_location == "cafe":
			_add_interactable(layout.get_node("Register").global_position, "Comprar itens", "shop_cafe", "Balcão do café", "Browse café items.")
			_add_interactable(layout.get_node("Work").global_position, "Ajudar no café", "job_cafe_shift", "Turno no café", "Complete a part-time shift for pay.")
		elif GameManager.current_location == "restaurant":
			_add_interactable(layout.get_node("Menu").global_position, "Consultar o cardápio", "dialogue", "Cardápio", "Prato do dia: peixe grelhado com legumes da estação.")
		elif GameManager.current_location == "entertainment":
			_add_interactable(layout.get_node("Game").global_position, "Jogar no fliperama", "dialogue", "Fliperama", "A máquina acende e começa uma partida. Os recordes ainda estão em aberto.")
		elif GameManager.current_location.begins_with("heroine_"):
			_add_interactable(layout.get_node("Photos").global_position, "Olhar as fotografias", "dialogue", "Fotografias", "Uma coleção de lembranças de família cobre a parede.")
		elif GameManager.current_location == "beach":
			_add_interactable(Vector2(412, 257), "Descansar à beira-mar", "dialogue", "Praia", "O som das ondas acompanha o fim da tarde.")
		if GameManager.current_location == "beach":
			_add_interactable(Vector2(320, 303), "Sair para a rua", "travel", "Rua principal", "", "res://scenes/world/test_street.tscn", Vector2(168, 260))
		return
	_add_interactable(Vector2(583, 220), "Conhecer a praça", "dialogue", "Praça da Cidade", "O coração do bairro: caminhos tranquilos, bancos e árvores antigas.")
	_add_interactable(Vector2(1005, 370), "Sentar no banco", "dialogue", "Parque", "O parque está aberto. Um bom lugar para encontrar os moradores.")
	_add_interactable(Vector2(596, 245), "Ler o quadro de avisos", "dialogue", "Quadro de avisos", "Uma atividade comunitária será anunciada aqui. Conheça os moradores da cidade para descobrir mais.")
	_add_interactable(Vector2(871, 414), "Descansar no banco", "dialogue", "Banco do parque", "Você descansa um pouco à sombra das árvores.")
	_add_interactable(Vector2(1234, 350), "Explorar a praia", "travel", "Praia", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(120, 257), "Ver correspondência", "collect", "Cartão-postal", "Uma lembrança da cidade foi guardada.")

	_add_interactable(Vector2(466, 242), "Pegar chá de jasmim", "collect", "Chá de jasmim", "Uma pequena lembrança para compartilhar.")
	_add_interactable(Vector2(740, 242), "Pegar café gelado", "collect", "Café gelado", "Uma bebida fresca do mercado local.")
	_add_interactable(Vector2(1120, 242), "Escolher um lírio branco", "collect", "Lírio branco", "Uma flor simples e cuidadosa.")
	_add_interactable(Vector2(900, 242), "Pegar ingresso para show", "collect", "Ingresso de show", "Um ingresso para a música ao vivo na praça.")
	_add_interactable(Vector2(842, 402), "Sentar e esperar uma hora", "wait", "Banco do parque", "O tempo passa enquanto você descansa.")

func _build_npcs() -> void:
	if exterior:
		for heroine_id: String in HeroineRegistry.characters:
			_spawn_heroine(heroine_id)
	else:
		_update_indoor_visitors()
		GameManager.clock_changed.connect(_update_indoor_visitors)

func _update_indoor_visitors() -> void:
	if not is_inside_tree():
		return
	var room_id := GameManager.current_location
	if room_id == "shop" and GameManager.current_title == "Floricultura":
		room_id = "florist"
	var present := {}
	for child in _actors.get_children():
		if child is CityNPC and not child.is_queued_for_deletion():
			present[child.heroine_id] = child
	for heroine_id: String in HeroineRegistry.characters:
		var schedule := HeroineRegistry.get_schedule_entry(heroine_id, GameManager.minute_of_day)
		var place := str(schedule.get("place_id", ""))
		var destination := "heroine_" + heroine_id if place == "home" else place
		if destination == room_id and not present.has(heroine_id):
			_spawn_heroine(heroine_id)
		elif destination != room_id and present.has(heroine_id):
			present[heroine_id].queue_free()

func _spawn_heroine(heroine_id: String) -> void:
	var npc := preload("res://scenes/characters/npc.tscn").instantiate() as CityNPC
	npc.heroine_id = heroine_id
	if layout:
		npc.indoor_anchor = layout.get_node_or_null("Visitors/" + heroine_id) as Marker2D
	_actors.add_child(npc)

func _physics_process(_delta: float) -> void:
	if GameManager.active_panel != "" or get_tree().paused:
		var active_hud := get_tree().get_first_node_in_group("game_hud")
		if active_hud: active_hud.set_interaction_prompt("")
		return
	var player := get_tree().get_first_node_in_group("player") as PlayerCharacter
	if player == null: return
	var hud := get_tree().get_first_node_in_group("game_hud")
	if player.arrival_lock > 0.0:
		if hud: hud.set_interaction_prompt("")
		return
	for trigger: DoorController in get_tree().get_nodes_in_group("door_triggers"):
		if trigger.overlaps_body(player):
			if hud: hud.set_interaction_prompt("[E] " + trigger.prompt)
			if Input.is_action_just_pressed("interact"):
				trigger.use(player)
			return
	var nearest: WorldInteractable; var nearest_distance := 100000.0
	for item in get_tree().get_nodes_in_group("interactables"):
		var distance := player.global_position.distance_to(item.global_position)
		if distance < nearest_distance: nearest = item; nearest_distance = distance
	var npc_node: CityNPC; var npc_distance := 100000.0
	for character in get_tree().get_nodes_in_group("npcs"):
		var city_npc := character as CityNPC
		var distance := player.global_position.distance_to(city_npc.global_position)
		if distance < npc_distance: npc_node = city_npc; npc_distance = distance
	var prompt := ""
	if nearest and nearest_distance < nearest.interaction_radius: prompt = "[E] " + nearest.prompt
	if npc_node and npc_distance < 34.0 and (prompt == "" or npc_distance < nearest_distance): prompt = "[E] Conversar com " + npc_node.character_name
	if hud: hud.set_interaction_prompt(prompt)
	if Input.is_action_just_pressed("interact"):
		if npc_node and npc_distance < 34.0 and (nearest == null or npc_distance < nearest_distance): npc_node.interact()
		elif nearest and nearest_distance < nearest.interaction_radius: nearest.interact()
