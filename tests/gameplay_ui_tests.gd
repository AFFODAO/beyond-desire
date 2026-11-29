extends Node
## Headless integration checks for the main menu and live gameplay panel controls.

const STAGE6_PANEL := preload("res://scripts/ui/stage6_panel.gd")
const DIALOGUE_PANEL := preload("res://scripts/ui/heroine_dialogue_panel.gd")

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	assert(menu.get_node("Center/Panel/Content/NewGameButton").pressed.is_connected(Callable(menu, "_on_new_game_button_pressed")), "Main menu New Game button is connected")
	assert(menu.get_node("Center/Panel/Content/ContinueButton").pressed.is_connected(Callable(menu, "_on_continue_button_pressed")), "Main menu Continue button is connected")
	assert(menu.get_node("Center/Panel/Content/SettingsButton").pressed.is_connected(Callable(menu, "_on_settings_button_pressed")), "Main menu fullscreen control is connected")
	assert(menu.get_node("Center/Panel/Content/GalleryButton").pressed.is_connected(Callable(menu, "_on_gallery_button_pressed")), "Main menu gallery control is connected")
	menu.queue_free()
	await get_tree().process_frame

	GameManager.current_location = "shop"
	GameManager.current_title = "Mercado do Bairro"
	GameManager.minute_of_day = 10 * 60
	GameManager.money = 80
	GameManager.energy = 50
	GameManager.inventory.clear()
	GameManager.completed_quests.clear()
	QuestManager.reset()
	EconomyManager.job_last_day.clear()
	var shop: Control = STAGE6_PANEL.new()
	shop.configure("shop", "market")
	add_child(shop)
	await get_tree().process_frame
	var first_buy := _find_button(shop, "Comprar 1")
	assert(first_buy != null, "Shop item rows expose buy controls")
	first_buy.pressed.emit()
	assert(EconomyManager.quantity("jasmine_tea") == 1 and GameManager.money == 72, "Shop UI purchase updates inventory and balance")
	var sell_toggle := _find_button(shop, "Vender")
	assert(sell_toggle != null, "Shop offers a sell mode")
	sell_toggle.pressed.emit()
	await get_tree().process_frame
	var sell_item := _find_button(shop, "Vender 1")
	assert(sell_item != null, "Owned gift appears in the sell list")
	sell_item.pressed.emit()
	assert(EconomyManager.quantity("jasmine_tea") == 0 and GameManager.money == 76, "Shop UI sale removes the item and credits the balance")
	shop.queue_free()
	await get_tree().process_frame

	GameManager.inventory["jasmine_tea"] = 1
	var heroine: Dictionary = HeroineRegistry.get_character("yuna").duplicate(true)
	var dialogue_data: Dictionary = heroine.get("dialogue_data", {}).duplicate(true)
	dialogue_data["ui_test"] = {"lines":[], "choices":[]}
	heroine["dialogue_data"] = dialogue_data
	var dialogue: Control = DIALOGUE_PANEL.new()
	dialogue.configure(heroine, "ui_test")
	add_child(dialogue)
	await get_tree().process_frame
	var gift_button := _find_button(dialogue, "Oferecer ")
	assert(gift_button != null, "Heroine dialogue offers gifts held in inventory")
	var affection_before := int(RelationshipManager.get_stats("yuna").affection)
	gift_button.pressed.emit()
	assert(EconomyManager.quantity("jasmine_tea") == 0, "Dialogue gift delivery consumes the purchased gift")
	assert(int(RelationshipManager.get_stats("yuna").affection) > affection_before, "Dialogue gift response updates heroine relationship stats")
	assert(not str(dialogue.body_label.text).is_empty(), "Gift delivery displays the heroine-specific response")
	dialogue.queue_free()
	await get_tree().process_frame

	QuestManager.reset()
	var journal: Control = STAGE6_PANEL.new()
	journal.configure("quest_journal")
	add_child(journal)
	await get_tree().process_frame
	var available_quests := QuestManager.journal_quests("available")
	assert(not available_quests.is_empty(), "Quest journal lists an available quest")
	var accepted_quest_id := str(available_quests[0].get("id", ""))
	var accept_button := _find_button(journal, "Aceitar missão")
	assert(accept_button != null, "Quest journal exposes available quest acceptance")
	accept_button.pressed.emit()
	assert(str(QuestManager.states[accepted_quest_id].status) == "active", "Quest journal control accepts an available quest")
	journal.queue_free()
	await get_tree().process_frame

	print("Gameplay UI checks passed: main menu connections, shop buy/sell controls, dialogue gift response, and quest journal acceptance")
	get_tree().quit(0)

func _find_button(root: Node, prefix: String) -> Button:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text.begins_with(prefix):
			return button
	return null
