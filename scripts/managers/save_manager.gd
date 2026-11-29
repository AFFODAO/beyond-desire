extends Node
## Minimal JSON save slot, stored in Godot's per-user data directory.

const SAVE_PATH := "user://beyond_desire_save.json"
var save_path := SAVE_PATH
var next_spawn := Vector2(190, 205)
var next_scene := "res://scenes/world/starting_house.tscn"
var has_save := false
var preserve_slot_on_arrival := false
var last_load_error := ""

func _ready() -> void:
	has_save = not _read_save_file().is_empty()

func save_game(scene_path: String, position: Vector2) -> void:
	if CheatManager.active:
		CheatManager.capture_save(build_save_data(scene_path, position))
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(build_save_data(scene_path, position)))
		file.flush()
		file.close()
		has_save = true
		last_load_error = ""

func build_save_data(scene_path: String, position: Vector2) -> Dictionary:
	return {"save_version": 4, "playthrough_id": GameManager.playthrough_id, "scene": scene_path, "x": position.x, "y": position.y, "day": GameManager.day, "minute": GameManager.minute_of_day, "location": GameManager.current_location, "title": GameManager.current_title, "discovered": GameManager.discovered, "inventory": GameManager.inventory, "money": GameManager.money, "energy": GameManager.energy, "completed_quests": GameManager.completed_quests, "quest_states": QuestManager.states, "job_last_day": EconomyManager.job_last_day, "completed_events": GameManager.completed_events, "unlocked_events": GameManager.unlocked_events, "unlocked_locations": GameManager.unlocked_locations, "unlocked_gallery_entries": GameManager.unlocked_gallery_entries, "relationship_event_records": RelationshipEventManager.records, "relationship_event_next_id": RelationshipEventManager.next_record_number, "relationship_partner_catalog": RelationshipEventManager.partner_catalog, "relationship_event_categories": RelationshipEventManager.categories, "return_building_id": GameManager.return_building_id, "return_scene": GameManager.return_scene, "return_x": GameManager.return_position.x, "return_y": GameManager.return_position.y, "heroine_relationships": GameManager.heroine_relationships, "heroine_event_flags": GameManager.heroine_event_flags, "story_flags": GameManager.story_flags, "dialogue_history": GameManager.dialogue_history}

func load_game(write_migration := true) -> Dictionary:
	var sandbox := CheatManager.load_session()
	if not sandbox.is_empty():
		has_save = true
		last_load_error = ""
		return sandbox
	var parsed := _read_save_file()
	if parsed.is_empty():
		has_save = false
		last_load_error = "The save is missing, invalid, or points to a scene that no longer exists."
		return {}
	var version := int(parsed.get("save_version", 1))
	RelationshipEventManager.restore(parsed.get("relationship_event_records", []), int(parsed.get("relationship_event_next_id", 1)), parsed.get("relationship_partner_catalog", {}), parsed.get("relationship_event_categories", []))
	var migrated := RelationshipEventManager.migrate_legacy_completed(parsed.get("completed_events", []))
	if version < 4 or migrated:
		parsed["save_version"] = 4
		parsed["relationship_event_records"] = RelationshipEventManager.records
		parsed["relationship_event_next_id"] = RelationshipEventManager.next_record_number
		parsed["relationship_partner_catalog"] = RelationshipEventManager.partner_catalog
		parsed["relationship_event_categories"] = RelationshipEventManager.categories
		var migrated_file := FileAccess.open(save_path, FileAccess.WRITE) if write_migration else null
		if migrated_file:
			migrated_file.store_string(JSON.stringify(parsed))
			migrated_file.flush()
			migrated_file.close()
	has_save = true
	last_load_error = ""
	return parsed

func _read_save_file() -> Dictionary:
	if not FileAccess.file_exists(save_path): return {}
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file: return {}
	var save_text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(save_text)
	if not parsed is Dictionary: return {}
	var scene_path := str(parsed.get("scene", ""))
	if not scene_path.begins_with("res://scenes/world/") or not ResourceLoader.exists(scene_path): return {}
	return parsed
