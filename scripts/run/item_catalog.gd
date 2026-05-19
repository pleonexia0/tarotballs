extends RefCounted
class_name ItemCatalog

const ITEMS_PATH := "res://data/items.json"

static var _loaded: bool = false
static var _items_cache: Array[Dictionary] = []
static var _items_by_id: Dictionary = {}

static func get_all_items() -> Array[Dictionary]:
	_ensure_loaded()
	return _items_cache.duplicate(true)

static func get_item(item_id: String) -> Dictionary:
	_ensure_loaded()
	if not _items_by_id.has(item_id):
		return {}
	var item: Dictionary = _items_by_id[item_id]
	return item.duplicate(true)

static func get_items_by_category(category: String) -> Array[Dictionary]:
	_ensure_loaded()
	var filtered: Array[Dictionary] = []
	for item in _items_cache:
		if str(item.get("category", "")) == category:
			filtered.append(item.duplicate(true))
	return filtered

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(ITEMS_PATH):
		printerr("[ItemCatalog] Missing item catalog at %s" % ITEMS_PATH)
		return
	var json_text := FileAccess.get_file_as_string(ITEMS_PATH)
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		printerr("[ItemCatalog] Invalid root JSON in %s" % ITEMS_PATH)
		return
	var root: Dictionary = parsed
	var raw_items = root.get("items", [])
	if typeof(raw_items) != TYPE_ARRAY:
		printerr("[ItemCatalog] Missing items array in %s" % ITEMS_PATH)
		return
	for raw_item in raw_items:
		if typeof(raw_item) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = raw_item.duplicate(true)
		var item_id := str(item.get("id", ""))
		if item_id == "":
			continue
		_items_cache.append(item)
		_items_by_id[item_id] = item
