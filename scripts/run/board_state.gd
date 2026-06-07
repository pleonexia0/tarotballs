extends RefCounted
class_name BoardState

const DEFAULT_WIDTH := 8
const DEFAULT_HEIGHT := 16
const DEFAULT_ACTIVE_WIDTH := 8
const DEFAULT_ACTIVE_HEIGHT := 16
const MAX_FIXTURES := 5

var width: int
var height: int
var active_width: int
var active_height: int
var placed_items: Array[Dictionary] = []

func _init(
	initial_width: int = DEFAULT_WIDTH,
	initial_height: int = DEFAULT_HEIGHT,
	initial_active_width: int = DEFAULT_ACTIVE_WIDTH,
	initial_active_height: int = DEFAULT_ACTIVE_HEIGHT
) -> void:
	width = max(1, initial_width)
	height = max(1, initial_height)
	active_width = clampi(initial_active_width, 1, width)
	active_height = clampi(initial_active_height, 1, height)

# --- Fusion System Logic ---

const FUSION_RECIPES = {
	"castle_ballista+prism_guide": "prism_ballista",
	"castle_ballista+wolftrap_jaw": "trapping_ballista",
	"rose_thorn_collar+wolftrap_jaw": "rose_trapping_pillar",
	"inkjet_nozzle+vulnerability_trap": "dark_altar",
	"crescent_cutter+glass_comet_tail": "broken_moon_tail",
	"quicksand_trap+wolftrap_jaw": "sandworm_maw",
	"magnet_button+spark_patch": "tesla_coil",
	"buzzing_gyro+pocket_bellows": "buzzing_cyclone",
	"castle_ballista+gravity_anchor": "abyssal_anchor_gun",
	"marble_firework_box+spark_rail": "particle_diffusion_tower"
}

func get_fusion_opportunities() -> Array[Dictionary]:
	var opportunities: Array[Dictionary] = []
	var processed_pairs := {}

	for i in range(placed_items.size()):
		var entry_a = placed_items[i]
		if bool(entry_a.get("is_locked", false)): continue
		
		var id_a = str(entry_a.get("item_id", ""))
		var inv_a = str(entry_a.get("inventory_id", ""))
		var cells_a = get_cells_for_entry(entry_a)
		
		for j in range(i + 1, placed_items.size()):
			var entry_b = placed_items[j]
			if bool(entry_b.get("is_locked", false)): continue
			
			var id_b = str(entry_b.get("item_id", ""))
			var inv_b = str(entry_b.get("inventory_id", ""))
			var cells_b = get_cells_for_entry(entry_b)
			
			if _are_items_adjacent(cells_a, cells_b):
				var recipe_key = _get_recipe_key(id_a, id_b)
				if FUSION_RECIPES.has(recipe_key):
					opportunities.append({
						"left_inv_id": inv_a,
						"right_inv_id": inv_b,
						"output_id": FUSION_RECIPES[recipe_key],
						"left_pos": entry_a.origin,
						"right_pos": entry_b.origin
					})
	return opportunities

func _are_items_adjacent(cells_a: Array[Vector2i], cells_b: Array[Vector2i]) -> bool:
	for ca in cells_a:
		for cb in cells_b:
			# Only trigger if overlapping (dist=0) or side-by-side (dist=1)
			# Diagonal (dist=2 where dx=1, dy=1) is excluded
			var manhattan_dist = absi(ca.x - cb.x) + absi(ca.y - cb.y)
			if manhattan_dist <= 1:
				return true
	return false

func _get_recipe_key(id_a: String, id_b: String) -> String:
	var ids = [id_a, id_b]
	ids.sort()
	return "%s+%s" % [ids[0], ids[1]]

func clear() -> void:
	placed_items.clear()

func get_unlocked_rect() -> Rect2i:
	return Rect2i(0, 0, active_width, active_height)

func expand(extra_width: int = 0, extra_height: int = 0) -> void:
	active_width = clampi(active_width + extra_width, 1, width)
	active_height = clampi(active_height + extra_height, 1, height)

func can_place_item(item_id: String, origin: Vector2i, rotation_steps: int = 0, ignore_index: int = -1) -> bool:
	var item_def := ItemCatalog.get_item(item_id)
	if item_def.is_empty():
		return false
	
	var category := str(item_def.get("category", ""))
	
	# Check fixture limit
	if category == "arena_fixture":
		var fixture_count := 0
		for index in range(placed_items.size()):
			if index == ignore_index:
				continue
			var existing_def := ItemCatalog.get_item(str(placed_items[index].get("item_id", "")))
			if str(existing_def.get("category", "")) == "arena_fixture":
				fixture_count += 1
		if fixture_count >= MAX_FIXTURES:
			return false
			
	for cell in _resolve_item_cells(item_def, origin, rotation_steps):
		if not is_cell_unlocked(cell):
			return false
		if is_cell_occupied(cell, ignore_index, category):
			return false
	return true

func place_item(item_id: String, origin: Vector2i, rotation_steps: int = 0, extra_data: Dictionary = {}) -> bool:
	if not can_place_item(item_id, origin, rotation_steps):
		return false
	var entry := {
		"item_id": item_id,
		"origin": origin,
		"rotation": posmod(rotation_steps, 4),
		"category": ItemCatalog.get_item(item_id).get("category", "")
	}
	for key in extra_data.keys():
		entry[key] = extra_data[key]
	placed_items.append(entry)
	return true

func remove_item_at(cell: Vector2i) -> Dictionary:
	var index := get_item_index_at(cell)
	if index < 0:
		return {}
	var removed: Dictionary = placed_items[index]
	placed_items.remove_at(index)
	return removed

func get_item_indices_at(cell: Vector2i) -> Array[int]:
	var indices: Array[int] = []
	for index in range(placed_items.size()):
		for occupied_cell in get_cells_for_entry(placed_items[index]):
			if occupied_cell == cell:
				indices.append(index)
	return indices

func get_entries_at(cell: Vector2i) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for index in get_item_indices_at(cell):
		entries.append(placed_items[index])
	return entries

func get_item_index_at(cell: Vector2i) -> int:
	# Prioritize arena_fixtures for single-item selection logic
	var indices = get_item_indices_at(cell)
	if indices.is_empty():
		return -1
	for idx in indices:
		var item_def = ItemCatalog.get_item(str(placed_items[idx].get("item_id", "")))
		if str(item_def.get("category", "")) == "arena_fixture":
			return idx
	return indices[0]

func get_entry_at(cell: Vector2i) -> Dictionary:
	var index := get_item_index_at(cell)
	if index < 0:
		return {}
	return placed_items[index]

func is_cell_unlocked(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < active_width and cell.y < active_height

func is_cell_occupied(cell: Vector2i, ignore_index: int = -1, placing_category: String = "") -> bool:
	for index in range(placed_items.size()):
		if index == ignore_index:
			continue
			
		# Check for overlapping rules: Floor tiles and Arena fixtures can overlap.
		if placing_category != "":
			var existing_item_id := str(placed_items[index].get("item_id", ""))
			var existing_def := ItemCatalog.get_item(existing_item_id)
			var existing_category := str(existing_def.get("category", ""))
			
			if (placing_category == "floor_tile" and existing_category == "arena_fixture") or \
			   (placing_category == "arena_fixture" and existing_category == "floor_tile"):
				continue

		for occupied_cell in get_cells_for_entry(placed_items[index]):
			if occupied_cell == cell:
				return true
	return false

func get_cells_for_entry(entry: Dictionary) -> Array[Vector2i]:
	var item_id := str(entry.get("item_id", ""))
	var item_def := ItemCatalog.get_item(item_id)
	if item_def.is_empty():
		return []
	var origin := _read_cell(entry.get("origin", Vector2i.ZERO))
	var rotation := int(entry.get("rotation", 0))
	return _resolve_item_cells(item_def, origin, rotation)

func to_dict() -> Dictionary:
	var serialized_items: Array[Dictionary] = []
	for placed_item in placed_items:
		var entry: Dictionary = placed_item.duplicate(true)
		entry["is_locked"] = bool(placed_item.get("is_locked", false))
		entry["origin"] = _cell_to_array(_read_cell(entry.get("origin", Vector2i.ZERO)))
		serialized_items.append(entry)
	return {
		"width": width,
		"height": height,
		"active_width": active_width,
		"active_height": active_height,
		"placed_items": serialized_items,
	}

static func from_dict(data: Dictionary) -> BoardState:
	var board := BoardState.new(
		int(data.get("width", DEFAULT_WIDTH)),
		int(data.get("height", DEFAULT_HEIGHT)),
		int(data.get("active_width", DEFAULT_ACTIVE_WIDTH)),
		int(data.get("active_height", DEFAULT_ACTIVE_HEIGHT))
	)
	var raw_items = data.get("placed_items", [])
	if typeof(raw_items) == TYPE_ARRAY:
		for raw_item in raw_items:
			if typeof(raw_item) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = raw_item.duplicate(true)
			entry["origin"] = _read_cell(entry.get("origin", Vector2i.ZERO))
			board.placed_items.append(entry)
	return board

static func get_rotated_shape_cells(shape_cells: Array, rotation_steps: int = 0) -> Array[Vector2i]:
	var rotated: Array[Vector2i] = []
	var step_count := posmod(rotation_steps, 4)
	for raw_cell in shape_cells:
		var cell := _read_cell(raw_cell)
		for _step in range(step_count):
			cell = Vector2i(-cell.y, cell.x)
		rotated.append(cell)
	return _normalize_cells(rotated)

func _resolve_item_cells(item_def: Dictionary, origin: Vector2i, rotation_steps: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var shape_cells = item_def.get("shape_cells", [])
	if shape_cells.is_empty():
		# Default to 1x1 if no shape is defined (common for hero_mods)
		shape_cells = [[0, 0]]
	var rotated_cells := get_rotated_shape_cells(shape_cells, rotation_steps)
	for cell in rotated_cells:
		cells.append(origin + cell)
	return cells

static func _normalize_cells(cells: Array[Vector2i]) -> Array[Vector2i]:
	if cells.is_empty():
		return []
	var min_x := cells[0].x
	var min_y := cells[0].y
	for cell in cells:
		min_x = mini(min_x, cell.x)
		min_y = mini(min_y, cell.y)
	var normalized: Array[Vector2i] = []
	for cell in cells:
		normalized.append(Vector2i(cell.x - min_x, cell.y - min_y))
	return normalized

static func _read_cell(value) -> Vector2i:
	if value is Vector2i:
		return value
	if value is Vector2:
		return Vector2i(int(value.x), int(value.y))
	if typeof(value) == TYPE_ARRAY and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	if typeof(value) == TYPE_DICTIONARY:
		return Vector2i(int(value.get("x", 0)), int(value.get("y", 0)))
	return Vector2i.ZERO

static func _cell_to_array(cell: Vector2i) -> Array[int]:
	return [cell.x, cell.y]
