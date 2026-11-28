extends Node2D
class_name HeroineWorldSprite

## Compact 16 px pixel-art figures. Portrait art remains in the original high-resolution files.
@export var heroine_id := "yuna"
var _clock := 0.0

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	var actor := get_parent() as CityNPC
	var facing := actor.facing if actor else Vector2.DOWN
	var moving := actor != null and actor.velocity.length_squared() > 1.0
	var step := int(_clock * 9.0) % 2
	var bob := -1 if moving and step == 1 else (int(_clock * 2.0) % 2 if not moving else 0)
	var side_view := absf(facing.x) > 0.5
	var back_view := facing.y < -0.5
	var hair := Color("211d2a")
	var coat := Color("30303b")
	var shirt := Color("eeeae5")
	var bottoms := Color("42618e")
	var trim := Color("d6bc63")
	match heroine_id:
		"akira": pass # Black ponytail, white top, dark jacket, blue jeans.
		"yuna":
			hair = Color("684336")
			coat = Color("383746")
			shirt = Color("f1ece3")
			bottoms = Color("474052")
		"reina":
			hair = Color("c4c5ce")
			coat = Color("28232e")
			shirt = Color("362e37")
			bottoms = Color("302936")
		_: # A sensible fallback lets new JSON entries supply their own world sprite scene.
			pass

	draw_rect(Rect2(-7, 8, 14, 3), Color(0.08, 0.10, 0.14, 0.38))
	var stride := 1 if moving else 0
	var left_leg_y := 3 + bob + (stride if step == 0 else 0)
	var right_leg_y := 3 + bob + (stride if step == 1 else 0)
	if side_view and moving:
		left_leg_y += 1 if step == 0 else 0
		right_leg_y += 1 if step == 1 else 0
	draw_rect(Rect2(-4, left_leg_y, 3, 5), bottoms)
	draw_rect(Rect2(1, right_leg_y, 3, 5), bottoms)
	draw_rect(Rect2(-5, 7 + bob + (1 if moving and step == 0 else 0), 5, 2), Color("332e35"))
	draw_rect(Rect2(0, 7 + bob + (1 if moving and step == 1 else 0), 5, 2), Color("332e35"))

	# The rear view hides the face and makes the ponytail/bob/long silver hair readable.
	if back_view:
		draw_rect(Rect2(-5, -17 + bob, 10, 10), hair)
		if heroine_id == "akira":
			draw_rect(Rect2(-2, -22 + bob, 5, 5), hair.lightened(0.08))
			draw_rect(Rect2(3, -22 + bob, 4, 8), hair)
		elif heroine_id == "yuna":
			draw_rect(Rect2(-6, -12 + bob, 12, 7), hair)
		elif heroine_id == "reina":
			draw_rect(Rect2(-7, -13 + bob, 4, 20), hair.darkened(0.08))
			draw_rect(Rect2(3, -13 + bob, 4, 20), hair)
		draw_rect(Rect2(-6, -5 + bob, 12, 10), coat)
		if heroine_id == "reina":
			draw_rect(Rect2(-7, -1 + bob, 14, 4), coat.lightened(0.08))
			draw_rect(Rect2(-5, 0 + bob, 2, 2), trim); draw_rect(Rect2(3, 0 + bob, 2, 2), trim)
		return

	# Side silhouettes turn the head, torso and long hair toward the travel direction.
	var head_x := -3 if side_view and facing.x < 0.0 else (-1 if side_view else -4)
	var head_w := 7 if side_view else 8
	draw_rect(Rect2(head_x, -14 + bob, head_w, 9), Color("edc0a0"))
	if heroine_id == "reina":
		draw_rect(Rect2(-8 if not side_view else head_x - 2, -16 + bob, 4, 23), hair.darkened(0.06))
		draw_rect(Rect2(4 if not side_view else head_x + head_w - 1, -16 + bob, 4, 23), hair)
	elif heroine_id == "akira":
		var pony_x := 3 if not side_view else (head_x - 4 if facing.x > 0.0 else head_x + head_w - 1)
		draw_rect(Rect2(pony_x, -20 + bob, 5, 7), hair)
		draw_rect(Rect2(pony_x + 2, -23 + bob, 3, 4), hair.lightened(0.05))
	else:
		draw_rect(Rect2(-5 if not side_view else head_x - 1, -17 + bob, 10, 5), hair)
		draw_rect(Rect2(-6 if not side_view else head_x - 2, -13 + bob, 2, 6), hair)
		draw_rect(Rect2(4 if not side_view else head_x + head_w - 1, -13 + bob, 2, 6), hair)

	var torso_x := -4 if side_view else -6
	var torso_w := 8 if side_view else 12
	draw_rect(Rect2(torso_x, -5 + bob, torso_w, 10), coat)
	if heroine_id == "reina":
		draw_rect(Rect2(torso_x + 2, -4 + bob, 3, 8), shirt)
		draw_rect(Rect2(-7, 4 + bob, 14, 4), coat)
		draw_rect(Rect2(-5, 0 + bob, 2, 2), trim); draw_rect(Rect2(3, 0 + bob, 2, 2), trim)
	elif heroine_id == "yuna":
		draw_rect(Rect2(torso_x + 2, -4 + bob, 3, 8), shirt)
		draw_rect(Rect2(-1, -1 + bob, 2, 2), trim) # Gold necklace.
	else:
		draw_rect(Rect2(torso_x + 2, -4 + bob, 3, 8), shirt)
		draw_rect(Rect2(-6, 5 + bob, 12, 4), bottoms)

	# Side and front faces use different eye placement; the back-facing view has no eyes.
	if facing.y >= -0.4:
		var eye_color := Color("9c8de1") if heroine_id == "akira" else (Color("799c5d") if heroine_id == "yuna" else Color("d9b555"))
		if side_view:
			var eye_x := head_x + (head_w - 2 if facing.x > 0.0 else 1)
			draw_rect(Rect2(eye_x, -10 + bob, 1, 1), eye_color)
		else:
			draw_rect(Rect2(-3, -10 + bob, 1, 1), eye_color)
			draw_rect(Rect2(2, -10 + bob, 1, 1), eye_color)
