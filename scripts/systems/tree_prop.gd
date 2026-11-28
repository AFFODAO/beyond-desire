extends Node2D
class_name PixelTreeProp

func _draw() -> void:
	# The node origin is the trunk foot so Y-sort can place actors in front or behind it.
	draw_rect(Rect2(-5, -20, 10, 20), Color("70543b"))
	draw_rect(Rect2(-13, -28, 26, 15), Color("416d48"))
	draw_rect(Rect2(-10, -39, 20, 17), Color("4f8251"))
	draw_rect(Rect2(-5, -36, 7, 4), Color("78a75d"))
	draw_rect(Rect2(-12, -25, 7, 5), Color("5c9252"))
	draw_rect(Rect2(-12, -4, 24, 3), Color(0.12, 0.18, 0.13, 0.2))
