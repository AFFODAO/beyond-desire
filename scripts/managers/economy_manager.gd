extends Node
## Item catalogue, inventory quantities, shops, transactions, and part-time jobs.

const ITEM_DATA_PATH := "res://data/items/items.json"
const SHOP_DATA_PATH := "res://data/shops.json"
var items: Dictionary = {}
var shops: Dictionary = {}
var jobs: Dictionary = {}
var job_last_day: Dictionary = {}
signal inventory_changed
signal balance_changed(value: int)

func _ready() -> void:
	var item_file := FileAccess.open(ITEM_DATA_PATH, FileAccess.READ)
	if item_file:
		var parsed_items: Variant = JSON.parse_string(item_file.get_as_text())
		if parsed_items is Dictionary:
			for item in parsed_items.get("items", []):
				if item is Dictionary and str(item.get("id", "")) != "": items[str(item.id)] = item
	var shop_file := FileAccess.open(SHOP_DATA_PATH, FileAccess.READ)
	if shop_file:
		var parsed_shops: Variant = JSON.parse_string(shop_file.get_as_text())
		if parsed_shops is Dictionary:
			for shop in parsed_shops.get("shops", []):
				if shop is Dictionary: shops[str(shop.get("id", ""))] = shop
			for job in parsed_shops.get("jobs", []):
				if job is Dictionary: jobs[str(job.get("id", ""))] = job

func get_item(item_id: String) -> Dictionary:
	return items.get(item_id, {})

func item_id_from_name(item_name: String) -> String:
	if items.has(item_name): return item_name
	var requested_name := _normalize_name(item_name)
	for item_id in items:
		if _normalize_name(str(items[item_id].get("name", ""))) == requested_name: return str(item_id)
	for legacy_name in RelationshipManager.GIFT_IDS:
		if _normalize_name(str(legacy_name)) == requested_name: return str(RelationshipManager.GIFT_IDS[legacy_name])
	return ""

func _normalize_name(value: String) -> String:
	var result := value.to_lower()
	for pair in [["á", "a"], ["à", "a"], ["ã", "a"], ["â", "a"], ["é", "e"], ["ê", "e"], ["í", "i"], ["ó", "o"], ["ô", "o"], ["õ", "o"], ["ú", "u"], ["ç", "c"], ["Ã¡", "a"], ["Ã ", "a"], ["Ã£", "a"], ["Ã¢", "a"], ["Ã©", "e"], ["Ãª", "e"], ["Ã­", "i"], ["Ã³", "o"], ["Ã´", "o"], ["Ãµ", "o"], ["Ãº", "u"], ["Ã§", "c"]]:
		result = result.replace(str(pair[0]).to_lower(), str(pair[1]))
	return result.strip_edges()

func quantity(item_id: String) -> int:
	return maxi(0, int(GameManager.inventory.get(item_id, 0)))

func add_item(item_id: String, amount := 1, source := "") -> bool:
	if not items.has(item_id) or amount <= 0: return false
	GameManager.inventory[item_id] = quantity(item_id) + amount
	inventory_changed.emit()
	if source == "world": QuestManager.track_event("collect_item", {"item_id":item_id, "quantity":amount})
	GameManager.save_progress()
	return true

func remove_item(item_id: String, amount := 1) -> bool:
	if amount <= 0 or quantity(item_id) < amount: return false
	var remaining := quantity(item_id) - amount
	if remaining == 0: GameManager.inventory.erase(item_id)
	else: GameManager.inventory[item_id] = remaining
	inventory_changed.emit()
	return true

func buy_item(shop_id: String, item_id: String, amount := 1) -> Dictionary:
	var shop: Dictionary = shops.get(shop_id, {})
	var item := get_item(item_id)
	if shop.is_empty() or item.is_empty() or amount < 1: return {"ok":false, "message":"Loja ou item indisponível."}
	if not shop.get("stock", []).has(item_id) or not item.get("shops", []).has(shop_id): return {"ok":false, "message":"Esta loja não vende esse item."}
	if not _shop_is_open(shop): return {"ok":false, "message":"A loja está fechada."}
	var cost := int(item.get("price", 0)) * amount
	if GameManager.money < cost: return {"ok":false, "message":"Saldo insuficiente."}
	GameManager.money -= cost
	GameManager.inventory[item_id] = quantity(item_id) + amount
	inventory_changed.emit()
	balance_changed.emit(GameManager.money)
	QuestManager.track_event("buy_item", {"item_id":item_id, "quantity":amount, "shop_id":shop_id})
	GameManager.save_progress()
	return {"ok":true, "item":item, "amount":amount, "cost":cost, "balance":GameManager.money}

func sell_item(item_id: String, amount := 1) -> Dictionary:
	var item := get_item(item_id)
	if item.is_empty() or not bool(item.get("sellable", int(item.get("sell_price", 0)) > 0)):
		return {"ok":false, "message":"Este item não pode ser vendido."}
	if amount < 1 or quantity(item_id) < amount: return {"ok":false, "message":"Você não tem a quantidade necessária."}
	var earnings := int(item.get("sell_price", 0)) * amount
	if earnings <= 0: return {"ok":false, "message":"Este item não tem valor de revenda."}
	remove_item(item_id, amount)
	GameManager.money += earnings
	balance_changed.emit(GameManager.money)
	QuestManager.track_event("sell_item", {"item_id":item_id, "quantity":amount})
	GameManager.save_progress()
	return {"ok":true, "item":item, "amount":amount, "earnings":earnings, "balance":GameManager.money}

func use_item(item_id: String) -> Dictionary:
	var item := get_item(item_id)
	if item.is_empty() or not bool(item.get("consumable", false)) or quantity(item_id) < 1: return {"ok":false}
	remove_item(item_id, 1)
	var restored := int(item.get("energy_restore", 0))
	GameManager.energy = mini(100, GameManager.energy + restored)
	GameManager.save_progress()
	return {"ok":true, "item":item, "energy":GameManager.energy, "restored":restored}

func work_shift(job_id: String) -> Dictionary:
	var job: Dictionary = jobs.get(job_id, {})
	if job.is_empty(): return {"ok":false, "message":"Job unavailable."}
	if str(job.get("location", "")) != GameManager.current_location: return {"ok":false, "message":"You need to be at the workplace."}
	var required_title := str(job.get("location_title", ""))
	if required_title != "" and GameManager.current_title != required_title: return {"ok":false, "message":"This shift is at a different workplace."}
	if GameManager.minute_of_day < int(job.get("hours_from", 0)) or GameManager.minute_of_day >= int(job.get("hours_to", 1440)):
		return {"ok":false, "message":"This shift is not available right now."}
	if int(job_last_day.get(job_id, -1)) == GameManager.day: return {"ok":false, "message":"You already worked this shift today."}
	var worked_day := GameManager.day
	job_last_day[job_id] = worked_day
	var reward := int(job.get("reward", 0))
	GameManager.money += reward
	balance_changed.emit(GameManager.money)
	GameManager.advance_time(int(job.get("duration_minutes", 60)))
	QuestManager.track_event("work_shift", {"job_id":job_id, "reward":reward, "day":worked_day})
	GameManager.save_progress()
	return {"ok":true, "job":job, "reward":reward, "balance":GameManager.money}

func items_for_shop(shop_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var shop: Dictionary = shops.get(shop_id, {})
	for item_id in shop.get("stock", []):
		var item := get_item(str(item_id))
		if not item.is_empty(): result.append(item)
	return result

func _shop_is_open(shop: Dictionary) -> bool:
	return GameManager.minute_of_day >= int(shop.get("hours_from", 0)) and GameManager.minute_of_day < int(shop.get("hours_to", 1440))
