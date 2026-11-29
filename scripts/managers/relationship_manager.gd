extends Node
## Independent, bounded relationship tracks and story-led relationship stages.

const STAT_KEYS := ["love", "affection", "trust", "attraction", "intimacy", "corruption", "loyalty", "jealousy", "familiarity"]
const STAT_LABELS := {"love":"Amor", "affection":"Afeto", "trust":"Confiança", "attraction":"Atração", "intimacy":"Intimidade", "corruption":"Corrupção", "loyalty":"Lealdade", "jealousy":"Ciúme", "familiarity":"Familiaridade"}
const STAGES := ["Stranger", "Acquaintance", "Friend", "Close Friend", "Romantic Interest", "Partner"]
const STAGE_LABELS := ["Desconhecidos", "Conhecidos", "Amizade", "Amizade próxima", "Interesse romântico", "Relacionamento"]
const GIFT_IDS := {
	"Café gelado": "iced_coffee",
	"Chá de jasmim": "jasmine_tea",
	"Lírio branco": "white_lily",
	"Ingresso de show": "concert_ticket",
	"Cartão-postal": "postcard"
}

func stage_label(heroine_id: String) -> String:
	return STAGE_LABELS[stage_rank(heroine_id)]

func get_stats(heroine_id: String) -> Dictionary:
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	if data.is_empty(): return {}
	var initial: Dictionary = data.get("relationship_variables", {})
	var stats: Dictionary = GameManager.heroine_relationships.get(heroine_id, {}).duplicate(true)
	for key in STAT_KEYS:
		stats[key] = clampi(int(stats.get(key, initial.get(key, 0))), 0, 100)
	GameManager.heroine_relationships[heroine_id] = stats
	return stats

func apply_deltas(heroine_id: String, deltas: Dictionary, _reason := "") -> Dictionary:
	var stats := get_stats(heroine_id)
	if stats.is_empty(): return {}
	var changes: Dictionary = {}
	for key in deltas:
		if not STAT_KEYS.has(str(key)): continue
		var before := int(stats[key])
		stats[key] = clampi(before + int(deltas[key]), 0, 100)
		changes[key] = int(stats[key]) - before
	GameManager.heroine_relationships[heroine_id] = stats
	GameManager.save_progress()
	return changes

func apply_action(heroine_id: String, action_id: String, context: Dictionary = {}) -> Dictionary:
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	if data.is_empty(): return {}
	var deltas: Dictionary = data.get("action_reactions", {}).get(action_id, {}).duplicate(true)
	if action_id == "gift":
		var item_id := str(context.get("item_id", ""))
		var response: Dictionary = data.get("gift_reactions", {}).get(item_id, {})
		for key in response:
			deltas[key] = int(deltas.get(key, 0)) + int(response[key])
	return apply_deltas(heroine_id, deltas, action_id)

func record_choice(heroine_id: String, choice: Dictionary) -> Dictionary:
	var legacy: Dictionary = {}
	if choice.has("relationship_deltas"):
		legacy = choice.get("relationship_deltas", {}).duplicate(true)
	var affection := int(choice.get("affection", 0))
	var trust := int(choice.get("trust", 0))
	if affection != 0:
		legacy["affection"] = affection * 3
		legacy["love"] = affection
		legacy["attraction"] = affection
	if trust != 0: legacy["trust"] = trust * 3
	if affection != 0 or trust != 0: legacy["familiarity"] = 2
	var direct_changes := apply_deltas(heroine_id, legacy, "diálogo")
	var action_id := str(choice.get("action_id", ""))
	if action_id != "":
		var action_changes := apply_action(heroine_id, action_id, choice.get("action_context", {}))
		for key in action_changes: direct_changes[key] = int(direct_changes.get(key, 0)) + int(action_changes[key])
	return direct_changes

func give_gift(heroine_id: String, item_name: String) -> Dictionary:
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	if data.is_empty(): return {"ok": false, "message": "That character is unavailable."}
	var item_id := EconomyManager.item_id_from_name(item_name)
	if item_id == "": item_id = item_name
	var item: Dictionary = EconomyManager.get_item(item_id)
	if item.is_empty() or not bool(item.get("gift", false)):
		return {"ok": false, "message": "This item cannot be given as a gift."}
	if not EconomyManager.remove_item(item_id, 1):
		return {"ok": false, "message": "You do not have this gift."}
	var changes := apply_action(heroine_id, "gift", {"item_id": item_id})
	var response := _gift_response(data, item_id, item)
	GameManager.append_dialogue_history(str(data.get("name", heroine_id)), response)
	QuestManager.track_event("give_gift", {"heroine_id":heroine_id, "item_id":item_id})
	GameManager.save_progress()
	return {"ok": true, "changes": changes, "response": response, "item_id": item_id, "heroine_id": heroine_id}

func _gift_response(data: Dictionary, item_id: String, item: Dictionary) -> String:
	var dialogue: Dictionary = data.get("gift_dialogue", {})
	if dialogue.has(item_id): return str(dialogue[item_id])
	var name := str(item.get("name", "this gift"))
	var likes: Array = data.get("likes", [])
	if likes.has(name): return "You remembered that I like %s. Thank you; that means a lot." % name.to_lower()
	var dislikes: Array = data.get("dislikes", [])
	if dislikes.has(name): return "Thank you for thinking of me. That is not quite my taste, but I appreciate the gesture."
	return "Thank you for thinking of me. I appreciate the gesture."

func complete_quest(heroine_id: String, quest_id: String) -> bool:
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	for quest in data.get("quest_data", []):
		if str(quest.get("id", "")) != quest_id: continue
		if GameManager.completed_quests.has(quest_id): return false
		var requirement := str(quest.get("requires_flag", ""))
		if requirement != "" and not bool(GameManager.story_flags.get(requirement, false)): return false
		GameManager.completed_quests.append(quest_id)
		var flag := str(quest.get("completion_flag", quest_id + "_done"))
		GameManager.story_flags[flag] = true
		var rewards: Dictionary = quest.get("relationship_rewards", {"trust": 5, "affection": 3, "love": 1})
		apply_deltas(heroine_id, rewards, "missão concluída")
		GameManager.save_progress()
		return true
	return false

func stage_rank(heroine_id: String) -> int:
	var data: Dictionary = HeroineRegistry.get_character(heroine_id)
	if data.is_empty() or int(data.get("age", 0)) < 21: return 0
	if CheatManager.active and CheatManager.stages.has(heroine_id):
		return clampi(int(CheatManager.stages[heroine_id]), 0, STAGES.size() - 1)
	var flags: Dictionary = GameManager.heroine_event_flags.get(heroine_id, {})
	if bool(flags.get("partner_commitment", false)): return 5
	if bool(flags.get("romantic_interest_consented", false)): return 4
	if bool(flags.get("close_friend_established", false)): return 3
	if bool(flags.get("friendship_established", false)): return 2
	if bool(GameManager.story_flags.get("met_" + heroine_id, false)): return 1
	return 0

func stage_name(heroine_id: String) -> String:
	return STAGES[stage_rank(heroine_id)]

func meets_stage(heroine_id: String, stage: String) -> bool:
	var requested := STAGES.find(stage)
	return requested >= 0 and stage_rank(heroine_id) >= requested

func quest_journal_text() -> String:
	var lines: Array[String] = []
	for heroine_id in HeroineRegistry.characters:
		var data: Dictionary = HeroineRegistry.get_character(str(heroine_id))
		for quest in data.get("quest_data", []):
			var quest_id := str(quest.get("id", ""))
			var required := str(quest.get("requires_flag", ""))
			var status := "Concluída" if GameManager.completed_quests.has(quest_id) else ("Disponível" if required == "" or bool(GameManager.story_flags.get(required, false)) else "Ainda não descoberta")
			lines.append("%s — %s: %s" % [data.get("name", heroine_id), quest.get("title", quest_id), status])
	return "Diário de missões\n" + ("\n".join(PackedStringArray(lines)) if not lines.is_empty() else "Nenhuma missão disponível.")
