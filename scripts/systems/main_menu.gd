extends Control

@onready var continue_button: Button = $Center/Panel/Content/ContinueButton
@onready var settings_label: Label = $Center/Panel/Content/SettingsLabel

func _ready() -> void:
	$Center/Panel/Content/NewGameButton.grab_focus()
	continue_button.disabled = not SaveManager.has_save
	var gallery_button := $Center/Panel/Content/GalleryButton as Button
	gallery_button.pressed.connect(_on_gallery_button_pressed)

func _on_new_game_button_pressed() -> void:
	GameManager.start_new_game()

func _on_continue_button_pressed() -> void:
	GameManager.continue_game()

func _on_settings_button_pressed() -> void:
	var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
	settings_label.text = "Configurações · Tela cheia: %s" % ("ativada" if not fullscreen else "desativada")

func _on_exit_button_pressed() -> void:
	get_tree().quit()

func _on_gallery_button_pressed() -> void:
	if SaveManager.has_save:
		GameManager.continue_game(false,true)
	var gallery := preload("res://scripts/ui/cg_gallery.gd").new()
	gallery.configure(true)
	$Center.hide()
	add_child(gallery)
