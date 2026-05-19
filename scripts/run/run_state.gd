extends RefCounted
class_name RunState

const TARGET_TROPHIES := 10
const STARTING_HEARTS := 5
const BASE_ROUND_GOLD := 10
const SHOP_ENTRY_COUNT := 5
const REROLL_COST := 1

var player_hero_id: String = ""
var trophies: int = 0
var hearts: int = STARTING_HEARTS
var gold: int = 0
var round_index: int = 0
var bonus_round_gold: int = 0
var player_board: BoardState = BoardState.new()
var backpack_items: Array[Dictionary] = []
var equipped_hero_items: Array[Dictionary] = []
var shop_entries: Array[Dictionary] = []
var locked_shop_entry_ids: Array[String] = []
var pending_fusions: Array[Dictionary] = []
var next_inventory_id: int = 1

func begin_new_run(hero_id: String = "") -> void:
	player_hero_id = hero_id
	trophies = 0
	hearts = STARTING_HEARTS
	gold = 0
	round_index = 0
	bonus_round_gold = 0
	player_board = BoardState.new()
	backpack_items.clear()
	equipped_hero_items.clear()
	shop_entries.clear()
	locked_shop_entry_ids.clear()
	pending_fusions.clear()
	next_inventory_id = 1

func begin_shop_round() -> int:
	round_index += 1
	var payout := BASE_ROUND_GOLD + bonus_round_gold
	gold += payout
	bonus_round_gold = 0
	return payout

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

func equip_backpack_item(inventory_id: String) -> Dictionary:
	var entry := remove_backpack_item(inventory_id)
	if entry.is_empty():
		return {}
	equipped_hero_items.append(entry)
	return entry

func unequip_hero_item(inventory_id: String) -> Dictionary:
	for index in range(equipped_hero_items.size()):
		if str(equipped_hero_items[index].get("inventory_id", "")) != inventory_id:
			continue
		var removed: Dictionary = equipped_hero_items[index]
		equipped_hero_items.remove_at(index)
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
	var equipped_copy: Array[Dictionary] = []
	for entry in equipped_hero_items:
		equipped_copy.append(entry.duplicate(true))
	var fusions_copy: Array[Dictionary] = []
	for fusion in pending_fusions:
		fusions_copy.append(fusion.duplicate(true))
	return {
		"player_hero_id": player_hero_id,
		"trophies": trophies,
		"hearts": hearts,
		"gold": gold,
		"round_index": round_index,
		"bonus_round_gold": bonus_round_gold,
		"player_board": player_board.to_dict(),
		"backpack_items": backpack_copy,
		"equipped_hero_items": equipped_copy,
		"shop_entries": entries_copy,
		"locked_shop_entry_ids": locked_shop_entry_ids.duplicate(),
		"pending_fusions": fusions_copy,
		"next_inventory_id": next_inventory_id,
	}

static func from_dict(data: Dictionary) -> RunState:
	var state := RunState.new()
	state.player_hero_id = str(data.get("player_hero_id", ""))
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
	var raw_equipped = data.get("equipped_hero_items", [])
	if typeof(raw_equipped) == TYPE_ARRAY:
		for entry in raw_equipped:
			if typeof(entry) == TYPE_DICTIONARY:
				state.equipped_hero_items.append(entry.duplicate(true))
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
