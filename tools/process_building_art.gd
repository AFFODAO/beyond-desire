extends SceneTree

const OUTPUT_DIR := "res://assets/world/buildings/processed/"
const BUILDINGS := [
	["protagonist_house", 188, 150], ["cafe", 174, 150], ["market", 178, 150],
	["florist", 228, 150], ["residential", 178, 142], ["restaurant", 176, 142],
	["arcade", 174, 142], ["yuna_house", 72, 142], ["reina_house", 72, 142], ["akira_house", 72, 142]
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	for entry in BUILDINGS:
		var building_id: String = entry[0]
		var source_path := "res://assets/world/buildings/source/%s_source.png" % building_id
		var source := Image.load_from_file(ProjectSettings.globalize_path(source_path))
		if source == null or source.is_empty():
			push_error("Could not load building source: %s" % building_id)
			quit(1)
			return
		var bounds := _alpha_bounds(source)
		if bounds.size.x <= 0 or bounds.size.y <= 0:
			push_error("Building source has no visible pixels: %s" % building_id)
			quit(1)
			return
		var cropped := source.get_region(bounds)
		cropped.resize(int(entry[1]), int(entry[2]), Image.INTERPOLATE_NEAREST)
		var output_path := OUTPUT_DIR + building_id + ".png"
		var error := cropped.save_png(ProjectSettings.globalize_path(output_path))
		if error != OK:
			push_error("Could not save building art: %s" % output_path)
			quit(1)
			return
		print("Processed %s: %dx%d" % [building_id, entry[1], entry[2]])
	quit(0)

func _alpha_bounds(image: Image) -> Rect2i:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a < 0.18:
				continue
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
