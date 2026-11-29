extends Node
## Exercises the production JSON save/load path without touching user:// saves.

const TEST_SAVE_PATH := "res://tests/.phase7_persistence_test.json"

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	await get_tree().process_frame
	var original_save_path: String = SaveManager.save_path
	var original_has_save: bool = SaveManager.has_save
	var original_next_scene: String = SaveManager.next_scene
	var original_next_spawn: Vector2 = SaveManager.next_spawn
	SaveManager.save_path = TEST_SAVE_PATH

	GameManager.day = 4
	GameManager.minute_of_day = 19 * 60 + 25
	GameManager.current_location = "cafe"
	GameManager.current_title = "CafÃ© da Esquina"
	GameManager.return_scene = "res://scenes/world/test_street.tscn"
	GameManager.return_position = Vector2(412, 267)
	GameManager.discovered = ["Casa do protagonista", "Rua principal", "CafÃ© da Esquina"]
	GameManager.money = 143
	GameManager.energy = 65
	GameManager.inventory = {"jasmine_tea":2, "city_map":1}
	GameManager.story_flags = {"met_yuna":true, "yuna_shared_tea":true}
	GameManager.heroine_event_flags = {"yuna":{"friendship_established":true}}
	GameManager.completed_events = ["yuna_tea_conversation"]
	GameManager.unlocked_events = ["yuna_tea_conversation"]
	GameManager.unlocked_locations = ["park"]
	GameManager.unlocked_gallery_entries = ["cg_yuna_tea_conversation"]
	GameManager.dialogue_history = [{"day":4,"time":"19:25","speaker":"Yuna","text":"Thank you for the tea."}]
	GameManager.completed_quests.clear()
	GameManager.heroine_relationships.clear()
	QuestManager.reset()
	EconomyManager.job_last_day = {"market_shift":4}
	RelationshipEventManager.reset()
	RelationshipManager.apply_deltas("yuna", {"love":8,"affection":13,"trust":11})
	assert(QuestManager.accept_quest("main_city_welcome"), "Playthrough accepts the starting quest")
	QuestManager.track_event("visit_location", {"location_id":"shop","title":"Mercado do Bairro"})
	assert(GameManager.completed_quests.has("main_city_welcome"), "Playthrough completes the location objective")
	var event: Dictionary = EventManager.events.get("yuna_tea_conversation", {})
	assert(not event.is_empty(), "The completed story event exists in the event catalog")
	var record := RelationshipEventManager.record_completed_event("yuna", event)
	assert(not record.is_empty(), "The playthrough event enters relationship history")
	GameManager.completed_events = ["yuna_tea_conversation"]
	GameManager.unlocked_gallery_entries = ["cg_yuna_tea_conversation"]

	SaveManager.save_game("res://scenes/world/interior.tscn", Vector2(444, 222))
	assert(FileAccess.file_exists(TEST_SAVE_PATH), "Production save code writes the isolated test slot")

	GameManager.day = 1
	GameManager.minute_of_day = 480
	GameManager.current_location = "house"
	GameManager.current_title = "Casa do protagonista"
	GameManager.discovered.clear()
	GameManager.money = 0
	GameManager.energy = 1
	GameManager.inventory.clear()
	GameManager.story_flags.clear()
	GameManager.heroine_event_flags.clear()
	GameManager.heroine_relationships.clear()
	GameManager.completed_quests.clear()
	GameManager.completed_events.clear()
	GameManager.unlocked_events.clear()
	GameManager.unlocked_locations.clear()
	GameManager.unlocked_gallery_entries.clear()
	GameManager.dialogue_history.clear()
	QuestManager.reset()
	EconomyManager.job_last_day.clear()
	RelationshipEventManager.reset()
	GameManager.continue_game(false)

	assert(GameManager.day == 4 and GameManager.minute_of_day == 19 * 60 + 25, "Load restores the game clock")
	assert(GameManager.current_location == "cafe" and GameManager.current_title == "CafÃ© da Esquina", "Load restores location context")
	assert(SaveManager.next_scene == "res://scenes/world/interior.tscn" and SaveManager.next_spawn == Vector2(444, 222), "Load restores the scene and player spawn")
	assert(GameManager.money == 158 and GameManager.energy == 65, "Load restores economy and energy including the quest reward")
	assert(EconomyManager.quantity("jasmine_tea") == 2 and EconomyManager.quantity("city_map") == 2, "Load restores item quantities including the quest reward")
	assert(GameManager.completed_quests.has("main_city_welcome") and str(QuestManager.states.main_city_welcome.status) == "completed", "Load restores quest objectives and completion")
	assert(int(RelationshipManager.get_stats("yuna").affection) == 13 and int(RelationshipManager.get_stats("yuna").trust) == 11, "Load restores relationship statistics")
	assert(GameManager.story_flags.get("yuna_shared_tea", false), "Load restores story flags")
	assert(GameManager.heroine_event_flags.yuna.friendship_established, "Load restores heroine event flags")
	assert(GameManager.unlocked_gallery_entries.has("cg_yuna_tea_conversation"), "Load restores gallery unlocks")
	assert(GameManager.dialogue_history.size() == 2, "Load restores the dialogue lines recorded during the playthrough")
	assert(RelationshipEventManager.get_records("yuna").size() == 1, "Load restores event history records")
	assert(RelationshipEventManager.get_records("yuna")[0].source_event_id == "yuna_tea_conversation", "Event history retains its source event")
	assert(int(EconomyManager.job_last_day.get("market_shift", -1)) == 4, "Load restores part-time job limits")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	SaveManager.save_path = original_save_path
	SaveManager.has_save = original_has_save
	SaveManager.next_scene = original_next_scene
	SaveManager.next_spawn = original_next_spawn
	print("Gameplay persistence checks passed: JSON save/load restored scene, economy, inventory, quests, relationships, event records, gallery, dialogue and job state")
	get_tree().quit(0)
