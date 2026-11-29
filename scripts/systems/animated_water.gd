extends Node2D
## Terrain and shoreline are painted TileMapLayers. Only the water tiles change at runtime.
@export var layer_name: StringName = &"Water"
@onready var water: TileMapLayer = get_node(NodePath(layer_name))
var cells: Array[Vector2i]
var wave_clock := 0.0
var frame := 0

func _ready() -> void:
	cells = water.get_used_cells()

func _process(delta: float) -> void:
	wave_clock += delta
	if wave_clock < 0.42: return
	wave_clock = fmod(wave_clock, 0.42)
	frame = (frame + 1) % 3
	for cell in cells: water.set_cell(cell, 0, Vector2i([8, 14, 15][frame], 0))
