extends Node2D
## Hand-laid tile map for the walkable town district.

const TILE_SET := preload("res://resources/world/town_terrain.tres")
const MAP_WIDTH := 80
const MAP_HEIGHT := 45
@onready var ground: TileMapLayer = $Ground
@onready var paths: TileMapLayer = $Paths
@onready var road_marks: TileMapLayer = $RoadMarkings
@onready var water: TileMapLayer = $Water

var _water_cells: Array[Vector2i] = []
var _wave_clock := 0.0
var _water_frame := 0

func _ready() -> void:
	for layer in [ground, paths, road_marks, water]:
		layer.tile_set = TILE_SET
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ground()
	_build_paths()
	_build_road_details()
	_add_water_collision()

func _process(delta: float) -> void:
	_wave_clock += delta
	if _wave_clock < 0.42:
		return
	_wave_clock = 0.0
	_water_frame = (_water_frame + 1) % 3
	var tile_id: int = [8, 14, 15][_water_frame]
	for cell in _water_cells:
		water.set_cell(cell, 0, Vector2i(tile_id, 0))

func _build_ground() -> void:
	var grass_pattern := [
		[0, 0, 1, 0], [0, 2, 0, 0], [1, 0, 0, 2], [0, 0, 0, 0]
	]
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			ground.set_cell(Vector2i(x, y), 0, Vector2i(grass_pattern[y % 4][x % 4], 0))
	# Main east-west street ends at the park, with the north-south avenue
	# continuing to the residential row.
	_paint_ground_rect(Rect2i(0, 18, 50, 9), 4)
	_paint_ground_rect(Rect2i(32, 0, 8, 45), 4)
	_paint_ground_rect(Rect2i(0, 16, 50, 2), 5)
	_paint_ground_rect(Rect2i(0, 27, 50, 2), 5)
	_paint_ground_rect(Rect2i(0, 17, 50, 1), 16)
	_paint_ground_rect(Rect2i(0, 27, 50, 1), 17)
	_paint_ground_rect(Rect2i(30, 0, 2, 45), 5)
	_paint_ground_rect(Rect2i(40, 0, 2, 45), 5)
	_paint_ground_rect(Rect2i(31, 0, 1, 45), 18)
	_paint_ground_rect(Rect2i(40, 0, 1, 45), 19)
	# Square paving and its broad plaza apron.
	_paint_ground_rect(Rect2i(33, 11, 6, 5), 6)
	_paint_ground_rect(Rect2i(33, 15, 6, 1), 5)
	# Park lawn, soft edging, and shoreline. The sea edge is collidable.
	_paint_ground_rect(Rect2i(50, 17, 25, 13), 1)
	_paint_ground_rect(Rect2i(75, 0, 2, 45), 7)
	_paint_ground_rect(Rect2i(77, 0, 1, 45), 9)
	for y in range(MAP_HEIGHT):
		for x in range(78, MAP_WIDTH):
			var cell := Vector2i(x, y)
			water.set_cell(cell, 0, Vector2i(8, 0))
			_water_cells.append(cell)
	# Small ornamental pond in the park with a sandy edge and a matching blocker.
	_paint_ground_rect(Rect2i(67, 22, 6, 6), 7)
	for y in range(23, 27):
		for x in range(68, 72):
			var cell := Vector2i(x, y)
			water.set_cell(cell, 0, Vector2i(8, 0))
			_water_cells.append(cell)

func _build_paths() -> void:
	# Broad park paths form a clear, connected loop around lawns and pond.
	_paint_path_rect(Rect2i(50, 22, 25, 2))
	_paint_path_rect(Rect2i(60, 17, 3, 13))
	_paint_path_rect(Rect2i(54, 18, 7, 2))
	_paint_path_rect(Rect2i(53, 26, 8, 2))
	# Square footways connect the plaza to each sidewalk and the avenue.
	_paint_path_rect(Rect2i(35, 15, 2, 3))
	_paint_path_rect(Rect2i(29, 15, 5, 2))
	# Short frontage paths preserve clear, legible approaches to every facade.
	for x in [9, 25, 49, 66]:
		_paint_path_rect(Rect2i(x, 15, 1, 3))
	_paint_path_rect(Rect2i(49, 18, 1, 5))
	_paint_path_rect(Rect2i(66, 18, 1, 5))
	# The lower residential row shares a back lane with paths to each entrance.
	_paint_path_rect(Rect2i(0, 42, 75, 1))
	for x in [9, 24, 49, 62, 67, 72]:
		_paint_path_rect(Rect2i(x, 40, 1, 3))

func _build_road_details() -> void:
	# Repeated dashed center line with long intentional gaps at intersections.
	for x in range(1, 30, 3):
		road_marks.set_cell(Vector2i(x, 22), 0, Vector2i(11, 0))
	for x in range(41, 50, 3):
		road_marks.set_cell(Vector2i(x, 22), 0, Vector2i(11, 0))
	# Raised pedestrian crossings across the main avenue at both sidewalks.
	for x in range(32, 40):
		road_marks.set_cell(Vector2i(x, 18), 0, Vector2i(12, 0))
		road_marks.set_cell(Vector2i(x, 26), 0, Vector2i(12, 0))
	# Short lane guide on the avenue, broken around the crossing.
	for y in range(2, 11, 4):
		road_marks.set_cell(Vector2i(35, y), 0, Vector2i(13, 0))
	for y in range(30, 45, 4):
		road_marks.set_cell(Vector2i(35, y), 0, Vector2i(13, 0))

func _paint_ground_rect(rect: Rect2i, tile_id: int) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			ground.set_cell(Vector2i(x, y), 0, Vector2i(tile_id, 0))

func _paint_path_rect(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			paths.set_cell(Vector2i(x, y), 0, Vector2i(10, 0))

func _add_water_collision() -> void:
	_add_blocker(Vector2(1248, 360), Vector2(10, 720))
	_add_blocker(Vector2(1120, 400), Vector2(58, 58))

func _add_blocker(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = at
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	collision.shape = rectangle
	body.add_child(collision)
	add_child(body)
