extends Node
## Headless integration checks. Run with: godot --headless --path . res://tests/quest_economy_test_runner.tscn

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	await get_tree().process_frame
	var quests := get_tree().root.get_node("QuestManager")
	var economy := get_tree().root.get_node("EconomyManager")
	quests.reset()
	GameManager.completed_quests.clear()
	GameManager.story_flags.clear()
	GameManager.heroine_event_flags.clear()
	GameManager.heroine_relationships.clear()
	GameManager.inventory.clear()
	GameManager.unlocked_events.clear()
	GameManager.unlocked_locations.clear()
	GameManager.money = 60
	GameManager.energy = 50
	GameManager.day = 1
	GameManager.minute_of_day = 10 * 60
	GameManager.current_location = "shop"
	GameManager.current_title = "Mercado do Bairro"
	EconomyManager.job_last_day.clear()

	assert(quests.accept_quest("main_city_welcome"), "An available main quest can be accepted")
	quests.track_event("visit_location", {"location_id":"shop", "title":"Mercado do Bairro"})
	assert(GameManager.completed_quests.has("main_city_welcome"), "Location objective completes the main quest")
	assert(GameManager.money == 75 and EconomyManager.quantity("city_map") == 1, "Main quest grants its configured money and quest item")
	assert(GameManager.unlocked_events.has("yuna_tea_conversation"), "Quest reward unlocks its configured event")

	var before_buy := GameManager.money
	var purchase: Dictionary = economy.buy_item("market", "jasmine_tea")
	assert(purchase.get("ok", false), "Shop transaction purchases a stocked gift")
	assert(GameManager.money == before_buy - 8 and EconomyManager.quantity("jasmine_tea") == 1, "Purchase deducts price and adds one item")
	var sale: Dictionary = economy.sell_item("jasmine_tea")
	assert(sale.get("ok", false), "Inventory item can be sold")
	assert(GameManager.money == before_buy - 4 and EconomyManager.quantity("jasmine_tea") == 0, "Sale pays resale price and removes the sold quantity")

	assert(quests.accept_quest("side_first_shift"), "Available side quest can be accepted")
	var before_shift := GameManager.money
	var shift: Dictionary = economy.work_shift("market_shift")
	assert(shift.get("ok", false) and int(shift.get("reward", 0)) == 24 and GameManager.money == before_shift + 36, "Part-time shift and quest reward grant their configured pay")
	assert(GameManager.completed_quests.has("side_first_shift"), "Work event completes the matching side-quest objective")
	assert(not economy.work_shift("market_shift").get("ok", false), "The same shift cannot be repeated on the same day")

	quests.track_event("meet_heroine", {"heroine_id":"yuna"})
	assert(GameManager.completed_quests.has("yuna_intro"), "Meeting a heroine completes her introduction quest")
	assert(quests.accept_quest("yuna_assistance"), "Introduction unlocks the heroine assistance quest")
	var gift_purchase: Dictionary = economy.buy_item("market", "jasmine_tea")
	assert(gift_purchase.get("ok", false), "Player can purchase Yuna's preferred gift")
	var reina_before: Dictionary = RelationshipManager.get_stats("reina").duplicate(true)
	var yuna_before: Dictionary = RelationshipManager.get_stats("yuna").duplicate(true)
	var invalid_recipient: Dictionary = RelationshipManager.give_gift("missing_character", "jasmine_tea")
	assert(not invalid_recipient.get("ok", false) and EconomyManager.quantity("jasmine_tea") == 1, "Invalid recipient does not consume the gift")
	var gift_result: Dictionary = RelationshipManager.give_gift("yuna", "jasmine_tea")
	assert(gift_result.get("ok", false), "Gift can be delivered during heroine dialogue")
	assert(EconomyManager.quantity("jasmine_tea") == 0, "Delivered gift is removed from inventory")
	assert(int(RelationshipManager.get_stats("yuna").affection) > int(yuna_before.affection), "Gift reaction updates the recipient's relationship stats")
	assert(RelationshipManager.get_stats("reina") == reina_before, "Gift reaction does not change another heroine's stats")
	assert(GameManager.completed_quests.has("yuna_assistance"), "Gift objective completes the heroine assistance quest")
	assert(str(gift_result.get("response", "")) != "", "Heroine-specific gift response is returned")
	assert(int(gift_result.changes.get("affection", 0)) > 0 and int(gift_result.changes.get("love", 0)) > 0, "Preferred gift applies Yuna's configured relationship reaction")

	GameManager.inventory["fruit_snack"] = 1
	var consumed: Dictionary = economy.use_item("fruit_snack")
	assert(consumed.get("ok", false) and GameManager.energy == 60, "Consumable updates energy and is removed")

	var save_path := "res://tests/stage6_quest_economy_test.json"
	var save_data: Dictionary = get_tree().root.get_node("SaveManager").build_save_data("res://scenes/world/test_street.tscn", Vector2(80, 90))
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	assert(file != null, "Stage 6 test save can be written")
	file.store_string(JSON.stringify(save_data))
	file.close()
	var reload := FileAccess.open(save_path, FileAccess.READ)
	assert(reload != null, "Stage 6 test save can be reloaded")
	var restored: Dictionary = JSON.parse_string(reload.get_as_text())
	reload.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	GameManager.money = int(restored.money)
	GameManager.energy = int(restored.energy)
	GameManager.inventory = restored.inventory
	GameManager.heroine_relationships = restored.heroine_relationships
	GameManager.completed_quests.assign(restored.completed_quests)
	quests.restore(restored.quest_states, restored.completed_quests)
	EconomyManager.job_last_day = restored.job_last_day
	assert(GameManager.money == int(save_data.money), "Reload preserves the money balance")
	assert(EconomyManager.quantity("city_map") == 1, "Reload preserves inventory quantities")
	assert(GameManager.completed_quests.has("yuna_assistance"), "Reload preserves quest completion")
	assert(str(quests.states.yuna_assistance.status) == "completed", "Reload restores detailed quest status")
	assert(int(RelationshipManager.get_stats("yuna").affection) == int(save_data.heroine_relationships.yuna.affection), "Reload preserves heroine relationship changes")
	assert(int(EconomyManager.job_last_day.get("market_shift", -1)) == 1, "Reload preserves the daily job limit")
	print("Quest and economy checks passed")
	get_tree().quit(0)


