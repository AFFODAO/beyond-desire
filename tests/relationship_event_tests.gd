extends Node
## Headless development checks. Run the relationship_event_test_runner scene.

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	await get_tree().process_frame
	var game_manager := get_tree().root.get_node("GameManager")
	var manager := get_tree().root.get_node("RelationshipEventManager")
	manager.reset()
	var repeatable := {"id":"test_repeat", "repeatable":true, "event_category":"Dating", "partner_id":"test_partner_001", "partner_display_name":"Cafe Customer", "partner_type":"Recurring adult NPC"}
	var first: Dictionary = manager.record_completed_event("yuna", repeatable)
	var second: Dictionary = manager.record_completed_event("yuna", repeatable)
	assert(not first.is_empty() and not second.is_empty(), "Repeated valid completions each create a record")
	assert(first.event_id != second.event_id, "Each completion has a unique record ID")
	assert(manager.category_count("yuna", "Dating") == 2, "Repeatable category total increments once per completion")
	assert(manager.category_count("reina", "Dating") == 0, "Another heroine remains unchanged")
	assert(manager.partner_summaries("yuna", "test_partner_001").size() == 1, "Partner history groups records by stable partner ID")
	assert(manager.partner_summaries("yuna", "test_partner_001")[0].total == 2, "Partner summary includes both repeated events")
	assert(manager.set_partner_status("test_partner_001", "former"), "Partner status transitions to former")
	var generated_partner: Dictionary = manager.register_unknown_partner("Café Customer")
	assert(generated_partner.partner_id == "stranger_001", "Procedural partners receive stable generated IDs")
	var one_time := {"id":"test_once", "repeatable":false, "event_category":"Special Events"}
	assert(not manager.record_completed_event("yuna", one_time).is_empty(), "Initial one-time completion is recorded")
	assert(manager.record_completed_event("yuna", one_time).is_empty(), "Replayed one-time event is rejected")
	assert(manager.category_count("yuna", "Special Events") == 1, "One-time replay does not duplicate category totals")
	var event_manager := get_tree().root.get_node("EventManager")
	assert(str(event_manager.events.yuna_tea_conversation.title) == "Ch" + String.chr(0x00e1) + " depois do expediente", "Loaded event text is repaired before it reaches story presentation")
	event_manager.events["test_integration_repeat"] = {"id":"test_integration_repeat", "heroine_id":"yuna", "repeatable":true, "event_category":"Dating", "partner_id":"test_partner_001", "partner_display_name":"Cafe Customer", "partner_type":"Recurring adult NPC"}
	var integration_before: int = manager.records.size()
	var integration_one: Dictionary = event_manager.resolve_choice("yuna", "test_integration_repeat", {"response":"Test event completed."})
	assert(manager.records.size() == integration_before + 1, "Each valid repeatable completion creates exactly one record")
	var integration_two: Dictionary = event_manager.resolve_choice("yuna", "test_integration_repeat", {"response":"Repeat test event completed."})
	assert(manager.records.size() == integration_before + 2, "A second allowed occurrence creates exactly one additional record")
	assert(integration_one.get("completed", false) and integration_two.get("completed", false), "Event completion system records repeatable events")
	assert(manager.category_count("yuna", "Dating") == 4, "Integrated completions update the configured category counter")
	assert(manager.partner_summaries("yuna", "test_partner_001")[0].total == 4, "Integrated completion updates the selected partner")
	assert(manager.category_count("reina", "Dating") == 0, "Integrated event leaves another heroine unchanged")
	event_manager.events["test_integration_once"] = {"id":"test_integration_once", "heroine_id":"yuna", "repeatable":false, "event_category":"Special Events"}
	var once_result: Dictionary = event_manager.resolve_choice("yuna", "test_integration_once", {"response":"One-time test event completed.", "action_id":"date"})
	var replay_result: Dictionary = event_manager.resolve_choice("yuna", "test_integration_once", {"response":"Replay."})
	assert(once_result.get("completed", false) and not replay_result.get("ok", false), "Event system rejects replay of a one-time completion")
	assert(game_manager.unlocked_gallery_entries.has("cg_test_integration_once"), "Completing a story event unlocks its CG gallery entry")
	assert(game_manager.completed_events.count("test_integration_once") == 1, "A gallery unlock is tied to one event completion")
	game_manager.completed_events.erase("test_integration_once")
	var record_guard_result: Dictionary = event_manager.resolve_choice("yuna", "test_integration_once", {"response":"Record guard."})
	assert(not record_guard_result.get("ok", false), "An existing event record blocks replay side effects even if the completion flag is missing")
	game_manager.completed_events.append("test_integration_once")
	var one_time_records: Array = manager.get_records("yuna").filter(func(record: Dictionary) -> bool: return str(record.source_event_id) == "test_integration_once")
	assert(one_time_records.size() == 1 and str(one_time_records[0].relationship_action) == "date", "Event record keeps the selected relationship action metadata")
	assert(manager.category_count("yuna", "Special Events") == 2, "One-time integration replay does not change totals")
	event_manager.events["test_integration_cancel"] = {"id":"test_integration_cancel", "heroine_id":"yuna", "repeatable":true, "event_category":"Romance"}
	var before_cancel: int = manager.records.size()
	var cancelled: Dictionary = event_manager.resolve_choice("yuna", "test_integration_cancel", {"complete_event":false, "response":"Event cancelled."})
	assert(cancelled.get("ok", false) and not cancelled.get("completed", true), "Cancelled event remains incomplete")
	assert(manager.records.size() == before_cancel, "Cancelled event does not enter history")
	var save_payload: Dictionary = get_tree().root.get_node("SaveManager").build_save_data("res://scenes/world/test_street.tscn", Vector2(80, 90))
	var test_save_path := "res://tests/relationship_event_test_save.json"
	var save_file := FileAccess.open(test_save_path, FileAccess.WRITE)
	assert(save_file != null, "Temporary test save can be written")
	save_file.store_string(JSON.stringify(save_payload))
	save_file.close()
	var reload_file := FileAccess.open(test_save_path, FileAccess.READ)
	assert(reload_file != null, "Temporary test save can be read after reload")
	var parsed: Dictionary = JSON.parse_string(reload_file.get_as_text())
	reload_file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	manager.restore(parsed.relationship_event_records, int(parsed.relationship_event_next_id), parsed.relationship_partner_catalog, parsed.relationship_event_categories)
	assert(manager.records.size() == 6, "Save/load record round-trip restores the full history")
	assert(manager.category_count("yuna", "Dating") == 4, "Reload preserves category totals")
	assert(manager.partner_summaries("yuna", "test_partner_001")[0].total == 4, "Reload preserves per-partner totals")
	assert(manager.records[0].partner_id == "test_partner_001", "Round-trip preserves stable partner IDs")
	assert(manager.partner_catalog["test_partner_001"].status == "former", "Round-trip preserves partner transitions")
	assert(manager.partner_catalog.has(generated_partner.partner_id), "Reload restores generated partner identity metadata")
	assert(parsed.unlocked_gallery_entries.has("cg_test_integration_once"), "Save/load preserves the event gallery unlock")
	assert(manager.register_unknown_partner("Café Customer", generated_partner.partner_id).partner_id == generated_partner.partner_id, "Reusing a generated partner ID keeps it stable")
	event_manager.events["test_legacy"] = {"id":"test_legacy", "heroine_id":"akira", "event_category":"Romance", "repeatable":false}
	assert(manager.migrate_legacy_completed(["test_legacy"]), "Old-save completed event migrates into history")
	assert(not manager.migrate_legacy_completed(["test_legacy"]), "Legacy migration is idempotent")
	for category_index in range(manager.categories.size()):
		var category: String = manager.categories[category_index]
		var category_event := {"id":"test_category_%d" % category_index, "repeatable":false, "event_category":category}
		var category_partner := {"partner_id":"test_category_partner_%d" % category_index, "partner_display_name":"Development Partner", "partner_type":"Unknown adult NPC"}
		assert(not manager.record_completed_event("akira", category_event, category_partner).is_empty(), "A non-graphic event record is accepted for category " + category)
		var expected_category_count := 2 if category == "Romance" else 1
		assert(manager.category_count("akira", category) == expected_category_count, "Category total is calculated for " + category)
	var hud: CanvasLayer = load("res://scenes/ui/game_hud.tscn").instantiate() as CanvasLayer
	get_tree().root.add_child(hud)
	await get_tree().process_frame
	game_manager.current_location = "cafe"
	game_manager.minute_of_day = 600
	game_manager.story_flags["met_yuna"] = true
	game_manager.story_flags["yuna_shared_tea"] = true
	game_manager.unlocked_events.append("yuna_tea_conversation")
	var world_npc: CityNPC = load("res://scripts/characters/npc.gd").new() as CityNPC
	world_npc.heroine_id = "yuna"
	world_npc.interact()
	await get_tree().process_frame
	world_npc.free()
	var presentation: Variant = hud.get("heroine_dialogue")
	assert(presentation.event_id == "yuna_tea_conversation", "World heroine interaction starts the available story event")
	assert(presentation.portrait_view.texture == load("res://assets/heroines/yuna.jpg"), "Event scene displays the supplied non-pixel heroine portrait")
	for _line in range(4): presentation._advance()
	assert(presentation.choice_box.get_child_count() > 0, "Event dialogue progresses from lines to choices")
	var event_choice: Dictionary = event_manager.events.yuna_tea_conversation.choices[0]
	presentation._choose(event_choice)
	assert(game_manager.completed_events.has("yuna_tea_conversation"), "Completing the scene updates its completion flag")
	assert(game_manager.unlocked_gallery_entries.has("cg_yuna_tea_conversation"), "Completing the scene unlocks its gallery illustration")
	assert(manager.get_records("yuna").filter(func(record: Dictionary) -> bool: return str(record.source_event_id) == "yuna_tea_conversation").size() == 1, "Story completion creates one matching event record")
	var duplicate_completion: Dictionary = event_manager.resolve_choice("yuna", "yuna_tea_conversation", event_choice)
	assert(not duplicate_completion.get("ok", false), "Replaying a gallery scene cannot create a duplicate event record")
	var post_event_save: Dictionary = get_tree().root.get_node("SaveManager").build_save_data("res://scenes/world/test_street.tscn", Vector2(80, 90))
	assert(post_event_save.unlocked_gallery_entries.has("cg_yuna_tea_conversation"), "Save data retains the completed CG unlock")
	assert(post_event_save.relationship_event_records.size() == manager.records.size(), "Save data contains the completed story record")
	var gallery_save_path := "res://tests/stage7_gallery_test.json"
	var gallery_save_file := FileAccess.open(gallery_save_path, FileAccess.WRITE)
	assert(gallery_save_file != null, "Gallery progress test save can be written")
	gallery_save_file.store_string(JSON.stringify(post_event_save))
	gallery_save_file.close()
	var gallery_reload_file := FileAccess.open(gallery_save_path, FileAccess.READ)
	var gallery_reload: Dictionary = JSON.parse_string(gallery_reload_file.get_as_text())
	gallery_reload_file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gallery_save_path))
	game_manager.unlocked_gallery_entries.assign(gallery_reload.unlocked_gallery_entries)
	assert(game_manager.unlocked_gallery_entries.has("cg_yuna_tea_conversation"), "Load restores the completed CG gallery state")
	presentation._return_to_exploration()
	await get_tree().create_timer(0.35).timeout
	assert(hud.get("heroine_dialogue") == null and game_manager.active_panel == "", "Event fade returns control to pixel-art exploration")
	var before_menu := JSON.stringify(manager.records)
	var panel: Control = load("res://scripts/ui/ero_status_panel.gd").new() as Control
	get_tree().root.add_child(panel)
	await get_tree().process_frame
	panel.call("_select_heroine", panel.get("heroine_ids").find("yuna"))
	for tab_index in range(6): panel.call("_select_tab", tab_index)
	await get_tree().process_frame
	assert(JSON.stringify(manager.records) == before_menu, "Opening and browsing every status tab never mutates event history")
	panel.queue_free()
	hud.queue_free()
	await get_tree().process_frame
	print("Relationship event checks passed")
	get_tree().quit(0)
