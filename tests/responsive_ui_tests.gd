extends Node
## Exercise the live controls in the project's stretched window.
var failures := 0
var hud: CanvasLayer

func _ready() -> void:
	call_deferred("_run")

func _frames(count := 5) -> void:
	for i in count: await get_tree().process_frame

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		get_viewport().push_input(event, true)

func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	get_viewport().push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		get_viewport().push_input(event, true)

func _bounds(root: Node) -> void:
	var bounds := get_viewport().get_visible_rect().grow(1)
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or control is ScrollBar: continue
		if control is ScrollContainer and control.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			for child in control.get_children():
				if child is Control and child.visible:
					_check(child.size.y <= maxf(control.size.y, control.get_v_scroll_bar().max_value) + 1, str(control.get_path()) + " content extends past the last scroll position")
		var rect := control.get_global_rect()
		var container := control.get_parent()
		var scroll: ScrollContainer
		while container and not scroll:
			scroll = container as ScrollContainer
			container = container.get_parent()
		if scroll:
			var page := scroll.get_global_rect().grow(1)
			if scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
				_check(rect.position.x >= page.position.x and rect.end.x <= page.end.x, str(control.get_path()) + " overflows horizontally")
		else:
			_check(bounds.encloses(rect), str(control.get_path()) + " outside viewport: " + str(rect))

func _run() -> void:
	await _frames()
	if OS.get_cmdline_user_args().has("--resize"):
		get_window().size = Vector2i(917, 573)
		await _frames(10)
	print("Display ", DisplayServer.get_name(), " window ", get_window().size, " mode ", get_window().mode, " viewport ", get_viewport().get_visible_rect())
	var menu := preload("res://scenes/ui/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames()
	_bounds(menu)
	menu.free()
	hud = preload("res://scenes/ui/game_hud.tscn").instantiate()
	add_child(hud)
	var data := HeroineRegistry.get_character("yuna").duplicate(true)
	var paragraph := "Depois do trabalho, podemos caminhar até a praça e conversar um pouco. ".repeat(42)
	var choices := []
	for i in 18:
		choices.append({"text": "%d. %s" % [i + 1, "Conversar sobre o passeio e os livros da biblioteca. ".repeat(4)], "response": paragraph, "relationship_deltas":{"trust":1}})
	data.dialogue_data["layout"] = {"lines":["Olá!", paragraph], "choices":choices}
	hud.show_heroine_dialogue(data, "layout")
	var dialogue: Control = hud.heroine_dialogue
	await _frames()
	if OS.get_cmdline_user_args().has("--resize"):
		get_window().size = Vector2i(803, 510)
		await _frames(10)
		_bounds(dialogue)
	if OS.get_cmdline_user_args().has("--capture"):
		await _frames(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("bd-dialogue-layout.png"))
	_key(KEY_ENTER)
	await _frames()
	if dialogue.line_index == 0: _key(KEY_ENTER)
	await _frames()
	_check(dialogue.line_index == 1, "Keyboard advances short line")
	_click(dialogue.next_button)
	await _frames()
	_check(dialogue.body_label.visible_characters == -1 or dialogue.body_label.visible_characters >= paragraph.length(), "Mouse reveals full line")
	_check(dialogue.conversation.get_v_scroll_bar().max_value > dialogue.conversation.size.y, "Long line can scroll")
	_check(not dialogue.portrait_view.get_global_rect().intersects(dialogue.conversation.get_global_rect()), "Portrait has its own column")
	_click(dialogue.next_button)
	await _frames()
	_check(dialogue.choice_box.get_child_count() == 18, "All choices retained")
	for i in 17:
		_key(KEY_TAB)
		await _frames(1)
	await _frames(2)
	var last: Button = dialogue.choice_box.get_child(17)
	_check(last.has_focus() and dialogue.conversation.get_global_rect().encloses(last.get_global_rect()), "Tab reveals last wrapped choice")
	_bounds(dialogue)
	_key(KEY_ENTER)
	await _frames()
	_check(dialogue.chosen and dialogue.body_label.text.contains(paragraph) and dialogue.body_label.text.contains("Confiança +1"), "Long choice response")
	_click(dialogue.history_button)
	await _frames()
	_check(dialogue.history.visible and dialogue.history_label.text.contains("Olá!"), "History opens and includes earlier line")
	_key(KEY_PAGEDOWN)
	await _frames()
	_check(dialogue.history.scroll_vertical > 0, "Keyboard scrolls long history")
	_bounds(dialogue)
	_click(dialogue.history_button)
	_click(dialogue.next_button)
	await _frames()
	hud.show_character_event(data, EventManager.events["yuna_tea_conversation"])
	await _frames()
	_bounds(hud.heroine_dialogue)
	var event_panel: Control = hud.heroine_dialogue
	while event_panel.line_index < event_panel.lines.size():
		_click(event_panel.next_button)
		await _frames()
	_check(event_panel.choice_box.get_child_count() > 0, "Event choices available after last line")
	_bounds(event_panel)
	hud.show_info_panel("Aviso", paragraph)
	await _frames()
	_bounds(hud.panel)
	for mode in ["inventory", "quest_journal", "shop"]:
		hud._show_stage6_view(mode, "market")
		await _frames()
		_bounds(hud.stage6_view)
	hud.show_ero_status()
	for tab in 6:
		hud.ero_status._select_tab(tab)
		await _frames()
		_bounds(hud.ero_status)
	hud.show_cg_gallery()
	await _frames()
	_bounds(hud.cg_gallery)
	hud.cg_gallery._open_entry({"title":"Retrato de Yuna","texture":data.portrait_texture_path,"unlocked":true,"placeholder":false})
	await _frames()
	_bounds(hud.cg_gallery)
	hud.hide_panel()
	hud.show_pause(true)
	await _frames()
	_bounds(hud.pause_layer)
	print("Responsive UI checks finished with ", failures, " failures")
	get_tree().quit(1 if failures else 0)
