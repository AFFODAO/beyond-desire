extends Area2D
class_name WorldInteractable

@export var prompt := "Interact"
@export var destination_scene := ""
@export var destination_spawn := Vector2.ZERO
@export var action := "info"
@export var title := ""
@export_multiline var description := ""
@export var interaction_radius := 24.0

func _ready() -> void:
	add_to_group("interactables")
	monitoring = false

func interact() -> void:
	if title == "Parque" or title == "Praça da Cidade":
		GameManager.discover_location(title)
	if title == "Caixa" and (GameManager.minute_of_day < 8 * 60 or GameManager.minute_of_day >= 19 * 60):
		GameManager.show_dialogue("Caixa", "A loja está fechada. Voltamos a abrir às 08:00.")
		return
	if title == "Balcão do café" and (GameManager.minute_of_day < 6 * 60 or GameManager.minute_of_day >= 21 * 60):
		GameManager.show_dialogue("Café da Esquina", "O café está fechado. Abrimos às 06:00.")
		return
	if title == "Cardápio" and (GameManager.minute_of_day < 10 * 60 or GameManager.minute_of_day >= 22 * 60):
		GameManager.show_dialogue("Restaurante", "O restaurante está fechado. Voltamos às 10:00.")
		return
	if title == "Parque": QuestManager.track_event("visit_location", {"location_id":"park", "title":title})
	match action:
		"travel":
			if get_tree().current_scene.scene_file_path == GameManager.STREET_SCENE and title != "Rua principal":
				GameManager.return_building_id = ""
				GameManager.return_scene = GameManager.STREET_SCENE
				GameManager.return_position = global_position + Vector2(0, 36)
			GameManager.travel_to(destination_scene, destination_spawn, "", title)
		"sleep":
			GameManager.sleep_until_morning()
		"wait":
			GameManager.advance_time(60)
			GameManager.show_dialogue(title, "Você descansa por uma hora. Agora são %s." % GameManager.clock_text())
		"shop":
			GameManager.show_shop(str(get_meta("shop_id", "market")))
		"job":
			var result := EconomyManager.work_shift(str(get_meta("job_id", "")))
			if bool(result.get("ok", false)):
				GameManager.show_dialogue(str(result.job.get("name", title)), "Shift complete. You earned %d coins. Balance: %d." % [int(result.reward), int(result.balance)])
			else:
				GameManager.show_dialogue(title, str(result.get("message", "This shift is unavailable.")))
		"dialogue":
			GameManager.show_dialogue(title, description)
		"collect":
			GameManager.collect_item(title, description)
		_:
			GameManager.show_dialogue(title, description)
