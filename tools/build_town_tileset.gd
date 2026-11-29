extends SceneTree

func _initialize() -> void:
	var texture := load("res://assets/world/district/textures/streets.png") as Texture2D
	if texture == null:
		push_error("Town terrain atlas is not imported yet. Run the editor scan first.")
		quit(1)
		return
	var atlas := TileSetAtlasSource.new()
	atlas.texture = texture
	atlas.texture_region_size = Vector2i(16, 16)
	for tile_id in range(texture.get_width() / 16):
		atlas.create_tile(Vector2i(tile_id, 0))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(16, 16)
	tile_set.add_source(atlas, 0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/world/"))
	var result := ResourceSaver.save(tile_set, "res://resources/world/town_terrain.tres")
	if result != OK:
		push_error("Could not save reusable town terrain TileSet")
		quit(1)
		return
	print("Saved reusable 16 px town TileSet")
	quit(0)
