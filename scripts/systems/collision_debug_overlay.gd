extends Node2D
class_name CollisionDebugOverlay
## F3-only development view of physics shapes, interaction ranges and NPC routes.

func _ready() -> void:
	z_index = 120
	z_as_relative = false
	visible = false
	set_process(false)

func set_enabled(enabled: bool) -> void:
	visible = enabled
	set_process(enabled)
	queue_redraw()

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node in scene.find_children("*", "CollisionShape2D", true, false):
		var collision := node as CollisionShape2D
		if collision.disabled or collision.shape == null or not collision.is_inside_tree():
			continue
		_draw_shape(collision)
	for node in scene.find_children("*", "CollisionPolygon2D", true, false):
		var collision := node as CollisionPolygon2D
		if collision.disabled or collision.polygon.size() < 3:
			continue
		draw_set_transform_matrix(global_transform.affine_inverse() * collision.global_transform)
		var points := collision.polygon.duplicate()
		points.append(points[0])
		draw_polyline(points, Color(0.25, 0.85, 1.0, 0.9), 1.0)
	_draw_set_identity()
	for node in get_tree().get_nodes_in_group("interactables"):
		var interaction := node as WorldInteractable
		if interaction:
			draw_arc(to_local(interaction.global_position), interaction.interaction_radius, 0.0, TAU, 32, Color(1.0, 0.72, 0.18, 0.85), 1.0)
			draw_circle(to_local(interaction.global_position), 2.0, Color(1.0, 0.9, 0.32, 1.0))
	for node in get_tree().get_nodes_in_group("npcs"):
		var npc := node as CityNPC
		if npc:
			draw_arc(to_local(npc.global_position), 34.0, 0.0, TAU, 32, Color(0.9, 0.3, 0.8, 0.8), 1.0)
			var route := npc.get_debug_route_points()
			if route.size() > 1:
				var local_route := PackedVector2Array()
				for point in route:
					local_route.append(to_local(point))
				draw_polyline(local_route, Color(1.0, 0.85, 0.2, 0.9), 1.5)
	for node in scene.find_children("*", "Marker2D", true, false):
		var marker := node as Marker2D
		if marker.name == "ExteriorReturnPosition":
			draw_circle(to_local(marker.global_position), 4.0, Color(0.2, 1.0, 0.4, 1.0))

func _draw_shape(collision: CollisionShape2D) -> void:
	draw_set_transform_matrix(global_transform.affine_inverse() * collision.global_transform)
	var outline := Color(0.2, 0.88, 1.0, 0.9)
	if collision.get_parent() is DoorController:
		outline = Color(1.0, 0.72, 0.18, 0.95)
	var shape := collision.shape
	if shape is RectangleShape2D:
		var rect_shape := shape as RectangleShape2D
		draw_rect(Rect2(-rect_shape.size / 2.0, rect_shape.size), outline, false, 1.0)
	elif shape is CircleShape2D:
		draw_arc(Vector2.ZERO, (shape as CircleShape2D).radius, 0.0, TAU, 24, outline, 1.0)
	elif shape is CapsuleShape2D:
		var capsule := shape as CapsuleShape2D
		var cap_center := capsule.height / 2.0 - capsule.radius
		draw_line(Vector2(-capsule.radius, -cap_center), Vector2(-capsule.radius, cap_center), outline, 1.0)
		draw_line(Vector2(capsule.radius, -cap_center), Vector2(capsule.radius, cap_center), outline, 1.0)
		draw_arc(Vector2(0, -cap_center), capsule.radius, PI, TAU, 18, outline, 1.0)
		draw_arc(Vector2(0, cap_center), capsule.radius, 0.0, PI, 18, outline, 1.0)
	_draw_set_identity()

func _draw_set_identity() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
