extends Node2D

@export var exterior := false
@export var collision_debug_mode := false
@export var player_autosave_enabled := true
const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/game_hud.tscn")
const TREE_SCENE := preload("res://scenes/world/tree_prop.tscn")
const TOWN_TERRAIN_SCENE := preload("res://scenes/world/layers/town_terrain.tscn")
const BEACH_ENVIRONMENT_SCENE := preload("res://scenes/world/layers/beach_environment.tscn")
const COLLISION_DEBUG_SCENE := preload("res://scenes/world/collision_debug_overlay.tscn")
const PROP_SCENES := {
	"lamp": preload("res://scenes/world/props/street_lamp.tscn"),
	"bench": preload("res://scenes/world/props/bench.tscn"),
	"bin": preload("res://scenes/world/props/trash_bin.tscn"),
	"sign": preload("res://scenes/world/props/town_sign.tscn"),
	"flowers": preload("res://scenes/world/props/flowerbed.tscn"),
	"shrub": preload("res://scenes/world/props/shrub.tscn"),
	"car": preload("res://scenes/world/props/parked_car.tscn"),
	"fence": preload("res://scenes/world/props/fence.tscn"),
	"fountain": preload("res://scenes/world/props/fountain.tscn"),
	"mailbox": preload("res://scenes/world/props/mailbox.tscn"),
	"hydrant": preload("res://scenes/world/props/hydrant.tscn"),
	"parasol": preload("res://scenes/world/props/parasol.tscn")
}
const BUILDING_SCENES := {
	"protagonist_house": preload("res://scenes/world/buildings/protagonist_house.tscn"),
	"cafe": preload("res://scenes/world/buildings/cafe.tscn"),
	"market": preload("res://scenes/world/buildings/market.tscn"),
	"florist": preload("res://scenes/world/buildings/florist.tscn"),
	"residential": preload("res://scenes/world/buildings/residential.tscn"),
	"restaurant": preload("res://scenes/world/buildings/restaurant.tscn"),
	"arcade": preload("res://scenes/world/buildings/arcade.tscn"),
	"yuna_house": preload("res://scenes/world/buildings/yuna_house.tscn"),
	"reina_house": preload("res://scenes/world/buildings/reina_house.tscn"),
	"akira_house": preload("res://scenes/world/buildings/akira_house.tscn")
}
const MAP_SIZE := Vector2(1280, 720)
var _actors: Node2D
var _building_entries: Array[Dictionary] = []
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
	_actors = Node2D.new()
	_actors.name = "YSortedActors"
	_actors.y_sort_enabled = true
	add_child(_actors)
	if exterior: _build_exterior_props()
	elif GameManager.current_location == "beach": _build_beach_props()
	_build_district_interactions()
	_build_npcs()
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.position = SaveManager.next_spawn
	player.autosave_enabled = player_autosave_enabled
	_actors.add_child(player)
	add_child(HUD_SCENE.instantiate())
	var collision_debug: CollisionDebugOverlay = COLLISION_DEBUG_SCENE.instantiate()
	collision_debug.name = "CollisionDebugOverlay"
	add_child(collision_debug)
	collision_debug.set_enabled(collision_debug_mode)
	queue_redraw()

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

func _draw() -> void:
	if not exterior and GameManager.current_location != "beach": _draw_interior()

func _draw_tree(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(8, 18), Vector2(9, 20)), Color("70543b"))
	draw_rect(Rect2(p + Vector2(1, 10), Vector2(25, 15)), Color("416d48"))
	draw_rect(Rect2(p + Vector2(4, 1), Vector2(19, 16)), Color("4f8251"))
	draw_rect(Rect2(p + Vector2(9, 4), Vector2(7, 4)), Color("78a75d"))
	draw_rect(Rect2(p + Vector2(2, 13), Vector2(7, 5)), Color("5c9252"))

func _build_exterior_props() -> void:
	for p in [Vector2(540, 219), Vector2(620, 219), Vector2(824, 320), Vector2(1180, 320), Vector2(824, 446), Vector2(1180, 446), Vector2(912, 304), Vector2(1130, 456)]:
		var tree: Node2D = TREE_SCENE.instantiate()
		tree.position = p
		_actors.add_child(tree)
	for p in [Vector2(870, 314), Vector2(1080, 306), Vector2(1162, 346), Vector2(860, 452), Vector2(1110, 451)]:
		_spawn_environment_prop("shrub", p)
	for p in [Vector2(870, 300), Vector2(1056, 300), Vector2(1155, 438), Vector2(280, 276), Vector2(676, 465)]:
		_spawn_environment_prop("flowers", p)
	for p in [Vector2(870, 402), Vector2(1030, 399), Vector2(900, 454)]:
		_spawn_environment_prop("bench", p)
	for p in [Vector2(278, 282), Vector2(460, 282), Vector2(685, 466), Vector2(770, 466)]:
		_spawn_environment_prop("lamp", p)
	for p in [Vector2(299, 278), Vector2(756, 462), Vector2(1160, 390)]:
		_spawn_environment_prop("bin", p)
	for p in [Vector2(494, 276), Vector2(764, 454)]:
		_spawn_environment_prop("sign", p)
	for p in [Vector2(858, 289), Vector2(906, 289), Vector2(1023, 289), Vector2(1071, 289), Vector2(1119, 289), Vector2(870, 467), Vector2(918, 467), Vector2(966, 467), Vector2(1088, 467), Vector2(1136, 467)]:
		_spawn_environment_prop("fence", p)
	_spawn_environment_prop("fountain", Vector2(584, 244))
	_spawn_environment_prop("mailbox", Vector2(233, 224))
	_spawn_environment_prop("hydrant", Vector2(486, 427))
	_spawn_environment_prop("car", Vector2(460, 490))
	_spawn_environment_prop("sign", Vector2(1212, 340))
	var building_specs := [
		["protagonist_house", Vector2(58, 78), "Entrar em casa", "Casa do protagonista", "Um lugar seguro para descansar.", "res://scenes/world/starting_house.tscn", Vector2(190, 205)],
		["cafe", Vector2(320, 78), "Entrar no café", "Café da Esquina", "", "res://scenes/world/interior.tscn", Vector2(320, 285)],
		["market", Vector2(702, 78), "Entrar no mercado", "Mercado do Bairro", "", "res://scenes/world/interior.tscn", Vector2(320, 285)],
		["florist", Vector2(970, 78), "Entrar na floricultura", "Floricultura", "", "res://scenes/world/interior.tscn", Vector2(320, 285)],
		["residential", Vector2(72, 510), "Visitar residência", "Distrito residencial", "", "res://scenes/world/interior.tscn", Vector2(320, 300)],
		["restaurant", Vector2(305, 510), "Entrar no restaurante", "Restaurante", "", "res://scenes/world/interior.tscn", Vector2(320, 285)],
		["arcade", Vector2(700, 510), "Entrar no fliperama", "Distrito de entretenimento", "", "res://scenes/world/interior.tscn", Vector2(320, 285)],
		["yuna_house", Vector2(966, 510), "Entrar na casa da Yuna", "Casa da Yuna", "", "res://scenes/world/interior.tscn", Vector2(320, 285)],
		["reina_house", Vector2(1046, 510), "Entrar na casa da Reina", "Casa da Reina", "", "res://scenes/world/interior.tscn", Vector2(320, 285)],
		["akira_house", Vector2(1126, 510), "Entrar na casa da Akira", "Casa da Akira", "", "res://scenes/world/interior.tscn", Vector2(320, 285)]
	]
	_building_entries.clear()
	for spec in building_specs:
		var building_id: String = spec[0]
		var facade := BUILDING_SCENES[building_id].instantiate() as PixelBuildingInstance
		facade.position = spec[1] + Vector2(facade.building_size.x / 2.0, facade.building_size.y)
		_actors.add_child(facade)
		_building_entries.append({"facade": facade, "prompt": spec[2], "title": spec[3], "description": spec[4], "destination": spec[5], "spawn": spec[6]})

func _build_beach_props() -> void:
	_spawn_environment_prop("parasol", Vector2(168, 260))
	_spawn_environment_prop("bench", Vector2(462, 278))
	_spawn_environment_prop("sign", Vector2(528, 254))

func _spawn_environment_prop(prop_id: String, at: Vector2) -> void:
	var prop := PROP_SCENES[prop_id].instantiate() as EnvironmentProp
	prop.position = at
	_actors.add_child(prop)

func _draw_bench(p: Vector2) -> void:
	draw_rect(Rect2(p, Vector2(35, 4)), Color("855c3d"))
	draw_rect(Rect2(p + Vector2(0, 7), Vector2(35, 3)), Color("a2764c"))
	draw_rect(Rect2(p + Vector2(4, 10), Vector2(3, 8)), Color("554a40"))
	draw_rect(Rect2(p + Vector2(29, 10), Vector2(3, 8)), Color("554a40"))

func _draw_interior() -> void:
	var loc := GameManager.current_location
	var floor_color := Color("725a47")
	if loc == "cafe": floor_color = Color("866348")
	elif loc == "shop": floor_color = Color("76634a")
	elif loc == "park": floor_color = Color("668454")
	draw_rect(Rect2(0, 0, 640, 360), floor_color)
	# Plank or tile pattern, clear wall trim and room zones.
	for y in range(48, 340, 24): draw_line(Vector2(30, y), Vector2(610, y), Color(0.88, 0.76, 0.59, 0.24), 1)
	for x in range(55, 620, 48): draw_line(Vector2(x, 42), Vector2(x, 340), Color(0.18, 0.14, 0.12, 0.15), 1)
	draw_rect(Rect2(25, 24, 590, 18), Color("e2d1ad")); draw_rect(Rect2(25, 318, 590, 18), Color("e2d1ad"))
	draw_rect(Rect2(25, 24, 14, 312), Color("e2d1ad")); draw_rect(Rect2(601, 24, 14, 312), Color("e2d1ad"))
	draw_rect(Rect2(299, 294, 42, 28), Color("57433a")); draw_rect(Rect2(304, 298, 32, 24), Color("956b4c")); draw_rect(Rect2(328, 308, 3, 3), Color("edc66d"))
	match loc:
		"cafe": _draw_cafe_interior()
		"shop": _draw_shop_interior()
		"park": _draw_park_interior()
		"restaurant": _draw_restaurant_interior()
		"entertainment": _draw_arcade_interior()
		"residential": _draw_residential_interior()
		"heroines", "heroine_yuna", "heroine_reina", "heroine_akira": _draw_heroines_interior()
		_: _draw_house_interior()

func _draw_house_interior() -> void:
	draw_rect(Rect2(40, 40, 180, 274), Color("79634f")); draw_rect(Rect2(440, 40, 168, 274), Color("766550"))
	draw_rect(Rect2(62, 76, 110, 155), Color("423c3c")); draw_rect(Rect2(67, 83, 100, 140), Color("c4b59b")); draw_rect(Rect2(68, 88, 98, 47), Color("64858a")); draw_rect(Rect2(73, 92, 37, 25), Color("e2d7c3"))
	draw_rect(Rect2(173, 119, 39, 6), Color("8b6348")); draw_rect(Rect2(180, 99, 25, 18), Color("373943")); draw_rect(Rect2(183, 102, 19, 12), Color("76a3a0")); draw_rect(Rect2(191, 117, 4, 3), Color("c3b58c"))
	draw_rect(Rect2(264, 151, 124, 74), Color("786b7f")); draw_rect(Rect2(274, 145, 105, 35), Color("425e69")); draw_rect(Rect2(301, 190, 50, 24), Color("795941")); draw_rect(Rect2(254, 90, 44, 28), Color("342f37")); draw_rect(Rect2(260, 94, 32, 20), Color("708a8b"))
	draw_rect(Rect2(461, 52, 125, 42), Color("b29b76")); draw_rect(Rect2(474, 59, 35, 25), Color("647d7d")); draw_rect(Rect2(527, 59, 45, 25), Color("403f3c")); draw_rect(Rect2(556, 129, 37, 81), Color("c8c9bd"))

func _draw_cafe_interior() -> void:
	draw_rect(Rect2(54, 51, 532, 28), Color("493b36")); draw_rect(Rect2(68, 57, 55, 15), Color("e6be76")); draw_rect(Rect2(75, 60, 6, 8), Color("fff0bd"))
	draw_rect(Rect2(72, 105, 114, 75), Color("745044")); draw_rect(Rect2(78, 99, 102, 28), Color("a77354")); draw_rect(Rect2(84, 132, 8, 24), Color("563d35")); draw_rect(Rect2(164, 132, 8, 24), Color("563d35"))
	_draw_table(Vector2(247, 135)); _draw_table(Vector2(382, 135)); _draw_table(Vector2(247, 232)); _draw_table(Vector2(382, 232))
	draw_rect(Rect2(468, 105, 110, 150), Color("58463d")); draw_rect(Rect2(478, 116, 90, 122), Color("b87955")); draw_rect(Rect2(478, 182, 90, 9), Color("e4c897"))
	draw_rect(Rect2(92, 205, 70, 44), Color("83a5a3")); draw_rect(Rect2(98, 211, 58, 32), Color("d7c6a5"))

func _draw_shop_interior() -> void:
	draw_rect(Rect2(62, 53, 516, 22), Color("59463b"))
	for x in range(78, 560, 96):
		draw_rect(Rect2(x, 94, 76, 86), Color("8b694d")); draw_rect(Rect2(x + 6, 100, 64, 62), Color("c9b98f"))
		draw_rect(Rect2(x + 14, 114, 14, 18), Color("c26d62")); draw_rect(Rect2(x + 38, 108, 19, 25), Color("749283"))
	draw_rect(Rect2(164, 232, 310, 32), Color("70513c")); draw_rect(Rect2(171, 225, 296, 12), Color("c49562"))

func _draw_park_interior() -> void:
	draw_rect(Rect2(54, 48, 532, 265), Color("5f8a57"))
	for y in range(55, 310, 22):
		for x in range(60, 580, 28):
			if posmod(x * 3 + y * 5, 9) < 2: draw_rect(Rect2(x, y, 3, 3), Color("91ad65"))
	draw_rect(Rect2(76, 162, 488, 25), Color("c9bd9a")); draw_rect(Rect2(294, 58, 24, 248), Color("c9bd9a"))
	_draw_tree(Vector2(100, 74)); _draw_tree(Vector2(492, 70)); _draw_tree(Vector2(115, 228)); _draw_tree(Vector2(480, 226)); _draw_bench(Vector2(190, 200)); _draw_bench(Vector2(382, 115))

func _draw_arcade_interior() -> void:
	draw_rect(Rect2(54, 48, 532, 268), Color("332f4d"))
	for i in range(5):
		var x := 78 + i * 96
		draw_rect(Rect2(x, 72, 62, 123), Color("4d486c"))
		draw_rect(Rect2(x + 6, 79, 50, 48), Color("68aeb1" if i % 2 == 0 else "d6819a"))
		draw_rect(Rect2(x + 12, 87, 11, 13), Color("f1d278")); draw_rect(Rect2(x + 34, 101, 12, 8), Color("e9a878"))
		draw_rect(Rect2(x + 23, 139, 17, 6), Color("e4c37b")); draw_rect(Rect2(x + 12, 195, 42, 10), Color("26263c"))
	draw_rect(Rect2(102, 242, 436, 27), Color("51415e")); draw_rect(Rect2(108, 236, 424, 8), Color("d48e93"))

func _draw_restaurant_interior() -> void:
	draw_rect(Rect2(62, 48, 516, 35), Color("693f3b")); draw_rect(Rect2(76, 56, 486, 18), Color("e0c18d"))
	_draw_table(Vector2(104, 130)); _draw_table(Vector2(238, 130)); _draw_table(Vector2(372, 130)); _draw_table(Vector2(104, 227)); _draw_table(Vector2(238, 227)); _draw_table(Vector2(372, 227))
	draw_rect(Rect2(493, 108, 83, 141), Color("745340")); draw_rect(Rect2(502, 116, 64, 120), Color("d3b984")); draw_rect(Rect2(508, 176, 52, 8), Color("895d45"))

func _draw_residential_interior() -> void:
	draw_rect(Rect2(44, 48, 552, 267), Color("7b6759")); draw_rect(Rect2(61, 60, 205, 242), Color("8e7965")); draw_rect(Rect2(354, 60, 225, 242), Color("716b67"))
	draw_rect(Rect2(78, 87, 74, 54), Color("466a74")); draw_rect(Rect2(83, 92, 64, 43), Color("a8c5bd")); draw_rect(Rect2(173, 198, 130, 55), Color("627f7b")); draw_rect(Rect2(180, 191, 116, 27), Color("88a59a"))
	draw_rect(Rect2(404, 97, 97, 139), Color("493e3c")); draw_rect(Rect2(410, 103, 85, 126), Color("c4b08c")); draw_rect(Rect2(445, 118, 17, 25), Color("718992")); _draw_table(Vector2(301, 260))

func _draw_heroines_interior() -> void:
	draw_rect(Rect2(47, 46, 546, 270), Color("8b6d78")); draw_rect(Rect2(66, 62, 508, 238), Color("d9b7ad")); draw_rect(Rect2(85, 193, 190, 94), Color("a9757b")); draw_rect(Rect2(92, 186, 176, 33), Color("e8c8bd"))
	draw_rect(Rect2(99, 78, 84, 65), Color("57777e")); draw_rect(Rect2(105, 84, 72, 53), Color("aad0c6")); draw_rect(Rect2(387, 74, 119, 80), Color("f0dfbd")); draw_rect(Rect2(395, 82, 103, 64), Color("9d7283"))
	_draw_table(Vector2(330, 229)); draw_rect(Rect2(476, 238, 41, 45), Color("9b7657")); draw_rect(Rect2(482, 225, 30, 15), Color("5f8e65")); draw_rect(Rect2(493, 216, 9, 13), Color("ce8c9c"))

func _draw_table(p: Vector2) -> void:
	draw_rect(Rect2(p, Vector2(44, 6)), Color("c49562")); draw_rect(Rect2(p + Vector2(3, 6), Vector2(38, 4)), Color("81573d")); draw_rect(Rect2(p + Vector2(6, 10), Vector2(4, 13)), Color("56453a")); draw_rect(Rect2(p + Vector2(34, 10), Vector2(4, 13)), Color("56453a"))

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
	else:
		# Match the visible room shell (x=25..615, y=24..336). The two
		# bottom segments leave the 42 px doorway clear.
		_create_wall(Vector2(320, 33), Vector2(590, 18))
		_create_wall(Vector2(32, 180), Vector2(14, 294))
		_create_wall(Vector2(608, 180), Vector2(14, 294))
		_create_wall(Vector2(162, 327), Vector2(274, 18))
		_create_wall(Vector2(478, 327), Vector2(274, 18))
		_build_furniture_collisions()

func _build_furniture_collisions() -> void:
	var loc := GameManager.current_location
	match loc:
		"house":
			_create_wall(Vector2(117, 219), Vector2(100, 16))
			_create_wall(Vector2(192, 123), Vector2(40, 8))
			_create_wall(Vector2(276, 104), Vector2(44, 28))
			_create_wall(Vector2(326, 214), Vector2(124, 20))
			_create_wall(Vector2(523, 92), Vector2(125, 8))
			_create_wall(Vector2(574, 170), Vector2(37, 81))
		"cafe":
			_create_wall(Vector2(129, 166), Vector2(114, 14))
			for table in [Vector2(247, 135), Vector2(382, 135), Vector2(247, 232), Vector2(382, 232)]:
				_create_wall(table + Vector2(22, 16), Vector2(38, 13))
			_create_wall(Vector2(523, 180), Vector2(110, 150))
		"shop":
			for shelf_x in range(78, 560, 96):
				_create_wall(Vector2(float(shelf_x) + 38.0, 137), Vector2(76, 86))
			_create_wall(Vector2(319, 244), Vector2(310, 39))
		"restaurant":
			for table in [Vector2(104, 130), Vector2(238, 130), Vector2(372, 130), Vector2(104, 227), Vector2(238, 227), Vector2(372, 227)]:
				_create_wall(table + Vector2(22, 16), Vector2(38, 13))
			_create_wall(Vector2(534, 235), Vector2(83, 28))
		"entertainment":
			for i in range(5):
				_create_wall(Vector2(109.0 + i * 96.0, 138), Vector2(62, 126))
			_create_wall(Vector2(320, 259), Vector2(436, 15))
		"park":
			for tree_foot in [Vector2(113, 104), Vector2(505, 100), Vector2(128, 258), Vector2(493, 256)]:
				_create_wall(tree_foot, Vector2(10, 12))
			for bench_foot in [Vector2(208, 214), Vector2(400, 129)]:
				_create_wall(bench_foot, Vector2(30, 8))
		"residential":
			_create_wall(Vector2(238, 236), Vector2(130, 30))
			_create_wall(Vector2(452, 225), Vector2(97, 22))
			_create_wall(Vector2(323, 281), Vector2(38, 13))
		"heroine_yuna", "heroine_reina", "heroine_akira", "heroines":
			_create_wall(Vector2(180, 262), Vector2(190, 50))
			_create_wall(Vector2(446, 143), Vector2(119, 22))
			_create_wall(Vector2(352, 250), Vector2(38, 13))
			_create_wall(Vector2(496, 275), Vector2(41, 12))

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
			_add_interactable(Vector2(190, 205), "Dormir até amanhã", "sleep", "Descanso", "Você dormiu bem. Um novo dia começa.", "", Vector2.ZERO, 30.0)
			_add_interactable(Vector2(305, 133), "Ligar a televisão", "dialogue", "Televisão", "As notícias locais falam sobre a inauguração da praça.")
			_add_interactable(Vector2(180, 143), "Usar o computador", "dialogue", "Computador", "Sua caixa de entrada está vazia. Talvez alguém escreva em breve.")
		elif GameManager.current_location == "shop":
			var shop_id := "florist" if GameManager.current_title == "Floricultura" else "market"
			_add_interactable(Vector2(320, 281), "Comprar ou vender itens", "shop_" + shop_id, "Caixa", "Browse the shop inventory.")
			if shop_id == "market": _add_interactable(Vector2(180, 281), "Trabalhar um turno", "job_market_shift", "Turno no mercado", "Complete a part-time shift for pay.")
		elif GameManager.current_location == "cafe":
			_add_interactable(Vector2(522, 276), "Comprar itens", "shop_cafe", "Balcão do café", "Browse café items.")
			_add_interactable(Vector2(180, 229), "Ajudar no café", "job_cafe_shift", "Turno no café", "Complete a part-time shift for pay.")
		elif GameManager.current_location == "restaurant":
			_add_interactable(Vector2(320, 229), "Consultar o cardápio", "dialogue", "Cardápio", "Prato do dia: peixe grelhado com legumes da estação.")
		elif GameManager.current_location == "entertainment":
			_add_interactable(Vector2(151, 220), "Jogar no fliperama", "dialogue", "Fliperama", "A máquina acende e começa uma partida. Os recordes ainda estão em aberto.")
		elif GameManager.current_location.begins_with("heroine_"):
			_add_interactable(Vector2(530, 177), "Olhar as fotografias", "dialogue", "Fotografias", "Uma coleção de lembranças de família cobre a parede.")
		elif GameManager.current_location == "beach":
			_add_interactable(Vector2(412, 257), "Descansar à beira-mar", "dialogue", "Praia", "O som das ondas acompanha o fim da tarde.")
		_add_interactable(Vector2(320, 303), "Sair para a rua", "travel", "Rua principal", "", "res://scenes/world/test_street.tscn", Vector2(168, 260))
		return
	for entry in _building_entries:
		var facade := entry["facade"] as PixelBuildingInstance
		var doorway := facade.get_node("Doorway") as Marker2D
		_add_interactable(doorway.global_position, entry["prompt"], "travel", entry["title"], entry["description"], entry["destination"], entry["spawn"])
	_add_interactable(Vector2(584, 208), "Conhecer a praça", "dialogue", "Praça da Cidade", "O coração do bairro: caminhos tranquilos, bancos e árvores antigas.")
	_add_interactable(Vector2(1005, 370), "Sentar no banco", "dialogue", "Parque", "O parque está aberto. Um bom lugar para encontrar os moradores.")
	_add_interactable(Vector2(572, 242), "Ler o quadro de avisos", "dialogue", "Quadro de avisos", "Uma atividade comunitária será anunciada aqui. Conheça os moradores da cidade para descobrir mais.")
	_add_interactable(Vector2(870, 374), "Descansar no banco", "dialogue", "Banco do parque", "Você descansa um pouco à sombra das árvores.")
	_add_interactable(Vector2(1234, 350), "Explorar a praia", "travel", "Praia", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(120, 257), "Ver correspondência", "collect", "Cartão-postal", "Uma lembrança da cidade foi guardada.")

	_add_interactable(Vector2(466, 242), "Pegar chá de jasmim", "collect", "Chá de jasmim", "Uma pequena lembrança para compartilhar.")
	_add_interactable(Vector2(740, 242), "Pegar café gelado", "collect", "Café gelado", "Uma bebida fresca do mercado local.")
	_add_interactable(Vector2(1120, 242), "Escolher um lírio branco", "collect", "Lírio branco", "Uma flor simples e cuidadosa.")
	_add_interactable(Vector2(900, 242), "Pegar ingresso para show", "collect", "Ingresso de show", "Um ingresso para a música ao vivo na praça.")
	_add_interactable(Vector2(842, 402), "Sentar e esperar uma hora", "wait", "Banco do parque", "O tempo passa enquanto você descansa.")

func _build_npcs() -> void:
	if not exterior:
		var place_id := ""
		match GameManager.current_location:
			"cafe": place_id = "cafe"
			"shop": place_id = "florist" if GameManager.current_title == "Floricultura" else "shop"
			"restaurant": place_id = "restaurant"
			"residential": place_id = "residential"
			"entertainment": place_id = "entertainment"
			"square": place_id = "square"
			"park": place_id = "park"
			_:
				if GameManager.current_location.begins_with("heroine_"):
					var owner_id := GameManager.current_location.trim_prefix("heroine_")
					var owner_schedule := HeroineRegistry.get_schedule_entry(owner_id, GameManager.minute_of_day)
					if str(owner_schedule.get("place_id", "")) == "home":
						_spawn_heroine(owner_id)
		for heroine_id in HeroineRegistry.characters.keys():
			var schedule := HeroineRegistry.get_schedule_entry(str(heroine_id), GameManager.minute_of_day)
			if place_id != "" and str(schedule.get("place_id", "")) == place_id:
				_spawn_heroine(str(heroine_id))
		return
	for heroine_id in HeroineRegistry.characters.keys(): _spawn_heroine(str(heroine_id))

func _spawn_heroine(heroine_id: String) -> void:
	var npc := preload("res://scenes/characters/npc.tscn").instantiate() as CityNPC
	npc.heroine_id = heroine_id
	_actors.add_child(npc)

func _physics_process(_delta: float) -> void:
	if GameManager.active_panel != "" or get_tree().paused:
		var active_hud := get_tree().get_first_node_in_group("game_hud")
		if active_hud: active_hud.set_interaction_prompt("")
		return
	var player := get_tree().get_first_node_in_group("player") as PlayerCharacter
	if player == null: return
	var nearest: WorldInteractable; var nearest_distance := 100000.0
	for item in get_tree().get_nodes_in_group("interactables"):
		var distance := player.global_position.distance_to(item.global_position)
		if distance < nearest_distance: nearest = item; nearest_distance = distance
	var npc_node: CityNPC; var npc_distance := 100000.0
	for character in get_tree().get_nodes_in_group("npcs"):
		var city_npc := character as CityNPC
		var distance := player.global_position.distance_to(city_npc.global_position)
		if distance < npc_distance: npc_node = city_npc; npc_distance = distance
	var hud := get_tree().get_first_node_in_group("game_hud")
	var prompt := ""
	if nearest and nearest_distance < nearest.interaction_radius: prompt = "[E] " + nearest.prompt
	if npc_node and npc_distance < 34.0 and (prompt == "" or npc_distance < nearest_distance): prompt = "[E] Conversar com " + npc_node.character_name
	if hud: hud.set_interaction_prompt(prompt)
	if Input.is_action_just_pressed("interact"):
		if npc_node and npc_distance < 34.0 and (nearest == null or npc_distance < nearest_distance): npc_node.interact()
		elif nearest and nearest_distance < nearest.interaction_radius: nearest.interact()

