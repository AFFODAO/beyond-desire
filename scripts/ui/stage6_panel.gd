extends Control
## Shared full-screen inventory, shop, and quest-journal panel.

var mode := "inventory"
var shop_id := "market"
var selling := false
var message := ""
var body: VBoxContainer
var balance_label: Label
var close_button: Button

func configure(panel_mode: String, argument := "") -> void:
	mode = panel_mode
	if panel_mode == "shop": shop_id = argument

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_render()

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.02, 0.035, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 24
	frame.offset_top = 18
	frame.offset_right = -24
	frame.offset_bottom = -18
	frame.add_theme_stylebox_override("panel", _panel_style())
	add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 7)
	frame.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = _panel_title()
	title.add_theme_font_size_override("font_size", 17)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	balance_label = Label.new()
	balance_label.text = "Moedas: %d" % GameManager.money
	header.add_child(balance_label)
	close_button = Button.new()
	close_button.text = "Fechar"
	close_button.pressed.connect(GameManager.close_panel)
	header.add_child(close_button)
	close_button.grab_focus()
	if mode == "shop":
		var transactions := HBoxContainer.new()
		root.add_child(transactions)
		var buy := Button.new()
		buy.text = "Comprar"
		buy.pressed.connect(_set_selling.bind(false))
		transactions.add_child(buy)
		var sell := Button.new()
		sell.text = "Vender"
		sell.pressed.connect(_set_selling.bind(true))
		transactions.add_child(sell)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	body.resized.connect(scroll.queue_sort, CONNECT_DEFERRED)
	var footer := Label.new()
	footer.text = message
	footer.add_theme_font_size_override("font_size", 12)
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(footer)
	set_meta("footer", footer)

func _panel_title() -> String:
	match mode:
		"inventory": return "Inventário"
		"shop": return str(EconomyManager.shops.get(shop_id, {}).get("name", "Loja"))
		"quest_journal": return "Diário de missões"
	return ""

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

func _render() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var previous_id := ""
	if focused and body.is_ancestor_of(focused):
		previous_id = str(focused.get_meta("entry_id", ""))
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	balance_label.text = "Moedas: %d  ·  Energia: %d" % [GameManager.money, GameManager.energy]
	match mode:
		"inventory": _render_inventory()
		"shop": _render_shop()
		"quest_journal": _render_quests()
	if previous_id != "":
		var buttons := body.find_children("*", "Button", true, false)
		for button in buttons:
			if str(button.get_meta("entry_id", "")) == previous_id:
				button.grab_focus.call_deferred()
				return
		if buttons.is_empty(): close_button.grab_focus.call_deferred()
		else: buttons[0].grab_focus.call_deferred()
	
func _set_selling(value: bool) -> void:
	selling = value
	message = ""
	_render()
	if is_instance_valid(get_meta("footer")): get_meta("footer").text = message

func _render_inventory() -> void:
	var has_items := false
	for item_id in GameManager.inventory:
		var amount := EconomyManager.quantity(str(item_id))
		if amount <= 0: continue
		var item := EconomyManager.get_item(str(item_id))
		if item.is_empty(): continue
		has_items = true
		_add_item_row(item, amount, false)
	if not has_items: _add_label(body, "Seu inventário está vazio.", 11)

func _render_shop() -> void:
	if not _shop_open():
		_add_label(body, "A loja está fechada.", 12)
		return
	if selling:
		_add_label(body, "Escolha um item para vender.", 9)
		var has_sellable := false
		for item_id in GameManager.inventory:
			var item := EconomyManager.get_item(str(item_id))
			if item.is_empty() or int(item.get("sell_price", 0)) <= 0 or EconomyManager.quantity(str(item_id)) <= 0: continue
			has_sellable = true
			_add_item_row(item, EconomyManager.quantity(str(item_id)), true)
		if not has_sellable: _add_label(body, "Você não tem itens para vender.", 10)
	else:
		_add_label(body, "Escolha um item para comprar.", 9)
		for item in EconomyManager.items_for_shop(shop_id): _add_item_row(item, EconomyManager.quantity(str(item.id)), true)

func _add_item_row(item: Dictionary, amount: int, transaction_buttons: bool) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style())
	body.add_child(card)
	var row := HBoxContainer.new()
	card.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(42, 42)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load(str(item.get("icon", ""))) as Texture2D
	row.add_child(icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	_add_label(info, "%s  ×%d" % [str(item.get("name", item.get("id", "Item"))), amount], 11)
	_add_label(info, str(item.get("description", "")), 9, true)
	_add_label(info, "Categoria: %s" % str({"gift":"Presente", "consumable":"Consumível", "quest":"Missão"}.get(item.get("category"), "Item")), 8)
	if mode == "inventory" and bool(item.get("consumable", false)):
		var use := Button.new()
		use.set_meta("entry_id", item.id)
		use.text = "Usar"
		use.pressed.connect(_use_item.bind(str(item.id)))
		row.add_child(use)
	elif transaction_buttons and mode == "shop":
		var action := Button.new()
		action.set_meta("entry_id", item.id)
		if selling:
			action.text = "Vender 1 · %d" % int(item.get("sell_price", 0))
			action.pressed.connect(_sell_item.bind(str(item.id)))
		else:
			action.text = "Comprar 1 · %d" % int(item.get("price", 0))
			action.pressed.connect(_buy_item.bind(str(item.id)))
		row.add_child(action)

func _render_quests() -> void:
	_render_quest_section("Missões em andamento", QuestManager.journal_quests("active"), false)
	_render_quest_section("Missões disponíveis", QuestManager.journal_quests("available"), true)
	_render_quest_section("Missões concluídas", QuestManager.journal_quests("completed"), false)

func _render_quest_section(title: String, quests: Array[Dictionary], accept: bool) -> void:
	_add_label(body, title, 13)
	if quests.is_empty():
		_add_label(body, "Nenhuma", 9)
		return
	for quest in quests:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style())
		body.add_child(card)
		var content := VBoxContainer.new()
		card.add_child(content)
		_add_label(content, "%s  ·  %s" % [str(quest.title), str({"main":"Principal", "exploration":"Exploração", "side":"Secundária", "heroine_introduction":"Apresentação", "heroine_assistance":"Ajuda pessoal", "relationship":"Relacionamento"}.get(quest.quest_type, "Missão"))], 11)
		_add_label(content, str(quest.get("description", "")), 9, true)
		var related_id := str(quest.get("related_character_id", ""))
		var related_name := str(HeroineRegistry.get_character(related_id).get("name", "Comunidade")) if related_id != "" else "Comunidade"
		_add_label(content, "Personagem: " + related_name, 8)
		var state: Dictionary = quest.get("state", {})
		for objective in quest.get("objectives", []):
			var objective_id := str(objective.get("id", "objective"))
			var progress := int(state.get("objectives", {}).get(objective_id, 0))
			var required := maxi(1, int(objective.get("required_count", 1)))
			_add_label(content, "%s  %d/%d" % [str(objective.get("description", objective_id)), progress, required], 9)
		_add_label(content, "Recompensas: " + QuestManager.reward_summary(quest), 8, true)
		if accept:
			var button := Button.new()
			button.set_meta("entry_id", quest.id)
			button.text = "Aceitar missão"
			button.pressed.connect(_accept_quest.bind(str(quest.id)))
			content.add_child(button)

func _accept_quest(quest_id: String) -> void:
	if QuestManager.accept_quest(quest_id): message = "Missão aceita."
	else: message = "Esta missão está indisponível."
	_render()
	get_meta("footer").text = message

func _use_item(item_id: String) -> void:
	var result := EconomyManager.use_item(item_id)
	message = "Você usou %s e recuperou %d de energia." % [str(result.get("item", {}).get("name", "item")), int(result.get("restored", 0))] if bool(result.get("ok", false)) else "Você não pode usar este item agora."
	_render()
	get_meta("footer").text = message

func _buy_item(item_id: String) -> void:
	var result := EconomyManager.buy_item(shop_id, item_id)
	message = "Você comprou %s." % str(result.get("item", {}).get("name", item_id)) if bool(result.get("ok", false)) else str(result.get("message", "Não foi possível comprar."))
	_render()
	get_meta("footer").text = message

func _sell_item(item_id: String) -> void:
	var result := EconomyManager.sell_item(item_id)
	message = "Você vendeu %s." % str(result.get("item", {}).get("name", item_id)) if bool(result.get("ok", false)) else str(result.get("message", "Não foi possível vender."))
	_render()
	get_meta("footer").text = message

func _shop_open() -> bool:
	var shop: Dictionary = EconomyManager.shops.get(shop_id, {})
	return not shop.is_empty() and GameManager.minute_of_day >= int(shop.get("hours_from", 0)) and GameManager.minute_of_day < int(shop.get("hours_to", 1440))

func _add_label(parent: Node, text_value: String, size := 10, _wrap := false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", maxi(12, size))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label
