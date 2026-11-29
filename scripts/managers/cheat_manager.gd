extends CanvasLayer
## The normal slot stays authoritative. Development sessions branch from a snapshot.
var active := false
var persistent := false
var gallery_masks: Dictionary = {}
var stages: Dictionary = {}
var paid_quests: Dictionary = {}
var place_grants: Dictionary = {}
var baseline: Dictionary = {}
var _latest: Dictionary = {}
var _checkpoint: Dictionary = {}
var _source_hash := ""
var _pending_write := false
var last_error := ""
var panel: Control
var _previous_panel := ""
var _was_paused := false
var _hud_mode := Node.PROCESS_MODE_ALWAYS
var _previous_focus: WeakRef
var _destinations: Dictionary = {}

func enabled() -> bool:
	return activation_allowed(OS.is_debug_build(), ProjectSettings.get_setting("developer/enable_in_release", false), OS.get_cmdline_user_args())

static func activation_allowed(debug_build: bool, release_opt_in: bool, arguments: PackedStringArray) -> bool:
	return debug_build or release_opt_in or "--developer" in arguments

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 96
	set_process_input(enabled())
	if enabled() and not InputMap.has_action("developer_cheats"):
		InputMap.add_action("developer_cheats")
		var shortcut := InputEventKey.new()
		shortcut.keycode = KEY_F9
		InputMap.action_add_event("developer_cheats", shortcut)

func _input(event: InputEvent) -> void:
	if not enabled(): return
	if event.is_action_pressed("developer_cheats"):
		get_viewport().set_input_as_handled()
		toggle_panel()
	elif is_instance_valid(panel) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not panel.cancel_confirmation(): close_panel()

func toggle_panel() -> void:
	if not enabled(): return
	if is_instance_valid(panel):
		close_panel()
		return
	var hud := get_tree().get_first_node_in_group("game_hud") as CanvasLayer
	if not hud:
		var scene := get_tree().current_scene
		if not scene or scene.scene_file_path != "res://scenes/ui/main_menu.tscn": return
		if SaveManager.has_save:
			GameManager.continue_game(true,true)
			if not SaveManager.last_load_error.is_empty(): return
		else:
			GameManager.start_new_game()
		await get_tree().scene_changed
		hud = get_tree().get_first_node_in_group("game_hud") as CanvasLayer
		if not hud: return
	_previous_panel = GameManager.active_panel
	_was_paused = get_tree().paused
	_hud_mode = hud.process_mode
	var focus := get_viewport().gui_get_focus_owner()
	_previous_focus = weakref(focus) if focus else null
	hud.process_mode = Node.PROCESS_MODE_DISABLED
	hud.hide()
	GameManager.active_panel = "cheats"
	get_tree().paused = true
	panel = load("res://scenes/ui/cheat_panel.tscn").instantiate()
	add_child(panel)

func close_panel(to_game := false) -> void:
	if not is_instance_valid(panel): return
	panel.hide()
	panel.queue_free()
	panel = null
	var hud = get_tree().get_first_node_in_group("game_hud")
	get_tree().paused = _was_paused and not to_game
	GameManager.active_panel = _previous_panel
	if hud:
		hud.show()
		hud.process_mode = _hud_mode
		if to_game:
			GameManager.close_panel()
			hud.show_pause(false)
		else:
			hud.refresh_open_panel()
	if not to_game and _previous_focus and is_instance_valid(_previous_focus.get_ref()):
		var focus: Control = _previous_focus.get_ref()
		if focus.is_visible_in_tree() and not focus.is_queued_for_deletion(): focus.grab_focus()

func _snapshot() -> Dictionary:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player or not get_tree().current_scene: return {}
	return SaveManager.build_save_data(get_tree().current_scene.scene_file_path, player.global_position).duplicate(true)

func begin() -> bool:
	if not enabled(): return false
	if active: return true
	baseline = _snapshot()
	if baseline.is_empty(): return false
	_source_hash = _normal_hash()
	_latest = baseline.duplicate(true)
	active = true
	return true

func _normal_hash() -> String:
	return FileAccess.get_sha256(SaveManager.save_path) if FileAccess.file_exists(SaveManager.save_path) else "new"

func _path() -> String:
	return SaveManager.save_path + ".developer.json"

func _document() -> Dictionary:
	return {"format":1, "source":_source_hash, "baseline":baseline, "game":_latest, "gallery":gallery_masks, "stages":stages, "paid_quests":paid_quests, "places":place_grants}

func capture_save(snapshot: Dictionary) -> void:
	_latest = snapshot.duplicate(true)
	if persistent and not _pending_write:
		_pending_write = true
		_flush_deferred.call_deferred()

func _flush_deferred() -> void:
	if _pending_write and persistent and active:
		_write_document()
	_pending_write = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _flush_deferred()

func _write_document() -> bool:
	var path := _path()
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file: return _fail("Não foi possível criar a cópia de teste.")
	file.store_string(JSON.stringify(_document()))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK: return _fail("Falha ao gravar a cópia de teste.")
	# Keep the previous valid generation until the replacement has been installed.
	if FileAccess.file_exists(path):
		if _read_document(path, _source_hash).is_empty():
			if DirAccess.remove_absolute(path) != OK: return _fail("Não foi possível substituir a cópia inválida.")
		else:
			if FileAccess.file_exists(path + ".bak") and DirAccess.remove_absolute(path + ".bak") != OK:
				return _fail("Não foi possível atualizar o backup.")
			if DirAccess.rename_absolute(path, path + ".bak") != OK:
				return _fail("Não foi possível preservar o backup.")
	if DirAccess.rename_absolute(temp, path) != OK: return _fail("Falha ao instalar a cópia de teste.")
	last_error = ""
	return true

func _fail(message: String) -> bool:
	last_error = message
	push_warning(message)
	return false

func _disk_document() -> Dictionary:
	if not FileAccess.file_exists(_path()) and not FileAccess.file_exists(_path()+".bak"): return {}
	var fingerprint := _normal_hash()
	for path in [_path(), _path()+".bak"]:
		var doc := _read_document(path,fingerprint)
		if not doc.is_empty(): return doc
	return {}

func _read_document(path: String, fingerprint: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file: return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK: return {}
	var doc: Variant = json.data
	if not doc is Dictionary or doc.get("format") != 1 or doc.get("source") != fingerprint: return {}
	if not doc.get("places",{}) is Dictionary: return {}
	for key in ["gallery","stages","paid_quests"]:
		if not doc.get(key) is Dictionary: return {}
	return doc if _valid_snapshot(doc.get("game")) and _valid_snapshot(doc.get("baseline")) else {}

func _valid_snapshot(value: Variant) -> bool:
	if not value is Dictionary or value.get("scene","") not in [GameManager.HOUSE_SCENE, GameManager.INTERIOR_SCENE, GameManager.STREET_SCENE]: return false
	for key in ["heroine_relationships","heroine_event_flags","inventory","quest_states","story_flags","job_last_day","relationship_partner_catalog"]:
		if not value.get(key) is Dictionary: return false
	for key in ["discovered","completed_quests","completed_events","unlocked_events","unlocked_gallery_entries","unlocked_locations","relationship_event_records","dialogue_history","relationship_event_categories"]:
		if not value.get(key) is Array: return false
	return true

func _adopt(doc: Dictionary) -> void:
	active = true
	baseline = doc.baseline.duplicate(true)
	_latest = doc.game.duplicate(true)
	_source_hash = doc.source
	gallery_masks = doc.gallery.duplicate(true)
	stages = doc.stages.duplicate(true)
	paid_quests = doc.paid_quests.duplicate(true)
	place_grants = doc.get("places",{}).duplicate(true)

func load_session() -> Dictionary:
	if not enabled(): return {}
	if not active:
		var doc := _disk_document()
		if doc.is_empty(): return {}
		_adopt(doc)
		persistent = true
	return _latest.duplicate(true)

func save_changes() -> bool:
	if not begin(): return false
	_latest = _snapshot()
	_checkpoint = _document().duplicate(true)
	_pending_write = false
	return _write_document() if persistent else true

func set_persistence(value: bool) -> bool:
	if not begin(): return false
	if value:
		persistent = true
		if save_changes(): return true
		persistent = false
		return false
	if not _remove_documents(): return false
	persistent = false
	_pending_write = false
	return true

func _remove_documents() -> bool:
	for suffix in [".tmp", ".bak", ""]:
		var path: String = _path() + suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return _fail("Não foi possível remover o arquivo de desenvolvimento.")
	return true

func reload_changes() -> bool:
	if not active:
		if not SaveManager.has_save: return false
		close_panel(true)
		GameManager.continue_game()
		return SaveManager.last_load_error.is_empty()
	if persistent: _flush_deferred()
	var doc := _disk_document() if persistent else _checkpoint
	if doc.is_empty():
		if persistent: return _fail("Não há uma cópia válida nem um backup compatível.")
		doc = {"source":_source_hash,"game":baseline,"baseline":baseline,"stages":{},"gallery":{},"paid_quests":{}}
	_adopt(doc)
	close_panel(true)
	GameManager.restore_game_state(_latest.duplicate(true), true)
	return true

func leave_session() -> void:
	active = false
	persistent = false
	_pending_write = false
	baseline = {}
	_latest = {}
	_checkpoint = {}
	gallery_masks = {}
	stages = {}
	paid_quests = {}
	place_grants = {}
	_source_hash = ""
	last_error = ""

func clear_overrides() -> bool:
	if not active or not _remove_documents(): return false
	var original := baseline.duplicate(true)
	var primary_changed := _normal_hash() != _source_hash
	close_panel(true)
	leave_session()
	if primary_changed:
		var newer := SaveManager.load_game(false)
		if not newer.is_empty(): original = newer
	SaveManager.preserve_slot_on_arrival = true
	GameManager.restore_game_state(original, true)
	return true

func set_stat(heroine: String, key: String, value: int) -> void:
	if not HeroineRegistry.characters.has(heroine) or key not in RelationshipManager.STAT_KEYS or not begin(): return
	var before: int = RelationshipManager.get_stats(heroine)[key]
	RelationshipManager.apply_deltas(heroine, {key:clampi(value,0,100)-before}, "desenvolvimento")

func set_stats(heroines: Array, value: int) -> void:
	if not begin(): return
	for heroine in heroines:
		var stats := RelationshipManager.get_stats(heroine)
		if stats.is_empty(): continue
		var deltas := {}
		for key in RelationshipManager.STAT_KEYS: deltas[key] = clampi(value,0,100)-int(stats[key])
		RelationshipManager.apply_deltas(heroine, deltas, "desenvolvimento")

func restore_stats(heroine: String) -> void:
	if not active or not HeroineRegistry.characters.has(heroine): return
	var initial: Dictionary = HeroineRegistry.get_character(heroine).get("relationship_variables", {})
	var original: Dictionary = baseline.heroine_relationships.get(heroine, initial)
	var current := RelationshipManager.get_stats(heroine)
	var deltas := {}
	for key in RelationshipManager.STAT_KEYS: deltas[key] = int(original.get(key, initial.get(key,0))) - int(current[key])
	RelationshipManager.apply_deltas(heroine, deltas, "restaurar")

func gallery_access(id: String, earned: bool) -> bool:
	return bool(gallery_masks.get(id, earned)) if active else earned

func gallery_entries() -> Array[Dictionary]:
	return load("res://scripts/ui/cg_gallery.gd").catalog()

func set_gallery(ids: Array, access: int) -> void:
	if not begin(): return
	for entry in gallery_entries():
		if entry.id not in ids: continue
		if access < 0: gallery_masks.erase(entry.id)
		else: gallery_masks[entry.id] = access > 0
	GameManager.save_progress()

func set_stage(heroine: String, rank: int) -> void:
	if not HeroineRegistry.characters.has(heroine) or not begin(): return
	if rank < 0: stages.erase(heroine)
	else: stages[heroine] = clampi(rank, 0, RelationshipManager.STAGES.size()-1)
	GameManager.save_progress()

func set_money(value: int) -> void:
	if not begin(): return
	GameManager.money = maxi(value,0)
	EconomyManager.balance_changed.emit(GameManager.money)
	GameManager.save_progress()

func set_quantity(id: String, value: int) -> void:
	if not EconomyManager.items.has(id) or not begin(): return
	var delta := maxi(value,0) - EconomyManager.quantity(id)
	if delta > 0: EconomyManager.add_item(id,delta,"development")
	elif delta < 0: EconomyManager.remove_item(id,-delta)
	GameManager.save_progress()

func restore_energy() -> void:
	if begin():
		GameManager.energy = 100
		GameManager.save_progress()

func story_keys() -> Array:
	var keys := {}
	for key in GameManager.story_flags: keys[key] = true
	for id in HeroineRegistry.characters:
		keys["met_" + str(id)] = true
		_collect_flags(HeroineRegistry.get_character(id), keys)
	for event in EventManager.events.values(): _collect_flags(event, keys)
	for quest in QuestManager.definitions.values(): _collect_flags(quest, keys)
	var result := keys.keys()
	result.sort()
	return result

func _collect_flags(data: Variant, keys: Dictionary) -> void:
	if data is Array:
		for entry in data: _collect_flags(entry,keys)
	elif data is Dictionary:
		for key in data:
			var value: Variant = data[key]
			if key in ["flag","set_flag","requires_flag","unless_flag","completion_flag"] and value is String and not value.is_empty():
				keys[value] = true
			elif key in ["required_flags","completion_flags"] and value is Array:
				for flag in value: keys[str(flag)] = true
			else: _collect_flags(value,keys)

func set_story_flag(flag: String, value: bool) -> String:
	if flag not in story_keys() or not begin(): return "Marcador indisponível."
	if not value:
		for id in QuestManager.definitions:
			var quest: Dictionary = QuestManager.definitions[id]
			if QuestManager.states[id].status not in ["active","completed"]: continue
			if flag in quest.get("required_flags", []) or flag in quest.get("completion_conditions", {}).get("required_flags", []):
				return "Redefina primeiro a missão dependente %s." % quest.title
	GameManager.story_flags[flag] = value
	GameManager.save_progress()
	return "Marcador atualizado."

func destinations() -> Dictionary:
	if not _destinations.is_empty(): return _destinations
	var street: Node = load(GameManager.STREET_SCENE).instantiate()
	var interior: Node = load(GameManager.INTERIOR_SCENE).instantiate()
	var house: Node = load(GameManager.HOUSE_SCENE).instantiate()
	for building in street.get_node("YSortedActors").get_children():
		if not building is PixelBuildingInstance: continue
		var door: DoorController = building.get_node("EntranceTrigger")
		var outside: Marker2D = door.get_node("ExteriorReturnPosition")
		var room: Node = house if door.destination_scene == GameManager.HOUSE_SCENE else interior
		var exit_door: DoorController = room.get_node("RoomExit")
		var arrival: Marker2D = exit_door.get_node("Arrival")
		_destinations[building.building_id] = {"title":building.display_name, "scene":door.destination_scene, "spawn":exit_door.transform * arrival.position, "outside":building.transform * door.transform * outside.position, "building":building.building_id}
	var markers := street.get_node("TravelMarkers")
	for pair in [["street","Street","Rua principal"],["square","Square","Praça da Cidade"],["park","Park","Parque"]]:
		var marker: Marker2D = markers.get_node(pair[1])
		_destinations[pair[0]] = {"title":pair[2],"scene":GameManager.STREET_SCENE,"spawn":marker.position}
	_destinations["beach"] = {"title":"Praia","scene":GameManager.INTERIOR_SCENE,"spawn":interior.get_node("BeachArrival").position,"outside":markers.get_node("BeachGate").position}
	house.free()
	interior.free()
	street.free()
	return _destinations

func unlock_place(id: String) -> void:
	var place: Dictionary = destinations().get(id,{})
	if place.is_empty() or not begin(): return
	var location_id: String = {"market":"shop","protagonist_house":"house","arcade":"entertainment"}.get(id,id)
	if id.ends_with("_house") and HeroineRegistry.characters.has(id.trim_suffix("_house")):
		location_id = "heroine_" + id.trim_suffix("_house")
	place_grants[location_id] = true
	if not GameManager.unlocked_locations.has(location_id): GameManager.unlocked_locations.append(location_id)
	GameManager.discover_destination(place.title)
	GameManager.save_progress()

func teleport(id: String) -> bool:
	var place: Dictionary = destinations().get(id,{})
	if place.is_empty() or not begin(): return false
	close_panel(true)
	GameManager.arriving_at_building = ""
	GameManager.door_facing = Vector2.DOWN
	var is_street: bool = place.scene == GameManager.STREET_SCENE
	if not GameManager.travel_to(place.scene, place.spawn, "street" if is_street else "", "Rua principal" if is_street else place.title, true):
		GameManager.door_facing = Vector2.ZERO
		return false
	GameManager.return_scene = GameManager.STREET_SCENE
	GameManager.return_building_id = place.get("building","")
	GameManager.return_position = place.get("outside",place.spawn)
	if is_street: GameManager.discover_location(place.title)
	return true

func rescue() -> bool:
	if GameManager.current_location == "street": return teleport("street")
	if GameManager.current_location == "beach": return teleport("beach")
	if GameManager.current_location == "house": return teleport("protagonist_house")
	for id in destinations():
		if destinations()[id].title == GameManager.current_title: return teleport(id)
	return teleport("protagonist_house")

func advance(minutes: int) -> void:
	if begin(): GameManager.advance_time(maxi(0,minutes))

func set_time(hour: int) -> void:
	if not begin(): return
	GameManager.minute_of_day = clampi(hour,0,23)*60
	GameManager.clock_changed.emit()
	GameManager.save_progress()

func test_event_available(event: Dictionary) -> bool:
	if not EventManager.is_available(event): return false
	var schedule := HeroineRegistry.get_schedule_entry(str(event.heroine_id),GameManager.minute_of_day)
	var places: Array = event.get("required_npc_place_ids",[])
	return places.is_empty() or schedule.get("place_id","") in places

func test_event(id: String, preview: bool) -> bool:
	var event: Dictionary = EventManager.events.get(id,{})
	var hud = get_tree().get_first_node_in_group("game_hud")
	if not hud or event.is_empty() or not enabled(): return false
	if not preview and (not test_event_available(event) or not begin()): return false
	close_panel(true)
	if preview:
		GameManager.active_panel = "event_preview"
		hud.show_character_event(HeroineRegistry.get_character(event.heroine_id), event, true)
	else:
		EventManager.start_event(event)
	return true
