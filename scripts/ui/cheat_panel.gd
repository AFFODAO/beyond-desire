extends Control

const TABS := ["Atributos", "Galeria", "Missões e história", "Economia", "Mundo e hora", "Eventos"]
var heroine := ""
var picked := {}
var pending := Callable()
@onready var body: VBoxContainer = %Body
@onready var scroll: ScrollContainer = %Scroll
@onready var tabs: TabBar = %Tabs
@onready var confirmation: VBoxContainer = %Confirm
@onready var status: Label = %Status

func _ready() -> void:
	for id in HeroineRegistry.characters:
		var selector: OptionButton = %Heroine
		selector.add_item(str(HeroineRegistry.get_character(id).get("name",id)))
		selector.set_item_metadata(selector.item_count-1,id)
		if heroine.is_empty(): heroine = id
	%Heroine.item_selected.connect(func(i): heroine = %Heroine.get_item_metadata(i); _render(true))
	%Close.pressed.connect(CheatManager.close_panel)
	for title in TABS: tabs.add_tab(title)
	tabs.tab_changed.connect(func(_i): _render(true))
	%Body.resized.connect(scroll.queue_sort, CONNECT_DEFERRED)
	%Persist.toggled.connect(_persist)
	%FileActions.get_node("Save").pressed.connect(_save)
	%FileActions.get_node("Reload").pressed.connect(func(): _ask("Recarregar a última cópia salva? Edições posteriores em memória serão descartadas.", CheatManager.reload_changes))
	%FileActions.get_node("Clear").pressed.connect(func(): _ask("Descartar toda a sessão de testes e suas cópias em disco? Você voltará ao ponto anterior à primeira alteração.", CheatManager.clear_overrides))
	confirmation.get_node("Actions/Cancel").pressed.connect(cancel_confirmation)
	confirmation.get_node("Actions/Apply").pressed.connect(_confirm)
	status.text = "Alterações de teste usam uma cópia separada do jogo."
	_render(true)
	tabs.grab_focus()

func _save() -> void:
	if CheatManager.save_changes():
		_done("Cópia de teste salva em disco." if CheatManager.persistent else "Cópia salva na memória desta execução.")
	else: _done(CheatManager.last_error)

func _persist(on: bool) -> void:
	%Persist.set_pressed_no_signal(CheatManager.persistent)
	_ask("Guardar o progresso de teste em arquivo separado e retomá-lo ao continuar?" if on else "Apagar as cópias de teste em disco e continuar só na memória?", func(): _done("Persistência atualizada." if CheatManager.set_persistence(on) else CheatManager.last_error))

func _ask(message: String, action: Callable) -> void:
	pending = action
	confirmation.get_node("Message").text = message
	confirmation.show()
	scroll.hide()
	tabs.hide()
	%Heroine.disabled = true
	%FileActions.hide()
	confirmation.get_node("Actions/Cancel").grab_focus()

func cancel_confirmation() -> bool:
	if not pending.is_valid(): return false
	pending = Callable()
	confirmation.hide()
	scroll.show()
	tabs.show()
	%FileActions.show()
	%Heroine.disabled = false
	tabs.grab_focus()
	return true

func _confirm() -> void:
	var action := pending
	cancel_confirmation()
	if action.is_valid():
		var result: Variant = action.call()
		if result is bool and not result and is_inside_tree(): _done(CheatManager.last_error if not CheatManager.last_error.is_empty() else "Operação indisponível.")
		elif is_inside_tree() and not is_queued_for_deletion(): _render()

func _done(message := "Alteração aplicada.") -> void:
	if is_queued_for_deletion(): return
	status.text = message
	_render()

func _render(top := false) -> void:
	var y := 0 if top else scroll.scroll_vertical
	var focus := get_viewport().gui_get_focus_owner()
	var focus_path := NodePath("")
	if focus and body.is_ancestor_of(focus): focus_path = body.get_path_to(focus)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	match tabs.current_tab:
		0: _stats()
		1: _gallery()
		2: _story()
		3: _economy()
		4: _world()
		5: _events()
	%Persist.set_pressed_no_signal(CheatManager.persistent)
	%FileActions.get_node("Clear").disabled = not CheatManager.active
	if not focus_path.is_empty():
		var next := body.get_node_or_null(focus_path) as Control
		if next: next.grab_focus.call_deferred()
	scroll.set_deferred("scroll_vertical",y)

func _label(value: String, parent: Control = body) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _heading(value: String) -> void:
	var label := _label(value)
	label.add_theme_font_size_override("font_size",15)
	label.add_theme_color_override("font_color",Color("#a2d8ce"))

func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	body.add_child(row, true)
	return row

func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.name = title.validate_node_name()
	button.pressed.connect(action)
	parent.add_child(button, true)
	return button

func _number(parent: Control, initial: int, upper := 999999999) -> SpinBox:
	var number := SpinBox.new()
	number.max_value = upper
	number.value = initial
	number.custom_minimum_size.x = 71 if upper == 100 else 110
	number.get_line_edit().select_all_on_focus = true
	parent.add_child(number, true)
	return number

func _value(number: SpinBox) -> int:
	number.apply()
	return int(number.value)

func _picker(key: String, options: Dictionary) -> String:
	var selector := OptionButton.new()
	selector.name = key
	selector.fit_to_longest_item = false
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(selector)
	for id in options:
		selector.add_item(str(options[id]))
		selector.set_item_metadata(selector.item_count-1,id)
		if id == picked.get(key,""): selector.select(selector.item_count-1)
	if selector.item_count == 0: return ""
	picked[key] = selector.get_selected_metadata()
	selector.item_selected.connect(func(i): picked[key] = selector.get_item_metadata(i); _render())
	return str(picked[key])

func _stats() -> void:
	var stats := RelationshipManager.get_stats(heroine)
	if stats.is_empty(): return
	for key: String in RelationshipManager.STAT_KEYS:
		var row := _row()
		row.name = key
		var name_label := _label(RelationshipManager.STAT_LABELS[key],row)
		name_label.custom_minimum_size.x = 93
		var current := int(stats[key])
		for step: int in [-10,-1,1,10]:
			_button(row,"%+d" % step,_stat.bind(key,current+step))
		var exact := _number(row,current,100)
		_button(row,"Definir",func(): _stat(key,_value(exact)))
		_button(row,"0",_stat.bind(key,0))
		_button(row,"100",_stat.bind(key,100))
	var selected := _row()
	_button(selected,"Maximizar heroína",_bulk.bind(false,100))
	_button(selected,"Zerar heroína",_bulk.bind(false,0))
	_button(selected,"Restaurar heroína",func(): CheatManager.restore_stats(heroine); _done())
	var all := _row()
	_button(all,"Maximizar todas",_bulk.bind(true,100))
	_button(all,"Zerar todas",_bulk.bind(true,0))

func _stat(key: String, value: int) -> void:
	CheatManager.set_stat(heroine,key,value)
	_done("%s atualizado." % RelationshipManager.STAT_LABELS[key])

func _bulk(all: bool, value: int) -> void:
	var ids: Array = HeroineRegistry.characters.keys() if all else [heroine]
	_ask("Definir os nove atributos de %s como %d?" % ["todas as heroínas" if all else HeroineRegistry.get_character(heroine).name,value],func(): CheatManager.set_stats(ids,value); _done())

func _gallery() -> void:
	var catalog := CheatManager.gallery_entries()
	var options := {}
	var all := []
	var mine := []
	for entry in catalog:
		all.append(entry.id)
		if entry.heroine_id == heroine:
			mine.append(entry.id)
			options[entry.id] = "%s · %s%s" % [entry.title,"liberada" if entry.unlocked else "bloqueada"," · arte provisória" if entry.placeholder else ""]
	_heading("Ilustrações da heroína")
	var id := _picker("GalleryEntry",options)
	var entry_row := _row()
	_button(entry_row,"Liberar imagem",_images.bind([id],1))
	_button(entry_row,"Bloquear imagem",_images.bind([id],0))
	_button(entry_row,"Usar condição normal",_images.bind([id],-1))
	_heading("Coleção")
	var group := _row()
	_button(group,"Liberar heroína",_images.bind(mine,1))
	_button(group,"Liberar todas",_images.bind(all,1))
	_button(group,"Bloquear todas",func(): _ask("Bloquear temporariamente todas as imagens nesta cópia?",_images.bind(all,0)))
	_button(group,"Restaurar progressão normal",_images.bind(all,-1))
	_button(_row(),"Ver galeria",func(): CheatManager.close_panel(true); get_tree().get_first_node_in_group("game_hud").show_cg_gallery())

func _images(ids: Array, access: int) -> void:
	CheatManager.set_gallery(ids,access)
	_done("Acesso à galeria atualizado.")

func _story() -> void:
	_heading("Missões")
	var options := {}
	var statuses := {"locked":"bloqueada","available":"disponível","active":"ativa","completed":"concluída"}
	for id in QuestManager.definitions:
		options[id] = "%s · %s" % [QuestManager.definitions[id].title,statuses.get(QuestManager.states[id].status,QuestManager.states[id].status)]
	var quest := _picker("Quest",options)
	var row := _row()
	_button(row,"Concluir missão",func(): _ask("Concluir os objetivos e conceder recompensas e desbloqueios na cópia de teste?",_quest.bind(quest,true)))
	_button(row,"Redefinir missão",func(): _ask("Zerar os objetivos e recolher liberações exclusivas desta missão? Itens, dinheiro e atributos recebidos serão mantidos.",_quest.bind(quest,false)))
	_heading("Marcadores da história")
	var flags := {}
	for key in CheatManager.story_keys():
		flags[key] = "%s · %s" % [key,"ativo" if GameManager.story_flags.get(key,false) else "inativo"]
	var flag := _picker("StoryFlag",flags)
	row = _row()
	for on: bool in [true,false]:
		_button(row,"Ativar" if on else "Desativar",func(): _ask("Alterar este marcador pode abrir ou fechar opções de diálogo e eventos.",func(): _done(CheatManager.set_story_flag(flag,on))))
	_heading("Etapa de relacionamento · " + RelationshipManager.stage_label(heroine))
	var ranks := {}
	for i in RelationshipManager.STAGES.size(): ranks[str(i)] = RelationshipManager.STAGE_LABELS[i]
	var rank := int(_picker("Stage",ranks))
	row = _row()
	_button(row,"Simular etapa",func(): CheatManager.set_stage(heroine,rank); _done())
	_button(row,"Restaurar etapa normal",func(): CheatManager.set_stage(heroine,-1); _done())
	_heading("Locais")
	var place := _place_picker()
	_button(_row(),"Liberar local no mapa",func(): CheatManager.unlock_place(place); _done())

func _quest(id: String, complete: bool) -> void:
	if CheatManager.begin(): _done(QuestManager.set_test_completion(id,complete))

func _economy() -> void:
	_heading("Saldo · %d moedas" % GameManager.money)
	var row := _row()
	var amount := _number(row,10)
	_button(row,"Adicionar",func(): CheatManager.set_money(GameManager.money+_value(amount)); _done())
	_button(row,"Retirar",func(): CheatManager.set_money(GameManager.money-_value(amount)); _done())
	_button(row,"Definir saldo",func(): CheatManager.set_money(_value(amount)); _done())
	_button(row,"1 milhão",func(): CheatManager.set_money(1000000); _done())
	_button(row,"Restaurar saldo inicial",func(): CheatManager.set_money(int(CheatManager.baseline.money)); _done()).disabled = not CheatManager.active
	_heading("Inventário")
	var options := {}
	for key in EconomyManager.items:
		options[key] = "%s · %d em estoque" % [EconomyManager.items[key].name,EconomyManager.quantity(key)]
	var id := _picker("Item",options)
	row = _row()
	var qty := _number(row,1)
	_button(row,"Adicionar item",func(): CheatManager.set_quantity(id,EconomyManager.quantity(id)+_value(qty)); _done())
	_button(row,"Retirar item",func(): CheatManager.set_quantity(id,EconomyManager.quantity(id)-_value(qty)); _done())
	_button(row,"Zerar item",func(): _ask("Remover todas as unidades deste item de teste?",func(): CheatManager.set_quantity(id,0); _done()))
	_button(row,"Restaurar quantidade inicial",func(): CheatManager.set_quantity(id,int(CheatManager.baseline.inventory.get(id,0))); _done()).disabled = not CheatManager.active
	_heading("Energia · %d / 100" % GameManager.energy)
	_button(_row(),"Restaurar energia",func(): CheatManager.restore_energy(); _done())

func _place_picker() -> String:
	var places := {}
	for id in CheatManager.destinations():
		places[id] = CheatManager.destinations()[id].title
	return _picker("Destination",places)

func _world() -> void:
	_heading("Dia %d · %s · %s" % [GameManager.day,GameManager.clock_text(),GameManager.current_title])
	var row := _row()
	_button(row,"Avançar 1 hora",func(): CheatManager.advance(60); _done())
	_button(row,"Próximo dia",func(): CheatManager.advance(1440-GameManager.minute_of_day+360); _done())
	row = _row()
	for pair in [["Manhã",8],["Tarde",14],["Entardecer",18],["Noite",22]]:
		_button(row,pair[0],func(): CheatManager.set_time(pair[1]); _done())
	_heading("Destino")
	var place := _place_picker()
	row = _row()
	_button(row,"Teletransportar",CheatManager.teleport.bind(place))
	_button(row,"Voltar para casa",CheatManager.teleport.bind("protagonist_house"))
	_button(row,"Recuperar posição",CheatManager.rescue)
	var overlay := get_tree().current_scene.get_node_or_null("CollisionDebugOverlay") as CollisionDebugOverlay
	if overlay:
		_button(_row(),"Ocultar colisões" if overlay.visible else "Mostrar colisões",func(): overlay.set_enabled(not overlay.visible); _done())

func _events() -> void:
	var options := {}
	for key in EventManager.events:
		var event: Dictionary = EventManager.events[key]
		if event.heroine_id == heroine: options[key] = event.title
	var id := _picker("Event",options)
	if id.is_empty():
		_label("Nenhum evento cadastrado para esta heroína.")
		return
	var event: Dictionary = EventManager.events[id]
	var available := CheatManager.test_event_available(event)
	var unlocked: bool = event.get("quest_unlock_id","") == "" or id in GameManager.unlocked_events
	_heading("%s · %s" % [id,HeroineRegistry.get_character(heroine).name])
	_label("Disponível agora: %s    Liberado por missão: %s    Concluído: %s" % [_yes(available),_yes(unlocked),_yes(id in GameManager.completed_events or RelationshipEventManager.has_completed_event(heroine,id))])
	var labels := {"required_stage":"Etapa","required_flags":"Marcadores","required_quest_flags":"Missões concluídas","quest_unlock_id":"Missão de liberação","minimum_stats":"Atributos","location_ids":"Local do jogador","required_npc_place_ids":"Agenda da heroína"}
	for key in labels:
		if event.has(key) and str(event[key]) not in ["","[]","{}"]: _label("%s · %s" % [labels[key],str(event[key])])
	_label("Horário · %s a %s" % [_clock(event.get("time_from",0)),_clock(event.get("time_to",1440))])
	var row := _row()
	_button(row,"Prévia sem registro",CheatManager.test_event.bind(id,true))
	var live := _button(row,"Testar conclusão",func(): _ask("Jogar este evento com as condições atuais? A escolha poderá gravar recompensas e histórico apenas na cópia de teste.",CheatManager.test_event.bind(id,false)))
	live.disabled = not available

func _yes(value: bool) -> String:
	return "sim" if value else "não"

func _clock(minute: int) -> String:
	return "%02d:%02d" % [floori(minute / 60.0),minute % 60]
