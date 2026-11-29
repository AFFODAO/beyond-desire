extends Node
## Headless validation for the separate pixel-art and illustration pipelines.

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(ProjectSettings.get_setting("display/window/size/viewport_width") == 640, "Native pixel viewport remains 640 px wide")
	assert(ProjectSettings.get_setting("display/window/size/viewport_height") == 360, "Native pixel viewport remains 360 px high")
	assert(ProjectSettings.get_setting("display/window/stretch/mode") == "viewport", "World uses a low-resolution viewport")
	assert(ProjectSettings.get_setting("display/window/stretch/scale_mode") == "integer", "Viewport scaling uses whole pixel multiples")
	assert(ProjectSettings.get_setting("display/window/stretch/aspect") == "keep", "Window preserves the game's 16:9 frame")
	assert(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility", "Compatibility renderer is preserved")
	assert(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel") == true, "World CanvasItems snap to native pixels")
	assert(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel") == false, "Vertex snapping stays off to avoid extra movement judder")

	for heroine_id in ["akira", "yuna", "reina"]:
		var path := "res://assets/heroines/%s.jpg" % heroine_id
		var portrait := load(path) as Texture2D
		assert(portrait != null and portrait.get_width() >= 512 and portrait.get_height() >= 512, "%s original high-resolution portrait loads" % heroine_id)
		var import_text := FileAccess.get_file_as_string(path + ".import")
		assert(import_text.contains("mipmaps/generate=true") and import_text.contains("compress/mode=0"), "%s artwork imports losslessly with mipmaps" % heroine_id)

	var player := load("res://scenes/characters/player.tscn").instantiate() as PlayerCharacter
	player.autosave_enabled = false
	add_child(player)
	await get_tree().process_frame
	var camera := player.get_node("Camera2D") as Camera2D
	assert(camera.position_smoothing_enabled and camera.process_callback == Camera2D.CAMERA2D_PROCESS_PHYSICS, "Camera follows on the physics tick with smoothing enabled")
	assert(camera.zoom == Vector2.ONE and not camera.limit_smoothed, "Camera zoom and boundaries remain stable")
	var world_sprite := player.get_node("CharacterSprite") as CharacterSpriteAnimator
	assert(world_sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "World sprites use nearest filtering")
	player.queue_free()
	await get_tree().process_frame

	var data := {"id":"akira", "name":"Akira", "portrait_texture_path":"res://assets/heroines/akira.jpg", "dialogue_data":{"empty":{"lines":[], "choices":[]}}}
	var dialogue := preload("res://scripts/ui/heroine_dialogue_panel.gd").new()
	dialogue.configure(data, "empty")
	add_child(dialogue)
	await get_tree().process_frame
	assert(dialogue.portrait_view.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Dialogue illustrations use smooth mipmapped sampling")
	assert(dialogue.portrait_view.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "Dialogue portraits keep their full composition")
	dialogue.queue_free()
	await get_tree().process_frame

	var status := preload("res://scripts/ui/ero_status_panel.gd").new()
	add_child(status)
	await get_tree().process_frame
	var status_portraits := status.find_children("*", "TextureRect", true, false)
	assert(not status_portraits.is_empty(), "Ero Status builds heroine portrait controls")
	var status_portrait := status.body_box.get_child(0).get_child(0) as TextureRect
	assert(status_portrait.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Ero Status uses smooth illustration filtering")
	status.queue_free()
	await get_tree().process_frame

	var gallery := preload("res://scripts/ui/cg_gallery.gd").new()
	add_child(gallery)
	await get_tree().process_frame
	gallery._open_entry({"title":"Portrait test", "texture":"res://assets/heroines/akira.jpg", "thumbnail":"res://assets/heroines/akira.jpg", "type":"character", "unlocked":true, "placeholder":false})
	assert(gallery.viewer_image.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Gallery viewer uses smooth mipmapped sampling")
	assert(gallery.viewer_image.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "Gallery viewer keeps the full illustration visible")
	gallery.queue_free()
	await get_tree().process_frame

	print("Image and camera checks passed: 640x360 integer viewport, GL Compatibility, pixel snapping, mipmapped original portraits, smooth camera, dialogue and gallery filtering")
	get_tree().quit(0)
