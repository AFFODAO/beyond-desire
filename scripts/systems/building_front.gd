extends Node2D
class_name PixelBuildingFront

@export var building_width := 180.0
@export var building_height := 150.0
@export var door_offset := 0.0
@export var wall_color := Color("d7b68a")
@export var roof_color := Color("76505b")

func _draw() -> void:
	# A complete facade is redrawn at the building's foot for correct actor occlusion.
	var left := -building_width / 2.0
	draw_rect(Rect2(left + 5, -building_height + 8, building_width, building_height), Color(0.15, 0.19, 0.16, 0.28))
	draw_rect(Rect2(left - 6, -building_height - 12, building_width + 12, 27), roof_color.darkened(0.17))
	draw_rect(Rect2(left - 2, -building_height - 9, building_width + 4, 21), roof_color)
	draw_rect(Rect2(left, -building_height, building_width, building_height), wall_color)
	draw_rect(Rect2(left, -13, building_width, 13), wall_color.darkened(0.12))
	for wx in [left + 20.0, building_width / 2.0 - 53.0]:
		draw_rect(Rect2(wx, -building_height + 37, 34, 38), Color("425d63"))
		draw_rect(Rect2(wx + 3, -building_height + 40, 28, 32), Color("9dc4c1"))
		draw_rect(Rect2(wx + 15, -building_height + 40, 3, 32), Color("e1d1a5"))
		draw_rect(Rect2(wx + 3, -building_height + 54, 28, 3), Color("e1d1a5"))
	draw_rect(Rect2(left + 9, -building_height + 82, building_width - 18, 14), roof_color.darkened(0.03))
	for x in range(int(left + 10), int(building_width / 2.0 - 12), 17):
		draw_rect(Rect2(x, -building_height + 82, 8, 14), Color("f0d8ad"))
	draw_rect(Rect2(left + 12, -building_height + 19, building_width - 24, 13), roof_color.lightened(0.12))
	draw_rect(Rect2(left + building_width / 2.0 - 34, -building_height + 19, 68, 13), Color("483f3a"))
	for index in range(8):
		draw_rect(Rect2(left + building_width / 2.0 - 27 + index * 7, -building_height + 23, 4, 5), Color("f3d69a"))
	draw_rect(Rect2(door_offset - 15, -58, 30, 58), Color("493e3a"))
	draw_rect(Rect2(door_offset - 11, -54, 22, 54), Color("895f48"))
	draw_rect(Rect2(door_offset - 7, -49, 14, 16), Color("9dc4bd"))
	draw_rect(Rect2(door_offset + 6, -29, 2, 2), Color("efca70"))
	draw_rect(Rect2(door_offset - 19, 0, 38, 5), Color("b7aa8b"))
