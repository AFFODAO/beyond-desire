extends SceneTree
## Creates the hand-authored 16 px terrain atlas and reusable prop sprite atlas.

const TILE_SIZE := 16
const TERRAIN_TILES := 22
const TILE_PALETTE := {
	"outline": Color("283b3b"), "grass_dark": Color("426c4c"), "grass": Color("5a8555"),
	"grass_light": Color("7aa466"), "leaf": Color("8fb36d"), "soil": Color("8d704c"),
	"soil_light": Color("b08b59"), "asphalt": Color("46535b"), "asphalt_light": Color("53616a"),
	"asphalt_dark": Color("3d4951"), "sidewalk": Color("c9bd9a"), "sidewalk_light": Color("e0d3ad"),
	"sidewalk_dark": Color("ac9f7d"), "plaza": Color("d5c79f"), "plaza_light": Color("e5d8b4"),
	"sand": Color("d9c38a"), "sand_light": Color("eddaa0"), "water": Color("347990"),
	"water_light": Color("64aab0"), "foam": Color("c5e0cb"), "line": Color("e3cf88")
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/world/terrain/"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/world/props/"))
	var terrain := Image.create(TILE_SIZE * TERRAIN_TILES, TILE_SIZE, true, Image.FORMAT_RGBA8)
	for tile_id in range(TERRAIN_TILES):
		_draw_tile(terrain, tile_id)
	var error := terrain.save_png(ProjectSettings.globalize_path("res://assets/world/terrain/town_atlas.png"))
	if error != OK:
		push_error("Unable to save town terrain atlas")
		quit(1)
		return
	var props := Image.create(256, 112, true, Image.FORMAT_RGBA8)
	_draw_prop_atlas(props)
	error = props.save_png(ProjectSettings.globalize_path("res://assets/world/props/environment_props.png"))
	if error != OK:
		push_error("Unable to save environment props atlas")
		quit(1)
		return
	print("Generated terrain tiles and reusable environment prop atlas")
	quit(0)

func _draw_tile(image: Image, tile_id: int) -> void:
	var x := tile_id * TILE_SIZE
	if tile_id == 0 or tile_id == 1 or tile_id == 2 or tile_id == 20:
			var base: Color = [TILE_PALETTE.grass, Color("608b59"), Color("557f54"), TILE_PALETTE.grass_dark][tile_id if tile_id < 3 else 3]
			_rect(image, x, 0, 16, 16, base)
			if tile_id == 0:
				_rect(image, x + 2, 3, 4, 1, TILE_PALETTE.grass_light); _rect(image, x + 3, 2, 1, 3, TILE_PALETTE.grass_light)
				_rect(image, x + 11, 10, 3, 1, TILE_PALETTE.grass_dark); _rect(image, x + 12, 9, 1, 3, TILE_PALETTE.grass_dark)
			elif tile_id == 1:
				_rect(image, x + 2, 12, 6, 1, TILE_PALETTE.grass_light); _rect(image, x + 5, 10, 1, 4, TILE_PALETTE.leaf)
				_rect(image, x + 11, 4, 3, 2, TILE_PALETTE.grass); _rect(image, x + 12, 3, 1, 4, TILE_PALETTE.grass_light)
			elif tile_id == 2:
				_rect(image, x + 3, 4, 3, 3, TILE_PALETTE.leaf); _rect(image, x + 4, 3, 1, 5, TILE_PALETTE.grass_light)
				_rect(image, x + 10, 11, 4, 2, TILE_PALETTE.grass_light); _rect(image, x + 12, 9, 1, 5, TILE_PALETTE.leaf)
			else:
				_rect(image, x + 1, 1, 5, 2, TILE_PALETTE.grass); _rect(image, x + 10, 12, 5, 2, TILE_PALETTE.grass)
			_rect(image, x + 8, 5, 2, 1, TILE_PALETTE.grass_light)
	elif tile_id == 3:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.soil)
			for p in [Vector2i(2, 3), Vector2i(10, 2), Vector2i(6, 9), Vector2i(13, 12)]:
				_rect(image, x + p.x, p.y, 2, 1, TILE_PALETTE.soil_light)
			_rect(image, x + 1, 13, 3, 1, Color("795f45")); _rect(image, x + 11, 7, 2, 1, Color("c09a62"))
	elif tile_id == 4:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.asphalt)
			_rect(image, x + 2, 3, 2, 1, TILE_PALETTE.asphalt_light); _rect(image, x + 11, 11, 3, 1, TILE_PALETTE.asphalt_dark)
			_rect(image, x + 6, 8, 1, 1, Color("66727a")); _rect(image, x + 13, 3, 1, 1, Color("59656c"))
	elif tile_id == 5:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sidewalk)
			_rect(image, x, 0, 16, 1, TILE_PALETTE.sidewalk_light); _rect(image, x + 7, 1, 1, 7, TILE_PALETTE.sidewalk_dark)
			_rect(image, x, 8, 16, 1, TILE_PALETTE.sidewalk_dark); _rect(image, x + 3, 9, 1, 7, TILE_PALETTE.sidewalk_light)
			_rect(image, x + 12, 10, 4, 1, Color("d2c6a2"))
	elif tile_id == 6:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.plaza)
			_rect(image, x, 0, 16, 1, TILE_PALETTE.plaza_light); _rect(image, x, 8, 16, 1, TILE_PALETTE.sidewalk_dark)
			_rect(image, x + 7, 1, 1, 7, TILE_PALETTE.sidewalk_dark); _rect(image, x + 2, 10, 1, 5, TILE_PALETTE.sidewalk_light)
	elif tile_id == 7:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sand)
			_rect(image, x + 2, 4, 3, 1, TILE_PALETTE.sand_light); _rect(image, x + 9, 11, 4, 1, Color("c9b178"))
			_rect(image, x + 11, 3, 1, 2, TILE_PALETTE.sand_light); _rect(image, x + 5, 13, 2, 1, Color("c5ae77"))
	elif tile_id == 8 or tile_id == 14 or tile_id == 15:
			var water_base: Color = TILE_PALETTE.water if tile_id == 8 else (Color("397f94") if tile_id == 14 else Color("327487"))
			_rect(image, x, 0, 16, 16, water_base)
			if tile_id == 8:
				_rect(image, x + 2, 3, 6, 1, TILE_PALETTE.water_light); _rect(image, x + 6, 4, 4, 1, TILE_PALETTE.water_light)
				_rect(image, x + 10, 11, 4, 1, Color("2d687d"))
			elif tile_id == 14:
				_rect(image, x + 5, 8, 7, 1, TILE_PALETTE.water_light); _rect(image, x + 2, 9, 4, 1, TILE_PALETTE.water_light)
				_rect(image, x + 12, 2, 2, 1, Color("2b687d"))
			else:
				_rect(image, x + 1, 12, 5, 1, TILE_PALETTE.water_light); _rect(image, x + 9, 4, 5, 1, TILE_PALETTE.water_light)
				_rect(image, x + 8, 5, 3, 1, Color("2a657c"))
	elif tile_id == 9:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sand); _rect(image, x + 8, 0, 8, 16, TILE_PALETTE.water)
			for yy in [2, 6, 11, 14]: _rect(image, x + 7, yy, 3, 1, TILE_PALETTE.foam)
			_rect(image, x + 6, 3, 1, 2, TILE_PALETTE.foam); _rect(image, x + 10, 8, 2, 1, TILE_PALETTE.water_light)
	elif tile_id == 10:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.soil_light)
			_rect(image, x, 0, 16, 1, TILE_PALETTE.sidewalk_light); _rect(image, x, 8, 16, 1, TILE_PALETTE.soil)
			_rect(image, x + 7, 1, 2, 7, TILE_PALETTE.sidewalk_dark); _rect(image, x + 2, 10, 4, 1, Color("c3a06a"))
	elif tile_id == 11:
			_rect(image, x, 0, 16, 16, Color(0, 0, 0, 0))
			_rect(image, x, 7, 16, 2, TILE_PALETTE.line); _rect(image, x + 3, 6, 2, 1, Color("f0dfad"))
	elif tile_id == 12:
			_rect(image, x, 0, 16, 16, Color(0, 0, 0, 0))
			for yy in [2, 7, 12]: _rect(image, x + 1, yy, 14, 2, Color("e8e4c8"))
	elif tile_id == 13:
			_rect(image, x, 0, 16, 16, Color(0, 0, 0, 0)); _rect(image, x + 7, 1, 2, 8, TILE_PALETTE.line)
	elif tile_id == 16:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sidewalk)
			_rect(image, x, 12, 16, 3, TILE_PALETTE.sidewalk_dark); _rect(image, x, 11, 16, 1, TILE_PALETTE.sidewalk_light)
	elif tile_id == 17:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sidewalk)
			_rect(image, x, 0, 16, 3, TILE_PALETTE.sidewalk_dark); _rect(image, x, 3, 16, 1, TILE_PALETTE.sidewalk_light)
	elif tile_id == 18:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sidewalk)
			_rect(image, x + 12, 0, 3, 16, TILE_PALETTE.sidewalk_dark); _rect(image, x + 11, 0, 1, 16, TILE_PALETTE.sidewalk_light)
	elif tile_id == 19:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sidewalk)
			_rect(image, x, 0, 3, 16, TILE_PALETTE.sidewalk_dark); _rect(image, x + 3, 0, 1, 16, TILE_PALETTE.sidewalk_light)
	elif tile_id == 20:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.sidewalk)
			_rect(image, x + 2, 2, 5, 5, TILE_PALETTE.plaza_light); _rect(image, x + 9, 9, 5, 4, TILE_PALETTE.sidewalk_dark)
	else:
			_rect(image, x, 0, 16, 16, TILE_PALETTE.water); _rect(image, x, 8, 16, 8, TILE_PALETTE.sand)
			_rect(image, x, 7, 16, 1, TILE_PALETTE.foam); _rect(image, x + 2, 6, 3, 1, TILE_PALETTE.water_light)
			_rect(image, x + 9, 9, 4, 1, TILE_PALETTE.sand_light)

func _draw_prop_atlas(image: Image) -> void:
	# Street lantern (16 x 48) at 0,0.
	_rect(image, 7, 16, 2, 32, Color("39454a")); _rect(image, 4, 15, 8, 3, Color("28363c"))
	_rect(image, 3, 3, 10, 12, Color("28363c")); _rect(image, 4, 4, 8, 9, Color("8a7447"))
	_rect(image, 5, 5, 6, 7, Color("f3d88e")); _rect(image, 6, 6, 4, 5, Color("fff0b5")); _rect(image, 2, 2, 12, 2, Color("4c5a5a"))
	_rect(image, 4, 13, 8, 2, Color("28363c")); _rect(image, 5, 47, 6, 1, Color("202f35"))
	# Wooden park bench, 48 x 24 at 16,0.
	_rect(image, 19, 5, 42, 5, Color("4e3d34")); _rect(image, 20, 6, 40, 3, Color("9c6845")); _rect(image, 20, 11, 40, 5, Color("6e4938")); _rect(image, 20, 12, 40, 2, Color("bd8151"))
	_rect(image, 23, 16, 3, 6, Color("45403a")); _rect(image, 54, 16, 3, 6, Color("45403a")); _rect(image, 18, 4, 2, 12, Color("59443a")); _rect(image, 60, 4, 2, 12, Color("59443a"))
	# Trash bin 16 x 24 at 64,0.
	_rect(image, 66, 5, 12, 3, Color("35464a")); _rect(image, 67, 8, 10, 13, Color("56706b")); _rect(image, 68, 9, 3, 10, Color("799286")); _rect(image, 67, 20, 10, 2, Color("34464a")); _rect(image, 69, 3, 6, 2, Color("45575a"))
	# Town sign 16 x 32 at 80,0.
	_rect(image, 87, 10, 2, 22, Color("66503a")); _rect(image, 82, 4, 12, 11, Color("33464b")); _rect(image, 83, 5, 10, 9, Color("7c9a75")); _rect(image, 84, 7, 8, 2, Color("e3d29a")); _rect(image, 85, 10, 6, 1, Color("d6c79c"))
	# Flower trough 48 x 24 at 96,0.
	_rect(image, 98, 15, 44, 7, Color("76533d")); _rect(image, 100, 14, 40, 2, Color("b17c4d")); _rect(image, 101, 17, 38, 3, Color("91613f"))
	for flower in [[104,10,"e5ba79"],[112,8,"d8879c"],[121,11,"f0d58d"],[130,8,"e5b6d1"],[136,11,"e4ca85"]]:
		_rect(image, flower[0], flower[1], 3, 3, Color(flower[2])); _rect(image, flower[0] + 1, flower[1] + 3, 1, 3, Color("47754b"))
	# Rounded shrub 32 x 24 at 144,0.
	_rect(image, 148, 10, 25, 10, Color("355c43")); _rect(image, 151, 6, 18, 8, Color("4b794d")); _rect(image, 154, 4, 10, 5, Color("618c53")); _rect(image, 153, 8, 3, 2, Color("83a65c")); _rect(image, 168, 13, 3, 3, Color("7c9d58"))
	# Parked compact car 64 x 32 at 0,48.
	_rect(image, 8, 72, 49, 10, Color("283941")); _rect(image, 5, 64, 55, 12, Color("33464d")); _rect(image, 10, 59, 45, 12, Color("557d87")); _rect(image, 14, 55, 35, 11, Color("6b9da0"))
	_rect(image, 18, 57, 12, 8, Color("9ac1ba")); _rect(image, 32, 57, 14, 8, Color("85b0b4")); _rect(image, 6, 66, 3, 4, Color("f0d896")); _rect(image, 57, 66, 3, 4, Color("e89c78"))
	_rect(image, 12, 77, 8, 5, Color("202c32")); _rect(image, 45, 77, 8, 5, Color("202c32")); _rect(image, 13, 77, 5, 2, Color("89969a")); _rect(image, 46, 77, 5, 2, Color("89969a"))
	# Decorative fence 48 x 24 at 64,48.
	_rect(image, 66, 62, 44, 3, Color("55463c")); _rect(image, 66, 76, 44, 3, Color("55463c")); _rect(image, 67, 57, 3, 23, Color("765941")); _rect(image, 77, 58, 3, 21, Color("957148")); _rect(image, 87, 58, 3, 21, Color("957148")); _rect(image, 97, 58, 3, 21, Color("957148")); _rect(image, 107, 57, 3, 23, Color("765941"))
	for xx in [67, 77, 87, 97, 107]: _rect(image, xx, 57, 3, 2, Color("c09861"))
	# Round fountain 48 x 40 at 128,48.
	_rect(image, 132, 72, 39, 12, Color("665a49")); _rect(image, 134, 70, 35, 11, Color("c0b18a")); _rect(image, 137, 71, 29, 7, Color("5f9da1")); _rect(image, 140, 72, 22, 3, Color("8ac3bc")); _rect(image, 145, 61, 13, 9, Color("d4c397")); _rect(image, 148, 56, 7, 7, Color("8abdc0")); _rect(image, 150, 51, 3, 6, Color("c5e5d1")); _rect(image, 139, 84, 24, 2, Color("49564d"))
	# Mailbox 16 x 24 at 176,48.
	_rect(image, 181, 57, 7, 20, Color("594e43")); _rect(image, 178, 51, 13, 11, Color("9c554d")); _rect(image, 179, 52, 11, 8, Color("c36c5c")); _rect(image, 181, 54, 7, 1, Color("edd59b"))
	# Fire hydrant 16 x 20 at 192,48.
	_rect(image, 198, 58, 6, 14, Color("b34e45")); _rect(image, 196, 61, 10, 4, Color("d36b54")); _rect(image, 197, 56, 8, 3, Color("e39a63")); _rect(image, 195, 70, 12, 3, Color("7c403c"))
	# Pixel tree 32 x 48 at 208,48; origin is the trunk foot.
	_rect(image, 223, 77, 4, 18, Color("684a39")); _rect(image, 214, 60, 21, 17, Color("365d43")); _rect(image, 218, 53, 14, 14, Color("4c794c")); _rect(image, 221, 49, 9, 11, Color("65904f")); _rect(image, 218, 58, 5, 3, Color("84a85a")); _rect(image, 230, 64, 4, 5, Color("5e8a4f")); _rect(image, 212, 70, 5, 4, Color("477249"))
	_rect(image, 212, 93, 26, 2, Color(0.12, 0.17, 0.12, 0.5))
	# Beach parasol, 32 x 32 at 224,0.
	_rect(image, 238, 14, 3, 16, Color("76563d")); _rect(image, 226, 9, 26, 3, Color("405354")); _rect(image, 229, 5, 20, 6, Color("d98e73")); _rect(image, 232, 3, 14, 4, Color("efc784")); _rect(image, 236, 2, 6, 3, Color("f0d99c"))
	_rect(image, 227, 9, 5, 3, Color("94b0a0")); _rect(image, 242, 9, 7, 3, Color("9bb89d")); _rect(image, 234, 5, 3, 6, Color("edb07e")); _rect(image, 244, 5, 3, 6, Color("edb07e"))

func _rect(image: Image, x: int, y: int, width: int, height: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, width, height), color)
