@tool
extends CollisionPolygon2D
## Draw the pond directly from the editable outline that blocks the water.

func _draw() -> void:
	if polygon.size() < 3:
		return
	draw_colored_polygon(polygon, Color("#83aa8e"))
	var rim := polygon.duplicate()
	rim.append(polygon[0])
	draw_polyline(rim, Color("#746c46"), 3)
	var center := Rect2(polygon[0], Vector2.ZERO)
	for point in polygon:
		center = center.expand(point)
	var middle := center.get_center()
	var inset := PackedVector2Array()
	for point in polygon:
		inset.append((middle + (point-middle)*0.86).round())
	draw_colored_polygon(inset, Color("#54958e"))
	for point: Vector2 in [Vector2(-15,6), Vector2(-4,-13), Vector2(8,9), Vector2(16,-3)]:
		draw_rect(Rect2(point, Vector2(6,1)), Color("#8eb5a0"))
		draw_rect(Rect2(point+Vector2(4,-1), Vector2(4,1)), Color("#70a5a0"))
	for pad: Vector2 in [Vector2(-23,-4), Vector2(-18,-8), Vector2(-25,1), Vector2(21,8)]:
		draw_rect(Rect2(pad, Vector2(6,2)), Color("#456953"))
		draw_rect(Rect2(pad-Vector2(1,1), Vector2(5,2)), Color("#809455"))
		draw_rect(Rect2(pad-Vector2(0,2), Vector2(3,1)), Color("#a7b16a"))
	for tuft: Vector2 in [Vector2(-28,13), Vector2(-25,15), Vector2(18,-20), Vector2(22,-18)]:
		draw_line(tuft, tuft+Vector2(-3,-6), Color("#617844"))
		draw_line(tuft+Vector2(1,0), tuft+Vector2(2,-9), Color("#536a42"))
		draw_rect(Rect2(tuft+Vector2(2,-11),Vector2(2,4)),Color("#8b6546"))
