extends RefCounted
## One physics-derived pedestrian grid per street scene, shared by all schedules.
const STEP := 12
var grid := AStarGrid2D.new()

func _init(space: PhysicsDirectSpaceState2D, extent: Vector2) -> void:
	grid.region = Rect2i(Vector2i.ZERO,Vector2i((extent / STEP).ceil()))
	grid.cell_size = Vector2.ONE * STEP
	grid.offset = grid.cell_size * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	var feet := CapsuleShape2D.new()
	feet.radius = 8
	feet.height = 24
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet
	query.collision_mask = 1
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var cell := Vector2i(x,y)
			query.transform = Transform2D(0,grid.get_point_position(cell) + Vector2.UP)
			if not space.intersect_shape(query,1).is_empty(): grid.set_point_solid(cell)

func _landing(actor: CharacterBody2D, point: Vector2) -> Vector2i:
	var center := Vector2i((point / STEP).floor())
	var best := Vector2i(-1,-1)
	var score := INF
	for y in range(-2,3):
		for x in range(-2,3):
			var cell := center + Vector2i(x,y)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): continue
			var delta := grid.get_point_position(cell) - point
			if delta.length_squared() < score and not actor.test_move(Transform2D(0,point),delta):
				best = cell
				score = delta.length_squared()
	return best

func append_leg(actor: CharacterBody2D, points: Array[Vector2], target: Vector2) -> void:
	var start := actor.global_position if points.is_empty() else points.back() as Vector2
	if not actor.test_move(Transform2D(0,start),target-start):
		points.append(target)
		return
	var first := _landing(actor,start)
	var last := _landing(actor,target)
	if first.x < 0 or last.x < 0: return
	var path := grid.get_point_path(first,last)
	if path.is_empty(): return
	for p in path: points.append(p)
	points.append(target)
