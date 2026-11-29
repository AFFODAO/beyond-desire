extends Node
## Global travel, time, discovered places, and lightweight interaction state.

const HOUSE_SCENE := "res://scenes/world/starting_house.tscn"
const STREET_SCENE := "res://scenes/world/test_street.tscn"
const INTERIOR_SCENE := "res://scenes/world/interior.tscn"
const CITY_LOCATIONS := ["Casa do protagonista", "Rua principal", "Praça da Cidade", "Café da Esquina", "Distrito comercial", "Parque", "Praia", "Distrito residencial", "Distrito de entretenimento", "Lojas", "Casas das heroínas", "Restaurante"]
var door_facing := Vector2.ZERO
var return_building_id := "protagonist_house"
var arriving_at_building := ""
var active_panel := ""
var current_location := "house"
var current_title := "Casa do protagonista"
var return_scene := STREET_SCENE
var return_position := Vector2(168, 260)
var day := 1
var playthrough_id := ""
var minute_of_day := 8 * 60
var discovered: Array[String] = ["Casa do protagonista"]
var inventory: Dictionary = {}
var money := 30
var energy := 100
var heroine_relationships: Dictionary = {}
var heroine_event_flags: Dictionary = {}
var story_flags: Dictionary = {}
var dialogue_history: Array[Dictionary] = []
var completed_quests: Array[String] = []
var completed_events: Array[String] = []
var unlocked_events: Array[String] = []
var unlocked_locations: Array[String] = []
var unlocked_gallery_entries: Array[String] = []
var active_event_id := ""
var _minute_accumulator := 0.0
signal clock_changed

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_minute_accumulator += delta
	if _minute_accumulator >= 4.0:
		var elapsed := int(_minute_accumulator / 4.0)
		_minute_accumulator -= elapsed * 4.0
		minute_of_day = (minute_of_day + elapsed) % (24 * 60)
		clock_changed.emit()

func start_new_game() -> void:
	CheatManager.leave_session()
	playthrough_id = Crypto.new().generate_random_bytes(16).hex_encode()
	active_panel = ""
	day = 1
	minute_of_day = 8 * 60
	discovered = ["Casa do protagonista"]
	inventory.clear()
	money = 30
	energy = 100
	heroine_relationships.clear()
	heroine_event_flags.clear()
	story_flags.clear()
	dialogue_history.clear()
	completed_quests.clear()
	completed_events.clear()
	unlocked_events.clear()
	unlocked_locations.clear()
	unlocked_gallery_entries.clear()
	RelationshipEventManager.reset()
	QuestManager.reset()
	EconomyManager.job_last_day.clear()
	QuestManager.accept_quest("main_city_welcome")
	active_event_id = ""
	return_scene = STREET_SCENE
	return_building_id = "protagonist_house"
	return_position = Vector2(168, 260)
	SaveManager.has_save = true
	travel_to(HOUSE_SCENE, Vector2(190, 205), "house", "Casa do protagonista")

func continue_game(transition_to_saved_scene := true, preserve_slot := false) -> void:
	var save := SaveManager.load_game(not preserve_slot)
	if save.is_empty():
		push_warning(SaveManager.last_load_error)
		return
	if transition_to_saved_scene and preserve_slot: SaveManager.preserve_slot_on_arrival = true
	restore_game_state(save, transition_to_saved_scene)

func restore_game_state(save: Dictionary, transition_to_saved_scene: bool) -> void:
	playthrough_id = str(save.get("playthrough_id", ""))
	day = int(save.get("day", 1))
	minute_of_day = int(save.get("minute", 480))
	discovered.assign(save.get("discovered", ["Casa do protagonista"]))
	var saved_inventory: Variant = save.get("inventory", [])
	inventory.clear()
	if saved_inventory is Dictionary:
		for item_id in saved_inventory: inventory[str(item_id)] = maxi(0, int(saved_inventory[item_id]))
	elif saved_inventory is Array:
		for legacy_item in saved_inventory:
			var item_id := EconomyManager.item_id_from_name(str(legacy_item))
			if item_id != "": inventory[item_id] = int(inventory.get(item_id, 0)) + 1
	money = maxi(0, int(save.get("money", 30)))
	energy = clampi(int(save.get("energy", 100)), 0, 100)
	heroine_relationships = save.get("heroine_relationships", {})
	heroine_event_flags = save.get("heroine_event_flags", {})
	story_flags = save.get("story_flags", {})
	dialogue_history.assign(save.get("dialogue_history", []))
	completed_quests.assign(save.get("completed_quests", []))
	completed_events.assign(save.get("completed_events", []))
	unlocked_events.assign(save.get("unlocked_events", []))
	unlocked_locations.assign(save.get("unlocked_locations", []))
	unlocked_gallery_entries.assign(save.get("unlocked_gallery_entries", []))
	for completed_event_id in completed_events:
		var completed_event: Dictionary = EventManager.events.get(str(completed_event_id), {})
		if completed_event.is_empty(): continue
		var gallery_entry_id := str(completed_event.get("gallery_entry_id", "cg_%s" % str(completed_event_id)))
		if gallery_entry_id != "" and not unlocked_gallery_entries.has(gallery_entry_id): unlocked_gallery_entries.append(gallery_entry_id)
	EconomyManager.job_last_day = save.get("job_last_day", {})
	RelationshipEventManager.restore(save.get("relationship_event_records", []), int(save.get("relationship_event_next_id", 1)), save.get("relationship_partner_catalog", {}), save.get("relationship_event_categories", []))
	RelationshipEventManager.migrate_legacy_completed(completed_events)
	QuestManager.restore(save.get("quest_states", {}), save.get("completed_quests", []))
	current_location = str(save.get("location", "house"))
	current_title = str(save.get("title", "Casa do protagonista"))
	return_scene = str(save.get("return_scene", STREET_SCENE))
	# Older interior slots stored street coordinates only. Relocated lots now
	# resolve by identity; the café kept its sill and its original return point.
	var legacy_lot := str({"house":"protagonist_house", "residential":"residential",
		"restaurant":"restaurant", "entertainment":"arcade", "heroine_yuna":"yuna_house",
		"heroine_reina":"reina_house", "heroine_akira":"akira_house"}.get(current_location,""))
	if current_location == "shop": legacy_lot = "florist" if current_title == "Floricultura" else "market"
	return_building_id = str(save.get("return_building_id", legacy_lot))
	return_position = Vector2(float(save.get("return_x", 168)), float(save.get("return_y", 260)))
	var saved_scene := str(save.get("scene", HOUSE_SCENE))
	var saved_spawn := Vector2(float(save.get("x", 190)), float(save.get("y", 205)))
	if transition_to_saved_scene:
		active_panel = ""
		active_event_id = ""
		arriving_at_building = ""
		door_facing = Vector2.ZERO
		SaveManager.next_scene = saved_scene
		SaveManager.next_spawn = saved_spawn
		get_tree().change_scene_to_file(saved_scene)
	else:
		SaveManager.next_scene = saved_scene
		SaveManager.next_spawn = saved_spawn

func change_scene(scene_path: String, spawn: Vector2) -> void:
	SaveManager.next_spawn = spawn
	SaveManager.next_scene = scene_path
	SaveManager.save_game(scene_path, spawn)
	get_tree().change_scene_to_file(scene_path)

func travel_to(scene_path: String, spawn: Vector2, location: String = "", title: String = "", through_door := false) -> bool:
	if title == "Rua principal" and not through_door:
		scene_path = return_scene
		spawn = return_position
	# Only commit travel and quest progress once Godot accepts the destination.
	if get_tree().change_scene_to_file(scene_path) != OK:
		return false
	SaveManager.next_scene = scene_path
	SaveManager.next_spawn = spawn
	if location != "":
		current_location = location
	if title != "":
		current_title = title
		var location_ids := {"Casa do protagonista":"house", "Rua principal":"street", "Café da Esquina":"cafe", "Mercado do Bairro":"shop", "Floricultura":"shop", "Distrito residencial":"residential", "Restaurante":"restaurant", "Distrito de entretenimento":"entertainment", "Casas das heroínas":"heroines", "Casa da Yuna":"heroine_yuna", "Casa da Reina":"heroine_reina", "Casa da Akira":"heroine_akira", "Praia":"beach"}
		current_location = str(location_ids.get(title, current_location))
	discover_destination(current_title)
	QuestManager.track_event("visit_location", {"location_id":current_location, "title":current_title})
	active_panel = ""
	# Door arrivals resolve their authored return marker before the player autosaves.
	if not through_door:
		SaveManager.save_game(scene_path, spawn)
	return true

func discover_location(title: String) -> void:
	if title != "" and not discovered.has(title):
		discovered.append(title)

func discover_destination(title: String) -> void:
	discover_location(title)
	if title in ["Casa da Yuna", "Casa da Reina", "Casa da Akira"]:
		discover_location("Casas das heroínas")
	if title in ["Mercado do Bairro", "Floricultura"]:
		discover_location("Distrito comercial")
		discover_location("Lojas")

func map_text() -> String:
	var lines: Array[String] = []
	for place in CITY_LOCATIONS:
		lines.append("[x] " + place if discovered.has(place) else "[ ] " + place)
	return "Locais conhecidos\n" + "\n".join(PackedStringArray(lines))

func sleep_until_morning() -> void:
	return_building_id = "protagonist_house"
	day += 1
	minute_of_day = 6 * 60
	energy = 100
	clock_changed.emit()
	travel_to(HOUSE_SCENE, Vector2(190, 205), "house", "Casa do protagonista")

func advance_time(minutes: int) -> void:
	var total := minute_of_day + maxi(0, minutes)
	while total >= 24 * 60:
		total -= 24 * 60
		day += 1
	minute_of_day = total
	clock_changed.emit()
	save_progress()

func time_period() -> String:
	if minute_of_day < 12 * 60: return "Manhã"
	if minute_of_day < 17 * 60: return "Tarde"
	if minute_of_day < 20 * 60: return "Entardecer"
	return "Noite"

func clock_text() -> String:
	return "%02d:%02d" % [int(minute_of_day / 60), minute_of_day % 60]

func show_dialogue(speaker: String, body: String) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud:
		active_panel = "dialogue"
		hud.show_info_panel(speaker, body)

func start_heroine_dialogue(heroine_id: String) -> void:
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	if data.is_empty(): return
	RelationshipManager.get_stats(heroine_id)
	var dialogue_data: Dictionary = data.get("dialogue_data", {})
	var key := "first_meeting" if not bool(story_flags.get("met_" + heroine_id, false)) else "repeat"
	if key == "repeat":
		var stage_key := RelationshipManager.stage_name(heroine_id).to_snake_case()
		if dialogue_data.has(stage_key): key = stage_key
		else:
			var period_key := "morning_repeat" if minute_of_day < 12 * 60 else ("evening_repeat" if minute_of_day >= 17 * 60 else "afternoon_repeat")
			if dialogue_data.has(period_key): key = period_key
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud:
		active_panel = "heroine_dialogue"
		hud.show_heroine_dialogue(data, key)
	story_flags["met_" + heroine_id] = true
	QuestManager.track_event("meet_heroine", {"heroine_id":heroine_id})
	var event_flags: Dictionary = heroine_event_flags.get(heroine_id, data.get("event_flags", {}).duplicate(true))
	event_flags["first_meeting"] = true
	heroine_event_flags[heroine_id] = event_flags
	_save_current_state()

func apply_heroine_choice(heroine_id: String, choice: Dictionary) -> Dictionary:
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	var changes := RelationshipManager.record_choice(heroine_id, choice)
	var flag := str(choice.get("set_flag", ""))
	if flag != "":
		story_flags[flag] = true
		var event_flags: Dictionary = heroine_event_flags.get(heroine_id, data.get("event_flags", {}).duplicate(true))
		event_flags[flag] = true
		heroine_event_flags[heroine_id] = event_flags
	QuestManager.mark_relationship_progress(heroine_id)
	append_dialogue_history(str(data.get("name", heroine_id)), str(choice.get("response", "")))
	_save_current_state()
	return changes

func _save_current_state() -> void:
	save_progress()

func save_progress() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and get_tree().current_scene:
		SaveManager.save_game(get_tree().current_scene.scene_file_path, player.global_position)

func append_dialogue_history(speaker: String, line: String) -> void:
	if line.strip_edges() == "": return
	dialogue_history.append({"day": day, "time": clock_text(), "speaker": speaker, "text": line})
	while dialogue_history.size() > 60: dialogue_history.pop_front()

func collect_item(item_name: String, body: String) -> void:
	var item_id := EconomyManager.item_id_from_name(item_name)
	if item_id == "":
		show_dialogue("Encontrado: " + item_name, body)
		return
	if EconomyManager.quantity(item_id) > 0:
		show_dialogue(item_name, "Você já guardou este item.")
		return
	EconomyManager.add_item(item_id, 1, "world")
	show_dialogue("Encontrado: " + item_name, body)

func _unhandled_input(event: InputEvent) -> void:
	if active_panel == "cheats": return
	if event.is_action_pressed("pause"):
		if active_panel != "": close_panel()
		else: toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused: return
	if event.is_action_pressed("inventory"):
		show_inventory()
	elif event.is_action_pressed("journal"):
		show_quest_journal()
	elif event.is_action_pressed("heroine_status"):
		show_ero_status()
	elif event.is_action_pressed("world_map"):
		toggle_panel("Mapa da cidade", "")

func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud: hud.show_pause(get_tree().paused)

func toggle_panel(title: String, body: String) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if not hud: return
	if active_panel == title: close_panel()
	else:
		active_panel = title
		if title == "Mapa da cidade": hud.show_world_map()
		else: hud.show_info_panel(title, body)

func close_panel() -> void:
	active_panel = ""
	active_event_id = ""
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud: hud.hide_panel()

func show_heroine_gallery() -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if not hud: return
	if active_panel == "heroine_gallery": close_panel(); return
	active_panel = "heroine_gallery"
	hud.show_heroine_gallery()

func show_ero_status() -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if not hud: return
	if active_panel == "ero_status": close_panel(); return
	active_panel = "ero_status"
	hud.show_ero_status()

func show_inventory() -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if not hud: return
	if active_panel == "inventory": close_panel(); return
	active_panel = "inventory"
	hud.show_inventory()

func show_quest_journal() -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if not hud: return
	if active_panel == "quest_journal": close_panel(); return
	active_panel = "quest_journal"
	hud.show_quest_journal()

func show_shop(shop_id: String) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if not hud: return
	active_panel = "shop"
	hud.show_shop(shop_id)
