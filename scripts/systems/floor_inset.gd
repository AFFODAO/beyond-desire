@tool
extends Node2D
## An inlaid rug, tiled work bay or outdoor deck. All dimensions are world pixels.
@export var extent := Vector2(96,64)
@export var material_tile: Texture2D
@export var color := Color("#88555a")
@export var piping := Color("#c9ac83")

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, extent)
	draw_rect(area, color)
	if material_tile:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		draw_texture_rect(material_tile, area, true)
	else:
		draw_rect(area.grow(-3), piping, false, 2)
		draw_rect(area.grow(-7), piping.darkened(0.2), false, 1)
		for x in range(5,int(extent.x)-3,5):
			draw_line(Vector2(x,extent.y),Vector2(x,extent.y+2),piping,1)
		# Stepped diamonds and a two-color border give each rug a woven center.
		var cx := floorf(extent.x/2)
		var cy := floorf(extent.y/2)
		var rx := floorf(extent.x*.17)
		var ry := floorf(extent.y*.23)
		for factor in [1.0,0.68,0.28]:
			var diamond := PackedVector2Array([Vector2(cx,cy-ry*factor),Vector2(cx+rx*factor,cy),Vector2(cx,cy+ry*factor),Vector2(cx-rx*factor,cy),Vector2(cx,cy-ry*factor)])
			draw_polyline(diamond,piping.darkened(0.14),1)
		for corner in [Vector2(12,12),Vector2(extent.x-12,12),extent-Vector2(12,12),Vector2(12,extent.y-12)]:
			draw_colored_polygon(PackedVector2Array([corner+Vector2.UP*4,corner+Vector2.RIGHT*3,corner+Vector2.DOWN*4,corner+Vector2.LEFT*3]),piping)
