extends RefCounted
class_name CombatDirector

const GRID_CELL_SIZE := Vector2(42.0, 42.0)
const ARENA_MARGIN := Vector2(80.0, 80.0)
const EASY_FIXTURE_POOL := [
	"oak_rebound_clamp",
	"mossy_coldwell",
	"coin_ladybug",
]
const MID_FIXTURE_POOL := [
	"oak_rebound_clamp",
	"mossy_coldwell",
	"coin_ladybug",
	"spark_rail",
	"rose_thorn_collar",
]

const EASY_MOD_POOL := [
	"spring_horseshoe",
	"leaden_heart",
	"polished_lens",
	"biscuit_charm",
]

const MID_MOD_POOL := [
	"iron_chestnut",
	"pocket_bellows",
	"magnet_button",
	"crescent_cutter",
	"echo_shell",
]

const HARD_MOD_POOL := [
	"beetle_bulwark",
	"vine_hook",
	"mercury_caster",
	"spark_patch",
	"raven_quill",
	"snail_pendulum",
	"lionheart_rivet",
	"glass_comet_tail",
	"molasses_bomb",
	"sunstone_clasp",
	"hollow_pearl",
	"bee_needle_box",
	"star_map_core",
	"magnet_storm_crown",
]

func build_self_test_match(run_state: RunState) -> Dictionary:
	var mirror_board := BoardState.from_dict(run_state.player_board.to_dict())
	var hero_id := ""
	if not run_state.roster.is_empty():
		hero_id = str(run_state.roster[0].get("hero_id", ""))
	return build_match_plan(run_state, mirror_board, hero_id, {"source": "self_test"})

func build_random_enemy_match(run_state: RunState, opponent_hero_id: String) -> Dictionary:
	var opponent_board := build_random_enemy_board(run_state.round_index)
	var opponent_meta := {
		"source": "random_enemy",
		"round_index": run_state.round_index,
		"enemy_power": get_enemy_power_label(run_state.round_index),
		"hp_scale": get_enemy_hp_scale(run_state.round_index),
		"damage_scale": get_enemy_damage_scale(run_state.round_index),
	}
	return build_match_plan(run_state, opponent_board, opponent_hero_id, opponent_meta)

func build_match_plan(
	run_state: RunState,
	opponent_board: BoardState,
	opponent_hero_id: String,
	opponent_meta: Dictionary = {}
) -> Dictionary:
	var player_half := build_half_plan(run_state.player_board, 0, false)
	var opponent_half := build_half_plan(opponent_board, 1, true)
	var arena_size := _compute_arena_size(run_state.player_board, opponent_board)
	var player_hero_id := ""
	if not run_state.roster.is_empty():
		player_hero_id = str(run_state.roster[0].get("hero_id", ""))
		
	return {
		"arena_size": arena_size,
		"player_half": player_half,
		"opponent_half": opponent_half,
		"player_hero_id": player_hero_id,
		"opponent_hero_id": opponent_hero_id,
		"player_spawn": Vector2(-arena_size.x * 0.25, 0.0),
		"opponent_spawn": Vector2(arena_size.x * 0.25, 0.0),
		"meta": opponent_meta.duplicate(true),
	}

func build_half_plan(board: BoardState, team_id: int, mirror_x: bool) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	for entry in board.placed_items:
		var item_id := str(entry.get("item_id", ""))
		var item_def := ItemCatalog.get_item(item_id)
		if item_def.is_empty():
			continue
		var origin := BoardState._read_cell(entry.get("origin", Vector2i.ZERO))
		var rotation := int(entry.get("rotation", 0))
		var local_shape_cells := BoardState.get_rotated_shape_cells(item_def.get("shape_cells", []), rotation)
		var cell_centers: Array[Vector2] = []
		for cell in board.get_cells_for_entry(entry):
			cell_centers.append(_cell_to_world(board, cell, mirror_x))
		plan.append({
			"item_id": item_id,
			"category": str(item_def.get("category", "")),
			"shape": str(item_def.get("shape", "")),
			"team_id": team_id,
			"mirror_x": mirror_x,
			"cell_centers": cell_centers,
			"shape_cells": local_shape_cells,
			"origin_cell": origin,
			"anchor": _entry_anchor_world(board, entry, mirror_x),
			"item_def": item_def,
		})
	return plan

func _compute_arena_size(left_board: BoardState, right_board: BoardState) -> Vector2:
	var width: float = float(left_board.width + right_board.width) * GRID_CELL_SIZE.x + ARENA_MARGIN.x * 2.0
	var tallest_height: float = float(maxi(left_board.height, right_board.height)) * GRID_CELL_SIZE.y
	var height: float = tallest_height + ARENA_MARGIN.y * 2.0
	return Vector2(width, height)

func _cell_to_world(board: BoardState, cell: Vector2i, mirror_x: bool) -> Vector2:
	var half_width := float(board.width) * GRID_CELL_SIZE.x
	var half_height := float(board.height) * GRID_CELL_SIZE.y
	var origin_x := 0.0 if mirror_x else -half_width
	var resolved_x := board.width - 1 - cell.x if mirror_x else cell.x
	# For central symmetry (point symmetry), we also mirror the Y coordinate for the opponent
	var resolved_y := board.height - 1 - cell.y if mirror_x else cell.y
	return Vector2(
		origin_x + (float(resolved_x) + 0.5) * GRID_CELL_SIZE.x,
		-half_height * 0.5 + (float(resolved_y) + 0.5) * GRID_CELL_SIZE.y
	)

func _entry_anchor_world(board: BoardState, entry: Dictionary, mirror_x: bool) -> Vector2:
	var origin = entry.get("origin", Vector2i.ZERO)
	var cell := BoardState._read_cell(origin)
	return _cell_to_world(board, cell, mirror_x)

func build_random_enemy_board(round_index: int) -> BoardState:
	var board := BoardState.new()
	var fixture_pool: Array[String] = []
	var mod_pool: Array[String] = []
	
	# Determine pools based on round
	if round_index <= 1:
		fixture_pool.assign(EASY_FIXTURE_POOL)
		mod_pool.assign(EASY_MOD_POOL)
	elif round_index <= 3:
		fixture_pool.assign(MID_FIXTURE_POOL)
		mod_pool.assign(MID_MOD_POOL)
	else:
		fixture_pool.assign(MID_FIXTURE_POOL)
		fixture_pool.append("magnet_storm_crown")
		fixture_pool.append("marble_firework_box")
		fixture_pool.append("hungry_furnace")
		fixture_pool.append("pocket_orbit_gate")
		mod_pool.assign(HARD_MOD_POOL)

	# Determine count based on round
	var fixture_count := 1
	var mod_count := 1
	
	if round_index >= 2:
		fixture_count = 2
		mod_count = 2
	if round_index >= 4:
		fixture_count = 3
		mod_count = 3
	if round_index >= 6:
		fixture_count = 4
		mod_count = 4

	# Place Fixtures
	var attempts := 0
	while attempts < 50:
		var current_fixtures = board.placed_items.filter(func(x): 
			var d = ItemCatalog.get_item(str(x.get("item_id", "")))
			return d.get("category", "") == "arena_fixture"
		).size()
		
		if current_fixtures >= fixture_count:
			break
			
		attempts += 1
		var item_id := fixture_pool[randi() % fixture_pool.size()]
		var rotation := randi() % 4
		var origin := Vector2i(
			randi_range(0, maxi(0, board.active_width - 1)),
			randi_range(0, maxi(0, board.active_height - 1))
		)
		board.place_item(item_id, origin, rotation)
			
	# Place Mods
	attempts = 0
	while attempts < 50:
		var current_mods = board.placed_items.filter(func(x): 
			var d = ItemCatalog.get_item(str(x.get("item_id", "")))
			return d.get("category", "") == "hero_mod"
		).size()
		
		if current_mods >= mod_count:
			break
			
		attempts += 1
		var item_id := mod_pool[randi() % mod_pool.size()]
		var rotation := randi() % 4
		var origin := Vector2i(
			randi_range(0, maxi(0, board.active_width - 1)),
			randi_range(0, maxi(0, board.active_height - 1))
		)
		board.place_item(item_id, origin, rotation)
			
	return board

func get_enemy_hp_scale(round_index: int) -> float:
	if round_index <= 1:
		return 0.76
	if round_index == 2:
		return 0.84
	if round_index == 3:
		return 0.92
	return 1.0

func get_enemy_damage_scale(round_index: int) -> float:
	if round_index <= 1:
		return 0.72
	if round_index == 2:
		return 0.82
	if round_index == 3:
		return 0.92
	return 1.0

func get_enemy_power_label(round_index: int) -> String:
	if round_index <= 1:
		return "弱"
	if round_index <= 3:
		return "普通"
	return "完整"
