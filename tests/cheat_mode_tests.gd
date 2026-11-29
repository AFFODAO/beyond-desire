extends Node
## Exercises actual input, controls, saves and physics with a disposable normal slot.
var failures := 0
var slot := ""
var primary_hash := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _check(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		push_error(note)

func _ticks(count := 4) -> void:
	for i in count: await get_tree().physics_frame

func _key(code: Key) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
	await _ticks()

func _press(root: Node, title: String) -> void:
	for button in root.find_children("*","Button",true,false):
		if button.text == title and not button.disabled and button.is_visible_in_tree():
			button.pressed.emit()
			return
	_check(false,"Enabled button missing: " + title)

func _pick(picker: OptionButton, id: String) -> void:
	for i in picker.item_count:
		if picker.get_item_metadata(i) == id:
			picker.select(i)
			picker.item_selected.emit(i)
			return
	_check(false,"Missing option: " + id)

func _embedded() -> bool:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var shape: CollisionShape2D = player.get_node("CollisionShape2D")
	var query := PhysicsShapeQueryParameters2D.new()
	query.transform = shape.global_transform
	query.shape = shape.shape
	query.collision_mask = 1
	return not player.get_world_2d().direct_space_state.intersect_shape(query).is_empty()

func _tab(i: int) -> void:
	CheatManager.panel.tabs.current_tab = i
	await _ticks()
	var frame: Rect2 = CheatManager.panel.get_node("Frame").get_global_rect()
	_check(CheatManager.panel.get_viewport_rect().encloses(frame),"Tab exceeds viewport: %d" % i)
	var scroll: ScrollContainer = CheatManager.panel.scroll
	_check(scroll.get_h_scroll_bar().max_value <= scroll.size.x+1,"Horizontal overflow: %d" % i)

func _run() -> void:
	reparent(get_tree().root)
	_check(not CheatManager.activation_allowed(false,false,[]) and CheatManager.activation_allowed(false,true,[]) and CheatManager.activation_allowed(false,false,["--developer"]), "Release gate requires explicit opt-in")
	print("Developer UI: ", DisplayServer.get_name(), " window ", DisplayServer.window_get_size(), " mode ", DisplayServer.window_get_mode(), " viewport ", get_viewport().get_visible_rect().size)
	var restart_key := OS.get_environment("BD_CHEAT_RESTART_ID")
	if restart_key.is_valid_int():
		await _cold_restart(restart_key.to_int())
		return
	slot = OS.get_environment("TEMP").path_join("bd-cheat-test-%d.json" % OS.get_process_id())
	SaveManager.save_path = slot
	SaveManager.has_save = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await get_tree().scene_changed
	await _key(KEY_F9)
	_check(is_instance_valid(CheatManager.panel) and get_tree().paused,"F9 from title opens the gameplay panel")
	if not is_instance_valid(CheatManager.panel):
		get_tree().quit(1)
		return
	var panel = CheatManager.panel
	var capture := OS.get_environment("BD_CHEAT_CAPTURE")
	if not capture.is_empty():
		await RenderingServer.frame_post_draw
		_check(get_viewport().get_texture().get_image().save_png(capture) == OK, "Capture rendered panel")
	var selector: OptionButton = panel.get_node("%Heroine")
	_check(selector.item_count == HeroineRegistry.characters.size(),"Registry-backed character list")
	_pick(selector,"akira")
	var initial := int(RelationshipManager.get_stats("akira").love)
	var original_money := GameManager.money
	# Settle the normal arrival save before recording the original bytes.
	await _key(KEY_F9)
	await _ticks()
	GameManager.save_progress()
	primary_hash = FileAccess.get_sha256(slot)
	await _key(KEY_F9)
	panel = CheatManager.panel
	_press(panel.body.get_node("love"),"+10")
	_check(int(RelationshipManager.get_stats("akira").love) == initial+10,"Love +10")
	await _key(KEY_F9)
	await _key(KEY_H)
	var hud = get_tree().get_first_node_in_group("game_hud")
	_press(hud.ero_status,"Relação")
	await _ticks()
	var values: Array = hud.ero_status.body_box.find_children("*","ProgressBar",true,false)
	_check(not values.is_empty() and values[0].get_parent().get_child(2).text == "%d / 100" % (initial+10),"Ero Status displays actual Love")
	await _key(KEY_F9)
	panel = CheatManager.panel
	_press(panel.body.get_node("love"),"0")
	await _key(KEY_F9)
	await _ticks()
	values = hud.ero_status.body_box.find_children("*","ProgressBar",true,false)
	_check(values[0].get_parent().get_child(2).text == "0 / 100","Already-open status refreshes")
	await _key(KEY_F9)
	panel = CheatManager.panel
	for key in RelationshipManager.STAT_KEYS:
		var spin: SpinBox = panel.body.get_node(key).find_children("*","SpinBox",true,false)[0]
		spin.get_line_edit().text = "42"
		_press(panel.body.get_node(key),"Definir")
		_check(int(RelationshipManager.get_stats("akira")[key]) == 42,"Exact value: "+key)
	_press(panel.body.get_node("love"),"100")
	_press(panel.body.get_node("love"),"+1")
	_check(RelationshipManager.get_stats("akira").love == 100,"Upper bound")
	_press(panel.body.get_node("love"),"0")
	_press(panel.body.get_node("love"),"-10")
	_check(RelationshipManager.get_stats("akira").love == 0,"Lower bound")
	var records_before := RelationshipEventManager.records.duplicate(true)
	var partners_before := RelationshipEventManager.partner_catalog.duplicate(true)
	var completed_before := GameManager.completed_events.duplicate()
	var flags_before := GameManager.story_flags.duplicate(true)
	await _tab(1)
	_press(panel,"Liberar heroína")
	_press(panel,"Ver galeria")
	await _ticks()
	var gallery = hud.cg_gallery
	for i in gallery.entries.size():
		var entry: Dictionary = gallery.entries[i]
		_check(entry.unlocked == (entry.heroine_id == "akira"),"Heroine-specific gallery access")
		if entry.heroine_id == "akira" and entry.type == "event":
			var card: Button = gallery.grid.get_child(i).find_children("*","Button",true,false)[0]
			card.grab_focus()
			await _key(KEY_ENTER)
			_check(gallery.viewer.visible and gallery.viewer_image.texture != null,"Unlocked CG opens viewer")
			if entry.texture == gallery.PLACEHOLDER_ILLUSTRATION: _check(entry.placeholder,"Placeholder is labelled")
			gallery._close_viewer()
	_check(GameManager.story_flags == flags_before and GameManager.completed_events == completed_before and RelationshipEventManager.records == records_before and RelationshipEventManager.partner_catalog == partners_before,"Gallery preserves legitimate history")
	await _key(KEY_F9)
	panel = CheatManager.panel
	await _tab(2)
	var q := "main_city_welcome"
	_pick(panel.body.get_node("Quest"),q)
	_press(panel,"Concluir missão")
	_press(panel,"Cancelar")
	_check(q not in GameManager.completed_quests,"Cancel leaves quest untouched")
	_press(panel,"Concluir missão")
	_press(panel,"Confirmar")
	_check(q in GameManager.completed_quests,"Real quest completion")
	var paid := GameManager.money
	_press(panel,"Redefinir missão")
	_press(panel,"Confirmar")
	_check(q not in GameManager.completed_quests and not GameManager.story_flags.get("market_visited",false) and "yuna_tea_conversation" not in GameManager.unlocked_events, "Reset restores dependent story and event gates")
	_press(panel,"Concluir missão")
	_press(panel,"Confirmar")
	_check(paid == GameManager.money,"Reset cannot pay rewards twice")
	_check("yuna_tea_conversation" in GameManager.unlocked_events,"Completing again reopens event access")
	await _tab(3)
	_press(panel,"Adicionar")
	_check(GameManager.money == paid+10,"Money button updates real balance")
	_press(panel,"Adicionar item")
	var item: String = panel.picked.Item
	_check(EconomyManager.quantity(item)>0,"Inventory addition")
	_press(panel,"Zerar item")
	_press(panel,"Confirmar")
	_check(EconomyManager.quantity(item)==0,"Selected inventory is cleared")
	GameManager.energy = 13
	_press(panel,"Restaurar energia")
	_check(GameManager.energy == 100,"Energy restored")
	await _tab(5)
	var history := GameManager.dialogue_history.duplicate(true)
	_press(panel,"Prévia sem registro")
	await _ticks()
	var dialogue = hud.heroine_dialogue
	_check(dialogue.preview_only,"Preview uses story presenter")
	dialogue._choose(dialogue.choices[0])
	_check(RelationshipEventManager.records == records_before and RelationshipEventManager.partner_catalog == partners_before and GameManager.completed_events == completed_before and GameManager.dialogue_history == history,"Event preview has no side effects")
	GameManager.close_panel()
	await _key(KEY_F9)
	panel = CheatManager.panel
	await _tab(4)
	_press(panel,"Mostrar colisões")
	_check(get_tree().current_scene.get_node("CollisionDebugOverlay").visible,"Collision overlay")
	_press(panel,"Avançar 1 hora")
	_press(panel,"Noite")
	_check(GameManager.minute_of_day==1320,"Time preset")
	_pick(panel.body.get_node("Destination"),"cafe")
	_press(panel,"Teletransportar")
	await get_tree().scene_changed
	await _ticks()
	_check(GameManager.current_location=="cafe" and GameManager.return_building_id=="cafe" and not _embedded(),"Teleport lands inside café on walkable ground")
	_check(FileAccess.get_sha256(slot)==primary_hash and not FileAccess.file_exists(slot+".developer.json"),"Volatile changes never reach disk")
	await _key(KEY_F9)
	panel = CheatManager.panel
	panel.get_node("%Persist").button_pressed = true
	_press(panel,"Confirmar")
	_press(panel,"Salvar cópia")
	_check(FileAccess.file_exists(slot+".developer.json") and FileAccess.file_exists(slot+".developer.json.bak"),"Save and backup exist")
	var expected_money := GameManager.money
	CheatManager.close_panel(true)
	CheatManager.leave_session()
	GameManager.money = 0
	GameManager.continue_game()
	await get_tree().scene_changed
	await _ticks()
	_check(CheatManager.active and CheatManager.persistent and GameManager.money==expected_money and GameManager.current_location=="cafe" and RelationshipManager.get_stats("akira").love==0 and CheatManager.gallery_access("character_akira",false),"Persisted developer session resumes via normal Continue")
	_check(FileAccess.get_sha256(slot)==primary_hash,"Original save remains byte-identical")
	await _advanced_checks()
	await _key(KEY_ESCAPE)
	var pause_hud = get_tree().get_first_node_in_group("game_hud")
	_press(pause_hud.pause_layer,"Modo de desenvolvimento · F9")
	await _ticks()
	_check(is_instance_valid(CheatManager.panel),"Pause menu opens cheat mode")
	await _key(KEY_F9)
	_check(get_tree().paused and pause_hud.pause_layer.visible,"F9 returns to pause")
	await _key(KEY_ESCAPE)
	await _key(KEY_F9)
	panel = CheatManager.panel
	_press(panel,"Limpar testes")
	_press(panel,"Confirmar")
	await get_tree().scene_changed
	await _ticks()
	_check(not CheatManager.active and not FileAccess.file_exists(slot+".developer.json") and not FileAccess.file_exists(slot+".developer.json.bak"),"Clear removes persistent overrides and backup")
	_check(GameManager.current_location=="house" and GameManager.money==original_money and RelationshipManager.get_stats("akira").love==initial and not CheatManager.gallery_access("character_akira",false),"Baseline restored")
	_check(FileAccess.get_sha256(slot)==primary_hash,"Clear leaves original file untouched")
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await get_tree().scene_changed
	var legacy := FileAccess.open(slot, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"save_version":1,"scene":GameManager.HOUSE_SCENE,"location":"house","x":190,"y":205,"inventory":["Cartão-postal"],"money":81}))
	legacy.close()
	var legacy_hash := FileAccess.get_sha256(slot)
	await _key(KEY_F9)
	_check(CheatManager.panel != null and GameManager.money==81 and EconomyManager.quantity("postcard")==1,"F9 opens a migrated legacy game")
	CheatManager.set_money(123)
	CheatManager.set_persistence(true)
	CheatManager.clear_overrides()
	await get_tree().scene_changed
	await _ticks()
	_check(FileAccess.get_sha256(slot)==legacy_hash and GameManager.money==81,"Legacy slot retains original bytes")
	print("Developer gameplay sequence finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)

func _advanced_checks() -> void:
	for id in CheatManager.destinations():
		_check(CheatManager.teleport(id), "Destination accepted: " + id)
		await get_tree().scene_changed
		await _ticks()
		_check(not _embedded(),"Collision-free marker: " + id)
	CheatManager.teleport("cafe")
	await get_tree().scene_changed
	await _ticks()
	var stranded := get_tree().get_first_node_in_group("player") as Node2D
	stranded.position = Vector2(-100,-100)
	CheatManager.rescue()
	await get_tree().scene_changed
	await _ticks()
	_check(not _embedded() and GameManager.current_location=="cafe","Rescue from outside the floor")
	CheatManager.set_stats(HeroineRegistry.characters.keys(),100)
	for id in HeroineRegistry.characters:
		for value in RelationshipManager.get_stats(id).values(): _check(value==100,"Max all heroines")
	CheatManager.set_stats(HeroineRegistry.characters.keys(),0)
	CheatManager.restore_stats("akira")
	CheatManager.set_money(-1)
	_check(GameManager.money==0,"Money is bounded below")
	CheatManager.set_quantity("iced_coffee",-6)
	_check(EconomyManager.quantity("iced_coffee")==0,"Stock is bounded below")
	CheatManager.set_story_flag("met_akira",true)
	CheatManager.set_gallery(["character_akira"],0)
	_check(not CheatManager.gallery_access("character_akira",true),"Selective lock masks an earned portrait")
	CheatManager.set_gallery(["character_akira"],-1)
	_check(CheatManager.gallery_access("character_akira",true) and GameManager.story_flags.met_akira,"Removing mask restores earned portrait")
	CheatManager.unlock_place("market")
	_check("Lojas" in GameManager.discovered and "shop" in GameManager.unlocked_locations,"Location unlock appears on the normal map")
	CheatManager.set_stage("akira",2)
	_check(RelationshipManager.stage_rank("akira")==2,"Stage override")
	CheatManager.set_stage("akira",-1)
	_check(RelationshipManager.stage_rank("akira")==1,"Natural relationship stage restored")
	CheatManager.set_story_flag("akira_walk_invited",true)
	CheatManager.set_time(16)
	QuestManager.set_test_completion("akira_intro",true)
	CheatManager.teleport("park")
	await get_tree().scene_changed
	await _ticks()
	var event: Dictionary = EventManager.events["akira_park_walk"]
	_check(CheatManager.test_event_available(event),"Existing event gates satisfied at the park")
	if CheatManager.test_event(event.id,false):
		var hud = get_tree().get_first_node_in_group("game_hud")
		hud.heroine_dialogue._choose(event.choices[0])
		_check(event.id in GameManager.completed_events and RelationshipEventManager.has_completed_event("akira",event.id),"Playing the real event records its choice in the isolated game")
		_check(not CheatManager.test_event(event.id,false),"Nonrepeatable event cannot record twice")
		GameManager.close_panel()
	else: _check(false,"Live test opens available event")
	CheatManager.set_money(731)
	CheatManager.save_changes()
	CheatManager.save_changes()
	CheatManager.leave_session()
	var corrupt := FileAccess.open(slot+".developer.json",FileAccess.WRITE)
	corrupt.store_string("{")
	corrupt.close()
	GameManager.continue_game()
	await get_tree().scene_changed
	await _ticks()
	_check(CheatManager.persistent and GameManager.money==731,"Corrupt developer file recovers from backup")

func _exit_tree() -> void:
	if slot.is_empty(): return
	for suffix in ["",".developer.json",".developer.json.tmp",".developer.json.bak"]:
		if FileAccess.file_exists(slot+suffix): DirAccess.remove_absolute(slot+suffix)

func _cold_restart(id: int) -> void:
	slot = OS.get_environment("TEMP").path_join("bd-cheat-restart-%d.json" % id)
	SaveManager.save_path = slot
	if not FileAccess.file_exists(slot):
		GameManager.start_new_game()
		await get_tree().scene_changed
		await _ticks()
		CheatManager.set_stat("akira","love",67)
		CheatManager.set_gallery(["character_akira"],1)
		CheatManager.set_money(54321)
		CheatManager.teleport("cafe")
		await get_tree().scene_changed
		await _ticks()
		_check(CheatManager.set_persistence(true),"Cold save to disk")
		print("Developer cold write: ", failures)
		# The second engine process owns cleanup of this unique test slot.
		slot = ""
	else:
		_check(not CheatManager.active and GameManager.money!=54321,"Fresh engine has no development state in memory")
		GameManager.continue_game()
		await get_tree().scene_changed
		await _ticks()
		_check(CheatManager.persistent and GameManager.money==54321 and GameManager.current_location=="cafe" and RelationshipManager.get_stats("akira").love==67 and CheatManager.gallery_access("character_akira",false),"Cold launch resumes complete test branch")
		CheatManager.clear_overrides()
		await get_tree().scene_changed
		await _ticks()
		_check(GameManager.current_location=="house" and GameManager.money==30 and not CheatManager.active,"Cold reset restores original game")
		print("Developer cold read and reset: ", failures)
	get_tree().quit(1 if failures else 0)
