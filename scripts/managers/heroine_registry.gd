extends Node
## Loads the heroine data records and validates the original art references.

const DATA_DIRECTORY := "res://data/heroines"
var characters: Dictionary = {}

func _ready() -> void:
	var directory := DirAccess.open(DATA_DIRECTORY)
	if directory == null:
		push_error("Heroine data directory could not be opened: " + DATA_DIRECTORY)
		return
	var files: Array[String] = []
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not directory.current_is_dir() and file_name.ends_with(".json"): files.append(file_name)
		file_name = directory.get_next()
	directory.list_dir_end()
	files.sort()
	for data_file_name in files:
		var data_path := DATA_DIRECTORY + "/" + data_file_name
		var file := FileAccess.open(data_path, FileAccess.READ)
		if file == null:
			push_error("Heroine data could not be opened: " + data_path)
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if not parsed is Dictionary:
			push_error("Heroine data is invalid: " + data_path)
			continue
		var heroine_id := str(parsed.get("id", ""))
		if heroine_id == "" or characters.has(heroine_id):
			push_error("Heroine ID is empty or duplicated: " + data_path)
			continue
		if int(parsed.get("age", 0)) < 21:
			push_error("Romanceable heroine must be an adult: " + heroine_id)
			continue
		var portrait := load(str(parsed.get("portrait_texture_path", "")))
		var world_sprite := load(str(parsed.get("world_sprite_path", "")))
		if portrait == null:
			push_error("Heroine portrait failed to load: " + heroine_id)
			continue
		if not world_sprite is PackedScene:
			push_error("Heroine world sprite scene failed to load: " + heroine_id)
			continue
		characters[heroine_id] = parsed

func get_character(heroine_id: String) -> Dictionary:
	return characters.get(heroine_id, {})

func get_schedule_entry(heroine_id: String, minute_of_day: int) -> Dictionary:
	var character := get_character(heroine_id)
	for entry in character.get("daily_schedule", []):
		if minute_of_day >= int(entry.get("from", 0)) and minute_of_day < int(entry.get("to", 0)):
			if not _schedule_conditions_met(heroine_id, entry): continue
			return entry
	return {}

func _schedule_conditions_met(heroine_id: String, entry: Dictionary) -> bool:
	var required_flag := str(entry.get("requires_flag", ""))
	if required_flag != "" and not bool(GameManager.story_flags.get(required_flag, false)): return false
	var required_event_flag := str(entry.get("requires_heroine_flag", ""))
	if required_event_flag != "":
		var event_flags: Dictionary = GameManager.heroine_event_flags.get(heroine_id, {})
		if not bool(event_flags.get(required_event_flag, false)): return false
	var required_quest := str(entry.get("requires_quest", ""))
	if required_quest != "" and not GameManager.completed_quests.has(required_quest): return false
	var required_stage := str(entry.get("requires_stage", ""))
	if required_stage != "" and not RelationshipManager.meets_stage(heroine_id, required_stage): return false
	var minimum_stats: Dictionary = entry.get("minimum_stats", {})
	var stats: Dictionary = RelationshipManager.get_stats(heroine_id)
	for stat in minimum_stats:
		if int(stats.get(stat, 0)) < int(minimum_stats[stat]): return false
	return true

func vector_from_data(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO

func vector_array_from_data(value: Variant) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if value is Array:
		for point in value:
			points.append(vector_from_data(point))
	return points
