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
var frame: PanelContainer
var conversation: ScrollContainer
var history: ScrollContainer
var history_button: Button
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

var preview_only := false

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
	frame = preload("res://scenes/ui/dialogue_layout.tscn").instantiate() as PanelContainer
	add_child(frame)
	var column := frame.get_node("Row/Column")
	portrait_view = frame.get_node("Row/Portrait")
	portrait_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait_view.texture = _portrait_for_expression(str(event_data.get("expression", "neutral")))
	speaker_label = column.get_node("Speaker")
	speaker_label.text = str(heroine.get("name", ""))
	if heroine.has("age"): speaker_label.text += "  ·  %d anos" % int(heroine.age)
	if preview_only: speaker_label.text += "  ·  Prévia"
	conversation = column.get_node("Conversation")
	body_label = conversation.get_node("Flow/Text")
	choice_box = conversation.get_node("Flow/Choices")
	# Wrapped controls settle after the container measures its content.
	choice_box.get_parent().resized.connect(conversation.queue_sort, CONNECT_DEFERRED)
	history = column.get_node("History")
	history_label = history.get_node("Transcript")
	history_label.resized.connect(history.queue_sort, CONNECT_DEFERRED)
	choice_box.get_parent().minimum_size_changed.connect(_fit_frame, CONNECT_DEFERRED)
	history_label.minimum_size_changed.connect(_fit_frame, CONNECT_DEFERRED)
	resized.connect(_fit_frame, CONNECT_DEFERRED)
	history_button = column.get_node("Actions/History")
	history_button.pressed.connect(_toggle_history)
	next_button = column.get_node("Actions/Next")
	next_button.pressed.connect(_advance)
	var close: Button = column.get_node("Actions/Close")
	close.pressed.connect(_return_to_exploration)
	next_button.grab_focus()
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

func _fit_frame() -> void:
	if not is_instance_valid(history_label) or size.y <= 0: return
	var document := history_label as Control if history.visible else choice_box.get_parent() as Control
	var chrome := frame.size.y - conversation.size.y if not history.visible else frame.size.y - history.size.y
	var height := clampf(document.get_combined_minimum_size().y + chrome, size.y * 0.56, size.y * (0.72 if event_id != "" else 0.86))
	frame.anchor_top = frame.anchor_bottom - height / size.y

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
		if not effect_player:
			effect_player = AudioStreamPlayer.new()
			add_child(effect_player)
		effect_player.stream = load(effect_path) as AudioStream
		effect_player.play()

func _process(delta: float) -> void:
	if line_index >= lines.size() or choice_box.get_child_count() > 0: return
	visible_count = minf(float(str(lines[line_index]).length()), visible_count + delta * 52.0)
	body_label.visible_characters = int(visible_count)


func _show_line() -> void:
	conversation.scroll_vertical = 0
	if lines.is_empty():
		_show_choices()
		return
	visible_count = 0.0
	body_label.text = str(lines[line_index])
	if not preview_only:
		GameManager.append_dialogue_history(str(heroine.get("name", "")), str(lines[line_index]))
	body_label.visible_characters = 0
	next_button.disabled = false

func _advance() -> void:
	if history.visible: return
	if chosen:
		_return_to_exploration()
		return
	if line_index < lines.size() and int(visible_count) < str(lines[line_index]).length():
		visible_count = str(lines[line_index]).length()
		body_label.visible_characters = -1
		next_button.disabled = false
		return
	line_index += 1
	if line_index < lines.size(): _show_line()
	else: _show_choices()

func _show_choices() -> void:
	body_label.visible_characters = -1
	next_button.disabled = true
	for choice in choices:
		if not _choice_is_available(choice): continue
		var button := Button.new()
		button.text = str(choice.get("text", "Continuar"))
		button.pressed.connect(_choose.bind(choice))
		_add_choice(button)
	if event_id == "":
		for item_id in GameManager.inventory:
			var item: Dictionary = EconomyManager.get_item(str(item_id))
			if item.is_empty() or not bool(item.get("gift", false)) or EconomyManager.quantity(str(item_id)) < 1: continue
			var gift_button := Button.new()
			gift_button.text = "Oferecer %s ×%d" % [str(item.get("name", item_id)), EconomyManager.quantity(str(item_id))]
			gift_button.pressed.connect(_give_gift.bind(str(item_id)))
			_add_choice(gift_button)
	if choice_box.get_child_count() == 0:
		var close := Button.new()
		close.text = "Continuar explorando" if event_id != "" else "Encerrar conversa"
		if event_id != "": close.pressed.connect(_return_to_exploration)
		else: close.pressed.connect(GameManager.close_panel)
		_add_choice(close)

func _add_choice(button: Button) -> void:
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 14)
	choice_box.add_child(button)
	if choice_box.get_child_count() == 1: button.grab_focus.call_deferred()

func _choose(choice: Dictionary) -> void:
	if chosen: return
	chosen = true
	var response := ""
	var changes: Dictionary = {}
	if preview_only:
		response = str(choice.get("response", event_data.get("completion_text", "")))
	elif event_id != "":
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
		if not effect_player:
			effect_player = AudioStreamPlayer.new()
			add_child(effect_player)
		effect_player.stream = load(effect_path) as AudioStream
		effect_player.play()
	body_label.text = response + ("\n\n" + _reaction_text(changes) if not changes.is_empty() else "")
	body_label.visible_characters = -1
	_finish_response()

func _give_gift(item_name: String) -> void:
	if chosen: return
	var result := RelationshipManager.give_gift(heroine_id, item_name)
	if not bool(result.get("ok", false)): return
	chosen = true
	GameManager.story_flags["gift_%s_to_%s" % [result.get("item_id", "item"), heroine_id]] = true
	body_label.text = str(result.get("response", "Obrigada.")) + "\n\n" + _reaction_text(result.get("changes", {}))
	body_label.visible_characters = -1
	for button in choice_box.get_children(): button.queue_free()
	_finish_response()
	GameManager.save_progress()

func _finish_response() -> void:
	conversation.scroll_vertical = 0
	next_button.disabled = false
	next_button.grab_focus()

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
		if int(changes[key]) != 0: parts.append("%s %+d" % [RelationshipManager.STAT_LABELS.get(key, key), int(changes[key])])
	return "Reação: " + (", ".join(PackedStringArray(parts)) if not parts.is_empty() else "neutra")

func _toggle_history() -> void:
	history.visible = not history.visible
	conversation.visible = not history.visible
	_fit_frame.call_deferred()
	history_button.text = "Conversa" if history.visible else "Histórico"
	next_button.disabled = history.visible or (not chosen and choice_box.get_child_count() > 0)
	if not history.visible: return
	history.grab_focus()
	var entries: Array[String] = []
	for item in GameManager.dialogue_history:
		entries.append("Dia %s · %s — %s: %s" % [item.get("day", ""), item.get("time", ""), item.get("speaker", ""), item.get("text", "")])
	history_label.text = "\n".join(PackedStringArray(entries)) if not entries.is_empty() else "O histórico aparecerá após suas escolhas."
	history.set_deferred("scroll_vertical", 0)

func _unhandled_key_input(event: InputEvent) -> void:
	var scroll := history if history.visible else conversation
	var step := maxi(1, int(scroll.size.y) - 22)
	if event.is_action_pressed("ui_page_down", true):
		scroll.scroll_vertical += step
	elif event.is_action_pressed("ui_page_up", true):
		scroll.scroll_vertical -= step
	else:
		return
	get_viewport().set_input_as_handled()
