extends RefCounted
class_name ShopSystem

static var _entry_nonce: int = 0

func refill_shop(run_state: RunState) -> Array[Dictionary]:
	var next_entries: Array[Dictionary] = []
	for slot_index in range(RunState.SHOP_ENTRY_COUNT):
		var locked_entry := _get_locked_entry_in_slot(run_state, slot_index)
		if not locked_entry.is_empty():
			next_entries.append(locked_entry)
			continue
		next_entries.append(_roll_entry(slot_index))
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

func _roll_entry(slot_index: int) -> Dictionary:
	var pool := ItemCatalog.get_all_items()
	if pool.is_empty():
		return {
			"entry_id": _make_entry_id(),
			"slot_index": slot_index,
			"item_id": "",
			"sold": true,
		}
	var item: Dictionary = pool[randi() % pool.size()]
	return {
		"entry_id": _make_entry_id(),
		"slot_index": slot_index,
		"item_id": str(item.get("id", "")),
		"sold": false,
	}

func _make_entry_id() -> String:
	_entry_nonce += 1
	return "shop_%d_%d" % [Time.get_ticks_msec(), _entry_nonce]
