extends CanvasLayer

const WORLD_MAP_SCRIPT := preload("res://scripts/ui/world_map.gd")
const HEROINE_DIALOGUE_SCRIPT := preload("res://scripts/ui/heroine_dialogue_panel.gd")
const VISUAL_NOVEL_EVENT_SCENE := preload("res://scenes/events/visual_novel_event.tscn")
var panel: PanelContainer
var pause_layer: Control
var map_view: Control
var heroine_dialogue: Control
var ero_status: Control
var stage6_view: Control
var cg_gallery: Control
@onready var prompt: Label = $Prompt
@onready var status: Label = $Status

func _ready() -> void:
	add_to_group("game_hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.clock_changed.connect(_update_status)
	_update_status()

func _update_status() -> void:
	if is_instance_valid(status):
		status.text = "Dia %d  ·  %s  ·  %s" % [GameManager.day, GameManager.clock_text(), GameManager.time_period()]

func set_interaction_prompt(value: String) -> void:
	prompt.text = value

func show_info_panel(title: String, body: String) -> void:
	_clear_heroine_dialogue()
	_clear_ero_status()
	_clear_stage6_view()
	_clear_cg_gallery()
	if map_view:
		map_view.queue_free()
		map_view = null
	if panel:
		panel.queue_free()
	panel = PanelContainer.new()
	panel.anchor_left = 0.12
	panel.anchor_right = 0.88
	panel.anchor_top = 0.18
	panel.anchor_bottom = 0.82
	var box := VBoxContainer.new()
	var heading := Label.new()
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var description := Label.new()
	description.text = body
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	box.add_child(scroll)
	scroll.add_child(description)
	description.resized.connect(scroll.queue_sort, CONNECT_DEFERRED)
	var close := Button.new()
	close.text = "Fechar"
	close.pressed.connect(GameManager.close_panel)
	box.add_child(close)
	close.grab_focus.call_deferred()
	panel.add_child(box)
	add_child(panel)

func show_world_map() -> void:
	_clear_heroine_dialogue()
	_clear_ero_status()
	_clear_stage6_view()
	_clear_cg_gallery()
	if panel:
		panel.queue_free()
		panel = null
	if map_view:
		map_view.queue_free()
	map_view = WORLD_MAP_SCRIPT.new()
	add_child(map_view)

func hide_panel() -> void:
	_clear_heroine_dialogue()
	_clear_ero_status()
	_clear_stage6_view()
	_clear_cg_gallery()
	if panel:
		panel.queue_free()
		panel = null
	if map_view:
		map_view.queue_free()
		map_view = null

func show_heroine_dialogue(data: Dictionary, key: String) -> void:
	hide_panel()
	heroine_dialogue = HEROINE_DIALOGUE_SCRIPT.new()
	heroine_dialogue.configure(data, key)
	add_child(heroine_dialogue)

func show_character_event(data: Dictionary, event: Dictionary, preview := false) -> void:
	hide_panel()
	heroine_dialogue = VISUAL_NOVEL_EVENT_SCENE.instantiate()
	heroine_dialogue.configure_event(data, event)
	heroine_dialogue.preview_only = preview
	add_child(heroine_dialogue)

func _clear_heroine_dialogue() -> void:
	if is_instance_valid(heroine_dialogue):
		heroine_dialogue.queue_free()
	heroine_dialogue = null

func show_heroine_gallery() -> void:
	_clear_ero_status()
	hide_panel()
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.name = "HeroineGallery"
	map_view = overlay
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.06, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 12
	frame.offset_right = -12
	frame.offset_top = 10
	frame.offset_bottom = -10
	overlay.add_child(frame)
	var content := VBoxContainer.new()
	frame.add_child(content)
	var heading := Label.new()
	heading.text = "Pessoas da cidade  ·  Perfis"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	var alignment_note := Label.new()
	alignment_note.text = "Corrupção representa apenas alinhamento narrativo; nunca altera consentimento."
	alignment_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alignment_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alignment_note.add_theme_font_size_override("font_size", 12)
	content.add_child(alignment_note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	content.add_child(scroll)
	var cards := HBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	cards.resized.connect(scroll.queue_sort, CONNECT_DEFERRED)
	for heroine_id in HeroineRegistry.characters.keys():
		var data: Dictionary = HeroineRegistry.get_character(str(heroine_id))
		if data.is_empty(): continue
		var card := VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(0, 88)
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture = load(str(data.get("portrait_texture_path", ""))) as Texture2D
		card.add_child(portrait)
		var title := Label.new()
		title.text = "%s  ·  %d anos" % [data.get("name", ""), int(data.get("age", 0))]
		card.add_child(title)
		var bio := Label.new()
		bio.text = str(data.get("biography", ""))
		bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bio.custom_minimum_size.y = 36
		card.add_child(bio)
		var preferences := Label.new()
		var likes: Array = data.get("likes", [])
		var dislikes: Array = data.get("dislikes", [])
		preferences.text = "Gosta: %s\nEvita: %s" % [", ".join(PackedStringArray(likes)), ", ".join(PackedStringArray(dislikes))]
		preferences.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		preferences.add_theme_font_size_override("font_size", 12)
		card.add_child(preferences)
		var relationship: Dictionary = RelationshipManager.get_stats(str(heroine_id))
		var stage := Label.new()
		stage.text = "Etapa: %s" % RelationshipManager.stage_label(str(heroine_id))
		stage.add_theme_font_size_override("font_size", 12)
		card.add_child(stage)
		var stats := Label.new()
		stats.text = "Amor %d | Afeto %d | Confiança %d | Atração %d\nIntimidade %d | Corrupção (alinhamento) %d | Lealdade %d | Ciúme %d" % [int(relationship.get("love", 0)), int(relationship.get("affection", 0)), int(relationship.get("trust", 0)), int(relationship.get("attraction", 0)), int(relationship.get("intimacy", 0)), int(relationship.get("corruption", 0)), int(relationship.get("loyalty", 0)), int(relationship.get("jealousy", 0))]
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats.add_theme_font_size_override("font_size", 12)
		card.add_child(stats)
	var close := Button.new()
	close.text = "Voltar ao jogo"
	close.pressed.connect(GameManager.close_panel)
	content.add_child(close)
	close.grab_focus()

func show_ero_status() -> void:
	hide_panel()
	ero_status = preload("res://scripts/ui/ero_status_panel.gd").new()
	add_child(ero_status)

func refresh_open_panel() -> void:
	if is_instance_valid(ero_status): ero_status._render_tab()
	if is_instance_valid(cg_gallery): cg_gallery.refresh_access()
	if is_instance_valid(stage6_view): stage6_view._render()
	if map_view is CityWorldMap: map_view.queue_redraw()

func show_cg_gallery() -> void:
	hide_panel()
	GameManager.active_panel = "cg_gallery"
	cg_gallery = preload("res://scripts/ui/cg_gallery.gd").new()
	cg_gallery.configure(false)
	add_child(cg_gallery)

func show_inventory() -> void:
	_show_stage6_view("inventory")

func show_quest_journal() -> void:
	_show_stage6_view("quest_journal")

func show_shop(shop_id: String) -> void:
	_show_stage6_view("shop", shop_id)

func _show_stage6_view(mode: String, argument := "") -> void:
	hide_panel()
	stage6_view = preload("res://scripts/ui/stage6_panel.gd").new()
	stage6_view.configure(mode, argument)
	add_child(stage6_view)

func _clear_stage6_view() -> void:
	if is_instance_valid(stage6_view): stage6_view.queue_free()
	stage6_view = null

func _clear_cg_gallery() -> void:
	if is_instance_valid(cg_gallery): cg_gallery.queue_free()
	cg_gallery = null

func _clear_ero_status() -> void:
	if is_instance_valid(ero_status): ero_status.queue_free()
	ero_status = null

func show_pause(visible: bool) -> void:
	if visible:
		if pause_layer:
			return
		pause_layer = Control.new()
		pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var shade := ColorRect.new()
		shade.color = Color(0.03, 0.04, 0.07, 0.78)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pause_layer.add_child(shade)
		var menu := PanelContainer.new()
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pause_layer.add_child(center)
		menu.custom_minimum_size.x = 228
		var contents := VBoxContainer.new()
		var title := Label.new()
		title.text = "Jogo pausado"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		contents.add_child(title)
		var resume := Button.new()
		resume.text = "Continuar"
		resume.pressed.connect(_resume_game)
		contents.add_child(resume)
		var save := Button.new()
		save.text = "Salvar agora"
		save.pressed.connect(_save_now)
		contents.add_child(save)
		if CheatManager.enabled():
			var cheats := Button.new()
			cheats.text = "Modo de desenvolvimento · F9"
			cheats.pressed.connect(CheatManager.toggle_panel)
			contents.add_child(cheats)
		var exit := Button.new()
		exit.text = "Voltar ao menu"
		exit.pressed.connect(_return_to_menu)
		contents.add_child(exit)
		menu.add_child(contents)
		center.add_child(menu)
		add_child(pause_layer)
		resume.grab_focus()
	else:
		if pause_layer:
			pause_layer.queue_free()
			pause_layer = null

func _resume_game() -> void:
	get_tree().paused = false
	show_pause(false)

func _save_now() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		SaveManager.save_game(get_tree().current_scene.scene_file_path, player.global_position)

func _return_to_menu() -> void:
	get_tree().paused = false
	GameManager.active_panel = ""
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
