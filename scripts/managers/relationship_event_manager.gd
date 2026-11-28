extends Node
## Persistent history of completed, player-discovered relationship events.

const DEFAULT_CATEGORIES := ["Kissing", "Dating", "Romance", "Handjob", "Titjob", "Blowjob", "Sex", "Anal", "Special Events"]
const CATEGORY_CONFIG_PATH := "res://data/events/categories.json"
const PARTNER_STATUSES := ["current", "former"]
const PARTNER_ID := "protagonist"
const PARTNER_NAME := "Protagonist"
const PARTNER_TYPE := "Protagonist"
var records: Array[Dictionary] = []
var categories: Array[String] = []
var base_categories: Array[String] = []
var partner_catalog: Dictionary = {}
var next_record_number := 1
var next_stranger_number := 1

func _ready() -> void:
	base_categories.assign(DEFAULT_CATEGORIES)
	if not FileAccess.file_exists(CATEGORY_CONFIG_PATH):
		categories.assign(base_categories)
		return
	var file := FileAccess.open(CATEGORY_CONFIG_PATH, FileAccess.READ)
	if file == null:
		categories.assign(base_categories)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Array:
		categories.assign(base_categories)
		return
	var configured: Array[String] = []
	for value in parsed:
		var category := str(value).strip_edges()
		if category != "" and not configured.has(category): configured.append(category)
	if not configured.is_empty():
		if not configured.has("Special Events"): configured.append("Special Events")
		base_categories = configured
	categories.assign(base_categories)

func reset() -> void:
	records.clear()
	categories.assign(base_categories)
	partner_catalog.clear()
	next_record_number = 1
	next_stranger_number = 1

func register_category(category: String) -> bool:
	var normalized := category.strip_edges()
	if normalized == "": return false
	if not categories.has(normalized): categories.append(normalized)
	return true

func restore(saved_records: Variant, next_number := 1, saved_partners: Variant = {}, saved_categories: Variant = []) -> void:
	records.clear()
	categories.assign(base_categories)
	partner_catalog.clear()
	if saved_categories is Array:
		for category_value in saved_categories: register_category(str(category_value))
	var seen: Dictionary = {}
	var seen_one_time: Dictionary = {}
	var highest_sequence := 0
	if saved_records is Array:
		for value in saved_records:
			if not value is Dictionary: continue
			var record: Dictionary = value.duplicate(true)
			var record_id := str(record.get("event_id", ""))
			var heroine_id := str(record.get("heroine_id", ""))
			var source_id := str(record.get("source_event_id", record_id))
			var category := str(record.get("event_category", "Special Events"))
			var source_event: Dictionary = EventManager.events.get(source_id, {})
			var unique_source_key := heroine_id + ":" + source_id
			if category == "": category = "Special Events"
			if record_id == "" or seen.has(record_id) or not HeroineRegistry.characters.has(heroine_id): continue
			register_category(category)
			if not source_event.is_empty() and not bool(source_event.get("repeatable", false)) and seen_one_time.has(unique_source_key): continue
			seen[record_id] = true
			if not source_event.is_empty() and not bool(source_event.get("repeatable", false)): seen_one_time[unique_source_key] = true
			record["partner_id"] = str(record.get("partner_id", PARTNER_ID))
			if str(record["partner_id"]) == "": record["partner_id"] = PARTNER_ID
			record["partner_display_name"] = str(record.get("partner_display_name", PARTNER_NAME))
			record["partner_type"] = str(record.get("partner_type", PARTNER_TYPE))
			record["in_game_day"] = int(record.get("in_game_day", 0))
			record["in_game_time"] = str(record.get("in_game_time", "Unknown"))
			record["location_id"] = str(record.get("location_id", "unknown"))
			record["event_completed"] = bool(record.get("event_completed", true))
			record["player_discovered"] = bool(record.get("player_discovered", true))
			record["source_event_id"] = source_id
			records.append(record)
			if record_id.begins_with("relationship_"):
				highest_sequence = maxi(highest_sequence, int(record_id.trim_prefix("relationship_")))
			_register_partner(str(record.partner_id), str(record.partner_display_name), str(record.partner_type), str(record.get("partner_status", "current")))
	if saved_partners is Dictionary:
		for partner_id in saved_partners:
			var saved_partner: Variant = saved_partners[partner_id]
			if saved_partner is Dictionary:
				var stable_id := str(partner_id)
				partner_catalog[stable_id] = {"display_name": str(saved_partner.get("display_name", stable_id)), "partner_type": str(saved_partner.get("partner_type", "Unknown adult NPC")), "status": "former" if str(saved_partner.get("status", "current")) == "former" else "current"}
				if stable_id.begins_with("stranger_"):
					next_stranger_number = maxi(next_stranger_number, int(stable_id.trim_prefix("stranger_")) + 1)
	next_record_number = maxi(maxi(int(next_number), highest_sequence + 1), records.size() + 1)

func register_partner(partner_id: String, display_name: String, partner_type: String, status := "current") -> Dictionary:
	var stable_id := partner_id.strip_edges()
	if stable_id == "":
		stable_id = "stranger_%03d" % next_stranger_number
		next_stranger_number += 1
	return _register_partner(stable_id, display_name, partner_type, status)

func register_unknown_partner(display_name: String, stable_id := "") -> Dictionary:
	var partner_id := stable_id
	var partner_name := display_name
	if partner_id == "":
		partner_id = "stranger_%03d" % next_stranger_number
		if partner_name.strip_edges() == "": partner_name = "Stranger #%03d" % next_stranger_number
	var partner := register_partner(partner_id, partner_name, "Unknown adult NPC" if stable_id == "" else "Dynamically generated adult stranger")
	GameManager.save_progress()
	return partner

func _register_partner(partner_id: String, display_name: String, partner_type: String, status := "current") -> Dictionary:
	if partner_id == "": return {}
	var existing: Dictionary = partner_catalog.get(partner_id, {})
	if existing.is_empty():
		partner_catalog[partner_id] = {"display_name": display_name if display_name != "" else partner_id, "partner_type": partner_type if partner_type != "" else "Unknown adult NPC", "status": "former" if status == "former" else "current"}
	else:
		if status == "former": existing["status"] = "former"
		partner_catalog[partner_id] = existing
	if partner_id.begins_with("stranger_"):
		next_stranger_number = maxi(next_stranger_number, int(partner_id.trim_prefix("stranger_")) + 1)
	return {"partner_id": partner_id, "partner_display_name": partner_catalog[partner_id].display_name, "partner_type": partner_catalog[partner_id].partner_type, "partner_status": partner_catalog[partner_id].status}

func set_partner_status(partner_id: String, status: String) -> bool:
	if not partner_catalog.has(partner_id) or not PARTNER_STATUSES.has(status): return false
	partner_catalog[partner_id]["status"] = status
	GameManager.save_progress()
	return true

func record_completed_event(heroine_id: String, event: Dictionary, partner: Dictionary = {}) -> Dictionary:
	if not HeroineRegistry.characters.has(heroine_id) or event.is_empty(): return {}
	var source_id := str(event.get("id", ""))
	if source_id == "": return {}
	var category := str(event.get("event_category", "Special Events"))
	if category.strip_edges() == "": category = "Special Events"
	register_category(category)
	var repeatable := bool(event.get("repeatable", false))
	if not repeatable and has_completed_event(heroine_id, source_id): return {}
	var partner_info := register_partner(str(partner.get("partner_id", event.get("partner_id", PARTNER_ID))), str(partner.get("partner_display_name", event.get("partner_display_name", PARTNER_NAME))), str(partner.get("partner_type", event.get("partner_type", PARTNER_TYPE))))
	var partner_id := str(partner_info.partner_id)
	var partner_name := str(partner_info.partner_display_name)
	var partner_type := str(partner_info.partner_type)
	var record := {
		"event_id": "relationship_%06d" % next_record_number,
		"source_event_id": source_id,
		"heroine_id": heroine_id,
		"partner_id": partner_id,
		"partner_display_name": partner_name,
		"partner_type": partner_type,
		"partner_status": str(partner_info.partner_status),
		"event_category": category,
		"relationship_action": str(event.get("relationship_action", "")),
		"completion_flag": str(event.get("completion_flag", source_id + "_done")),
		"in_game_day": GameManager.day,
		"in_game_time": GameManager.clock_text(),
		"location_id": EventManager.resolve_player_location(),
		"event_completed": true,
		"player_discovered": true
	}
	next_record_number += 1
	records.append(record)
	return record.duplicate(true)

func has_completed_event(heroine_id: String, source_event_id: String) -> bool:
	for existing in records:
		if str(existing.get("source_event_id", "")) == source_event_id and str(existing.get("heroine_id", "")) == heroine_id:
			return true
	return false

func migrate_legacy_completed(ids: Array) -> bool:
	var changed := false
	for source_id_value in ids:
		var source_id := str(source_id_value)
		var event: Dictionary = EventManager.events.get(source_id, {})
		if event.is_empty() or bool(event.get("repeatable", false)): continue
		var exists := false
		for record in records:
			if str(record.get("source_event_id", "")) == source_id and str(record.get("heroine_id", "")) == str(event.get("heroine_id", "")):
				exists = true
				break
		if exists: continue
		var record := record_completed_event(str(event.get("heroine_id", "")), event)
		if record.is_empty(): continue
		record["event_id"] = "legacy_%s" % source_id
		record["in_game_day"] = 0
		record["in_game_time"] = "Unknown"
		record["location_id"] = "unknown"
		record["event_category"] = str(event.get("event_category", "Special Events"))
		records[records.size() - 1] = record
		changed = true
	return changed

func get_records(heroine_id := "", partner_id := "", category := "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for record in records:
		if not bool(record.get("event_completed", false)) or not bool(record.get("player_discovered", false)): continue
		if heroine_id != "" and str(record.get("heroine_id", "")) != heroine_id: continue
		if partner_id != "" and str(record.get("partner_id", "")) != partner_id: continue
		if category != "" and str(record.get("event_category", "")) != category: continue
		result.append(record)
	return result

func category_count(heroine_id: String, category: String) -> int:
	return get_records(heroine_id, "", category).size()

func heroine_totals(heroine_id: String) -> Dictionary:
	var result := {"total": 0, "partners": 0, "current_partners": 0}
	var partners: Dictionary = {}
	var current_partners: Dictionary = {}
	for category in categories: result[category] = 0
	for record in get_records(heroine_id):
		result["total"] = int(result.total) + 1
		var category := str(record.get("event_category", "Special Events"))
		result[category] = int(result.get(category, 0)) + 1
		var partner_id := str(record.get("partner_id", PARTNER_ID))
		partners[partner_id] = true
		if str(partner_catalog.get(partner_id, {}).get("status", "current")) == "current": current_partners[partner_id] = true
	result["partners"] = partners.size()
	result["current_partners"] = current_partners.size()
	return result

func partner_summaries(heroine_id := "", partner_id := "", category := "") -> Array[Dictionary]:
	var grouped: Dictionary = {}
	for record in get_records(heroine_id, partner_id, category):
		var id := str(record.get("partner_id", PARTNER_ID))
		if not grouped.has(id):
			var partner_info: Dictionary = partner_catalog.get(id, {})
			var new_summary := {"partner_id": id, "partner_display_name": str(record.get("partner_display_name", id)), "partner_type": str(record.get("partner_type", "Unknown")), "partner_status": str(partner_info.get("status", "current")), "first_record": record, "last_record": record, "total": 0, "heroine_ids": {}}
			for action_category in categories: new_summary[action_category] = 0
			grouped[id] = new_summary
		var summary: Dictionary = grouped[id]
		summary["total"] = int(summary.total) + 1
		summary[str(record.get("event_category", "Special Events"))] = int(summary.get(str(record.get("event_category", "Special Events")), 0)) + 1
		summary.heroine_ids[str(record.get("heroine_id", ""))] = true
		if _record_before(record, summary.first_record): summary.first_record = record
		if _record_before(summary.last_record, record): summary.last_record = record
	var result: Array[Dictionary] = []
	for id in grouped: result.append(grouped[id])
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.total) > int(b.total))
	return result

func _record_before(a: Dictionary, b: Dictionary) -> bool:
	var a_day := int(a.get("in_game_day", 0))
	var b_day := int(b.get("in_game_day", 0))
	if a_day != b_day: return a_day < b_day
	return _time_minutes(str(a.get("in_game_time", ""))) < _time_minutes(str(b.get("in_game_time", "")))

func _time_minutes(value: String) -> int:
	var parts := value.split(":")
	if parts.size() != 2: return -1
	return int(parts[0]) * 60 + int(parts[1])
