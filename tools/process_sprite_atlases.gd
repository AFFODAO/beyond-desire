extends SceneTree
## Converts generated, transparent source atlases into uniform 32x32 cells.

const OUTPUT_DIR := "res://assets/characters/spritesheets/processed"
const SPECS := [
	{"id": "protagonist", "file": "protagonist_atlas.png", "rows": 5},
	{"id": "yuna", "file": "yuna_atlas.png", "rows": 3},
	{"id": "akira", "file": "akira_atlas.png", "rows": 3},
	{"id": "reina", "file": "reina_atlas.png", "rows": 3},
	{"id": "resident_auburn", "file": "resident_auburn_atlas.png", "rows": 3},
	{"id": "resident_mustard", "file": "resident_mustard_atlas.png", "rows": 3},
	{"id": "resident_plum", "file": "resident_plum_atlas.png", "rows": 3}
]
const FRAME_SIZE := 32
const MAX_SPRITE_WIDTH := 18.0
const MAX_SPRITE_HEIGHT := 30.0
const PIXEL_ART_WIDTH_COMPENSATION := 1.15

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var output_absolute := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(output_absolute)
	for spec in SPECS:
		if not _process_atlas(spec, output_absolute):
			quit(1)
			return
	print("Processed seven character atlases into uniform 32x32 frame sheets.")
	quit(0)

func _process_atlas(spec: Dictionary, output_absolute: String) -> bool:
	var source := Image.new()
	var source_path := "res://assets/characters/spritesheets/" + str(spec.file)
	var error := source.load(ProjectSettings.globalize_path(source_path))
	if error != OK:
		push_error("Unable to load character source atlas: " + source_path)
		return false
	if source.get_format() != Image.FORMAT_RGBA8:
		source.convert(Image.FORMAT_RGBA8)

	var rows := int(spec.rows)
	var cells: Array[Image] = []
	var largest_width := 0
	var largest_height := 0
	for row in rows:
		for column in 4:
			var left := int(floor(float(column) * source.get_width() / 4.0))
			var right := int(floor(float(column + 1) * source.get_width() / 4.0))
			var top := int(floor(float(row) * source.get_height() / float(rows)))
			var bottom := int(floor(float(row + 1) * source.get_height() / float(rows)))
			var cell := source.get_region(Rect2i(left, top, right - left, bottom - top))
			var used := _visible_bounds(cell)
			if used.size.x <= 0 or used.size.y <= 0:
				push_error("Empty frame in %s at column %d, row %d" % [spec.id, column, row])
				return false
			var trimmed := cell.get_region(used)
			_clear_transparent_fringe(trimmed)
			cells.append(trimmed)
			largest_width = maxi(largest_width, trimmed.get_width())
			largest_height = maxi(largest_height, trimmed.get_height())

	var uniform_scale := minf(MAX_SPRITE_WIDTH / float(largest_width), MAX_SPRITE_HEIGHT / float(largest_height))
	var output := Image.create(FRAME_SIZE * 4, FRAME_SIZE * rows, false, Image.FORMAT_RGBA8)
	output.fill(Color(0, 0, 0, 0))
	for frame_index in cells.size():
		var frame_source := cells[frame_index]
		var scaled_width := mini(20, maxi(1, roundi(frame_source.get_width() * uniform_scale * PIXEL_ART_WIDTH_COMPENSATION)))
		var scaled_height := maxi(1, roundi(frame_source.get_height() * uniform_scale))
		frame_source.resize(scaled_width, scaled_height, Image.INTERPOLATE_NEAREST)
		var column := frame_index % 4
		var row := frame_index / 4
		var target_x := column * FRAME_SIZE + (FRAME_SIZE - scaled_width) / 2
		var target_y := row * FRAME_SIZE + FRAME_SIZE - scaled_height
		output.blit_rect(frame_source, Rect2i(0, 0, scaled_width, scaled_height), Vector2i(target_x, target_y))

	var save_path := output_absolute.path_join(str(spec.id) + ".png")
	if output.save_png(save_path) != OK:
		push_error("Unable to save processed character atlas: " + save_path)
		return false
	return true

func _visible_bounds(image: Image) -> Rect2i:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a >= 0.35:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)

func _clear_transparent_fringe(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.35:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
