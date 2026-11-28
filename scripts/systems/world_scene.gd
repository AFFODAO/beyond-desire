extends Node2D

@export var exterior := false
const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/game_hud.tscn")
const TREE_SCENE := preload("res://scenes/world/tree_prop.tscn")
const MAP_SIZE := Vector2(1280, 720)
const TERRAIN_TILE_SIZE := 16
const TERRAIN_ATLAS_COLUMNS := 8
var _wave := 0.0
var _actors: Node2D
@onready var lighting: CanvasModulate = $CanvasModulate

func _ready() -> void:
	if exterior:
		GameManager.current_location = "street"
		GameManager.current_title = "Rua principal"
		GameManager.discover_location("Rua principal")
	_build_boundaries()
	if exterior: _build_terrain()
	_actors = Node2D.new()
	_actors.name = "YSortedActors"
	_actors.y_sort_enabled = true
	add_child(_actors)
	if exterior: _build_exterior_props()
	_build_district_interactions()
	_build_npcs()
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.position = SaveManager.next_spawn
	_actors.add_child(player)
	add_child(HUD_SCENE.instantiate())
	queue_redraw()

func _process(delta: float) -> void:
	_wave += delta
	if (exterior or GameManager.current_location == "beach") and fmod(_wave, 0.15) < delta: queue_redraw()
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
	if exterior: _draw_exterior()
	else: _draw_interior()

func _draw_exterior() -> void:
	# Roads, curbs, sidewalk paving and zebra crossings.
	_draw_road(Rect2(0, 290, 1280, 140), true)
	_draw_road(Rect2(520, 0, 112, 720), false)
	_draw_path(Rect2(0, 258, 1280, 32))
	_draw_path(Rect2(0, 430, 1280, 34))
	_draw_path(Rect2(490, 0, 30, 720))
	_draw_path(Rect2(632, 0, 30, 720))
	# Neighborhood homes and storefronts. Doors face the walkable sidewalk.
	_building(Vector2(58, 78), Vector2(188, 150), "CASA", Color("d7b68a"), Color("76505b"), 151)
	_building(Vector2(320, 78), Vector2(174, 150), "CAFÉ", Color("d8a872"), Color("76504b"), 413)
	_building(Vector2(702, 78), Vector2(178, 150), "MERCADO", Color("c9bd8d"), Color("55756a"), 795)
	_building(Vector2(970, 78), Vector2(228, 150), "FLORICULTURA", Color("d9c1a3"), Color("805574"), 1070)
	_building(Vector2(72, 510), Vector2(178, 142), "RESIDÊNCIAS", Color("c9a9a0"), Color("596e88"), 158)
	_building(Vector2(305, 510), Vector2(176, 142), "RESTAURANTE", Color("deb885"), Color("8c5146"), 393)
	_building(Vector2(700, 510), Vector2(174, 142), "ARCADE", Color("ad9cba"), Color("4d527a"), 787)
	_building(Vector2(966, 510), Vector2(72, 142), "YUNA", Color("d8b5a8"), Color("885e79"), 1002)
	_building(Vector2(1046, 510), Vector2(72, 142), "REINA", Color("c7d1c2"), Color("607d7a"), 1082)
	_building(Vector2(1126, 510), Vector2(72, 142), "AKIRA", Color("d9c693"), Color("6e6688"), 1162)
	# Central plaza and shaded park.
	draw_rect(Rect2(532, 176, 88, 82), Color("d4c49d"))
	for i in range(5):
		draw_rect(Rect2(539 + i * 16, 183, 12, 67), Color("dfd2b1" if i % 2 == 0 else "cbbb95"))
	_draw_bench(Vector2(544, 214))
	draw_rect(Rect2(800, 270, 412, 210), Color("5c9159"))
	draw_rect(Rect2(808, 278, 396, 194), Color("71a768"))
	_draw_path(Rect2(808, 350, 396, 25))
	_draw_path(Rect2(974, 278, 24, 194))
	_draw_bench(Vector2(1014, 389)); _draw_bench(Vector2(870, 374))
	_draw_lamp(Vector2(523, 274)); _draw_lamp(Vector2(650, 448)); _draw_lamp(Vector2(284, 274)); _draw_lamp(Vector2(899, 474))
	# Distant coastal edge and gently animated water at the far east.
	draw_rect(Rect2(1210, 0, 70, 720), Color("d5c68e"))
	draw_rect(Rect2(1220, 0, 60, 720), Color("4389a0"))
	for y in range(12, 710, 28):
		var shift := int(_wave * 9.0) % 18
		draw_rect(Rect2(1228 + shift, y, 19, 2), Color("74b7bd"))
		draw_rect(Rect2(1240 - shift / 2, y + 8, 13, 2), Color("367a95"))
	# Street markings, planter beds, flowers and small litter details.
	for x in range(22, 1280, 52): draw_rect(Rect2(x, 356, 27, 3), Color("e5d9a0"))
	for p in [Vector2(275,265), Vector2(675,265), Vector2(910,465), Vector2(1150,465)]:
		draw_rect(Rect2(p, Vector2(24, 7)), Color("896d50")); draw_rect(Rect2(p + Vector2(3,-5), Vector2(18,8)), Color("47784d"))
	for p in [Vector2(38,274), Vector2(464,272), Vector2(914,272), Vector2(1168,271), Vector2(267,450), Vector2(473,450)]:
		draw_rect(Rect2(p, Vector2(4,5)), Color("e7c674")); draw_rect(Rect2(p + Vector2(4,2), Vector2(3,3)), Color("db8e91"))

func _draw_road(rect: Rect2, horizontal: bool) -> void:
	draw_rect(rect, Color("59646c"))
	if horizontal:
		draw_rect(Rect2(rect.position.x, rect.position.y + 5, rect.size.x, 3), Color("6a7477"))
		draw_rect(Rect2(rect.position.x, rect.end.y - 8, rect.size.x, 3), Color("505b63"))
	else:
		draw_rect(Rect2(rect.position.x + 5, rect.position.y, 3, rect.size.y), Color("6a7477"))
		draw_rect(Rect2(rect.end.x - 8, rect.position.y, 3, rect.size.y), Color("505b63"))

func _build_terrain() -> void:
	var image := Image.create(TERRAIN_TILE_SIZE * TERRAIN_ATLAS_COLUMNS, TERRAIN_TILE_SIZE, false, Image.FORMAT_RGBA8)
	var colors := [Color("6b9863"), Color("71a369"), Color("638e5d"), Color("759d67"), Color("59646c"), Color("c9bd9a"), Color("d5c68e"), Color("4389a0")]
	for tile_id in range(TERRAIN_ATLAS_COLUMNS):
		for py in range(TERRAIN_TILE_SIZE):
			for px in range(TERRAIN_TILE_SIZE):
				var color: Color = colors[tile_id]
				var pattern := posmod(px * 7 + py * 11 + tile_id * 13, 23)
				if tile_id < 4 and pattern < 3:
					color = Color("82ad70") if pattern == 0 else Color("557e55")
				elif tile_id == 4 and pattern == 0:
					color = Color("626c72")
				elif tile_id == 5 and (px == 0 or py == 0 or px == 8 or py == 8):
					color = Color("b9ad8c")
				elif tile_id == 6 and pattern < 2:
					color = Color("e5d7a2")
				elif tile_id == 7 and py % 5 == 1 and px % 7 < 4:
					color = Color("74b7bd")
				image.set_pixel(tile_id * TERRAIN_TILE_SIZE + px, py, color)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(image)
	atlas.texture_region_size = Vector2i(TERRAIN_TILE_SIZE, TERRAIN_TILE_SIZE)
	for tile_id in range(TERRAIN_ATLAS_COLUMNS): atlas.create_tile(Vector2i(tile_id, 0))
	var terrain_set := TileSet.new()
	terrain_set.tile_size = Vector2i(TERRAIN_TILE_SIZE, TERRAIN_TILE_SIZE)
	terrain_set.add_source(atlas, 0)
	var terrain := TileMapLayer.new()
	terrain.name = "DistrictTerrain"
	terrain.tile_set = terrain_set
	terrain.z_index = -10
	add_child(terrain)
	for cy in range(int(MAP_SIZE.y / TERRAIN_TILE_SIZE)):
		for cx in range(int(MAP_SIZE.x / TERRAIN_TILE_SIZE)):
			var tile_id := posmod(cx * 3 + cy * 5, 4)
			if (cy >= 18 and cy < 27) or (cx >= 32 and cx < 40): tile_id = 4
			if (cy >= 16 and cy < 19) or (cy >= 27 and cy < 29) or (cx >= 30 and cx < 32) or (cx >= 40 and cx < 42): tile_id = 5
			if cx >= 75: tile_id = 6
			if cx >= 76: tile_id = 7
			if cx >= 50 and cx < 76 and cy >= 17 and cy < 30: tile_id = posmod(cx + cy, 4)
			terrain.set_cell(Vector2i(cx, cy), 0, Vector2i(tile_id, 0))

func _draw_path(rect: Rect2) -> void:
	draw_rect(rect, Color("c9bd9a"))
	if rect.size.x > rect.size.y:
		for x in range(int(rect.position.x), int(rect.end.x), 32): draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color("b9ad8c"), 1)
	else:
		for y in range(int(rect.position.y), int(rect.end.y), 26): draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color("b9ad8c"), 1)

func _building(pos: Vector2, size: Vector2, sign_text: String, wall: Color, roof: Color, door_x: float) -> void:
	# Shadow, roof tiers, masonry, windows, awning, door and sign.
	draw_rect(Rect2(pos + Vector2(5, 8), size), Color(0.15, 0.19, 0.16, 0.28))
	draw_rect(Rect2(pos - Vector2(6, 12), Vector2(size.x + 12, 27)), roof.darkened(0.17))
	draw_rect(Rect2(pos - Vector2(2, 9), Vector2(size.x + 4, 21)), roof)
	draw_rect(Rect2(pos, size), wall)
	draw_rect(Rect2(pos.x, pos.y + size.y - 13, size.x, 13), wall.darkened(0.12))
	for wx in [pos.x + 20, pos.x + size.x - 53]:
		draw_rect(Rect2(wx, pos.y + 37, 34, 38), Color("425d63"))
		draw_rect(Rect2(wx + 3, pos.y + 40, 28, 32), Color("9dc4c1"))
		draw_rect(Rect2(wx + 15, pos.y + 40, 3, 32), Color("e1d1a5"))
		draw_rect(Rect2(wx + 3, pos.y + 54, 28, 3), Color("e1d1a5"))
	# Shop awning and painted timber fascia.
	draw_rect(Rect2(pos.x + 9, pos.y + 82, size.x - 18, 14), roof.darkened(0.03))
	for x in range(int(pos.x + 10), int(pos.x + size.x - 12), 17): draw_rect(Rect2(x, pos.y + 82, 8, 14), Color("f0d8ad"))
	draw_rect(Rect2(pos.x + 12, pos.y + 19, size.x - 24, 13), roof.lightened(0.12))
	# A visible doorway with a tiled stoop and lit transom.
	draw_rect(Rect2(door_x - 15, pos.y + size.y - 58, 30, 58), Color("493e3a"))
	draw_rect(Rect2(door_x - 11, pos.y + size.y - 54, 22, 54), Color("895f48"))
	draw_rect(Rect2(door_x - 7, pos.y + size.y - 49, 14, 16), Color("9dc4bd"))
	draw_rect(Rect2(door_x + 6, pos.y + size.y - 29, 2, 2), Color("efca70"))
	draw_rect(Rect2(door_x - 19, pos.y + size.y, 38, 5), Color("b7aa8b"))
	draw_rect(Rect2(pos.x + size.x / 2 - 34, pos.y + 19, 68, 13), Color("483f3a"))
	# Pixel lettering is represented by luminous sign blocks.
	for i in range(min(8, sign_text.length())):
		draw_rect(Rect2(pos.x + size.x / 2 - 27 + i * 7, pos.y + 23, 4, 5), Color("f3d69a"))

func _draw_tree(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(8, 18), Vector2(9, 20)), Color("70543b"))
	draw_rect(Rect2(p + Vector2(1, 10), Vector2(25, 15)), Color("416d48"))
	draw_rect(Rect2(p + Vector2(4, 1), Vector2(19, 16)), Color("4f8251"))
	draw_rect(Rect2(p + Vector2(9, 4), Vector2(7, 4)), Color("78a75d"))
	draw_rect(Rect2(p + Vector2(2, 13), Vector2(7, 5)), Color("5c9252"))

func _build_exterior_props() -> void:
	for p in [Vector2(548, 157), Vector2(605, 157), Vector2(842,310), Vector2(908,317), Vector2(1052,310), Vector2(1153,318), Vector2(841,420), Vector2(1152,425), Vector2(914,445), Vector2(1095,438)]:
		var tree: Node2D = TREE_SCENE.instantiate()
		tree.position = Vector2(p.x + 13, p.y + 38)
		_actors.add_child(tree)
	for building in [
		[Vector2(58,78), Vector2(188,150), Color("d7b68a"), Color("76505b"), 151.0],
		[Vector2(320,78), Vector2(174,150), Color("d8a872"), Color("76504b"), 413.0],
		[Vector2(702,78), Vector2(178,150), Color("c9bd8d"), Color("55756a"), 795.0],
		[Vector2(970,78), Vector2(228,150), Color("d9c1a3"), Color("805574"), 1070.0],
		[Vector2(72,510), Vector2(178,142), Color("c9a9a0"), Color("596e88"), 158.0],
		[Vector2(305,510), Vector2(176,142), Color("deb885"), Color("8c5146"), 393.0],
		[Vector2(700,510), Vector2(174,142), Color("ad9cba"), Color("4d527a"), 787.0],
		[Vector2(966,510), Vector2(72,142), Color("d8b5a8"), Color("885e79"), 1002.0],
		[Vector2(1046,510), Vector2(72,142), Color("c7d1c2"), Color("607d7a"), 1082.0],
		[Vector2(1126,510), Vector2(72,142), Color("d9c693"), Color("6e6688"), 1162.0]
	]:
		var front := PixelBuildingFront.new()
		front.building_width = building[1].x
		front.building_height = building[1].y
		front.door_offset = building[4] - (building[0].x + building[1].x / 2.0)
		front.wall_color = building[2]
		front.roof_color = building[3]
		front.position = building[0] + Vector2(building[1].x / 2.0, building[1].y)
		_actors.add_child(front)

func _draw_bench(p: Vector2) -> void:
	draw_rect(Rect2(p, Vector2(35, 4)), Color("855c3d"))
	draw_rect(Rect2(p + Vector2(0, 7), Vector2(35, 3)), Color("a2764c"))
	draw_rect(Rect2(p + Vector2(4, 10), Vector2(3, 8)), Color("554a40"))
	draw_rect(Rect2(p + Vector2(29, 10), Vector2(3, 8)), Color("554a40"))

func _draw_lamp(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(8, 0), Vector2(3, 35)), Color("465158"))
	draw_rect(Rect2(p + Vector2(3, -4), Vector2(13, 6)), Color("d7c58b"))
	if GameManager.minute_of_day >= 19 * 60 or GameManager.minute_of_day < 6 * 60: draw_rect(Rect2(p + Vector2(1, -6), Vector2(17, 10)), Color(1.0, 0.83, 0.48, 0.24))

func _draw_interior() -> void:
	var loc := GameManager.current_location
	var floor_color := Color("725a47")
	if loc == "cafe": floor_color = Color("866348")
	elif loc == "shop": floor_color = Color("76634a")
	elif loc == "park": floor_color = Color("668454")
	elif loc == "beach": floor_color = Color("4291a0")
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
		"beach": _draw_beach_interior()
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

func _draw_beach_interior() -> void:
	draw_rect(Rect2(40, 42, 560, 276), Color("4291a0"))
	for y in range(52, 310, 20):
		var offset := int(_wave * 8.0) % 20
		for x in range(54 + offset, 596, 54):
			draw_rect(Rect2(x, y, 24, 2), Color("9bd0c5")); draw_rect(Rect2(x + 10, y + 5, 16, 2), Color("367a92"))
	draw_rect(Rect2(40, 220, 560, 98), Color("d7c28b"))
	draw_rect(Rect2(82, 93, 8, 140), Color("725340")); draw_rect(Rect2(50, 89, 76, 9), Color("d7837e"))
	_draw_bench(Vector2(392, 255)); draw_rect(Rect2(487, 102, 49, 46), Color("fff0ac"))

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
		# Building perimeter walls with unobstructed, door-sized gaps.
		for spec in [[58,78,188,150,151],[320,78,174,150,413],[702,78,178,150,795],[970,78,228,150,1070],[72,510,178,142,158],[305,510,176,142,393],[700,510,174,142,787],[966,510,72,142,1002],[1046,510,72,142,1082],[1126,510,72,142,1162]]:
			_building_collision(float(spec[0]), float(spec[1]), float(spec[2]), float(spec[3]), float(spec[4]))
	else:
		_create_wall(Vector2(320, 16), Vector2(600, 32)); _create_wall(Vector2(16, 180), Vector2(32, 280)); _create_wall(Vector2(624, 180), Vector2(32, 280))
		_create_wall(Vector2(150, 344), Vector2(260, 32)); _create_wall(Vector2(490, 344), Vector2(260, 32))
		if GameManager.current_location == "house":
			_create_wall(Vector2(225, 96), Vector2(12, 112)); _create_wall(Vector2(225, 285), Vector2(12, 102)); _create_wall(Vector2(425, 92), Vector2(12, 104)); _create_wall(Vector2(425, 284), Vector2(12, 104)); _create_wall(Vector2(320, 118), Vector2(190, 10)); _create_wall(Vector2(255, 246), Vector2(60, 10)); _create_wall(Vector2(385, 246), Vector2(60, 10))
		else:
			_create_wall(Vector2(320, 34), Vector2(575, 12)); _create_wall(Vector2(42, 180), Vector2(12, 260)); _create_wall(Vector2(598, 180), Vector2(12, 260))

func _building_collision(x: float, y: float, w: float, h: float, door_x: float) -> void:
	_create_wall(Vector2(x + w / 2, y + (h - 57) / 2), Vector2(w, h - 57))
	_create_wall(Vector2(x + (door_x - x - 16) / 2, y + h - 29), Vector2(door_x - x - 16, 58))
	_create_wall(Vector2(door_x + 16 + (x + w - door_x - 16) / 2, y + h - 29), Vector2(x + w - door_x - 16, 58))

func _create_wall(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new(); body.position = at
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
			_add_interactable(Vector2(117, 159), "Dormir até amanhã", "sleep", "Descanso", "Você dormiu bem. Um novo dia começa.", "", Vector2.ZERO, 30.0)
			_add_interactable(Vector2(276, 104), "Ligar a televisão", "dialogue", "Televisão", "As notícias locais falam sobre a inauguração da praça.")
			_add_interactable(Vector2(180, 115), "Usar o computador", "dialogue", "Computador", "Sua caixa de entrada está vazia. Talvez alguém escreva em breve.")
		elif GameManager.current_location == "shop":
			var shop_id := "florist" if GameManager.current_title == "Floricultura" else "market"
			_add_interactable(Vector2(320, 229), "Comprar ou vender itens", "shop_" + shop_id, "Caixa", "Browse the shop inventory.")
			if shop_id == "market": _add_interactable(Vector2(180, 229), "Trabalhar um turno", "job_market_shift", "Turno no mercado", "Complete a part-time shift for pay.")
		elif GameManager.current_location == "cafe":
			_add_interactable(Vector2(522, 219), "Comprar itens", "shop_cafe", "Balcão do café", "Browse café items.")
			_add_interactable(Vector2(180, 229), "Ajudar no café", "job_cafe_shift", "Turno no café", "Complete a part-time shift for pay.")
		elif GameManager.current_location == "restaurant":
			_add_interactable(Vector2(320, 229), "Consultar o cardápio", "dialogue", "Cardápio", "Prato do dia: peixe grelhado com legumes da estação.")
		elif GameManager.current_location == "entertainment":
			_add_interactable(Vector2(111, 157), "Jogar no fliperama", "dialogue", "Fliperama", "A máquina acende e começa uma partida. Os recordes ainda estão em aberto.")
		elif GameManager.current_location.begins_with("heroine_"):
			_add_interactable(Vector2(427, 128), "Olhar as fotografias", "dialogue", "Fotografias", "Uma coleção de lembranças de família cobre a parede.")
		elif GameManager.current_location == "beach":
			_add_interactable(Vector2(412, 257), "Descansar à beira-mar", "dialogue", "Praia", "O som das ondas acompanha o fim da tarde.")
		_add_interactable(Vector2(320, 303), "Sair para a rua", "travel", "Rua principal", "", "res://scenes/world/test_street.tscn", Vector2(168, 260))
		return
	_add_interactable(Vector2(151, 223), "Entrar em casa", "travel", "Casa do protagonista", "Um lugar seguro para descansar.", "res://scenes/world/starting_house.tscn", Vector2(548, 188))
	_add_interactable(Vector2(413, 223), "Entrar no café", "travel", "Café da Esquina", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(795, 223), "Entrar no mercado", "travel", "Mercado do Bairro", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(1070, 223), "Entrar na floricultura", "travel", "Floricultura", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(158, 652), "Visitar residência", "travel", "Distrito residencial", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(393, 652), "Entrar no restaurante", "travel", "Restaurante", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(787, 652), "Entrar no fliperama", "travel", "Distrito de entretenimento", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(1002, 652), "Entrar na casa da Yuna", "travel", "Casa da Yuna", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(1082, 652), "Entrar na casa da Reina", "travel", "Casa da Reina", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
	_add_interactable(Vector2(1162, 652), "Entrar na casa da Akira", "travel", "Casa da Akira", "", "res://scenes/world/interior.tscn", Vector2(320, 285))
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

