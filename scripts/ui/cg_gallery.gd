extends Control
## Reusable character portrait and event CG gallery. Missing CG art stays labelled as a placeholder.

const PLACEHOLDER_THUMB := "res://assets/events/thumbnails/gallery_thumbnail_placeholder.svg"
const PLACEHOLDER_ILLUSTRATION := "res://assets/events/placeholders/gallery_cg_placeholder.svg"

var from_main_menu := false
var selected_filter := 0
var entries: Array[Dictionary] = []
var catalog_frame: PanelContainer
var viewer_scroll: ScrollContainer
var last_entry_button: Button
var grid: GridContainer
var completion_label: Label
var viewer: Control
var viewer_image: TextureRect
var viewer_entry: Dictionary = {}
var zoom_value := 1.0

func configure(menu_mode := false) -> void:
	from_main_menu = menu_mode

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_catalog()
	_build()
	_render_entries()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.28)

func _build_catalog() -> void:
	entries = catalog()

func refresh_access() -> void:
	var updated := catalog()
	if entries == updated: return
	entries = updated
	if is_instance_valid(viewer):
		var still_visible := false
		for entry in entries:
			if entry.id == viewer_entry.id and entry.unlocked: still_visible = true
		if not still_visible: _close_viewer()
	_render_entries()

static func catalog() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for heroine_id in HeroineRegistry.characters:
		var data: Dictionary = HeroineRegistry.get_character(str(heroine_id))
		var id := "character_%s" % str(heroine_id)
		result.append({
			"id": id, "type": "character", "heroine_id": str(heroine_id),
			"title": "%s · Retrato" % str(data.get("name", heroine_id)),
			"texture": str(data.get("portrait_texture_path", "")),
			"thumbnail": str(data.get("portrait_texture_path", "")),
			"unlocked": CheatManager.gallery_access(id, bool(GameManager.story_flags.get("met_" + str(heroine_id), false)) or GameManager.unlocked_gallery_entries.has(str(heroine_id)) or GameManager.unlocked_gallery_entries.has(id)),
			"condition": "Conheça %s" % str(data.get("name", heroine_id)),
			"placeholder": false
		})
	for event_id in EventManager.events:
		var event: Dictionary = EventManager.events[event_id]
		var heroine_id := str(event.get("heroine_id", ""))
		var data: Dictionary = HeroineRegistry.get_character(heroine_id)
		if data.is_empty(): continue
		var complete := GameManager.completed_events.has(str(event_id))
		var thumbnail := str(event.get("gallery_thumbnail_path", PLACEHOLDER_THUMB))
		var illustration := str(event.get("illustration_path", PLACEHOLDER_ILLUSTRATION))
		if illustration.is_empty() or not ResourceLoader.exists(illustration): illustration = PLACEHOLDER_ILLUSTRATION
		if thumbnail.is_empty() or not ResourceLoader.exists(thumbnail): thumbnail = PLACEHOLDER_THUMB
		var id := str(event.get("gallery_entry_id", "cg_%s" % event_id))
		result.append({
			"id": id, "event_id": str(event_id), "type": "event",
			"heroine_id": heroine_id, "title": str(event.get("title", event_id)),
			"texture": illustration, "thumbnail": thumbnail, "unlocked": CheatManager.gallery_access(id, complete or GameManager.unlocked_gallery_entries.has(str(event_id)) or GameManager.unlocked_gallery_entries.has(id)),
			"condition": "Conclua o evento", "placeholder": illustration == PLACEHOLDER_ILLUSTRATION
		})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if str(a.type) != str(b.type): return str(a.type) < str(b.type)
		return str(a.title).to_lower() < str(b.title).to_lower())
	return result

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.035, 0.065, 0.97)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 18
	frame.offset_top = 12
	frame.offset_right = -18
	frame.offset_bottom = -12
	frame.add_theme_stylebox_override("panel", _panel_style())
	add_child(frame)
	catalog_frame = frame
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	frame.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var heading := Label.new()
	heading.text = "Galeria de ilustrações"
	heading.add_theme_font_size_override("font_size", 18)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	completion_label = Label.new()
	header.add_child(completion_label)
	var close := Button.new()
	close.text = "Voltar"
	close.pressed.connect(_close)
	header.add_child(close)
	close.grab_focus()
	var note := Label.new()
	note.text = "As ilustrações provisórias estão identificadas na galeria."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(0.78, 0.81, 0.89)
	root.add_child(note)
	var filters := HBoxContainer.new()
	root.add_child(filters)
	for index in 3:
		var button := Button.new()
		button.text = ["Todas", "Retratos", "Eventos"][index]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_set_filter.bind(index))
		filters.add_child(button)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	grid.resized.connect(scroll.queue_sort, CONNECT_DEFERRED)

func _render_entries() -> void:
	for child in grid.get_children(): child.queue_free()
	var unlocked_count := 0
	for entry in entries:
		if bool(entry.unlocked): unlocked_count += 1
	completion_label.text = "Liberadas: %d / %d  ·  %d%%" % [unlocked_count, entries.size(), int(round(float(unlocked_count) * 100.0 / maxf(1.0, float(entries.size()))))]
	for entry in entries:
		if selected_filter == 1 and str(entry.type) != "character": continue
		if selected_filter == 2 and str(entry.type) != "event": continue
		_add_entry_card(entry)

func _add_entry_card(entry: Dictionary) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style())
	grid.add_child(card)
	var button := Button.new()
	button.flat = true
	button.disabled = not bool(entry.unlocked)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func():
		last_entry_button = button
		_open_entry(entry))
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(content)
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(0, 72)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if str(entry.type) == "character" else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var image_path := str(entry.thumbnail) if bool(entry.unlocked) else PLACEHOLDER_THUMB
	image.texture = load(image_path) as Texture2D
	content.add_child(image)
	var title := Label.new()
	title.text = str(entry.title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 12)
	content.add_child(title)
	var status := Label.new()
	status.text = "Liberada" if bool(entry.unlocked) else "Bloqueada · " + str(entry.condition)
	if bool(entry.placeholder): status.text += " · Arte provisória"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 12)
	status.modulate = Color(0.76, 0.81, 0.91)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status)
	card.add_child(button)

func _open_entry(entry: Dictionary) -> void:
	if not bool(entry.unlocked): return
	_close_viewer()
	catalog_frame.hide()
	viewer_entry = entry
	zoom_value = 1.0
	viewer = Control.new()
	viewer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewer.z_index = 10
	add_child(viewer)
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.012, 0.025, 0.96)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewer.add_child(shade)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 40
	frame.offset_top = 24
	frame.offset_right = -40
	frame.offset_bottom = -24
	frame.add_theme_stylebox_override("panel", _panel_style())
	viewer.add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	frame.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = str(entry.title)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	header.add_child(title)
	var close := Button.new()
	close.text = "Fechar"
	close.pressed.connect(_close_viewer)
	header.add_child(close)
	close.grab_focus()
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root.add_child(scroll)
	viewer_image = TextureRect.new()
	viewer_image.texture = load(str(entry.texture)) as Texture2D
	viewer_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	viewer_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	viewer_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	viewer_image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewer_image.custom_minimum_size = Vector2.ZERO
	scroll.add_child(viewer_image)
	viewer_scroll = scroll
	scroll.resized.connect(_fit_image)
	_fit_image.call_deferred()
	var footer := HBoxContainer.new()
	root.add_child(footer)
	var zoom_out := Button.new()
	zoom_out.text = "−"
	zoom_out.pressed.connect(_change_zoom.bind(-0.2))
	footer.add_child(zoom_out)
	var zoom_label := Label.new()
	zoom_label.name = "ZoomLabel"
	zoom_label.text = "Zoom 100%"
	zoom_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(zoom_label)
	var zoom_in := Button.new()
	zoom_in.text = "+"
	zoom_in.pressed.connect(_change_zoom.bind(0.2))
	footer.add_child(zoom_in)
	if bool(entry.placeholder):
		var placeholder_note := Label.new()
		placeholder_note.text = "Arte provisória · Ilustração do evento em produção"
		placeholder_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		placeholder_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		placeholder_note.add_theme_font_size_override("font_size", 12)
		root.add_child(placeholder_note)
	else:
		var original_note := Label.new()
		original_note.text = "Ilustração original"
		original_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		original_note.add_theme_font_size_override("font_size", 12)
		root.add_child(original_note)
	viewer.set_meta("zoom_label", zoom_label)
	viewer.modulate.a = 0.0
	create_tween().tween_property(viewer, "modulate:a", 1.0, 0.2)

func _change_zoom(delta: float) -> void:
	zoom_value = clampf(zoom_value + delta, 0.8, 2.4)
	_fit_image()
	if is_instance_valid(viewer):
		var label := viewer.get_meta("zoom_label") as Label
		label.text = "Zoom %d%%" % int(round(zoom_value * 100.0))

func _fit_image() -> void:
	if is_instance_valid(viewer_image):
		viewer_image.custom_minimum_size = (viewer_scroll.size * zoom_value).floor()

func _close_viewer() -> void:
	if is_instance_valid(viewer):
		viewer.hide()
		viewer.queue_free()
	viewer = null
	viewer_image = null
	viewer_entry = {}
	catalog_frame.show()
	if is_instance_valid(last_entry_button): last_entry_button.grab_focus()

func _set_filter(index: int) -> void:
	selected_filter = index
	_render_entries()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(viewer): _close_viewer()
		else: _close()

func _close() -> void:
	if from_main_menu:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
		return
	GameManager.close_panel()

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.07, 0.105, 1)
	style.border_color = Color(0.36, 0.41, 0.56, 1)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
