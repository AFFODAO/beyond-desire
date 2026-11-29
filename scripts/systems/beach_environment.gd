@tool
extends Node2D
## Depth bands and physics share one editable shoreline in beach coordinates.
@export var shoreline := PackedVector2Array([Vector2(0,121),Vector2(42,118),Vector2(94,106),Vector2(151,94),Vector2(185,80),Vector2(237,76),Vector2(278,80),Vector2(324,74),Vector2(368,73),Vector2(423,85),Vector2(469,103),Vector2(520,111),Vector2(574,123),Vector2(640,129)])
var phase := 0
var elapsed := 0.0

func _ready() -> void:
	var basin := PackedVector2Array([Vector2(0, -16), Vector2(640, -16)])
	for i in range(shoreline.size()-1,-1,-1): basin.append(shoreline[i])
	$WaterBoundary/Sea.polygon = basin
	set_process(not Engine.is_editor_hint())

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.42:
		elapsed = 0
		phase = (phase+1) % 8
		queue_redraw()

func _draw() -> void:
	if shoreline.size() < 2: return
	var edge := PackedVector2Array()
	var segment := 0
	for x in range(0,641,2):
		while segment < shoreline.size()-2 and x > shoreline[segment+1].x: segment += 1
		var a := shoreline[segment]
		var b := shoreline[segment+1]
		var y := lerpf(a.y,b.y,inverse_lerp(a.x,b.x,x))
		edge.append(Vector2(x,roundf(y + 2*sin(x*0.06) + sin(x*0.14))))
	for band in [[12,Color("#d4b98d")],[7,Color("#e4d7ac")],[4,Color("#83babb")],[0,Color("#589b9e")],[-12,Color("#418597")],[-38,Color("#39778e")]]:
		var polygon := PackedVector2Array([Vector2(0,-18),Vector2(640,-18)])
		for i in range(edge.size()-1,-1,-1):
			var ripple := roundf(1.5*sin(i*0.09 + phase*PI/4))
			polygon.append(edge[i]+Vector2(0,band[0]+ripple))
		draw_colored_polygon(polygon,band[1])
	for i in range(edge.size()-2):
		var y := roundf(1.5*sin(i*0.09+phase*PI/4))
		if sin(i*0.15+phase*.4) > -0.63:
			draw_line(edge[i]+Vector2(0,y+4),edge[i+1]+Vector2(0,y+4),Color("#f1efce"),2)
		if i%17 == 0:
			var origin := edge[i]-Vector2(0,21+i%9)
			draw_line(origin,origin+Vector2(8,0),Color("#8bc4b9"),1)
	for row in 5:
		for group in 8:
			var x := posmod(group*89+row*41+phase*2,640)
			var y := 5+row*11+posmod(group*7,5)
			draw_line(Vector2(x,y),Vector2(x+9,y),Color("#69a5ab"),1)
