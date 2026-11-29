extends Control
## Read-only, data-driven relationship status and history interface.

const STAT_LABELS := {"love":"Love", "affection":"Affection", "trust":"Trust", "attraction":"Attraction", "intimacy":"Intimacy", "corruption":"Corruption", "loyalty":"Loyalty", "jealousy":"Jealousy"}
const TAB_NAMES := ["Overview", "Relationship Stats", "Action History", "Partner History", "Events and Quests", "Gallery"]
var heroine_ids: Array[String] = []
var selected_heroine := ""
var selected_tab := 0
var body_box: VBoxContainer
var heroine_picker: OptionButton
var tab_row: HBoxContainer
var partner_heroine_filter: OptionButton
var partner_filter: OptionButton
var category_filter: OptionButton
var partner_sort: OptionButton
var filter_heroine_id := ""
var filter_partner_id := ""
var filter_category := ""
var sort_by_name := false
var event_sort_mode := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for value in HeroineRegistry.characters.keys(): heroine_ids.append(str(value))
	heroine_ids.sort()
	if not heroine_ids.is_empty(): selected_heroine = heroine_ids[0]
	_build()
	_render_tab()

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.022, 0.04, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 18
	frame.offset_top = 12
	frame.offset_right = -18
	frame.offset_bottom = -12
	frame.add_theme_stylebox_override("panel", _panel_style())
	add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 7)
	frame.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "Ero Status"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var character_label := Label.new()
	character_label.text = "Heroine"
	header.add_child(character_label)
	heroine_picker = OptionButton.new()
	heroine_picker.custom_minimum_size.x = 125
	for heroine_id in heroine_ids:
		var data: Dictionary = HeroineRegistry.get_character(heroine_id)
		heroine_picker.add_item(str(data.get("name", heroine_id)))
	heroine_picker.select(maxi(0, heroine_ids.find(selected_heroine)))
	heroine_picker.item_selected.connect(_select_heroine)
	header.add_child(heroine_picker)
	var close := Button.new()
	close.text = "Close (H / Esc)"
	close.pressed.connect(GameManager.close_panel)
	header.add_child(close)
	tab_row = HBoxContainer.new()
	root.add_child(tab_row)
	for index in TAB_NAMES.size():
		var button := Button.new()
		button.text = TAB_NAMES[index]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 9)
		button.pressed.connect(_select_tab.bind(index))
		tab_row.add_child(button)
	var divider := HSeparator.new()
	root.add_child(divider)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body_box = VBoxContainer.new()
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 8)
	scroll.add_child(body_box)
	var footer := Label.new()
	footer.text = "History includes completed events the player has discovered. Opening this menu does not alter saves or counters."
	footer.add_theme_font_size_override("font_size", 8)
	footer.modulate = Color(0.64, 0.69, 0.78)
	root.add_child(footer)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.07, 0.105, 1)
	style.border_color = Color(0.32, 0.38, 0.53, 1)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _select_heroine(index: int) -> void:
	if index < 0 or index >= heroine_ids.size(): return
	selected_heroine = heroine_ids[index]
	_render_tab()

func _select_tab(index: int) -> void:
	selected_tab = index
	_render_tab()

func _render_tab() -> void:
	for child in body_box.get_children(): child.queue_free()
	match selected_tab:
		0: _render_overview()
		1: _render_relationship_stats()
		2: _render_action_history()
		3: _render_partner_history()
		4: _render_events_and_quests()
		5: _render_gallery()

func _render_overview() -> void:
	var data: Dictionary = HeroineRegistry.get_character(selected_heroine)
	if data.is_empty(): return
	var row := HBoxContainer.new()
	body_box.add_child(row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(132, 178)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = load(str(data.get("portrait_texture_path", ""))) as Texture2D
	row.add_child(portrait)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	_add_label(details, "%s  ·  %d" % [data.get("name", selected_heroine), int(data.get("age", 0))], 17)
	_add_label(details, "Personality: %s" % str(data.get("personality", "Unknown")), 10, true)
	var heroine_schedule := HeroineRegistry.get_schedule_entry(selected_heroine, GameManager.minute_of_day)
	_add_label(details, "Current location: %s" % str(heroine_schedule.get("location", "Unknown")), 10)
	_add_label(details, "Relationship stage: %s" % RelationshipManager.stage_name(selected_heroine), 10)
	var totals := RelationshipEventManager.heroine_totals(selected_heroine)
	_add_label(details, "Completed events: %d" % int(totals.get("total", 0)), 11)
	_add_label(details, "Unlocked achievements: %d" % _unlocked_count(data), 11)
	var achievement_names := _unlocked_names(data)
	_add_label(details, "Milestones: " + (", ".join(achievement_names) if not achievement_names.is_empty() else "None yet"), 9, true)
	_add_label(details, "Recorded partners: %d" % int(totals.get("partners", 0)), 11)
	_add_label(details, "Current partners: %d" % int(totals.get("current_partners", 0)), 11)
	var quests: Array[String] = []
	for quest in data.get("quest_data", []):
		if GameManager.completed_quests.has(str(quest.get("id", ""))): quests.append(str(quest.get("title", quest.get("id", ""))))
	_add_label(details, "Completed milestones: " + (", ".join(quests) if not quests.is_empty() else "None yet"), 9, true)

func _unlocked_count(data: Dictionary) -> int:
	return _unlocked_names(data).size()

func _unlocked_names(data: Dictionary) -> Array[String]:
	var names: Array[String] = []
	for event in RelationshipEventManager.get_records(selected_heroine):
		if not bool(event.get("event_completed", false)): continue
		var source: Dictionary = EventManager.events.get(str(event.get("source_event_id", "")), {})
		var event_title := str(source.get("title", event.get("source_event_id", "Completed event")))
		if not names.has(event_title): names.append(event_title)
	for quest in data.get("quest_data", []):
		if GameManager.completed_quests.has(str(quest.get("id", ""))):
			var quest_title := str(quest.get("title", quest.get("id", "")))
			if not names.has(quest_title): names.append(quest_title)
	return names

func _render_relationship_stats() -> void:
	var data: Dictionary = HeroineRegistry.get_character(selected_heroine)
	_add_label(body_box, "%s · Relationship Stats" % str(data.get("name", selected_heroine)), 14)
	var stats := RelationshipManager.get_stats(selected_heroine)
	for key in STAT_LABELS:
		var row := HBoxContainer.new()
		body_box.add_child(row)
		var label := Label.new()
		label.text = STAT_LABELS[key]
		label.custom_minimum_size.x = 90
		row.add_child(label)
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.value = 0
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		var value := int(stats.get(key, 0))
		var number := Label.new()
		number.text = "%d / 100" % value
		number.custom_minimum_size.x = 55
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		create_tween().tween_property(bar, "value", value, 0.32)

func _render_action_history() -> void:
	var data: Dictionary = HeroineRegistry.get_character(selected_heroine)
	_add_label(body_box, "%s · Completed action totals" % str(data.get("name", selected_heroine)), 14)
	var totals := RelationshipEventManager.heroine_totals(selected_heroine)
	_add_label(body_box, "Total completed records: %d" % int(totals.total), 12)
	for category in RelationshipEventManager.categories:
		var row := HBoxContainer.new()
		body_box.add_child(row)
		var name := Label.new()
		name.text = category
		name.custom_minimum_size.x = 140
		row.add_child(name)
		var count := int(totals.get(category, 0))
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = maxf(1, maxf(5, count))
		bar.value = 0
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.show_percentage = false
		row.add_child(bar)
		var number := Label.new()
		number.text = "%dx" % count
		number.custom_minimum_size.x = 42
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		create_tween().tween_property(bar, "value", count, 0.32)
	_add_label(body_box, "Counters are calculated from completed event records. Adult category names are event metadata only.", 9, true)

func _render_partner_history() -> void:
	var filters := GridContainer.new()
	filters.columns = 2
	body_box.add_child(filters)
	partner_heroine_filter = OptionButton.new()
	partner_heroine_filter.add_item("All heroines")
	for id in heroine_ids: partner_heroine_filter.add_item(str(HeroineRegistry.get_character(id).get("name", id)))
	partner_heroine_filter.select(0 if filter_heroine_id == "" else maxi(0, heroine_ids.find(filter_heroine_id) + 1))
	partner_heroine_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	partner_heroine_filter.item_selected.connect(_partner_filters_changed)
	filters.add_child(partner_heroine_filter)
	partner_filter = OptionButton.new()
	partner_filter.add_item("All partners")
	for partner in RelationshipEventManager.partner_summaries():
		partner_filter.add_item("%s (%s)" % [partner.partner_display_name, partner.partner_type])
		partner_filter.set_item_metadata(partner_filter.item_count - 1, partner.partner_id)
		if str(partner.partner_id) == filter_partner_id: partner_filter.select(partner_filter.item_count - 1)
	partner_filter.item_selected.connect(_partner_filters_changed)
	partner_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(partner_filter)
	category_filter = OptionButton.new()
	category_filter.add_item("All categories")
	for category in RelationshipEventManager.categories: category_filter.add_item(category)
	if filter_category != "": category_filter.select(RelationshipEventManager.categories.find(filter_category) + 1)
	category_filter.item_selected.connect(_partner_filters_changed)
	category_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(category_filter)
	partner_sort = OptionButton.new()
	partner_sort.add_item("Most events")
	partner_sort.add_item("Name A–Z")
	partner_sort.select(1 if sort_by_name else 0)
	partner_sort.item_selected.connect(_partner_filters_changed)
	partner_sort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(partner_sort)
	_render_partner_rows()

func _partner_filters_changed(_index: int) -> void:
	if not is_instance_valid(body_box): return
	filter_heroine_id = "" if partner_heroine_filter.selected == 0 else heroine_ids[partner_heroine_filter.selected - 1]
	filter_partner_id = "" if partner_filter.selected == 0 else str(partner_filter.get_item_metadata(partner_filter.selected))
	filter_category = "" if category_filter.selected == 0 else RelationshipEventManager.categories[category_filter.selected - 1]
	sort_by_name = partner_sort.selected == 1
	_render_tab()

func _render_partner_rows() -> void:
	var partners := RelationshipEventManager.partner_summaries(filter_heroine_id, filter_partner_id, filter_category)
	if sort_by_name: partners.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.partner_display_name).to_lower() < str(b.partner_display_name).to_lower())
	if partners.is_empty():
		_add_label(body_box, "No discovered, completed partner events match these filters.", 11)
		return
	for partner in partners:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style())
		body_box.add_child(card)
		var content := VBoxContainer.new()
		card.add_child(content)
		_add_label(content, "%s · %s · %s · %d events" % [partner.partner_display_name, partner.partner_type, partner.partner_status, int(partner.total)], 12)
		var first: Dictionary = partner.first_record
		var last: Dictionary = partner.last_record
		_add_label(content, "First: Day %s · %s · %s   |   Latest: Day %s · %s · %s" % [str(first.in_game_day), str(first.in_game_time), str(first.location_id), str(last.in_game_day), str(last.in_game_time), str(last.location_id)], 9)
		_add_label(content, "Heroines: %s" % _heroine_names(partner.heroine_ids), 9)
		for action_category in RelationshipEventManager.categories:
			var count := int(partner.get(action_category, 0))
			_add_label(content, "%s: %dx" % [action_category, count], 9)

func _heroine_names(ids: Dictionary) -> String:
	var names: Array[String] = []
	for id in ids:
		var data: Dictionary = HeroineRegistry.get_character(str(id))
		names.append(str(data.get("name", id)))
	return ", ".join(names)

func _render_events_and_quests() -> void:
	var data: Dictionary = HeroineRegistry.get_character(selected_heroine)
	var event_header := HBoxContainer.new()
	body_box.add_child(event_header)
	var heading := Label.new()
	heading.text = "Discovered completed events"
	heading.add_theme_font_size_override("font_size", 14)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_header.add_child(heading)
	var event_sort := OptionButton.new()
	event_sort.add_item("Newest first")
	event_sort.add_item("Oldest first")
	event_sort.add_item("Category")
	event_sort.select(event_sort_mode)
	event_sort.item_selected.connect(_event_sort_changed)
	event_header.add_child(event_sort)
	var records := RelationshipEventManager.get_records(selected_heroine)
	if event_sort_mode == 2:
		records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("event_category", "")) < str(b.get("event_category", "")))
	else:
		records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var a_day := int(a.get("in_game_day", 0))
			var b_day := int(b.get("in_game_day", 0))
			if a_day != b_day:
				if event_sort_mode == 0: return a_day > b_day
				return a_day < b_day
			var a_time := str(a.get("in_game_time", ""))
			var b_time := str(b.get("in_game_time", ""))
			if event_sort_mode == 0: return a_time > b_time
			return a_time < b_time)
	if records.is_empty(): _add_label(body_box, "No completed events discovered yet.", 10)
	for record in records:
		var source_id := str(record.get("source_event_id", ""))
		var source: Dictionary = EventManager.events.get(source_id, {})
		_add_label(body_box, "Day %d · %s · %s · %s" % [int(record.in_game_day), str(record.in_game_time), str(record.event_category), str(source.get("title", source_id))], 10)
	_add_label(body_box, "Completed quests", 14)
	var visible_count := 0
	for quest in data.get("quest_data", []):
		if GameManager.completed_quests.has(str(quest.get("id", ""))):
			_add_label(body_box, "✓ " + str(quest.get("title", quest.get("id", ""))), 10)
			visible_count += 1
	if visible_count == 0: _add_label(body_box, "No completed quests yet.", 10)
	_add_label(body_box, "Unfinished narrative and gallery content stays hidden until discovered.", 9, true)

func _event_sort_changed(index: int) -> void:
	event_sort_mode = index
	_render_tab()

func _render_gallery() -> void:
	_add_label(body_box, "Discovered heroine profiles", 14)
	var open_gallery := Button.new()
	open_gallery.text = "Open Character and Event Illustration Gallery"
	open_gallery.pressed.connect(_open_cg_gallery)
	body_box.add_child(open_gallery)
	for heroine_id in heroine_ids:
		var data: Dictionary = HeroineRegistry.get_character(heroine_id)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style())
		body_box.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(76, 92)
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture = load(str(data.get("portrait_texture_path", ""))) as Texture2D
		row.add_child(portrait)
		var details := VBoxContainer.new()
		row.add_child(details)
		_add_label(details, "%s · %d · %s" % [data.get("name", heroine_id), int(data.get("age", 0)), RelationshipManager.stage_name(heroine_id)], 12)
		_add_label(details, str(data.get("personality", "")), 9, true)
		_add_label(details, "Known places: %d · Completed events: %d" % [GameManager.discovered.size(), int(RelationshipEventManager.heroine_totals(heroine_id).total)], 9)

func _open_cg_gallery() -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud and hud.has_method("show_cg_gallery"): hud.show_cg_gallery()

func _add_label(parent: Node, text_value: String, font_size := 10, wrap := false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	if wrap: label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label
