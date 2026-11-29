extends Node
## Data-driven quests with saved objective progress and gameplay event tracking.

const QUEST_DATA_PATH := "res://data/quests/quests.json"
var definitions: Dictionary = {}
var states: Dictionary = {}

func _ready() -> void:
	_load_definitions()
	_reset_states()

func _load_definitions() -> void:
	definitions.clear()
	var file := FileAccess.open(QUEST_DATA_PATH, FileAccess.READ)
	if file:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			for quest in parsed.get("quests", []):
				if quest is Dictionary and str(quest.get("id", "")) != "": definitions[str(quest.id)] = quest
	for heroine_id in HeroineRegistry.characters:
		var data: Dictionary = HeroineRegistry.get_character(str(heroine_id))
		for legacy in data.get("quest_data", []):
			var quest_id := str(legacy.get("id", ""))
			if quest_id == "" or definitions.has(quest_id): continue
			var required_flag := str(legacy.get("requires_flag", ""))
			definitions[quest_id] = {
				"id":quest_id, "quest_type":"legacy", "title":str(legacy.get("title", quest_id)),
				"description":str(legacy.get("description", "")), "related_character_id":str(heroine_id),
				"auto_accept":true, "legacy_linked":true, "required_quest_ids":[],
				"required_flags":[required_flag] if required_flag != "" else [],
				"objectives":[{"id":"legacy_event", "description":"Complete the related story event", "event_type":"complete_event", "target":"any", "required_count":1}],
				"completion_conditions":{"all_objectives":true}, "rewards":{"money":0,"items":{},"relationship_rewards":{}},
				"dialogue_consequences":{"speaker":"Story", "line":"Quest complete.", "flag":str(legacy.get("completion_flag", quest_id + "_done"))},
				"event_unlocks":[], "location_unlocks":[]
			}

func reset() -> void:
	states.clear()
	_reset_states()

func _reset_states() -> void:
	for quest_id in definitions:
		states[str(quest_id)] = {"status":"available", "objectives":{}, "completed_day":0}
		var definition: Dictionary = definitions[quest_id]
		for objective in definition.get("objectives", []):
			states[str(quest_id)].objectives[str(objective.get("id", "objective"))] = 0
	_refresh_availability()

func restore(saved_states: Variant, completed_ids: Array) -> void:
	states.clear()
	var has_saved_quest_state: bool = saved_states is Dictionary and not saved_states.is_empty()
	if saved_states is Dictionary:
		for quest_id in saved_states:
			if definitions.has(str(quest_id)) and saved_states[quest_id] is Dictionary:
				states[str(quest_id)] = saved_states[quest_id].duplicate(true)
	for quest_id in definitions:
		if not states.has(str(quest_id)):
			states[str(quest_id)] = {"status":"available", "objectives":{}, "completed_day":0}
			for objective in definitions[quest_id].get("objectives", []):
				states[str(quest_id)].objectives[str(objective.get("id", "objective"))] = 0
		if completed_ids.has(str(quest_id)): states[str(quest_id)]["status"] = "completed"
	if not has_saved_quest_state: _migrate_existing_story_progress()
	_refresh_availability()

func _migrate_existing_story_progress() -> void:
	for heroine_id in HeroineRegistry.characters:
		var heroine := str(heroine_id)
		var intro_id := heroine + "_intro"
		if bool(GameManager.story_flags.get("met_" + heroine, false)): _mark_migrated_complete(intro_id)
		var favored_item: String = str({"yuna":"jasmine_tea", "reina":"white_lily", "akira":"iced_coffee"}.get(heroine, ""))
		var gift_flag := "gift_%s_to_%s" % [favored_item, heroine]
		var assistance_id := heroine + "_assistance"
		if favored_item != "" and bool(GameManager.story_flags.get(gift_flag, false)) and str(states.get(intro_id, {}).get("status", "")) == "completed":
			_mark_migrated_complete(assistance_id)
		var relationship_id := heroine + "_relationship"
		if str(states.get(assistance_id, {}).get("status", "")) == "completed" and RelationshipManager.meets_stage(heroine, "Friend"):
			_mark_migrated_complete(relationship_id)

func _mark_migrated_complete(quest_id: String) -> void:
	if not definitions.has(quest_id): return
	states[quest_id]["status"] = "completed"
	states[quest_id]["completed_day"] = 0
	if not GameManager.completed_quests.has(quest_id): GameManager.completed_quests.append(quest_id)
	var definition: Dictionary = definitions[quest_id]
	for event_id in definition.get("event_unlocks", []):
		if not GameManager.unlocked_events.has(str(event_id)): GameManager.unlocked_events.append(str(event_id))
	for location_id in definition.get("location_unlocks", []):
		if not GameManager.unlocked_locations.has(str(location_id)): GameManager.unlocked_locations.append(str(location_id))
	for entry in definition.get("gallery_unlocks", []):
		if not GameManager.unlocked_gallery_entries.has(str(entry)): GameManager.unlocked_gallery_entries.append(str(entry))

func accept_quest(quest_id: String) -> bool:
	if not definitions.has(quest_id): return false
	_refresh_availability()
	var state: Dictionary = states.get(quest_id, {})
	if str(state.get("status", "")) != "available": return false
	state["status"] = "active"
	states[quest_id] = state
	var definition: Dictionary = definitions[quest_id]
	for objective in definition.get("objectives", []):
		if str(objective.get("event_type", "")) == "relationship_stage":
			var heroine_id := str(objective.get("heroine_id", definition.get("related_character_id", "")))
			if heroine_id != "" and RelationshipManager.meets_stage(heroine_id, str(objective.get("target", ""))):
				state.objectives[str(objective.get("id", "objective"))] = int(objective.get("required_count", 1))
	states[quest_id] = state
	_try_complete(quest_id)
	GameManager.save_progress()
	return true

func track_event(event_type: String, payload: Dictionary = {}) -> void:
	if event_type == "meet_heroine":
		var heroine_id := str(payload.get("heroine_id", ""))
		for quest_id in definitions:
			var definition: Dictionary = definitions[quest_id]
			if str(definition.get("quest_type", "")) != "heroine_introduction" or str(definition.get("related_character_id", "")) != heroine_id: continue
			if bool(definition.get("auto_accept", false)) and str(states.get(quest_id, {}).get("status", "")) == "available": accept_quest(str(quest_id))
	_refresh_availability()
	var changed := false
	for quest_id in definitions:
		var state: Dictionary = states.get(str(quest_id), {})
		if str(state.get("status", "")) != "active": continue
		var definition: Dictionary = definitions[quest_id]
		for objective in definition.get("objectives", []):
			if str(objective.get("event_type", "")) != event_type or not _objective_matches(objective, definition, payload): continue
			var objective_id := str(objective.get("id", "objective"))
			var needed := maxi(1, int(objective.get("required_count", 1)))
			var current := int(state.get("objectives", {}).get(objective_id, 0))
			if current < needed:
				state.objectives[objective_id] = current + int(payload.get("quantity", 1))
				state.objectives[objective_id] = mini(needed, int(state.objectives[objective_id]))
				changed = true
		states[str(quest_id)] = state
		if _try_complete(str(quest_id)): changed = true
	if changed: GameManager.save_progress()

func _objective_matches(objective: Dictionary, definition: Dictionary, payload: Dictionary) -> bool:
	var target := str(objective.get("target", "any"))
	var type := str(objective.get("event_type", ""))
	if target != "" and target != "any" and type != "relationship_stage":
		var payload_key := "location_id" if type == "visit_location" else ("item_id" if type in ["give_gift", "buy_item", "collect_item"] else ("event_id" if type == "complete_event" else ("job_id" if type == "work_shift" else "heroine_id")))
		if str(payload.get(payload_key, "")) != target: return false
	var objective_heroine := str(objective.get("heroine_id", definition.get("related_character_id", "")))
	if objective_heroine != "" and str(payload.get("heroine_id", "")) != objective_heroine: return false
	if str(objective.get("event_type", "")) == "relationship_stage":
		return objective_heroine != "" and RelationshipManager.meets_stage(objective_heroine, target)
	return true

func _try_complete(quest_id: String) -> bool:
	if not definitions.has(quest_id): return false
	var state: Dictionary = states.get(quest_id, {})
	if str(state.get("status", "")) != "active": return false
	var definition: Dictionary = definitions[quest_id]
	for objective in definition.get("objectives", []):
		var objective_id := str(objective.get("id", "objective"))
		if int(state.get("objectives", {}).get(objective_id, 0)) < maxi(1, int(objective.get("required_count", 1))): return false
	var conditions: Dictionary = definition.get("completion_conditions", {})
	for flag in conditions.get("required_flags", []):
		if not bool(GameManager.story_flags.get(str(flag), false)): return false
	for required_quest in conditions.get("required_quest_ids", []):
		if not GameManager.completed_quests.has(str(required_quest)): return false
	state["status"] = "completed"
	state["completed_day"] = GameManager.day
	states[quest_id] = state
	if not GameManager.completed_quests.has(quest_id): GameManager.completed_quests.append(quest_id)
	if not CheatManager.active or not CheatManager.paid_quests.has(quest_id):
		_apply_rewards(quest_id, definition)
	else:
		_grant_progression(definition)
	return true

func set_test_completion(quest_id: String, complete: bool) -> String:
	if not CheatManager.active or not definitions.has(quest_id): return "Missão indisponível."
	var definition: Dictionary = definitions[quest_id]
	var state: Dictionary = states[quest_id]
	if complete:
		if state.status == "completed": return "Esta missão já foi concluída."
		var conditions: Dictionary = definition.get("completion_conditions", {})
		if not _prerequisites_met(definition) or not _prerequisites_met(conditions):
			return "Complete os pré-requisitos antes desta missão."
		state.status = "active"
		for objective in definition.get("objectives", []):
			state.objectives[str(objective.id)] = maxi(1, int(objective.get("required_count", 1)))
		_try_complete(quest_id)
	else:
		for other_id in definitions:
			var other: Dictionary = definitions[other_id]
			if states[other_id].status not in ["active", "completed"]: continue
			var conditions: Dictionary = other.get("completion_conditions", {})
			var flag: String = definition.get("dialogue_consequences", {}).get("flag", "")
			if quest_id in other.get("required_quest_ids", []) or quest_id in conditions.get("required_quest_ids", []) or (flag != "" and (flag in other.get("required_flags", []) or flag in conditions.get("required_flags", []))):
				return "Redefina primeiro a missão dependente %s." % other.title
		if GameManager.completed_quests.has(quest_id):
			CheatManager.paid_quests[quest_id] = true
			GameManager.completed_quests.erase(quest_id)
			_revoke_test_progression(definition)
		states[quest_id] = {"status":"available", "objectives":{}, "completed_day":0}
		for objective in definition.get("objectives", []):
			states[quest_id].objectives[str(objective.id)] = 0
	_refresh_availability()
	GameManager.save_progress()
	return "Missão concluída." if complete else "Missão redefinida. Recompensas já concedidas foram preservadas."

func _revoke_test_progression(definition: Dictionary) -> void:
	var sources := {"event_unlocks":[], "location_unlocks":CheatManager.place_grants.keys(), "gallery_unlocks":[], "flags":[]}
	for id in GameManager.completed_quests:
		var other: Dictionary = definitions.get(id,{})
		for key in ["event_unlocks","location_unlocks","gallery_unlocks"]:
			sources[key].append_array(other.get(key,[]))
		sources.flags.append(other.get("dialogue_consequences",{}).get("flag",""))
	for id in GameManager.completed_events:
		var event: Dictionary = EventManager.events.get(id,{})
		sources.flags.append(event.get("completion_flag",id+"_done"))
		sources.flags.append_array(event.get("completion_flags",[]))
		sources.gallery_unlocks.append(id)
		sources.gallery_unlocks.append(event.get("gallery_entry_id","cg_"+id))
	for id in definition.get("event_unlocks",[]):
		if id not in sources.event_unlocks: GameManager.unlocked_events.erase(id)
	for id in definition.get("location_unlocks",[]):
		if id not in sources.location_unlocks: GameManager.unlocked_locations.erase(id)
	for id in definition.get("gallery_unlocks",[]):
		if id not in sources.gallery_unlocks: GameManager.unlocked_gallery_entries.erase(id)
	var flag: String = definition.get("dialogue_consequences",{}).get("flag","")
	if flag != "" and flag not in sources.flags:
		GameManager.story_flags.erase(flag)
		var heroine: String = definition.get("related_character_id","")
		if GameManager.heroine_event_flags.has(heroine): GameManager.heroine_event_flags[heroine].erase(flag)

func _apply_rewards(quest_id: String, definition: Dictionary) -> void:
	var rewards: Dictionary = definition.get("rewards", {})
	GameManager.money += int(rewards.get("money", 0))
	if int(rewards.get("money", 0)) != 0: EconomyManager.balance_changed.emit(GameManager.money)
	var item_rewards: Dictionary = rewards.get("items", {})
	for item_id in item_rewards: EconomyManager.add_item(str(item_id), int(item_rewards[item_id]), "quest")
	var heroine_id := str(definition.get("related_character_id", ""))
	if heroine_id != "": RelationshipManager.apply_deltas(heroine_id, rewards.get("relationship_rewards", {}), "quest reward")
	_grant_progression(definition)
	var consequence: Dictionary = definition.get("dialogue_consequences", {})
	var line := str(consequence.get("line", ""))
	if line != "": GameManager.append_dialogue_history(str(consequence.get("speaker", "Quest")), line)
	QuestManager.track_event("quest_completed", {"quest_id":quest_id, "heroine_id":heroine_id})

func _grant_progression(definition: Dictionary) -> void:
	var heroine_id := str(definition.get("related_character_id", ""))
	var consequence: Dictionary = definition.get("dialogue_consequences", {})
	var flag := str(consequence.get("flag", ""))
	if flag != "":
		GameManager.story_flags[flag] = true
		if heroine_id != "":
			var flags: Dictionary = GameManager.heroine_event_flags.get(heroine_id, {})
			flags[flag] = true
			GameManager.heroine_event_flags[heroine_id] = flags
	for event_id in definition.get("event_unlocks", []):
		if not GameManager.unlocked_events.has(str(event_id)): GameManager.unlocked_events.append(str(event_id))
	for location_id in definition.get("location_unlocks", []):
		if not GameManager.unlocked_locations.has(str(location_id)): GameManager.unlocked_locations.append(str(location_id))
		var location_titles := {"park":"Parque", "beach":"Praia", "cafe":"Café da Esquina", "shop":"Distrito comercial", "florist":"Floricultura"}
		GameManager.discover_location(str(location_titles.get(str(location_id), location_id)))
	for gallery_entry in definition.get("gallery_unlocks", []):
		if not GameManager.unlocked_gallery_entries.has(str(gallery_entry)): GameManager.unlocked_gallery_entries.append(str(gallery_entry))

func complete_linked_quest(heroine_id: String, quest_id: String) -> void:
	if not definitions.has(quest_id): return
	var definition: Dictionary = definitions[quest_id]
	if str(definition.get("related_character_id", "")) != heroine_id or not bool(definition.get("legacy_linked", false)): return
	var state: Dictionary = states.get(quest_id, {})
	state["status"] = "completed"
	state["completed_day"] = GameManager.day
	states[quest_id] = state
	if not GameManager.completed_quests.has(quest_id): GameManager.completed_quests.append(quest_id)
	_refresh_availability()
	GameManager.save_progress()

func _refresh_availability() -> void:
	for quest_id in definitions:
		var state: Dictionary = states.get(str(quest_id), {})
		var status := str(state.get("status", "available"))
		if status in ["active", "completed"]: continue
		state["status"] = "available" if _prerequisites_met(definitions[quest_id]) else "locked"
		states[str(quest_id)] = state

func _prerequisites_met(definition: Dictionary) -> bool:
	for quest_id in definition.get("required_quest_ids", []):
		if not GameManager.completed_quests.has(str(quest_id)): return false
	for flag in definition.get("required_flags", []):
		if not bool(GameManager.story_flags.get(str(flag), false)): return false
	return true

func journal_quests(status: String) -> Array[Dictionary]:
	_refresh_availability()
	var result: Array[Dictionary] = []
	for quest_id in definitions:
		var state: Dictionary = states.get(str(quest_id), {})
		if str(state.get("status", "")) != status: continue
		var entry: Dictionary = definitions[quest_id].duplicate(true)
		entry["state"] = state.duplicate(true)
		result.append(entry)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("title", "")) < str(b.get("title", "")))
	return result

func reward_summary(quest: Dictionary) -> String:
	var rewards: Dictionary = quest.get("rewards", {})
	var parts: Array[String] = []
	var money := int(rewards.get("money", 0))
	if money > 0: parts.append("%d moedas" % money)
	var item_rewards: Dictionary = rewards.get("items", {})
	for item_id in item_rewards:
		var item: Dictionary = EconomyManager.get_item(str(item_id))
		parts.append("%s ×%d" % [str(item.get("name", item_id)), int(item_rewards[item_id])])
	var stats: Dictionary = rewards.get("relationship_rewards", {})
	for stat in stats:
		if int(stats[stat]) != 0: parts.append("%s %+d" % [RelationshipManager.STAT_LABELS.get(stat, stat), int(stats[stat])])
	return ", ".join(parts) if not parts.is_empty() else "Sem recompensa"

func mark_relationship_progress(heroine_id: String) -> void:
	track_event("relationship_stage", {"heroine_id":heroine_id})
