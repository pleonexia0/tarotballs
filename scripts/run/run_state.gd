extends RefCounted
class_name RunState

const TARGET_TROPHIES := 10
const STARTING_HEARTS := 5
const BASE_ROUND_GOLD := 10
const SHOP_ENTRY_COUNT := 5
const REROLL_COST := 1
const MAX_ROSTER_SIZE := 3
const MAX_EQUIPMENT_SLOTS := 3

var roster: Array[Dictionary] = [] # Array of { "hero_id": String, "equipped_items": Array[Dictionary], "inventory_id": String }
var trophies: int = 0
var hearts: int = STARTING_HEARTS
var gold: int = 0
var round_index: int = 0
var bonus_round_gold: int = 0
var player_board: BoardState = BoardState.new()
var backpack_items: Array[Dictionary] = []
var shop_entries: Array[Dictionary] = []
var locked_shop_entry_ids: Array[String] = []
var pending_fusions: Array[Dictionary] = []
var next_inventory_id: int = 1

func begin_new_run() -> void:
	roster.clear()
	trophies = 0
	hearts = STARTING_HEARTS
	gold = 0
	round_index = 0
	bonus_round_gold = 0
	player_board = BoardState.new()
	backpack_items.clear()
	shop_entries.clear()
	locked_shop_entry_ids.clear()
	pending_fusions.clear()
	next_inventory_id = 1

func begin_shop_round() -> int:
	round_index += 1
	var payout := BASE_ROUND_GOLD + bonus_round_gold
	gold += payout
	bonus_round_gold = 0
	
	# Process Fusions
	_process_fusions()
	
	return payout

func _process_fusions() -> void:
	# 1. Process Board Fusions (Buildings and Tiles)
	var board_opts = player_board.get_fusion_opportunities()
	for opt in board_opts:
		_execute_board_fusion(opt)
		
	# 2. Process Hero Equipment Fusions (Hero Mods)
	for hero_idx in range(roster.size()):
		var hero = roster[hero_idx]
		var equipped = hero.get("equipped_items", [])
		if equipped.size() < 2:
			continue
			
		# Adjacency in slots: 0-1, 1-2 are adjacent. 0-2 is NOT.
		# Check 0 and 1
		if _can_fuse_hero_items(equipped[0], equipped[1]):
			_execute_hero_fusion(hero_idx, 0, 1)
			# After fusion, indices shift, so we might need to be careful or just stop for this hero this round
			continue 
			
		# Check 1 and 2 if 2 exists and 0-1 didn't fuse
		if equipped.size() >= 3:
			if _can_fuse_hero_items(equipped[1], equipped[2]):
				_execute_hero_fusion(hero_idx, 1, 2)

func get_all_fusion_opportunities() -> Array[Dictionary]:
	var all_opts: Array[Dictionary] = []
	
	# 1. Board opportunities
	var board_opts = player_board.get_fusion_opportunities()
	for opt in board_opts:
		opt["type"] = "board"
		all_opts.append(opt)
		
	# 2. Roster opportunities
	for hero_idx in range(roster.size()):
		var hero = roster[hero_idx]
		var equipped = hero.get("equipped_items", [])
		if equipped.size() < 2:
			continue
			
		# Check 0-1
		if _can_fuse_hero_items(equipped[0], equipped[1]):
			all_opts.append({
				"type": "roster",
				"hero_idx": hero_idx,
				"slot_a": 0,
				"slot_b": 1,
				"inv_a": equipped[0].inventory_id,
				"inv_b": equipped[1].inventory_id
			})
			
		# Check 1-2
		if equipped.size() >= 3:
			if _can_fuse_hero_items(equipped[1], equipped[2]):
				all_opts.append({
					"type": "roster",
					"hero_idx": hero_idx,
					"slot_a": 1,
					"slot_b": 2,
					"inv_a": equipped[1].inventory_id,
					"inv_b": equipped[2].inventory_id
				})
				
	return all_opts

func _can_fuse_hero_items(entry_a: Dictionary, entry_b: Dictionary) -> bool:
	if bool(entry_a.get("is_locked", false)) or bool(entry_b.get("is_locked", false)):
		return false
	
	var id_a = str(entry_a.get("item_id", ""))
	var id_b = str(entry_b.get("item_id", ""))
	
	var ids = [id_a, id_b]
	ids.sort()
	var recipe_key = "%s+%s" % [ids[0], ids[1]]
	return player_board.FUSION_RECIPES.has(recipe_key)

func _execute_board_fusion(opt: Dictionary) -> void:
	var inv_a = opt.left_inv_id
	var inv_b = opt.right_inv_id
	var output_id = opt.output_id
	
	var idx_a := -1
	var idx_b := -1
	
	for i in range(player_board.placed_items.size()):
		var entry = player_board.placed_items[i]
		if str(entry.get("inventory_id", "")) == inv_a:
			idx_a = i
		elif str(entry.get("inventory_id", "")) == inv_b:
			idx_b = i
	
	if idx_a == -1 or idx_b == -1:
		return
		
	var entry_a = player_board.placed_items[idx_a]
	var new_origin = entry_a.origin
	var new_rotation = entry_a.rotation
	
	var indices = [idx_a, idx_b]
	indices.sort()
	player_board.placed_items.remove_at(indices[1])
	player_board.placed_items.remove_at(indices[0])
	
	if player_board.can_place_item(output_id, new_origin, new_rotation):
		player_board.place_item(output_id, new_origin, new_rotation, {
			"inventory_id": _make_inventory_id(),
			"is_just_fused": true
		})
	else:
		add_item_to_backpack(output_id)

func _execute_hero_fusion(hero_idx: int, slot_a: int, slot_b: int) -> void:
	var hero = roster[hero_idx]
	var equipped = hero.get("equipped_items", [])
	
	var id_a = str(equipped[slot_a].get("item_id", ""))
	var id_b = str(equipped[slot_b].get("item_id", ""))
	
	var ids = [id_a, id_b]
	ids.sort()
	var recipe_key = "%s+%s" % [ids[0], ids[1]]
	var output_id = player_board.FUSION_RECIPES[recipe_key]
	
	# Remove both items. Remove slot_b first since slot_b > slot_a
	equipped.remove_at(slot_b)
	equipped.remove_at(slot_a)
	
	# Add the new fused item
	equipped.append({
		"inventory_id": _make_inventory_id(),
		"item_id": output_id,
		"is_just_fused": true
	})

func toggle_item_lock(inventory_id: String) -> bool:
	# 1. Search Board
	for entry in player_board.placed_items:
		if str(entry.get("inventory_id", "")) == inventory_id:
			entry["is_locked"] = not bool(entry.get("is_locked", false))
			return true
	
	# 2. Search Backpack
	for entry in backpack_items:
		if str(entry.get("inventory_id", "")) == inventory_id:
			entry["is_locked"] = not bool(entry.get("is_locked", false))
			return true
			
	# 3. Search Roster
	for hero in roster:
		var equipped = hero.get("equipped_items", [])
		for entry in equipped:
			if str(entry.get("inventory_id", "")) == inventory_id:
				entry["is_locked"] = not bool(entry.get("is_locked", false))
				return true
	return false

func is_item_locked(inventory_id: String) -> bool:
	# 1. Search Board
	for entry in player_board.placed_items:
		if str(entry.get("inventory_id", "")) == inventory_id:
			return bool(entry.get("is_locked", false))
	
	# 2. Search Backpack
	for entry in backpack_items:
		if str(entry.get("inventory_id", "")) == inventory_id:
			return bool(entry.get("is_locked", false))
			
	# 3. Search Roster
	for hero in roster:
		var equipped = hero.get("equipped_items", [])
		for entry in equipped:
			if str(entry.get("inventory_id", "")) == inventory_id:
				return bool(entry.get("is_locked", false))
	return false

func can_afford(cost: int) -> bool:
	return cost <= 0 or gold >= cost

func spend_gold(cost: int) -> bool:
	if cost <= 0:
		return true
	if gold < cost:
		return false
	gold -= cost
	return true

func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount

func add_bonus_round_gold(amount: int) -> void:
	if amount <= 0:
		return
	bonus_round_gold += amount

func add_item_to_backpack(item_id: String, inventory_id: String = "") -> String:
	if item_id == "":
		return ""
	var resolved_inventory_id := inventory_id
	if resolved_inventory_id == "":
		resolved_inventory_id = _make_inventory_id()
	backpack_items.append({
		"inventory_id": resolved_inventory_id,
		"item_id": item_id,
	})
	return resolved_inventory_id

func get_backpack_item(inventory_id: String) -> Dictionary:
	for entry in backpack_items:
		if str(entry.get("inventory_id", "")) == inventory_id:
			return entry
	return {}

func remove_backpack_item(inventory_id: String) -> Dictionary:
	for index in range(backpack_items.size()):
		if str(backpack_items[index].get("inventory_id", "")) != inventory_id:
			continue
		var removed: Dictionary = backpack_items[index]
		backpack_items.remove_at(index)
		return removed
	return {}

func add_hero_to_roster(hero_id: String) -> bool:
	if roster.size() >= MAX_ROSTER_SIZE:
		return false
	roster.append({
		"hero_id": hero_id,
		"equipped_items": [],
		"inventory_id": _make_inventory_id()
	})
	return true

func move_hero_in_roster(from_index: int, to_index: int) -> void:
	if from_index < 0 or from_index >= roster.size():
		return
	if to_index < 0 or to_index >= roster.size():
		return
	if from_index == to_index:
		return
		
	var hero = roster[from_index]
	roster.remove_at(from_index)
	roster.insert(to_index, hero)

func remove_hero_from_roster(index: int) -> Dictionary:
	if index < 0 or index >= roster.size():
		return {}
	var removed = roster[index]
	roster.remove_at(index)
	return removed

func swap_roster_positions(idx_a: int, idx_b: int) -> void:
	if idx_a < 0 or idx_a >= roster.size() or idx_b < 0 or idx_b >= roster.size():
		return
	var temp = roster[idx_a]
	roster[idx_a] = roster[idx_b]
	roster[idx_b] = temp

func equip_backpack_item(inventory_id: String, roster_index: int) -> Dictionary:
	if roster_index < 0 or roster_index >= roster.size():
		return {}
	
	var hero_entry: Dictionary = roster[roster_index]
	var equipped_list: Array = hero_entry.get("equipped_items", [])
	
	if equipped_list.size() >= MAX_EQUIPMENT_SLOTS:
		return {} # UI should handle the visual feedback/rejection
		
	var entry := remove_backpack_item(inventory_id)
	if entry.is_empty():
		return {}
		
	equipped_list.append(entry)
	return entry

func unequip_hero_item(inventory_id: String, roster_index: int) -> Dictionary:
	if roster_index < 0 or roster_index >= roster.size():
		return {}
		
	var hero_entry: Dictionary = roster[roster_index]
	var equipped_list: Array = hero_entry.get("equipped_items", [])
	
	for index in range(equipped_list.size()):
		if str(equipped_list[index].get("inventory_id", "")) != inventory_id:
			continue
		var removed: Dictionary = equipped_list[index]
		equipped_list.remove_at(index)
		backpack_items.append(removed)
		return removed
	return {}

func add_trophy(amount: int = 1) -> void:
	trophies += max(0, amount)

func lose_heart(amount: int = 1) -> void:
	hearts = max(0, hearts - max(0, amount))

func is_run_won() -> bool:
	return trophies >= TARGET_TROPHIES

func is_run_lost() -> bool:
	return hearts <= 0

func set_shop_entries(entries: Array[Dictionary]) -> void:
	shop_entries.clear()
	for entry in entries:
		shop_entries.append(entry.duplicate(true))
	_trim_locked_shop_entries()

func set_entry_locked(entry_id: String, locked: bool) -> void:
	if entry_id == "":
		return
	if locked:
		if not locked_shop_entry_ids.has(entry_id):
			locked_shop_entry_ids.append(entry_id)
		return
	locked_shop_entry_ids.erase(entry_id)

func is_entry_locked(entry_id: String) -> bool:
	return locked_shop_entry_ids.has(entry_id)

func queue_fusion(left_item_id: String, right_item_id: String, output_item_id: String) -> void:
	if left_item_id == "" or right_item_id == "" or output_item_id == "":
		return
	pending_fusions.append({
		"left_item_id": left_item_id,
		"right_item_id": right_item_id,
		"output_item_id": output_item_id,
	})

func clear_pending_fusions() -> void:
	pending_fusions.clear()

func to_dict() -> Dictionary:
	var entries_copy: Array[Dictionary] = []
	for entry in shop_entries:
		entries_copy.append(entry.duplicate(true))
	var backpack_copy: Array[Dictionary] = []
	for entry in backpack_items:
		backpack_copy.append(entry.duplicate(true))
	var roster_copy: Array[Dictionary] = []
	for hero in roster:
		roster_copy.append(hero.duplicate(true))
	var fusions_copy: Array[Dictionary] = []
	for fusion in pending_fusions:
		fusions_copy.append(fusion.duplicate(true))
	return {
		"roster": roster_copy,
		"trophies": trophies,
		"hearts": hearts,
		"gold": gold,
		"round_index": round_index,
		"bonus_round_gold": bonus_round_gold,
		"player_board": player_board.to_dict(),
		"backpack_items": backpack_copy,
		"shop_entries": entries_copy,
		"locked_shop_entry_ids": locked_shop_entry_ids.duplicate(),
		"pending_fusions": fusions_copy,
		"next_inventory_id": next_inventory_id,
	}

static func from_dict(data: Dictionary) -> RunState:
	var state := RunState.new()
	var raw_roster = data.get("roster", [])
	if typeof(raw_roster) == TYPE_ARRAY:
		for entry in raw_roster:
			if typeof(entry) == TYPE_DICTIONARY:
				state.roster.append(entry.duplicate(true))
	state.trophies = int(data.get("trophies", 0))
	state.hearts = int(data.get("hearts", STARTING_HEARTS))
	state.gold = int(data.get("gold", 0))
	state.round_index = int(data.get("round_index", 0))
	state.bonus_round_gold = int(data.get("bonus_round_gold", 0))
	state.next_inventory_id = int(data.get("next_inventory_id", 1))
	var board_data = data.get("player_board", {})
	if typeof(board_data) == TYPE_DICTIONARY:
		state.player_board = BoardState.from_dict(board_data)
	var raw_backpack = data.get("backpack_items", [])
	if typeof(raw_backpack) == TYPE_ARRAY:
		for entry in raw_backpack:
			if typeof(entry) == TYPE_DICTIONARY:
				state.backpack_items.append(entry.duplicate(true))
	var raw_entries = data.get("shop_entries", [])
	if typeof(raw_entries) == TYPE_ARRAY:
		for entry in raw_entries:
			if typeof(entry) == TYPE_DICTIONARY:
				state.shop_entries.append(entry.duplicate(true))
	var raw_locked = data.get("locked_shop_entry_ids", [])
	if typeof(raw_locked) == TYPE_ARRAY:
		for entry_id in raw_locked:
			state.locked_shop_entry_ids.append(str(entry_id))
	var raw_fusions = data.get("pending_fusions", [])
	if typeof(raw_fusions) == TYPE_ARRAY:
		for fusion in raw_fusions:
			if typeof(fusion) == TYPE_DICTIONARY:
				state.pending_fusions.append(fusion.duplicate(true))
	return state

func _trim_locked_shop_entries() -> void:
	if locked_shop_entry_ids.is_empty():
		return
	var valid_entry_ids: Dictionary = {}
	for entry in shop_entries:
		var entry_id := str(entry.get("entry_id", entry.get("item_id", "")))
		if entry_id != "":
			valid_entry_ids[entry_id] = true
	for index in range(locked_shop_entry_ids.size() - 1, -1, -1):
		if not valid_entry_ids.has(locked_shop_entry_ids[index]):
			locked_shop_entry_ids.remove_at(index)

func _make_inventory_id() -> String:
	var inventory_id := "inv_%d" % next_inventory_id
	next_inventory_id += 1
	return inventory_id
