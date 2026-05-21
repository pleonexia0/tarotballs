extends RefCounted
class_name ShopSystem

static var _entry_nonce: int = 0

func refill_shop(run_state: RunState) -> Array[Dictionary]:
	var next_entries: Array[Dictionary] = []
	var seen_item_ids: Array[String] = []
	
	# First pass: identify locked items to avoid duplicates of them
	for slot_index in range(RunState.SHOP_ENTRY_COUNT):
		var locked_entry := _get_locked_entry_in_slot(run_state, slot_index)
		if not locked_entry.is_empty():
			var item_id = str(locked_entry.get("item_id", ""))
			if item_id != "":
				seen_item_ids.append(item_id)
	
	# Second pass: fill slots
	for slot_index in range(RunState.SHOP_ENTRY_COUNT):
		var locked_entry := _get_locked_entry_in_slot(run_state, slot_index)
		if not locked_entry.is_empty():
			next_entries.append(locked_entry)
			continue
			
		var entry := _roll_entry(slot_index, seen_item_ids, run_state.round_index)
		next_entries.append(entry)
		var item_id = str(entry.get("item_id", ""))
		if item_id != "":
			seen_item_ids.append(item_id)
			
	run_state.set_shop_entries(next_entries)
	return run_state.shop_entries

func reroll_shop(run_state: RunState) -> bool:
	if not run_state.spend_gold(RunState.REROLL_COST):
		return false
	refill_shop(run_state)
	return true

func mark_entry_sold(run_state: RunState, entry_id: String) -> void:
	for entry in run_state.shop_entries:
		if str(entry.get("entry_id", "")) != entry_id:
			continue
		entry["sold"] = true
		run_state.set_entry_locked(entry_id, false)
		return

func get_entry(run_state: RunState, entry_id: String) -> Dictionary:
	for entry in run_state.shop_entries:
		if str(entry.get("entry_id", "")) == entry_id:
			return entry
	return {}

func _get_locked_entry_in_slot(run_state: RunState, slot_index: int) -> Dictionary:
	for entry in run_state.shop_entries:
		var entry_id := str(entry.get("entry_id", ""))
		if int(entry.get("slot_index", -1)) != slot_index:
			continue
		if not run_state.is_entry_locked(entry_id):
			continue
		if bool(entry.get("sold", false)):
			return {}
		return entry.duplicate(true)
	return {}

func _roll_entry(slot_index: int, exclude_ids: Array[String] = [], round_index: int = 1) -> Dictionary:
	var pool := ItemCatalog.get_all_items()
	
	# Probability for hero balls
	var hero_prob := _get_hero_ball_probability(round_index)
	var roll_hero := randf() < hero_prob
	
	# Filter pool to avoid duplicates and respect category probability
	var filtered_pool: Array[Dictionary] = []
	for item in pool:
		var item_id := str(item.get("id", ""))
		var category := str(item.get("category", ""))
		
		if item_id == "" or item_id in exclude_ids:
			continue
			
		if roll_hero:
			if category == "hero_ball":
				filtered_pool.append(item)
		else:
			if category != "hero_ball":
				filtered_pool.append(item)
	
	# If filtered pool is empty (e.g. no hero balls left), fallback to regular items
	if filtered_pool.is_empty():
		for item in pool:
			var item_id := str(item.get("id", ""))
			var category := str(item.get("category", ""))
			if item_id != "" and not item_id in exclude_ids and category != "hero_ball":
				filtered_pool.append(item)
	
	# If still empty, fallback to full pool (including duplicates if necessary)
	var final_pool = filtered_pool if not filtered_pool.is_empty() else pool
	
	if final_pool.is_empty():
		return {
			"entry_id": _make_entry_id(),
			"slot_index": slot_index,
			"item_id": "",
			"sold": true,
		}
	var item: Dictionary = final_pool[randi() % final_pool.size()]
	return {
		"entry_id": _make_entry_id(),
		"slot_index": slot_index,
		"item_id": str(item.get("id", "")),
		"sold": false,
	}

func _get_hero_ball_probability(round_index: int) -> float:
	if round_index <= 2: return 0.0
	if round_index <= 5: return 0.05
	if round_index <= 8: return 0.10
	return 0.15

func _make_entry_id() -> String:
	_entry_nonce += 1
	return "shop_%d_%d" % [Time.get_ticks_msec(), _entry_nonce]
