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
	# Probability table based on round_index (1-based)
	# Format: [common, rare, epic, legendary, mythic]
	var rarity_weights = [
		[85, 15, 0, 0, 0],   # Round 1
		[75, 22, 3, 0, 0],   # Round 2
		[65, 28, 7, 0, 0],   # Round 3
		[50, 35, 13, 2, 0],  # Round 4
		[38, 38, 20, 4, 0],  # Round 5
		[28, 38, 25, 8, 1],  # Round 6
		[22, 32, 30, 13, 3], # Round 7
		[20, 25, 30, 18, 7]  # Round 8+
	]
	
	var weights = rarity_weights[min(round_index - 1, rarity_weights.size() - 1)]
	var target_rarity = _roll_rarity(weights)
	
	var pool := ItemCatalog.get_all_items()
	
	# Probability for hero balls - we still keep this but maybe hero balls have their own rarity?
	# For now, let's stick to the plan of hero balls being special or having their own rarity.
	var hero_prob := _get_hero_ball_probability(round_index)
	var roll_hero := randf() < hero_prob
	
	# Filter pool by rarity and category
	var filtered_pool: Array[Dictionary] = []
	for item in pool:
		var item_id := str(item.get("id", ""))
		var category := str(item.get("category", ""))
		var rarity := str(item.get("rarity", "common"))
		
		if item_id == "" or item_id in exclude_ids:
			continue
			
		# Fusion items cannot be bought directly in shop
		if bool(item.get("is_fusion", false)) or item.get("cost", 0) <= 0:
			continue
			
		if rarity != target_rarity:
			continue

		if roll_hero:
			if category == "hero_ball":
				filtered_pool.append(item)
		else:
			if category != "hero_ball":
				filtered_pool.append(item)
	
	# If filtered pool is empty for the target rarity, try a lower rarity
	if filtered_pool.is_empty():
		var rarities = ["mythic", "legendary", "epic", "rare", "common"]
		var start_idx = rarities.find(target_rarity)
		for i in range(start_idx + 1, rarities.size()):
			var fallback_rarity = rarities[i]
			for item in pool:
				var item_id := str(item.get("id", ""))
				var category := str(item.get("category", ""))
				var rarity := str(item.get("rarity", "common"))
				if item_id != "" and not item_id in exclude_ids and rarity == fallback_rarity:
					if bool(item.get("is_fusion", false)) or item.get("cost", 0) <= 0:
						continue
					if roll_hero and category == "hero_ball":
						filtered_pool.append(item)
					elif not roll_hero and category != "hero_ball":
						filtered_pool.append(item)
			if not filtered_pool.is_empty():
				break

	# If still empty (e.g. no hero balls left), fallback to regular items of ANY rarity
	if filtered_pool.is_empty():
		for item in pool:
			var item_id := str(item.get("id", ""))
			var category := str(item.get("category", ""))
			if item_id != "" and not item_id in exclude_ids and category != "hero_ball":
				if bool(item.get("is_fusion", false)) or item.get("cost", 0) <= 0:
					continue
				filtered_pool.append(item)
	
	# Final fallback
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

func _roll_rarity(weights: Array) -> String:
	var total_weight := 0
	for w in weights:
		total_weight += w
	
	var roll := randi() % total_weight
	var cumulative_weight := 0
	var rarities := ["common", "rare", "epic", "legendary", "mythic"]
	
	for i in range(weights.size()):
		cumulative_weight += weights[i]
		if roll < cumulative_weight:
			return rarities[i]
	return "common"

func _get_hero_ball_probability(round_index: int) -> float:
	if round_index <= 2: return 0.0
	if round_index <= 5: return 0.05
	if round_index <= 8: return 0.10
	return 0.15

func _make_entry_id() -> String:
	_entry_nonce += 1
	return "shop_%d_%d" % [Time.get_ticks_msec(), _entry_nonce]
