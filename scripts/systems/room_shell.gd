@tool
extends CollisionPolygon2D
## The floor outline is also the room boundary. Edit its vertices in the room scene.
@export var flooring: Texture2D
@export var plaster := Color("#beaf97")
@export var timber := Color("#644741")
const WALL_HEIGHT := 29

func _draw() -> void:
	if polygon.size() < 3 or not flooring: return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	draw_rect(Rect2(-640, -360, 1920, 1080), Color("#242632"))
	var uv := PackedVector2Array()
	for corner in polygon: uv.append(corner / flooring.get_size())
	draw_polygon(polygon, PackedColorArray([Color.WHITE]), uv, flooring)
	for i in polygon.size():
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		# Clockwise outline: rightward edges are rear walls, leftward edges are cutaways.
		if b.x > a.x:
			var wall := Rect2(a - Vector2(0,WALL_HEIGHT), Vector2(b.x-a.x, WALL_HEIGHT))
			draw_rect(wall, plaster)
			for x in range(int(a.x)+5,int(b.x),8):
				draw_line(Vector2(x,a.y-25),Vector2(x,a.y-12),plaster.darkened(0.045),1)
				draw_rect(Rect2(x+2,a.y-20,2,2),plaster.lightened(0.065))
			draw_rect(Rect2(wall.position, Vector2(wall.size.x, 4)), timber)
			draw_rect(Rect2(a - Vector2(0,10), Vector2(wall.size.x,10)), timber.lightened(0.15))
			for x in range(int(a.x)+8, int(b.x), 16):
				draw_line(Vector2(x,a.y-9),Vector2(x,a.y-2),timber,1)
			draw_line(a-Vector2(0,11),b-Vector2(0,11),plaster.lightened(0.16),2)
			draw_rect(Rect2(a,Vector2(wall.size.x,3)),Color(0.12,0.09,0.12,0.21))
		draw_line(a,b,timber.darkened(0.29),4)
		draw_line(a-Vector2(0,2),b-Vector2(0,2),timber.lightened(0.21),1)
