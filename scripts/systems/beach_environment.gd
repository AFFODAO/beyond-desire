extends Node2D
## Reusable sandy coast presentation with a deliberately infrequent water cycle.

const TILE_SET := preload("res://resources/world/town_terrain.tres")
@onready var sand: TileMapLayer = $Sand
@onready var shoreline: TileMapLayer = $Shoreline
@onready var ocean: TileMapLayer = $Ocean
var _water_cells: Array[Vector2i] = []
var _clock := 0.0
var _frame := 0

func _ready() -> void:
	for layer in [sand, shoreline, ocean]:
		layer.tile_set = TILE_SET
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for y in range(23):
		for x in range(40):
			sand.set_cell(Vector2i(x, y), 0, Vector2i(7, 0))
	for x in range(40):
		for y in range(5):
			var cell := Vector2i(x, y)
			ocean.set_cell(cell, 0, Vector2i(8, 0))
			_water_cells.append(cell)
		shoreline.set_cell(Vector2i(x, 5), 0, Vector2i(21, 0))
	# A packed-sand route keeps the arrival and beach overlook easy to read.
	for x in range(11, 29):
		sand.set_cell(Vector2i(x, 7), 0, Vector2i(10, 0))
	_add_ocean_barrier()

func _process(delta: float) -> void:
	_clock += delta
	if _clock < 0.5:
		return
	_clock = 0.0
	_frame = (_frame + 1) % 3
	var tile_id: int = [8, 14, 15][_frame]
	for cell in _water_cells:
		ocean.set_cell(cell, 0, Vector2i(tile_id, 0))

func _add_ocean_barrier() -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(320, 72)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(640, 4)
	shape.shape = rectangle
	body.add_child(shape)
	add_child(body)
