extends Control

var heroine: Dictionary
var heroine_id := ""
var dialogue_key := "first_meeting"
var lines: Array = []
var choices: Array = []
var line_index := 0
var visible_count := 0.0
var chosen := false
var body_label: Label
var speaker_label: Label
var next_button: Button
var choice_box: VBoxContainer
var history_label: Label
var portrait_view: TextureRect
var event_id := ""
var presentation_mode := "dialogue"
var event_data: Dictionary = {}
var music_player: AudioStreamPlayer
var effect_player: AudioStreamPlayer
var fade_overlay: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	if event_id != "": _start_event_audio()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)

func configure(data: Dictionary, key: String) -> void:
	heroine = data
	heroine_id = str(data.get("id", ""))
	dialogue_key = key
	var block: Dictionary = data.get("dialogue_data", {}).get(key, {})
	lines = block.get("lines", [])
	choices = block.get("choices", [])
	line_index = 0
	event_id = ""
	event_data = {}
	presentation_mode = "dialogue"

func configure_event(data: Dictionary, event: Dictionary) -> void:
	heroine = data
	heroine_id = str(data.get("id", ""))
	event_id = str(event.get("id", ""))
	dialogue_key = "event"
	lines = event.get("lines", [])
	choices = event.get("choices", [])
	line_index = 0
	presentation_mode = str(event.get("presentation", "event"))
	event_data = event.duplicate(true)

func _build() -> void:
	if event_id != "": _build_event_backdrop()
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.0) if presentation_mode == "fade_to_black" else (Color(0.025, 0.035, 0.06, 0.22) if event_id != "" else Color(0.025, 0.035, 0.06, 0.72))
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	if presentation_mode == "fade_to_black": create_tween().tween_property(shade, "color:a", 0.64, 0.75)
	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	frame.position = Vector2(-302, -205)
	frame.custom_minimum_size = Vector2(604, 200) if event_id == "" else Vector2(620, 206)
	frame.size = frame.custom_minimum_size
	add_child(frame)
	var row := HBoxContainer.new()
	frame.add_child(row)
	portrait_view = TextureRect.new()
	portrait_view.custom_minimum_size = Vector2(112, 140) if event_id == "" else Vector2(128, 160)
	portrait_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_view.texture = _portrait_for_expression(str(event_data.get("expression", "neutral")))
	row.add_child(portrait_view)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	speaker_label = Label.new()
	speaker_label.text = "%s  ·  %d anos" % [heroine.get("name", ""), int(heroine.get("age", 0))]
	content.add_child(speaker_label)
	body_label = Label.new()
	body_label.custom_minimum_size = Vector2(450, 74)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(body_label)
	choice_box = VBoxContainer.new()
	content.add_child(choice_box)
	var actions := HBoxContainer.new()
	content.add_child(actions)
	var history_button := Button.new()
	history_button.text = "Histórico"
	history_button.pressed.connect(_toggle_history)
	actions.add_child(history_button)
	next_button = Button.new()
	next_button.text = "Continuar  ›"
	next_button.pressed.connect(_advance)
	actions.add_child(next_button)
	var close_button := Button.new()
	close_button.text = "Fechar"
	if event_id != "": close_button.pressed.connect(_return_to_exploration)
	else: close_button.pressed.connect(GameManager.close_panel)
	actions.add_child(close_button)
	history_label = Label.new()
	history_label.visible = false
	history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(history_label)
	if event_id != "":
		music_player = AudioStreamPlayer.new()
		add_child(music_player)
		effect_player = AudioStreamPlayer.new()
		add_child(effect_player)
		fade_overlay = ColorRect.new()
		fade_overlay.color = Color(0, 0, 0, 1)
		fade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade_overlay.z_index = 20
		add_child(fade_overlay)
		create_tween().tween_property(fade_overlay, "color:a", 0.0, 0.5)
	_show_line()

func _build_event_backdrop() -> void:
	if presentation_mode == "fade_to_black":
		var black := ColorRect.new()
		black.color = Color("111522")
		black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(black)
		return
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var path := str(event_data.get("background_path", "res://assets/events/placeholders/event_background_placeholder.svg"))
	background.texture = load(path) as Texture2D
	if background.texture == null:
		var fallback := ColorRect.new()
		fallback.color = Color("28344e")
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(fallback)
	else:
		add_child(background)

func _portrait_for_expression(expression: String) -> Texture2D:
	var paths: Dictionary = event_data.get("expression_portraits", heroine.get("expression_portraits", {}))
	var texture := load(str(paths.get(expression, heroine.get("portrait_texture_path", "")))) as Texture2D
	if texture == null: texture = load(str(heroine.get("portrait_texture_path", ""))) as Texture2D
	return texture

func _start_event_audio() -> void:
	var music_path := str(event_data.get("music_path", ""))
	if music_path != "" and ResourceLoader.exists(music_path):
		music_player.stream = load(music_path) as AudioStream
		music_player.play()
	var effect_path := str(event_data.get("sound_effect_path", ""))
	if effect_path != "" and ResourceLoader.exists(effect_path):
		effect_player.stream = load(effect_path) as AudioStream
		effect_player.play()

func _process(delta: float) -> void:
	if line_index >= lines.size() or choice_box.get_child_count() > 0: return
	visible_count = minf(float(str(lines[line_index]).length()), visible_count + delta * 52.0)
	body_label.visible_characters = int(visible_count)
	next_button.disabled = int(visible_count) < str(lines[line_index]).length()

func _show_line() -> void:
	if lines.is_empty():
		_show_choices()
		return
	visible_count = 0.0
	body_label.text = str(lines[line_index])
	GameManager.append_dialogue_history(str(heroine.get("name", "")), str(lines[line_index]))
	body_label.visible_characters = 0
	next_button.disabled = false

func _advance() -> void:
	if line_index < lines.size() and int(visible_count) < str(lines[line_index]).length():
		visible_count = str(lines[line_index]).length()
		body_label.visible_characters = -1
		next_button.disabled = false
		return
	line_index += 1
	if line_index < lines.size(): _show_line()
	else: _show_choices()

func _show_choices() -> void:
	body_label.text = ""
	next_button.visible = false
	for choice in choices:
		if not _choice_is_available(choice): continue
		var button := Button.new()
		button.text = str(choice.get("text", "Continuar"))
		button.pressed.connect(_choose.bind(choice))
		choice_box.add_child(button)
	if event_id == "":
		for item_id in GameManager.inventory:
			var item: Dictionary = EconomyManager.get_item(str(item_id))
			if item.is_empty() or not bool(item.get("gift", false)) or EconomyManager.quantity(str(item_id)) < 1: continue
			var gift_button := Button.new()
			gift_button.text = "Offer %s ×%d" % [str(item.get("name", item_id)), EconomyManager.quantity(str(item_id))]
			gift_button.pressed.connect(_give_gift.bind(str(item_id)))
			choice_box.add_child(gift_button)
	if choice_box.get_child_count() == 0:
		var close := Button.new()
		close.text = "Continue exploring" if event_id != "" else "Encerrar conversa"
		if event_id != "": close.pressed.connect(_return_to_exploration)
		else: close.pressed.connect(GameManager.close_panel)
		choice_box.add_child(close)

func _choose(choice: Dictionary) -> void:
	if chosen: return
	chosen = true
	var response := ""
	var changes: Dictionary = {}
	if event_id != "":
		var result := EventManager.resolve_choice(heroine_id, event_id, choice)
		if not bool(result.get("ok", false)): chosen = false; return
		response = str(result.get("response", ""))
		changes = result.get("changes", {})
	else:
		changes = GameManager.apply_heroine_choice(heroine_id, choice)
		response = str(choice.get("response", ""))
	for button in choice_box.get_children(): button.queue_free()
	var expression := str(choice.get("expression", ""))
	if expression != "": portrait_view.texture = _portrait_for_expression(expression)
	var effect_path := str(choice.get("sound_effect_path", ""))
	if effect_path != "" and ResourceLoader.exists(effect_path):
		effect_player.stream = load(effect_path) as AudioStream
		effect_player.play()
	body_label.text = response + ("\n\n" + _reaction_text(changes) if not changes.is_empty() else "")
	body_label.visible_characters = -1
	next_button.visible = false
	var end_button := Button.new()
	end_button.text = "Continue exploring"
	end_button.pressed.connect(_return_to_exploration)
	choice_box.add_child(end_button)

func _give_gift(item_name: String) -> void:
	if chosen: return
	var result := RelationshipManager.give_gift(heroine_id, item_name)
	if not bool(result.get("ok", false)): return
	chosen = true
	GameManager.story_flags["gift_%s_to_%s" % [result.get("item_id", "item"), heroine_id]] = true
	body_label.text = str(result.get("response", "Obrigada.")) + "\n\n" + _reaction_text(result.get("changes", {}))
	body_label.visible_characters = -1
	for button in choice_box.get_children(): button.queue_free()
	var end_button := Button.new()
	end_button.text = "Continuar explorando"
	end_button.pressed.connect(GameManager.close_panel)
	choice_box.add_child(end_button)
	GameManager.save_progress()

func _return_to_exploration() -> void:
	GameManager.active_event_id = ""
	if is_instance_valid(fade_overlay):
		var tween := create_tween()
		tween.tween_property(fade_overlay, "color:a", 1.0, 0.24)
		tween.tween_callback(GameManager.close_panel)
	else:
		GameManager.close_panel()

func _choice_is_available(choice: Dictionary) -> bool:
	var required := str(choice.get("requires_flag", ""))
	var excluded := str(choice.get("unless_flag", ""))
	if required != "" and not bool(GameManager.story_flags.get(required, false)): return false
	if excluded != "" and bool(GameManager.story_flags.get(excluded, false)): return false
	var required_stage := str(choice.get("requires_stage", ""))
	if required_stage != "" and not RelationshipManager.meets_stage(heroine_id, required_stage): return false
	var required_quest := str(choice.get("requires_quest", ""))
	if required_quest != "" and not GameManager.completed_quests.has(required_quest): return false
	var stat_requirements: Dictionary = choice.get("minimum_stats", {})
	var stats := RelationshipManager.get_stats(heroine_id)
	for stat in stat_requirements:
		if int(stats.get(stat, 0)) < int(stat_requirements[stat]): return false
	var start_minute := int(choice.get("time_from", 0))
	var end_minute := int(choice.get("time_to", 1440))
	return GameManager.minute_of_day >= start_minute and GameManager.minute_of_day < end_minute

func _reaction_text(changes: Dictionary) -> String:
	var parts: Array[String] = []
	for key in changes:
		if int(changes[key]) != 0: parts.append("%s %+d" % [key, int(changes[key])])
	return "Reação: " + (", ".join(PackedStringArray(parts)) if not parts.is_empty() else "neutra")

func _toggle_history() -> void:
	history_label.visible = not history_label.visible
	var entries: Array[String] = []
	for item in GameManager.dialogue_history.slice(maxi(0, GameManager.dialogue_history.size() - 8)):
		entries.append("%s %s — %s: %s" % [item.get("day", ""), item.get("time", ""), item.get("speaker", ""), item.get("text", "")])
	history_label.text = "\n".join(PackedStringArray(entries)) if not entries.is_empty() else "O histórico aparecerá após suas escolhas."
