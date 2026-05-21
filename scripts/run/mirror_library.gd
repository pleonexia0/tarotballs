extends RefCounted
class_name MirrorLibrary

const INTERNAL_DATA_PATH := "res://data/mirror_library.json"
const MAX_ENTRIES := 1000

# Get the actual writeable path depending on environment
static func _get_actual_save_path() -> String:
	if OS.has_feature("editor"):
		# In editor, keep using the data folder for easy development
		return INTERNAL_DATA_PATH
	else:
		# In exported game, use the folder next to the executable
		return OS.get_executable_path().get_base_dir().path_join("mirror_library.json")

# Entry structure:
# {
#   "round_index": int,
#   "roster": Array[Dictionary], # [{ "hero_id": String, "equipped_items": Array }]
#   "board": Dictionary # BoardState serialized
# }
static var _entries: Array[Dictionary] = []
static var _loaded: bool = false

static func save_player_setup(run_state: RunState) -> void:
	_ensure_loaded()
	
	var entry := {
		"round_index": run_state.round_index,
		"roster": run_state.roster.duplicate(true),
		"board": run_state.player_board.to_dict()
	}
	
	# Add to library
	_entries.append(entry)
	
	# Keep within limit (FIFO)
	if _entries.size() > MAX_ENTRIES:
		_entries.remove_at(0)
		
	_save_to_disk()

static func get_random_opponent(round_index: int, player_roster_size: int = -1) -> Dictionary:
	_ensure_loaded()
	
	if _entries.is_empty():
		return {}
		
	var candidates: Array[Dictionary] = []
	for entry in _entries:
		if int(entry.get("round_index", 0)) == round_index:
			candidates.append(entry)

	if player_roster_size >= 0 and not candidates.is_empty():
		var same_size_candidates: Array[Dictionary] = []
		for entry in candidates:
			var roster = entry.get("roster", [])
			if roster is Array and roster.size() == player_roster_size:
				same_size_candidates.append(entry)
		if not same_size_candidates.is_empty():
			candidates = same_size_candidates
		
	if candidates.is_empty():
		return {}
		
	return candidates.pick_random().duplicate(true)

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	
	var save_path := _get_actual_save_path()
	var json_text := ""
	
	if FileAccess.file_exists(save_path):
		json_text = FileAccess.get_file_as_string(save_path)
	elif not OS.has_feature("editor") and FileAccess.file_exists(INTERNAL_DATA_PATH):
		# Exported game, external file missing, but internal fallback exists
		json_text = FileAccess.get_file_as_string(INTERNAL_DATA_PATH)
		# Save it out immediately so it exists for the next time
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		if file:
			file.store_string(json_text)
			file.close()
	else:
		return
		
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) == TYPE_ARRAY:
		_entries.assign(parsed)
	elif typeof(parsed) == TYPE_DICTIONARY:
		# Compatibility if we ever change root to dict
		var raw_entries = parsed.get("entries", [])
		if typeof(raw_entries) == TYPE_ARRAY:
			_entries.assign(raw_entries)

static func _save_to_disk() -> void:
	var save_path := _get_actual_save_path()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_entries))
		file.close()
