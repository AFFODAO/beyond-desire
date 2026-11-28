extends Node
## Loads location/time/relationship gated character events from data/events.

const EVENT_DIRECTORY := "res://data/events"
const CG_PLACEHOLDER := "res://assets/events/placeholders/gallery_cg_placeholder.svg"
const CG_THUMB_PLACEHOLDER := "res://assets/events/thumbnails/gallery_thumbnail_placeholder.svg"
const BACKGROUND_PLACEHOLDER := "res://assets/events/placeholders/event_background_placeholder.svg"
var events: Dictionary = {}

func _ready() -> void:
	var directory := DirAccess.open(EVENT_DIRECTORY)
	if directory == null: return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not directory.current_is_dir() and file_name.ends_with(".json"):
			var file := FileAccess.open(EVENT_DIRECTORY + "/" + file_name, FileAccess.READ)
			if file:
				var parsed: Variant = JSON.parse_string(file.get_as_text())
				if parsed is Dictionary:
					if parsed.has("events"):
						for event in parsed.get("events", []):
							if event is Dictionary and str(event.get("id", "")) != "": _register_event(event)
					elif str(parsed.get("id", "")) != "":
						_register_event(parsed)
		file_name = directory.get_next()
	directory.list_dir_end()

func _register_event(event: Dictionary) -> void:
	var clean_event: Dictionary = _normalize_event_text(event.duplicate(true))
	var event_id := str(clean_event.get("id", ""))
	if event_id == "": return
	clean_event["gallery_entry_id"] = str(clean_event.get("gallery_entry_id", "cg_%s" % event_id))
	clean_event["gallery_thumbnail_path"] = str(clean_event.get("gallery_thumbnail_path", CG_THUMB_PLACEHOLDER))
	clean_event["illustration_path"] = str(clean_event.get("illustration_path", CG_PLACEHOLDER))
	clean_event["background_path"] = str(clean_event.get("background_path", BACKGROUND_PLACEHOLDER))
	if not clean_event.has("presentation"): clean_event["presentation"] = "event"
	events[event_id] = clean_event

func _normalize_event_text(value: Variant) -> Variant:
	if value is String:
		var cleaned: String = value
		for pair in [["\u00c3\u00a1", "\u00e1"], ["\u00c3\u00a0", "\u00e0"], ["\u00c3\u00a2", "\u00e2"], ["\u00c3\u00a3", "\u00e3"], ["\u00c3\u00a9", "\u00e9"], ["\u00c3\u00aa", "\u00ea"], ["\u00c3\u00ad", "\u00ed"], ["\u00c3\u00b3", "\u00f3"], ["\u00c3\u00b4", "\u00f4"], ["\u00c3\u00b5", "\u00f5"], ["\u00c3\u00ba", "\u00fa"], ["\u00c3\u00a7", "\u00e7"], ["\u00c3\u0192\u00c2\u00a1", "\u00e1"], ["\u00c3\u0192\u00c2\u00a0", "\u00e0"], ["\u00c3\u0192\u00c2\u00a2", "\u00e2"], ["\u00c3\u0192\u00c2\u00a3", "\u00e3"], ["\u00c3\u0192\u00c2\u00a9", "\u00e9"], ["\u00c3\u0192\u00c2\u00aa", "\u00ea"], ["\u00c3\u0192\u00c2\u00ad", "\u00ed"], ["\u00c3\u0192\u00c2\u00b3", "\u00f3"], ["\u00c3\u0192\u00c2\u00b4", "\u00f4"], ["\u00c3\u0192\u00c2\u00b5", "\u00f5"], ["\u00c3\u0192\u00c2\u00ba", "\u00fa"], ["\u00c3\u0192\u00c2\u00a7", "\u00e7"], ["\u00c3\u0192\u00e2\u201a\u00ac", "\u00c0"], ["\u00c3\u0192\u00e2\u20ac\u00b0", "\u00c9"]]:
			cleaned = cleaned.replace(str(pair[0]), str(pair[1]))
		return cleaned
	if value is Array:
		for index in value.size(): value[index] = _normalize_event_text(value[index])
		return value
	if value is Dictionary:
		for key in value.keys(): value[key] = _normalize_event_text(value[key])
		return value
	return value

func try_start_for_heroine(heroine_id: String, npc: CityNPC) -> bool:
	var available: Array[Dictionary] = []
	for event_id in events:
		var event: Dictionary = events[event_id]
		if str(event.get("heroine_id", "")) == heroine_id and is_available(event, npc):
			available.append(event)
	if available.is_empty(): return false
	available.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("priority", 50)) < int(b.get("priority", 50)))
	start_event(available[0])
	return true

func is_available(event: Dictionary, npc: CityNPC = null) -> bool:
	var heroine_id := str(event.get("heroine_id", ""))
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	if data.is_empty() or int(data.get("age", 0)) < 21: return false
	if not bool(event.get("repeatable", false)):
		var event_id := str(event.get("id", ""))
		if GameManager.completed_events.has(event_id) or RelationshipEventManager.has_completed_event(heroine_id, event_id): return false
	var required_stage := str(event.get("required_stage", ""))
	if required_stage != "" and not RelationshipManager.meets_stage(heroine_id, required_stage): return false
	var quest_unlock_id := str(event.get("quest_unlock_id", ""))
	if quest_unlock_id != "" and not GameManager.unlocked_events.has(str(event.get("id", ""))): return false
	for flag in event.get("required_flags", []):
		if not bool(GameManager.story_flags.get(str(flag), false)): return false
	for quest_id in event.get("required_quest_flags", []):
		if not GameManager.completed_quests.has(str(quest_id)): return false
	var required_stats: Dictionary = event.get("minimum_stats", {})
	var stats := RelationshipManager.get_stats(heroine_id)
	for stat in required_stats:
		if int(stats.get(stat, 0)) < int(required_stats[stat]): return false
	var start_minute := int(event.get("time_from", 0))
	var end_minute := int(event.get("time_to", 1440))
	if GameManager.minute_of_day < start_minute or GameManager.minute_of_day >= end_minute: return false
	var locations: Array = event.get("location_ids", [])
	if not locations.is_empty() and not locations.has(resolve_player_location()): return false
	if npc and event.has("required_npc_place_ids"):
		if not event.required_npc_place_ids.has(_npc_place_id(npc)): return false
	return true

func start_event(event: Dictionary) -> void:
	var heroine_id := str(event.get("heroine_id", ""))
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	if data.is_empty(): return
	GameManager.active_panel = "character_event"
	GameManager.active_event_id = str(event.get("id", ""))
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud: hud.show_character_event(data, event)

func resolve_choice(heroine_id: String, event_id: String, choice: Dictionary) -> Dictionary:
	var event: Dictionary = events.get(event_id, {})
	if event.is_empty() or str(event.get("heroine_id", "")) != heroine_id: return {"ok": false}
	if not bool(event.get("repeatable", false)) and (GameManager.completed_events.has(event_id) or RelationshipEventManager.has_completed_event(heroine_id, event_id)): return {"ok": false}
	var changes := RelationshipManager.record_choice(heroine_id, choice)
	var flag := str(choice.get("set_flag", ""))
	if flag != "":
		GameManager.story_flags[flag] = true
		_set_heroine_flag(heroine_id, flag)
	var choice_response := str(choice.get("response", ""))
	if not bool(choice.get("complete_event", true)):
		GameManager.active_event_id = ""
		GameManager.append_dialogue_history(str(HeroineRegistry.get_character(heroine_id).get("name", heroine_id)), choice_response)
		GameManager.save_progress()
		return {"ok": true, "completed": false, "response": choice_response, "changes": changes}

	var event_flag := str(event.get("completion_flag", event_id + "_done"))
	if not GameManager.completed_events.has(event_id): GameManager.completed_events.append(event_id)
	var record_event := event.duplicate(true)
	var choice_action := str(choice.get("action_id", ""))
	if choice_action != "": record_event["relationship_action"] = choice_action
	record_event["completion_flag"] = event_flag
	RelationshipEventManager.record_completed_event(heroine_id, record_event)
	var gallery_entry_id := str(event.get("gallery_entry_id", "cg_%s" % event_id))
	if gallery_entry_id != "" and not GameManager.unlocked_gallery_entries.has(gallery_entry_id):
		GameManager.unlocked_gallery_entries.append(gallery_entry_id)
	if not GameManager.unlocked_gallery_entries.has(event_id): GameManager.unlocked_gallery_entries.append(event_id)
	GameManager.story_flags[event_flag] = true
	_set_heroine_flag(heroine_id, event_flag)
	for completion_flag in event.get("completion_flags", []):
		GameManager.story_flags[str(completion_flag)] = true
		_set_heroine_flag(heroine_id, str(completion_flag))
	var rewards: Dictionary = event.get("relationship_rewards", {})
	var reward_changes := RelationshipManager.apply_deltas(heroine_id, rewards, "evento concluído")
	for stat in reward_changes: changes[stat] = int(changes.get(stat, 0)) + int(reward_changes[stat])
	var action_id := str(event.get("relationship_action", ""))
	if action_id != "": RelationshipManager.apply_action(heroine_id, action_id)
	var quest_id := str(event.get("quest_id", ""))
	if quest_id != "":
		RelationshipManager.complete_quest(heroine_id, quest_id)
		QuestManager.complete_linked_quest(heroine_id, quest_id)
	QuestManager.track_event("complete_event", {"heroine_id":heroine_id, "event_id":event_id})
	QuestManager.mark_relationship_progress(heroine_id)
	var response := choice_response if choice_response != "" else str(event.get("completion_text", "Este momento ficará na memória."))
	GameManager.append_dialogue_history(str(HeroineRegistry.get_character(heroine_id).get("name", heroine_id)), response)
	GameManager.active_event_id = ""
	GameManager.save_progress()
	return {"ok": true, "completed": true, "response": response, "changes": changes}

func resolve_player_location() -> String:
	if GameManager.current_location != "street": return GameManager.current_location
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null: return "street"
	var pos := player.global_position
	if pos.x >= 800.0 and pos.x <= 1212.0 and pos.y >= 270.0 and pos.y <= 480.0: return "park"
	if pos.x >= 520.0 and pos.x <= 640.0 and pos.y >= 160.0 and pos.y <= 270.0: return "square"
	if pos.y >= 230.0 and pos.y <= 290.0:
		if pos.x >= 970.0 and pos.x <= 1210.0: return "florist"
		if pos.x >= 730.0 and pos.x <= 880.0: return "shop"
		if pos.x >= 380.0 and pos.x <= 500.0: return "cafe"
	return "street"

func _npc_place_id(npc: CityNPC) -> String:
	var schedule := HeroineRegistry.get_schedule_entry(npc.heroine_id, GameManager.minute_of_day)
	return str(schedule.get("place_id", ""))

func _set_heroine_flag(heroine_id: String, flag: String) -> void:
	var flags: Dictionary = GameManager.heroine_event_flags.get(heroine_id, {})
	flags[flag] = true
	GameManager.heroine_event_flags[heroine_id] = flags
