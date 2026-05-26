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
	_items_cache.clear()
	_items_by_id.clear()
	
	var path := _get_actual_items_path()
	if not FileAccess.file_exists(path):
		if path != ITEMS_PATH and FileAccess.file_exists(ITEMS_PATH):
			# If external missing, use internal as fallback
			path = ITEMS_PATH
		else:
			printerr("[ItemCatalog] Missing item catalog at %s" % path)
			return
			
	var json_text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		printerr("[ItemCatalog] Invalid root JSON in %s" % path)
		return
	var root: Dictionary = parsed
	var raw_items = root.get("items", [])
	if typeof(raw_items) != TYPE_ARRAY:
		printerr("[ItemCatalog] Missing items array in %s" % path)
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

static func _get_actual_items_path() -> String:
	if OS.has_feature("editor"):
		return ITEMS_PATH
	else:
		return OS.get_executable_path().get_base_dir().path_join("items.json")
