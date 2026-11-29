extends AnimatedSprite2D
class_name CharacterSpriteAnimator
## Shared 4-direction animation setup for all exploration actors.

const FRAME_SIZE := 32
const DIRECTION_NAMES := ["down", "up", "left", "right"]
const WALK_FPS := 7.0
const RUN_FPS := 10.0
static var _frames_cache: Dictionary = {}

var supports_running := false

func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2(0, -6) # 32px frame bottom aligns with the existing foot baseline.

func configure(atlas_path: String, row_count: int, can_run: bool) -> void:
	supports_running = can_run
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2(0, -6)
	sprite_frames = _get_or_build_frames(atlas_path, row_count, can_run)
	update_actor_state(Vector2.DOWN, false)

func update_actor_state(direction: Vector2, moving: bool, running := false) -> void:
	if sprite_frames == null:
		return
	var direction_name := "down"
	if absf(direction.x) > absf(direction.y):
		direction_name = "right" if direction.x >= 0.0 else "left"
	elif direction.y < 0.0:
		direction_name = "up"
	var prefix := "idle"
	if moving:
		prefix = "run" if running and supports_running else "walk"
	var animation_name := "%s_%s" % [prefix, direction_name]
	if animation != animation_name:
		play(animation_name)
	elif not is_playing():
		play(animation_name)

static func _get_or_build_frames(atlas_path: String, row_count: int, can_run: bool) -> SpriteFrames:
	var cache_key := "%s:%d:%s" % [atlas_path, row_count, str(can_run)]
	if _frames_cache.has(cache_key):
		return _frames_cache[cache_key] as SpriteFrames
	var texture := load(atlas_path) as Texture2D
	if texture == null:
		push_error("Character sprite atlas is missing: " + atlas_path)
		return null
	var result := SpriteFrames.new()
	for direction_index in DIRECTION_NAMES.size():
		var direction_name: String = DIRECTION_NAMES[direction_index]
		var idle_name := "idle_%s" % direction_name
		result.add_animation(idle_name)
		result.set_animation_speed(idle_name, 1.0)
		result.set_animation_loop(idle_name, true)
		result.add_frame(idle_name, _atlas_frame(texture, direction_index, 0))
		var walk_name := "walk_%s" % direction_name
		result.add_animation(walk_name)
		result.set_animation_speed(walk_name, WALK_FPS)
		result.set_animation_loop(walk_name, true)
		result.add_frame(walk_name, _atlas_frame(texture, direction_index, 1))
		result.add_frame(walk_name, _atlas_frame(texture, direction_index, 2))
		if can_run and row_count >= 5:
			var run_name := "run_%s" % direction_name
			result.add_animation(run_name)
			result.set_animation_speed(run_name, RUN_FPS)
			result.set_animation_loop(run_name, true)
			result.add_frame(run_name, _atlas_frame(texture, direction_index, 3))
			result.add_frame(run_name, _atlas_frame(texture, direction_index, 4))
	_frames_cache[cache_key] = result
	return result

static func _atlas_frame(texture: Texture2D, column: int, row: int) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = texture
	frame.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
	frame.filter_clip = true
	return frame
