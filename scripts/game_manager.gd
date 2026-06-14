extends Node2D
class_name GameManager

signal match_over(winner)

@export var arena_size: Vector2 = Vector2(700, 700)
@export var wall_thickness: float = 20.0
@export var initial_gravity: float = 0.0
@export var max_gravity: float = 0.0
@export var gravity_ramp_time: float = 30.0

const UI_BG_COLOR = Color(0.08, 0.09, 0.12, 0.96)
const UI_PANEL_COLOR = Color(0.12, 0.14, 0.18, 0.92)
const UI_PANEL_BORDER = Color(0.28, 0.31, 0.38, 1.0)
const UI_TEXT_COLOR = Color(0.94, 0.95, 0.97, 1.0)
const UI_MUTED_TEXT_COLOR = Color(0.74, 0.78, 0.84, 1.0)
const UI_OUTLINE_COLOR = Color(0.03, 0.04, 0.06, 1.0)
const UI_COLOR_HERO_MOD = Color(0.92, 0.78, 0.32)      # 金色：主将装备
const UI_COLOR_ARENA_FIXTURE = Color(0.42, 0.72, 0.92) # 蓝色：环境障碍物
const UI_COLOR_HERO_BALL = Color(0.85, 0.65, 0.95) # 紫色：主将球
const ENEMY_MIRROR_HUE_SHIFT = 0.12
const ENEMY_MIRROR_SAT_BOOST = 0.12
const ENEMY_MIRROR_VALUE_BLEND = 0.16

var ball_scene: PackedScene = preload("res://scenes/ball/ball.tscn")
var ball_ai_script: GDScript = preload("res://scripts/ball_ai.gd")

var pseudo_run_state: RunState = RunState.new()
var pseudo_combat_director: CombatDirector = CombatDirector.new()
var pseudo_shop_system: ShopSystem = ShopSystem.new()
var pseudo_item_catalog: Array[Dictionary] = []
var pseudo_pending_shop_entry_id: String = ""
var pseudo_pending_rotation: int = 0
var pseudo_hovered_board_cell: Vector2i = Vector2i(-1, -1)
var pseudo_build_status_text: String = ""
var pseudo_run_active: bool = false
var pseudo_in_self_test: bool = false
var pseudo_hover_item_id: String = ""
var pseudo_hover_inventory_id: String = ""
var pseudo_tooltip_panel: PanelContainer = null
var pseudo_tooltip_body_label: Label = null
var _pseudo_placement_preview_node: Node2D = null
var _pseudo_grid_cell_size: float = 32.0
var _pseudo_grid_container: GridContainer = null
var _pseudo_equipment_buttons: Dictionary = {} # inventory_id -> Button
const DEBUG_MODE_CACHE_PATH := "user://debug_mode_cache.json"
const DEBUG_MODE_CACHE_INTERNAL_PATH := "res://data/debug_mode_cache.json"

var debug_player_state: RunState = RunState.new()
var debug_enemy_state: RunState = RunState.new()
var debug_selected_side: int = 0
var debug_catalog_filter: String = "all"
var debug_pending_inventory_id: String = ""
var debug_pending_rotation: int = 0
var debug_build_status_text: String = ""
var debug_item_catalog: Array[Dictionary] = []
var debug_in_match: bool = false
var debug_library_scroll_value: int = 0
var debug_side_scroll_value: int = 0

var hole_down_shader: Shader = preload("res://shaders/hole_down_block.gdshader")

# Mapping of item_id to shader parameters for obstacles
const FIXTURE_STYLE_CONFIGS = {
	"oak_rebound_clamp": {
		"base_color": Color(0.55, 0.42, 0.28), # Wood Brown
		"dot_color": Color(0.45, 0.35, 0.22),
		"dot_density": 3.0,
		"dot_size": 0.35,
		"show_screws": false
	},
	"spark_rail": {
		"base_color": Color(0.95, 0.85, 0.2), # Electric Yellow
		"dot_color": Color(1.0, 0.95, 0.6),
		"dot_density": 4.0,
		"dot_size": 0.25,
		"show_screws": true
	},
	"mossy_coldwell": {
		"base_color": Color(0.25, 0.55, 0.45), # Moss Green
		"dot_color": Color(0.15, 0.35, 0.25),
		"dot_density": 3.0,
		"dot_size": 0.4,
		"show_screws": false
	},
	"coin_ladybug": {
		"base_color": Color(0.85, 0.15, 0.15), # Ladybug Red
		"dot_color": Color(0.1, 0.1, 0.1), # Black dots
		"dot_density": 2.5,
		"dot_size": 0.3,
		"show_screws": false
	},
	"inkjet_nozzle": {
		"base_color": Color(0.15, 0.12, 0.18), # Ink Purple-Black
		"dot_color": Color(0.25, 0.2, 0.35),
		"dot_density": 4.0,
		"dot_size": 0.2,
		"show_screws": true
	},
	"rose_thorn_collar": {
		"base_color": Color(0.65, 0.05, 0.15), # Deep Rose Red
		"dot_color": Color(0.45, 0.02, 0.08),
		"dot_density": 3.5,
		"dot_size": 0.3,
		"show_screws": false
	},
	"marble_firework_box": {
		"base_color": Color(0.95, 0.55, 0.15), # Firework Orange
		"dot_color": Color(1.0, 0.85, 0.45),
		"dot_density": 3.0,
		"dot_size": 0.35,
		"show_screws": true
	},
	"hungry_furnace": {
		"base_color": Color(0.45, 0.12, 0.08), # Furnace Dark Red
		"dot_color": Color(0.95, 0.35, 0.1), # Fire dots
		"dot_density": 2.5,
		"dot_size": 0.45,
		"show_screws": true
	},
	"pocket_orbit_gate": {
		"base_color": Color(0.12, 0.18, 0.45), # Cosmic Blue
		"dot_color": Color(0.45, 0.65, 1.0), # Star dots
		"dot_density": 5.0,
		"dot_size": 0.2,
		"show_screws": false
	},
	"castle_ballista": {
		"base_color": Color(0.45, 0.45, 0.48), # Stone Grey
		"dot_color": Color(0.35, 0.35, 0.38),
		"dot_density": 2.0,
		"dot_size": 0.25,
		"show_screws": true
	},
	"sandworm_maw": {
		"base_color": Color(0.76, 0.6, 0.42), # Sand Brown
		"dot_color": Color(0.5, 0.35, 0.2), # Deep sand
		"dot_density": 4.0,
		"dot_size": 0.3,
		"show_screws": false
	}
}

var rolling_log_projectile_script: GDScript = preload("res://scripts/projectiles/rolling_log.gd")

var balls: Array[Ball] = []
var match_active: bool = false
var match_time: float = 0.0
var match_lucky_coins: int = 0
var current_gravity: float = 0.0

# Menu / run state
enum State { MENU, STARTER_SELECT, SHOP_BUILD, DEBUG_BUILD, FIGHTING, REWARD }
var state: int = State.MENU
var menu_fighter_index: int = 0
var current_language: String = "zh"
var menu_node: Control = null
var menu_preview_ball: Ball = null
var fight_ui_root: Control = null
var fight_pause_button: Button = null
var fight_speed_container: HBoxContainer = null
var fight_speed_buttons: Dictionary = {} # float (scale) -> Button
var user_time_scale: float = 1.0
var fight_pause_overlay: Control = null
var fight_result_return_button: Button = null
var run_active: bool = false
var run_stage: int = 0

# Relay Battle variables
var player_roster_index: int = 0
var enemy_roster_index: int = 0
var player_active_ball: Ball = null
var enemy_active_ball: Ball = null
var enemy_roster: Array[Dictionary] = [] # Array of { "hero_id": String, "equipped_items": Array }
var current_enemy_board: BoardState = null
var current_match_plan: Dictionary = {}
var fighters_data: Array = []

var run_player_snapshot: Dictionary = {}

# UI State
var selected_roster_index: int = 0
var mud_zones: Dictionary = {} # Vector2i -> float (time left)
var current_reward_choices: Array = []
var run_seen_arsenal_reward: bool = false

# Emperor Grid Properties
var emperor_cleansing_timer: float = 0.0
var emperor_warning_timer: float = 0.0
var emperor_cleansing_count: int = 1
var active_grid_cells: Array[int] = []
var is_emperor_warning: bool = false
const EMPEROR_CLEANSE_INTERVAL: float = 7.0
const EMPEROR_WARNING_DURATION: float = 2.0
const EMPEROR_BLAST_DAMAGE: float = 12.0
const EMPEROR_BLAST_IMPULSE: float = 1800.0

const UI_LOCALIZATION := {
	"en": {
		"menu_subtitle": "Build your tarot roster, construct arena defenses, and face relay challenges.",
		"quit_game": "QUIT GAME",
		"window_mode": "FULLSCREEN / WINDOW",
		"language_toggle": "ZH / EN",
		"stage": "STAGE %d",
		"stage_clear": "STAGE %d CLEAR",
		"run_over": "RUN OVER - STAGE %d",
		"run_clear": "RUN CLEAR!",
		"choose_upgrade": "Choose 1 upgrade for the next fight",
		"wins": "%s WINS!",
		"draw": "DRAW!",
		"press_space_menu": "Press SPACE for menu",
		"dead_tag": "[DEAD]",
		"player_tag": "PLAYER %s",
		"ready": "READY",
	},
	"zh": {
		"menu_subtitle": "在无尽的塔罗轮回中，组建你的主将阵容，构筑战地堡垒，迎接接力挑战。",
		"quit_game": "退出游戏",
		"window_mode": "全屏 / 窗口",
		"language_toggle": "中文 / EN",
		"stage": "第 %d 关",
		"stage_clear": "第 %d 关完成",
		"run_over": "闯关结束 - 第 %d 关",
		"run_clear": "通关成功！",
		"choose_upgrade": "为下一场战斗选择 1 个强化",
		"wins": "%s 获胜！",
		"draw": "平局！",
		"press_space_menu": "按 SPACE 返回菜单",
		"dead_tag": "[已阵亡]",
		"player_tag": "玩家 %s",
		"ready": "就绪",
	}
}

const FIGHTER_LOCALIZATION := {
	"Justice": {"zh_name": "正义", "zh_desc": "正面迎敌，抵消前方攻击，并反击蓄力审判波。"},
	"Strength": {"zh_name": "力量", "zh_desc": "狂战士型球体，瞬劈挥斧并突进，血越少越凶。"},
	"Hermit": {"zh_name": "隐者", "zh_desc": "旋转死寂凝视，冻结双方 3 秒，并持续处决被照到的敌人。"},
	"Empress": {"zh_name": "女皇", "zh_desc": "孵化缓慢猎群，小球会扑上目标并持续啃噬。"},
	"Emperor": {"zh_name": "皇帝", "zh_desc": "每 7 秒发动九宫格清洗，爆炸重塑全场站位，自身体量极重。"},
	"Magician": {"zh_name": "魔术师", "zh_desc": "每次撞墙都会织出激光墙，持续封锁场地。"},
	"Tower": {"zh_name": "高塔", "zh_desc": "持续射出短促而 brutal 的霰弹，让全场更加混乱。"},
	"Devil": {"zh_name": "恶魔", "zh_desc": "用地狱锁链束缚猎物，并持续吸取生命。"},
	"Death": {"zh_name": "死神", "zh_desc": "骤停后挥出巨镰，制造吃速度加成的重创与流血。"},
	"Chariot": {"zh_name": "战车", "zh_desc": "蓄力后发起凶狠冲锋，一次冲撞就可能决定胜负。"},
	"Hanged Man": {"zh_name": "倒吊人", "zh_desc": "每次碰撞后都在场地中缝出拖拽丝线。"},
	"Moon": {"zh_name": "月亮", "zh_desc": "拖出漫长月影尾迹，触碰者会被缠住。"},
	"Sun": {"zh_name": "太阳", "zh_desc": "用灼热光环持续烧灼附近的一切。"}
}

const REWARD_LOCALIZATION := {
	"vitality": {"zh_name": "巨神之心"},
	"arsenal": {"zh_name": "命途转相"},
	"mutation": {"zh_name": "机械突变"},
	"overdrive": {"zh_name": "超载驱动"}
}

const FIGHTERS = [
	{
		"name": "Justice", "color": Color(0.52, 0.60, 0.74),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 112.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "faces danger head-on, nullifies frontal strikes, and returns a charged verdict wave",
		"max_speed": 520.0,
		"has_weapon": false,
		"is_justice_type": true,
		"justice_shield_arc": 1.1,
		"justice_shield_turn_speed": 3.2,
		"justice_shield_radius": 58.0,
		"justice_guard_energy_needed": 6.5,
		"justice_guard_energy_decay": 0.30,
		"justice_retribution_scale": 1.1,
		"justice_counter_base_damage": 6.0,
		"justice_counter_duration": 0.18,
		"justice_counter_cooldown_max": 0.34,
		"justice_counter_range": 148.0,
		"justice_counter_knockback": 660.0,
		"justice_shield_pushback": 480.0,
		"justice_heavy_block_threshold": 5.0
	},
	{
		"name": "Strength", "color": Color(0.72, 0.40, 0.28),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 124.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "Berserker: Instant axe swings with forward dashes. Power and speed scale with missing HP.",
		"max_speed": 470.0,
		"has_weapon": false,
		"is_strength_type": true,
		"strength_axe_damage_min": 3.0,
		"strength_axe_damage_max": 45.0,
		"strength_axe_cooldown_min": 0.8,
		"strength_axe_cooldown_max": 0.2,
		"strength_axe_range_min": 85.0,
		"strength_axe_range_max": 240.0,
		"strength_axe_dash_force": 650.0
	},
	{
		"name": "Hermit", "color": Color(0.34, 0.52, 0.50),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 112.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "rotates a silent cone that freezes both sides for 3 seconds and executes whoever it catches",
		"max_speed": 500.0,
		"has_weapon": false,
		"is_hermit_type": true,
		"hermit_gaze_range": 250.0,
		"hermit_gaze_arc": 0.96,
		"hermit_gaze_rotation_period": 10.0,
		"hermit_gaze_freeze_duration": 3.0,
		"hermit_gaze_tick_damage": 1.0,
		"hermit_gaze_tick_interval": 0.3,
		"hermit_gaze_release_impulse": 240.0,
		"hermit_gaze_retrigger_delay": 0.7
	},
	{
		"name": "Empress", "color": Color(0.72, 0.60, 0.22),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 118.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "brood queen that hatches slow hunters which latch on and chew through targets",
		"max_speed": 420.0,
		"has_weapon": false,
		"is_empress_type": true,
		"empress_spawn_cooldown_max": 2.2,
		"empress_spawn_max_count": 4,
		"empress_spawnling_hp": 7.0,
		"empress_spawnling_speed": 195.0,
		"empress_spawnling_radius": 14.0,
		"empress_spawnling_impact_damage": 0.5,
		"empress_attach_damage_per_second": 4.0,
		"empress_attach_duration": 2.2
	},
	{
		"name": "Emperor", "color": Color(0.15, 0.25, 0.15),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 100.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "The Imperial Roulette: Every 7s, cleanses the arena with grid-based explosions. Mass is immense.",
		"max_speed": 160.0,
		"is_emperor_type": true,
		"has_weapon": false
	},
	{
		"name": "Magician", "color": Color(0.8, 0.2, 0.2),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 120.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "weaves laser walls on every arena rebound",
		"max_speed": 220.0,
		"is_laser_type": true,
		"has_weapon": false
	},
	{
		"name": "Tower", "color": Color(0.4, 0.4, 0.45),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 110.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "fires short brutal spreads that pinball the arena",
		"max_speed": 310.0,
		"is_shotgun_type": true,
		"has_weapon": false
	},
	{
		"name": "Devil", "color": Color(0.35, 0.05, 0.05),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 90.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "binds foes in infernal chains and drains life",
		"max_speed": 390.0,
		"is_vampire_type": true,
		"has_weapon": false
	},
	{
		"name": "Death", "color": Color(0.5, 0.2, 0.6),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 115.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "slams the brakes, whips a huge scythe through nearby prey, and opens speed-fed wounds",
		"max_speed": 420.0,
		"is_death_type": true,
		"death_detection_radius": 242.0,
		"death_windup_time": 0.38,
		"death_slash_duration": 0.24,
		"death_recover_time": 0.82,
		"death_slash_damage": 6.4,
		"death_slash_knockback": 520.0,
		"death_gutted_duration": 4.2,
		"death_gutted_base_bleed_per_second": 0.55,
		"death_gutted_speed_bleed_per_second": 1.10,
		"death_gutted_max_stacks": 3,
		"death_scythe_orbit": 58.0,
		"death_scythe_length": 96.0,
		"death_scythe_blade_radius": 40.0,
		"has_weapon": false
	},
	{
		"name": "Chariot", "color": Color(0.2, 0.2, 0.2),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 100.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "charges a brutal dash that can decide the round",
		"max_speed": 450.0,
		"is_chariot_type": true,
		"has_weapon": false
	},
	{
		"name": "Hanged Man", "color": Color(0.58, 0.44, 0.70),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 108.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "sews the arena shut with dangling threads after every collision",
		"max_speed": 560.0,
		"has_weapon": false,
		"is_hanged_man_type": true,
		"hanged_thread_duration": 6.0,
		"hanged_thread_max_count": 12,
		"hanged_thread_damage": 1.0,
		"hanged_thread_slow": 0.0,
		"hanged_thread_radius": 9.0,
		"hanged_thread_max_length": 300.0,
		"hanged_thread_target_cooldown": 0.55,
		"hanged_thread_spawn_cooldown_max": 0.08
	},
	{
		"name": "Moon", "color": Color(0.44, 0.46, 0.72),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 96.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "sheds a long moonlit trail that snares anything reckless enough to touch it",
		"max_speed": 720.0,
		"has_weapon": false,
		"is_moon_type": true,
		"moon_afterimage_min_speed": 40.0,
		"moon_afterimage_spacing": 26.0,
		"moon_afterimage_duration": 7.0,
		"moon_afterimage_max_count": 18,
		"moon_afterimage_damage": 5.0,
		"moon_afterimage_root_duration": 0.45,
		"moon_afterimage_radius": 48.0,
		"moon_afterimage_target_cooldown": 0.9
	},
	{
		"name": "Sun", "color": Color(0.96, 0.74, 0.24),
		"weapon_type": "none", "weapon_color": Color(0, 0, 0, 0),
		"weapon_damage": 0.0, "weapon_spin_speed": 0.0, "weapon_length": 0.0,
		"weapon_width": 0.0, "weapon_orbit": 0.0, "weapon_knockback": 0.0,
		"weapon_hit_cooldown": 0.0, "max_hp": 100.0,
		"scaling_mode": "none",
		"damage_per_hit_increase": 0.0, "speed_per_hit_increase": 0.0,
		"length_per_hit_increase": 0.0, "width_per_hit_increase": 0.0, "orbit_per_hit_increase": 0.0,
		"knockback_per_hit_increase": 0.0, "cooldown_per_hit_change": 0.0,
		"desc": "burns everything nearby with a radiant damage field",
		"max_speed": 630.0,
		"has_weapon": false,
		"is_sun_type": true,
		"sun_aura_radius": 168.0,
		"sun_aura_damage_per_second": 24.0,
		"sun_core_multiplier": 1.25
	},
]

const RUN_FINAL_STAGE = 6
const RUN_REWARD_POOL = [
	{
		"id": "vitality",
		"name": "Titan Heart",
		"desc": "Massive HP boost and full recovery"
	},
	{
		"id": "arsenal",
		"name": "Signature Shift",
		"desc": "Evolve your core class mechanics"
	},
	{
		"id": "mutation",
		"name": "Mechanical Mutant",
		"desc": "Acquire a game-changing passive trait"
	},
	{
		"id": "overdrive",
		"name": "Overdrive",
		"desc": "Extreme speed and frequency at a cost"
	},
]

@onready var arena_node: Node2D = $Arena
@onready var camera: Camera2D = $Camera2D
@onready var result_label: Label = $UI/ResultLabel
@onready var restart_label: Label = $UI/RestartLabel
@onready var left_stats: Label = $UI/LeftStats
@onready var right_stats: Label = $UI/RightStats

func _ui_text(key: String, args: Array = []) -> String:
	var lang_table: Dictionary = UI_LOCALIZATION.get(current_language, UI_LOCALIZATION["en"])
	var fallback_table: Dictionary = UI_LOCALIZATION["en"]
	var text := str(lang_table.get(key, fallback_table.get(key, key)))
	if not args.is_empty():
		return text % args
	return text

func _get_localized_fighter_name(fighter_name: String) -> String:
	if current_language == "zh":
		var loc: Dictionary = FIGHTER_LOCALIZATION.get(fighter_name, {})
		return str(loc.get("zh_name", fighter_name))
	return fighter_name

func _get_localized_fighter_desc(fighter: Dictionary) -> String:
	if current_language == "zh":
		var loc: Dictionary = FIGHTER_LOCALIZATION.get(str(fighter.get("name", "")), {})
		return str(loc.get("zh_desc", fighter.get("desc", "")))
	return str(fighter.get("desc", ""))

func _get_localized_reward_name(reward_id: String, fallback_name: String = "") -> String:
	if current_language == "zh":
		var loc: Dictionary = REWARD_LOCALIZATION.get(reward_id, {})
		return str(loc.get("zh_name", fallback_name if fallback_name != "" else reward_id))
	return fallback_name if fallback_name != "" else reward_id

func _apply_ball_display_name(ball: Ball, fighter_name: String) -> void:
	if ball == null:
		return
	var localized_name := _get_localized_fighter_name(fighter_name)
	ball.set_meta("fighter_key", fighter_name)
	ball.ball_name = localized_name
	var name_label = ball.get_node_or_null("NameLabel") as Label
	if name_label != null:
		name_label.text = localized_name

func _sync_ball_localized_names() -> void:
	for ball in balls:
		if not is_instance_valid(ball):
			continue
		var fighter_key := str(ball.get_meta("fighter_key", ball.ball_name))
		_apply_ball_display_name(ball, fighter_key)
	if is_instance_valid(menu_preview_ball):
		var preview_key := str(menu_preview_ball.get_meta("fighter_key", menu_preview_ball.ball_name))
		_apply_ball_display_name(menu_preview_ball, preview_key)

func _add_language_toggle_button(parent: Control) -> void:
	var lang_button = Button.new()
	lang_button.name = "LanguageToggleButton"
	lang_button.text = _ui_text("language_toggle")
	lang_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lang_button.position = Vector2(-164, 18)
	lang_button.size = Vector2(144, 40)
	lang_button.pressed.connect(_toggle_language)
	_style_button(lang_button, Color(0.80, 0.72, 0.42))
	parent.add_child(lang_button)

func _add_window_mode_button(parent: Control) -> void:
	var win_button = Button.new()
	win_button.name = "WindowModeButton"
	win_button.text = _ui_text("window_mode")
	win_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	win_button.position = Vector2(-318, 18)
	win_button.size = Vector2(144, 40)
	win_button.pressed.connect(_toggle_window_mode)
	_style_button(win_button, Color(0.42, 0.72, 0.80))
	parent.add_child(win_button)

func _toggle_language() -> void:
	current_language = "en" if current_language == "zh" else "zh"
	_refresh_localized_ui()

func _toggle_window_mode() -> void:
	var current_mode = DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		# Center the window after switching to windowed mode
		var screen_size = DisplayServer.screen_get_size()
		var window_size = DisplayServer.window_get_size()
		DisplayServer.window_set_position(screen_size / 2 - window_size / 2)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _refresh_localized_ui() -> void:
	_sync_ball_localized_names()
	match state:
		State.MENU:
			_build_main_menu_ui()
		State.SHOP_BUILD:
			_build_shop_build_ui()
		State.DEBUG_BUILD:
			_build_debug_build_ui()
		State.REWARD:
			_build_reward_selection_ui(current_reward_choices)
		State.FIGHTING:
			if run_active and match_active:
				result_label.text = _ui_text("stage", [run_stage])
			elif restart_label.visible:
				if run_stage > 0:
					result_label.text = _ui_text("run_over", [run_stage])
				else:
					var alive: Array[Ball] = []
					for ball in balls:
						if is_instance_valid(ball) and not ball.is_dead:
							alive.append(ball)
					if alive.size() == 1:
						result_label.text = _ui_text("wins", [_get_localized_fighter_name(str(alive[0].get_meta("fighter_key", alive[0].ball_name)))])
					elif alive.is_empty():
						result_label.text = _ui_text("draw")
			if restart_label.visible:
				if debug_in_match:
					restart_label.text = "按 Enter 返回调试配置"
				else:
					restart_label.text = "按 Enter 返回准备阶段" if pseudo_in_self_test else _ui_text("press_space_menu")
	_update_stats()

func _build_main_menu_ui() -> void:
	_free_menu()
	menu_node = Control.new()
	menu_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)

	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UI_BG_COLOR
	menu_node.add_child(bg)

	_add_language_toggle_button(menu_node)
	_add_window_mode_button(menu_node)

	var title = Label.new()
	title.text = "TarotBalls"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-280, 100)
	title.size = Vector2(560, 60)
	_style_label(title, 48, UI_TEXT_COLOR, 6)
	menu_node.add_child(title)

	var sub = Label.new()
	sub.text = _ui_text("menu_subtitle")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-400, 170)
	sub.size = Vector2(800, 40)
	_style_label(sub, 22, UI_MUTED_TEXT_COLOR, 4)
	menu_node.add_child(sub)

	var root = VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_CENTER)
	root.position = Vector2(-150, 0)
	root.size = Vector2(300, 200)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 20)
	menu_node.add_child(root)

	var start_button = Button.new()
	start_button.text = "开始游戏"
	start_button.custom_minimum_size = Vector2(0, 70)
	_style_button(start_button, Color(0.32, 0.52, 0.82))
	start_button.add_theme_font_size_override("font_size", 32)
	start_button.pressed.connect(_start_pseudo_run)
	root.add_child(start_button)

	var debug_button = Button.new()
	debug_button.text = "调试模式"
	debug_button.custom_minimum_size = Vector2(0, 58)
	_style_button(debug_button, Color(0.72, 0.56, 0.90))
	debug_button.pressed.connect(_show_debug_build_phase)
	root.add_child(debug_button)

	var handbook_button = Button.new()
	handbook_button.text = "图鉴 (数据编辑)"
	handbook_button.custom_minimum_size = Vector2(0, 50)
	_style_button(handbook_button, Color(0.42, 0.72, 0.62))
	handbook_button.pressed.connect(func(): _show_handbook_ui())
	root.add_child(handbook_button)

	var quit_button = Button.new()
	quit_button.text = _ui_text("quit_game")
	quit_button.custom_minimum_size = Vector2(0, 50)
	_style_button(quit_button, Color(0.82, 0.46, 0.46))
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	root.add_child(quit_button)

var _handbook_current_type := "items"

func _show_handbook_ui(initial_type: String = "items") -> void:
	_handbook_current_type = initial_type
	_free_menu()
	menu_node = Control.new()
	menu_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)

	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UI_BG_COLOR
	menu_node.add_child(bg)

	var layout = HBoxContainer.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 20)
	layout.set_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	menu_node.add_child(layout)

	# Left Side: List
	var left_side = VBoxContainer.new()
	left_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_side.size_flags_stretch_ratio = 0.3 # Reduced ratio for list
	layout.add_child(left_side)

	var tabs = HBoxContainer.new()
	left_side.add_child(tabs)

	var btn_items = Button.new()
	btn_items.text = "道具"
	btn_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_items, Color(0.42, 0.72, 0.92))
	tabs.add_child(btn_items)

	var btn_fighters = Button.new()
	btn_fighters.text = "主将"
	btn_fighters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_fighters, Color(0.92, 0.72, 0.42))
	tabs.add_child(btn_fighters)

	var list_scroll = ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_side.add_child(list_scroll)

	var list_container = VBoxContainer.new()
	list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(list_container)

	# Right Side: Editor
	var right_side = ScrollContainer.new()
	right_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_side.size_flags_stretch_ratio = 0.7 # Increased ratio for editor
	right_side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(right_side)

	var editor_container = VBoxContainer.new()
	editor_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_side.add_child(editor_container)

	var back_btn = Button.new()
	back_btn.text = "返回主菜单"
	back_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(back_btn, Color(0.82, 0.46, 0.46))
	back_btn.pressed.connect(_show_menu)
	left_side.add_child(back_btn)

	btn_items.pressed.connect(func(): _handbook_current_type = "items"; _update_handbook_list(list_container, editor_container))
	btn_fighters.pressed.connect(func(): _handbook_current_type = "fighters"; _update_handbook_list(list_container, editor_container))

	# Initial show
	_update_handbook_list(list_container, editor_container)

func _update_handbook_list(list_container: VBoxContainer, editor_container: VBoxContainer) -> void:
	for child in list_container.get_children():
		child.queue_free()
	
	var type := _handbook_current_type
	var data_list = []
	if type == "items":
		# Ensure we get fresh data
		ItemCatalog._loaded = false
		data_list = ItemCatalog.get_all_items().filter(func(item): return item.get("category") != "hero_ball")
	else:
		data_list = fighters_data
		
	for data in data_list:
		var btn = Button.new()
		var d_id = str(data.get("id", data.get("name", "")))
		var d_name = str(data.get("name", d_id))
		if type == "items" and current_language == "zh":
			d_name = str(data.get("name", d_name))
		elif type == "fighters":
			d_name = _get_localized_fighter_name(d_name)
			
		btn.text = d_name
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(btn, Color(0.25, 0.28, 0.35))
		
		# Instead of binding the data dict, we fetch it fresh when pressed
		btn.pressed.connect(func():
			var fresh_data
			if type == "items":
				fresh_data = ItemCatalog.get_item(d_id)
			else:
				for f in fighters_data:
					if str(f.get("name", "")) == d_id:
						fresh_data = f
						break
			if fresh_data:
				_open_data_editor(fresh_data, type, editor_container, list_container)
		)
		list_container.add_child(btn)

func _open_data_editor(data: Dictionary, type: String, container: VBoxContainer, list_container: VBoxContainer = null) -> void:
	for child in container.get_children():
		child.queue_free()
		
	var title = Label.new()
	var d_name = str(data.get("name", data.get("id", "Unknown")))
	title.text = "编辑: " + d_name
	_style_label(title, 24, UI_TEXT_COLOR, 4)
	container.add_child(title)

	# Effect/Description Section (Large and Editable)
	var effect_label = Label.new()
	effect_label.text = "效果描述:"
	_style_label(effect_label, 16, UI_TEXT_COLOR)
	container.add_child(effect_label)
	
	var effect_edit = TextEdit.new()
	var current_effect = str(data.get("combat_text", data.get("desc", "")))
	effect_edit.text = current_effect
	effect_edit.custom_minimum_size = Vector2(0, 160) # Even larger
	effect_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	effect_edit.add_theme_font_size_override("font_size", 16)
	container.add_child(effect_edit)

	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	container.add_child(grid)

	var inputs: Dictionary = {} # Stores LineEdit/TextEdit/OptionButton -> { "key": String, "dict": Dictionary }

	var add_input_fields = func add_fields(target_dict: Dictionary, parent_container: GridContainer, prefix: String = ""):
		for key in target_dict.keys():
			var val = target_dict[key]
			if typeof(val) == TYPE_FLOAT or typeof(val) == TYPE_INT or typeof(val) == TYPE_STRING:
				# Skip metadata and already handled effect text
				if key == "id" or key == "name" or key == "name_en" or key == "desc" or key == "category" or key == "tags" or key == "combat_text" or key == "design_intent" or key == "shape" or key == "shape_cells" or key == "weapon_type":
					continue
					
				var lbl = Label.new()
				lbl.text = prefix + key
				_style_label(lbl, 14, UI_MUTED_TEXT_COLOR)
				parent_container.add_child(lbl)
				
				if key == "rarity":
					var opt = OptionButton.new()
					var rarities = ["common", "rare", "epic", "legendary", "mythic"]
					for r in rarities:
						opt.add_item(r)
					
					var current_rarity = str(val).to_lower()
					var idx = rarities.find(current_rarity)
					if idx != -1:
						opt.selected = idx
					
					opt.custom_minimum_size = Vector2(120, 30)
					parent_container.add_child(opt)
					inputs[opt] = {"key": key, "dict": target_dict}
				else:
					var line_edit = LineEdit.new()
					line_edit.text = str(val)
					line_edit.custom_minimum_size = Vector2(120, 30)
					parent_container.add_child(line_edit)
					inputs[line_edit] = {"key": key, "dict": target_dict}

	# Add top-level fields (like cost)
	add_input_fields.call(data, grid)
	
	# Add nested stats fields if present
	if data.has("stats") and typeof(data["stats"]) == TYPE_DICTIONARY:
		var stats_label = Label.new()
		stats_label.text = "\n--- 核心平衡数值 (Core Stats) ---"
		_style_label(stats_label, 18, Color(0.95, 0.74, 0.26), 4)
		container.add_child(stats_label)
		
		var stats_grid = GridContainer.new()
		stats_grid.columns = 2
		stats_grid.add_theme_constant_override("h_separation", 20)
		container.add_child(stats_grid)
		add_input_fields.call(data["stats"], stats_grid, "[数值] ")

	var save_btn = Button.new()
	save_btn.text = "保存所有修改 (永久保存)"
	save_btn.custom_minimum_size = Vector2(0, 60)
	_style_button(save_btn, Color(0.42, 0.82, 0.42))
	container.add_child(save_btn)

	save_btn.pressed.connect(func():
		var new_data = data.duplicate(true)
		
		# Update effect text
		if new_data.has("combat_text"):
			new_data["combat_text"] = effect_edit.text
		elif new_data.has("desc"):
			new_data["desc"] = effect_edit.text
			
		# Update other fields from grid
		for edit in inputs.keys():
			var info = inputs[edit]
			var key = info["key"]
			var target_dict = info["dict"]
			
			var original_val = target_dict[key]
			var new_val
			if edit is OptionButton:
				new_val = edit.get_item_text(edit.selected)
			elif typeof(original_val) == TYPE_FLOAT:
				new_val = float(edit.text)
			elif typeof(original_val) == TYPE_INT:
				new_val = int(edit.text)
			else:
				new_val = edit.text
			
			if target_dict == data:
				new_data[key] = new_val
			elif target_dict == data.get("stats", {}):
				if not new_data.has("stats"): new_data["stats"] = {}
				new_data["stats"][key] = new_val
		
		if type == "items":
			_apply_and_save_item_changes(new_data)
		else:
			_apply_and_save_fighter_changes(new_data)
			
		# Refresh the list if container provided
		if list_container:
			_update_handbook_list(list_container, container)
			
		_open_data_editor(new_data, type, container, list_container)
	)

func _apply_and_save_item_changes(new_item: Dictionary) -> void:
	var path := ItemCatalog._get_actual_items_path()
	var json_text := ""
	
	if FileAccess.file_exists(path):
		json_text = FileAccess.get_file_as_string(path)
	else:
		var internal_path := "res://data/items.json"
		if FileAccess.file_exists(internal_path):
			json_text = FileAccess.get_file_as_string(internal_path)
			
	if json_text == "":
		printerr("[GameManager] Failed to read items for saving")
		return
		
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) == TYPE_DICTIONARY:
		var items: Array = parsed.get("items", [])
		var found = false
		for i in range(items.size()):
			if str(items[i].get("id", "")) == str(new_item.get("id", "")):
				items[i] = new_item
				found = true
				break
		
		if not found:
			items.append(new_item)
		
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(parsed, "  "))
			file.close()
			# Reload cache
			ItemCatalog._loaded = false
			pseudo_item_catalog = ItemCatalog.get_all_items()
		else:
			printerr("[GameManager] Failed to save items to %s" % path)

func _apply_and_save_fighter_changes(new_fighter: Dictionary) -> void:
	for i in range(fighters_data.size()):
		if str(fighters_data[i].get("name", "")) == str(new_fighter.get("name", "")):
			fighters_data[i] = new_fighter
			break
	_save_fighters_data()

func _build_reward_selection_ui(choices: Array) -> void:
	_free_menu()
	menu_node = Control.new()
	menu_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)

	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UI_BG_COLOR
	menu_node.add_child(bg)

	_add_language_toggle_button(menu_node)

	var title = Label.new()
	title.text = _ui_text("stage_clear", [run_stage])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-280, 26)
	title.size = Vector2(560, 48)
	_style_label(title, 34, UI_TEXT_COLOR, 5)
	menu_node.add_child(title)

	var sub = Label.new()
	sub.text = _ui_text("choose_upgrade")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-300, 74)
	sub.size = Vector2(600, 34)
	_style_label(sub, 20, UI_MUTED_TEXT_COLOR, 4)
	menu_node.add_child(sub)

	if is_instance_valid(player_active_ball):
		var stats_label = Label.new()
		stats_label.text = _build_ball_detailed_stats(player_active_ball)
		stats_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		stats_label.position = Vector2(22, 118)
		stats_label.size = Vector2(280, 240)
		stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(stats_label, 16, UI_TEXT_COLOR, 3)
		menu_node.add_child(stats_label)

	var cards = HBoxContainer.new()
	cards.set_anchors_preset(Control.PRESET_CENTER)
	cards.position = Vector2(-480, -100)
	cards.size = Vector2(960, 260)
	cards.add_theme_constant_override("separation", 18)
	menu_node.add_child(cards)

	for reward in choices:
		var button = Button.new()
		var reward_id := str(reward["id"])
		var data := _get_reward_data(player_active_ball, reward_id)
		var reward_name: String = data.name
		var reward_desc: String = data.desc
		
		button.text = reward_name + "\n\n" + reward_desc
		button.custom_minimum_size = Vector2(308, 240)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_reward_picked.bind(reward_id))
		_style_button(button, Color(0.45, 0.66, 0.88))
		cards.add_child(button)

func _build_shop_build_ui() -> void:
	_clear_pseudo_placement_preview()
	_draw_fusion_lines()
	_free_menu()
	menu_node = Control.new()
	menu_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)

	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UI_BG_COLOR
	menu_node.add_child(bg)

	_add_language_toggle_button(menu_node)
	_add_window_mode_button(menu_node)

	var viewport_size := get_viewport_rect().size
	var compact_scale: float = clampf(minf(viewport_size.x / 1600.0, viewport_size.y / 900.0), 0.65, 1.0)
	var panel_gap := int(round(10.0 * compact_scale))
	var section_margin := int(round(14.0 * compact_scale))
	var board_columns: int = 8
	var board_rows: int = 16
	var shop_panel_width := int(clampf(viewport_size.x * 0.22, 220.0, 320.0))
	var side_panel_width := int(clampf(viewport_size.x * 0.20, 200.0, 300.0))
	var board_available_width := viewport_size.x - section_margin * 2 - shop_panel_width - side_panel_width - panel_gap * 2 - 20
	var board_available_height := viewport_size.y - int(round(240.0 * compact_scale))
	var grid_h_gap := 1
	var grid_v_gap := 1
	
	# Calculate cell size based on board available height mostly, to keep it compact
	var cell_raw_width: float = float(board_available_width - grid_h_gap * (board_columns - 1)) / float(board_columns)
	var cell_raw_height: float = float(board_available_height - grid_v_gap * (board_rows - 1)) / float(board_rows)
	var cell_sz: int = int(clampf(minf(cell_raw_width, cell_raw_height), 12.0, 32.0))
	_pseudo_grid_cell_size = float(cell_sz)
	
	var grid_full_width = cell_sz * board_columns + grid_h_gap * (board_columns - 1)

	var title = Label.new()
	title.text = "准备阶段"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = section_margin
	title.offset_top = 4
	title.offset_right = -section_margin
	title.offset_bottom = 4 + int(round(32.0 * compact_scale))
	_style_label(title, int(round(24.0 * compact_scale)), UI_TEXT_COLOR, 5)
	menu_node.add_child(title)

	# --- Top HUD Information Blocks ---
	var hud_container = HBoxContainer.new()
	hud_container.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_container.offset_top = 34
	hud_container.offset_bottom = 34 + int(round(60.0 * compact_scale))
	hud_container.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_container.add_theme_constant_override("separation", 24)
	menu_node.add_child(hud_container)

	# Round Info
	var round_box = VBoxContainer.new()
	hud_container.add_child(round_box)
	var round_title = Label.new()
	round_title.text = "回合"
	round_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(round_title, 12, UI_MUTED_TEXT_COLOR, 3)
	round_box.add_child(round_title)
	var round_val = Label.new()
	round_val.text = str(pseudo_run_state.round_index)
	round_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(round_val, 28, Color(0.4, 0.8, 1.0), 6) # Light Blue
	round_box.add_child(round_val)

	# Gold Info
	var gold_box = VBoxContainer.new()
	hud_container.add_child(gold_box)
	var gold_title = Label.new()
	gold_title.text = "金币"
	gold_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(gold_title, 12, UI_MUTED_TEXT_COLOR, 3)
	gold_box.add_child(gold_title)
	var gold_val = Label.new()
	gold_val.text = str(pseudo_run_state.gold)
	gold_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(gold_val, 32, Color(1.0, 0.84, 0.0), 6) # Gold
	gold_box.add_child(gold_val)

	# Hearts Info
	var hearts_box = VBoxContainer.new()
	hud_container.add_child(hearts_box)
	var hearts_title = Label.new()
	hearts_title.text = "生命值"
	hearts_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(hearts_title, 12, UI_MUTED_TEXT_COLOR, 3)
	hearts_box.add_child(hearts_title)
	var hearts_val = Label.new()
	hearts_val.text = str(pseudo_run_state.hearts)
	hearts_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(hearts_val, 32, Color(1.0, 0.3, 0.3), 6) # Red
	hearts_box.add_child(hearts_val)

	# Trophies Info
	var trophies_box = VBoxContainer.new()
	hud_container.add_child(trophies_box)
	var trophies_title = Label.new()
	trophies_title.text = "奖杯"
	trophies_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(trophies_title, 12, UI_MUTED_TEXT_COLOR, 3)
	trophies_box.add_child(trophies_title)
	var trophies_val = Label.new()
	trophies_val.text = "%d / %d" % [pseudo_run_state.trophies, RunState.TARGET_TROPHIES]
	trophies_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(trophies_val, 28, Color(0.7, 0.5, 1.0), 6) # Purple
	trophies_box.add_child(trophies_val)

	var toolbar = HFlowContainer.new()
	toolbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toolbar.offset_left = section_margin
	toolbar.offset_top = 100
	toolbar.offset_right = -section_margin
	toolbar.offset_bottom = 100 + int(round(38.0 * compact_scale))
	toolbar.add_theme_constant_override("separation", 12)
	toolbar.alignment = FlowContainer.ALIGNMENT_CENTER
	menu_node.add_child(toolbar)


	var reroll_button = Button.new()
	reroll_button.text = "刷新商店 - %d 金" % RunState.REROLL_COST
	reroll_button.custom_minimum_size = Vector2(130, int(round(34.0 * compact_scale)))
	reroll_button.pressed.connect(_on_pseudo_reroll_pressed)
	_style_button(reroll_button, Color(0.65, 0.75, 0.95))
	toolbar.add_child(reroll_button)

	var rotate_button = Button.new()
	rotate_button.text = "旋转已选环境件"
	rotate_button.custom_minimum_size = Vector2(120, int(round(34.0 * compact_scale)))
	rotate_button.disabled = pseudo_pending_shop_entry_id == ""
	rotate_button.pressed.connect(_rotate_pending_pseudo_item)
	_style_button(rotate_button, Color(0.70, 0.82, 0.74))
	toolbar.add_child(rotate_button)

	var test_button = Button.new()
	test_button.text = "挑战随机敌人"
	test_button.custom_minimum_size = Vector2(130, int(round(34.0 * compact_scale)))
	test_button.pressed.connect(_start_pseudo_self_test)
	_style_button(test_button, Color(0.88, 0.72, 0.46))
	toolbar.add_child(test_button)

	var menu_button = Button.new()
	menu_button.text = "返回主菜单"
	menu_button.custom_minimum_size = Vector2(130, int(round(34.0 * compact_scale)))
	menu_button.pressed.connect(_show_menu)
	_style_button(menu_button, Color(0.78, 0.68, 0.68))
	toolbar.add_child(menu_button)

	var layout = HBoxContainer.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = section_margin
	layout.offset_top = 145
	layout.offset_right = -section_margin
	layout.offset_bottom = -section_margin
	layout.add_theme_constant_override("separation", panel_gap)
	menu_node.add_child(layout)

	var shop_panel = PanelContainer.new()
	shop_panel.custom_minimum_size = Vector2(shop_panel_width, 0)
	shop_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(shop_panel)

	var shop_scroll = ScrollContainer.new()
	shop_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_panel.add_child(shop_scroll)

	var shop_root = VBoxContainer.new()
	shop_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_root.add_theme_constant_override("separation", 12)
	shop_scroll.add_child(shop_root)

	var shop_title = Label.new()
	shop_title.text = "🛒 商店物品"
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title.custom_minimum_size = Vector2(0, 30)
	_style_label(shop_title, 22, UI_TEXT_COLOR, 5)
	shop_root.add_child(shop_title)

	for entry in pseudo_run_state.shop_entries:
		var item_id := str(entry.get("item_id", ""))
		var item_def := ItemCatalog.get_item(item_id)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		shop_root.add_child(row)

		var entry_button = Button.new()
		entry_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry_button.custom_minimum_size = Vector2(0, int(round(72.0 * compact_scale)))
		entry_button.text = _build_pseudo_shop_entry_text(entry, item_def)
		entry_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entry_button.disabled = bool(entry.get("sold", false))
		entry_button.pressed.connect(_on_pseudo_shop_entry_pressed.bind(str(entry.get("entry_id", ""))))
		entry_button.mouse_entered.connect(_set_pseudo_hover_item.bind(item_id))
		entry_button.mouse_exited.connect(_clear_pseudo_hover_item)
		
		var rarity := str(item_def.get("rarity", "common"))
		var accent := _get_rarity_color(rarity)
		_style_button(entry_button, accent)
		row.add_child(entry_button)

		var lock_button = Button.new()
		lock_button.custom_minimum_size = Vector2(50, int(round(72.0 * compact_scale)))
		lock_button.text = "🔒" if not pseudo_run_state.is_entry_locked(str(entry.get("entry_id", ""))) else "🔑"
		lock_button.disabled = bool(entry.get("sold", false))
		lock_button.pressed.connect(_on_pseudo_lock_toggled.bind(str(entry.get("entry_id", ""))))
		_style_button(lock_button, Color(0.7, 0.6, 0.4))
		row.add_child(lock_button)

	var board_panel = PanelContainer.new()
	board_panel.custom_minimum_size = Vector2(grid_full_width + 12, 0)
	board_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(board_panel)

	var board_root = VBoxContainer.new()
	board_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_root.add_theme_constant_override("separation", 8)
	board_root.alignment = BoxContainer.ALIGNMENT_CENTER
	board_panel.add_child(board_root)

	var board_title = Label.new()
	board_title.text = "🛡️ 战场网格"
	board_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_title.custom_minimum_size = Vector2(0, 24)
	_style_label(board_title, 22, UI_TEXT_COLOR, 5)
	board_root.add_child(board_title)

	var board_hint = Label.new()
	board_hint.text = "环境件：先在背包里选中，再点网格放置。主将装备：在背包里直接装备。点已放置地块可收回背包。"
	board_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board_hint.custom_minimum_size = Vector2(0, 30)
	_style_label(board_hint, 13, UI_MUTED_TEXT_COLOR, 3)
	board_root.add_child(board_hint)

	var grid = GridContainer.new()
	_pseudo_grid_container = grid
	grid.columns = board_columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", grid_h_gap)
	grid.add_theme_constant_override("v_separation", grid_v_gap)
	board_root.add_child(grid)

	for y in range(board_rows):
		for x in range(board_columns):
			var cell := Vector2i(x, y)
			var cell_button = Button.new()
			cell_button.custom_minimum_size = Vector2(cell_sz, cell_sz)
			cell_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var unlocked: bool = pseudo_run_state.player_board.is_cell_unlocked(cell)
			cell_button.text = _get_pseudo_board_cell_label(cell)
			cell_button.pressed.connect(_on_pseudo_board_cell_pressed.bind(cell))
			cell_button.gui_input.connect(func(event):
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
					var entry: Dictionary = pseudo_run_state.player_board.get_entry_at(cell)
					if not entry.is_empty():
						var inv_id: String = str(entry.get("inventory_id", ""))
						if pseudo_run_state.toggle_item_lock(inv_id):
							var locked: bool = pseudo_run_state.is_item_locked(inv_id)
							pseudo_build_status_text = "已%s融合锁。" % ("开启" if locked else "解除")
							_build_shop_build_ui()
			)
			cell_button.mouse_entered.connect(_on_pseudo_board_cell_hovered.bind(cell))
			cell_button.mouse_exited.connect(_clear_pseudo_hover_item)
			if unlocked:
				_style_grid_cell(cell_button, Color(0.44, 0.56, 0.70))
			else:
				cell_button.disabled = true
				_style_grid_cell(cell_button, Color(0.18, 0.19, 0.22))
			grid.add_child(cell_button)

	var side_panel = PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(side_panel_width, 0)
	side_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(side_panel)

	var side_scroll = ScrollContainer.new()
	side_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(side_scroll)

	var side_root = VBoxContainer.new()
	side_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_root.add_theme_constant_override("separation", 12)
	side_scroll.add_child(side_root)

	var roster_title = Label.new()
	roster_title.text = "👥 出战阵容 (%d/3)" % pseudo_run_state.roster.size()
	roster_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roster_title.custom_minimum_size = Vector2(0, 30)
	_style_label(roster_title, 22, UI_TEXT_COLOR, 5)
	side_root.add_child(roster_title)

	var roster_container = VBoxContainer.new()
	roster_container.add_theme_constant_override("separation", 6)
	side_root.add_child(roster_container)

	for i in range(pseudo_run_state.roster.size()):
		var hero_entry = pseudo_run_state.roster[i]
		var hero_id = str(hero_entry.get("hero_id", ""))
		
		# Create draggable roster slot
		var hero_btn = Button.new()
		hero_btn.set_script(load("res://scripts/ui/roster_slot.gd"))
		hero_btn.roster_index = i
		hero_btn.game_manager = self
		
		hero_btn.text = "%d. %s" % [i + 1, _get_localized_fighter_name(hero_id)]
		hero_btn.custom_minimum_size = Vector2(0, 42)
		hero_btn.tooltip_text = "拖动以调整出场顺序"
		
		var is_selected = (i == selected_roster_index)
		var base_color = Color(0.35, 0.55, 0.75) if is_selected else Color(0.25, 0.25, 0.3)
		_style_button(hero_btn, base_color)
		hero_btn.pressed.connect(func(): selected_roster_index = i; _build_shop_build_ui())
		roster_container.add_child(hero_btn)

	var equip_title = Label.new()
	equip_title.text = "⚔️ 主将装备 (Max 3)"
	equip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equip_title.custom_minimum_size = Vector2(0, 30)
	_style_label(equip_title, 18, UI_TEXT_COLOR, 4)
	side_root.add_child(equip_title)

	var current_hero = pseudo_run_state.roster[selected_roster_index] if selected_roster_index < pseudo_run_state.roster.size() else {}
	var equipped_items: Array = current_hero.get("equipped_items", [])
	
	_pseudo_equipment_buttons.clear() # Clear before refilling

	if equipped_items.is_empty():
		var empty_equip = Label.new()
		empty_equip.text = "暂无已装备道具"
		empty_equip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_equip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(empty_equip, 14, UI_MUTED_TEXT_COLOR, 3)
		side_root.add_child(empty_equip)
	else:
		for equipped_entry in equipped_items:
			var equipped_item_id := str(equipped_entry.get("item_id", ""))
			var equipped_def := ItemCatalog.get_item(equipped_item_id)
			var equipped_button = Button.new()
			equipped_button.custom_minimum_size = Vector2(0, int(round(50.0 * compact_scale)))
			equipped_button.text = _build_pseudo_inventory_item_text(equipped_entry, equipped_def, true)
			equipped_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var inv_id := str(equipped_entry.get("inventory_id", ""))
			
			_pseudo_equipment_buttons[inv_id] = equipped_button # Fill the map
			
			equipped_button.pressed.connect(_on_pseudo_equipped_item_pressed.bind(inv_id))
			equipped_button.gui_input.connect(func(event):
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
					if pseudo_run_state.toggle_item_lock(inv_id):
						var locked: bool = pseudo_run_state.is_item_locked(inv_id)
						pseudo_build_status_text = "已%s融合锁。" % ("开启" if locked else "解除")
						_build_shop_build_ui()
			)
			equipped_button.mouse_entered.connect(_set_pseudo_hover_item.bind(equipped_item_id, inv_id))
			equipped_button.mouse_exited.connect(_clear_pseudo_hover_item)
			var rarity := str(equipped_def.get("rarity", "common"))
			_style_button(equipped_button, _get_rarity_color(rarity))
			if pseudo_run_state.is_item_locked(inv_id):
				equipped_button.text += " (🔒)"
			side_root.add_child(equipped_button)

	var backpack_title = Label.new()
	backpack_title.text = "🎒 背包库存"
	backpack_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	backpack_title.custom_minimum_size = Vector2(0, 30)
	_style_label(backpack_title, 20, UI_TEXT_COLOR, 5)
	side_root.add_child(backpack_title)

	if pseudo_run_state.backpack_items.is_empty():
		var empty_backpack = Label.new()
		empty_backpack.text = "背包为空"
		empty_backpack.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(empty_backpack, 12, UI_MUTED_TEXT_COLOR, 3)
		side_root.add_child(empty_backpack)
	else:
		for backpack_entry in pseudo_run_state.backpack_items:
			var backpack_item_id := str(backpack_entry.get("item_id", ""))
			var backpack_def := ItemCatalog.get_item(backpack_item_id)
			var row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			side_root.add_child(row)
			
			var backpack_button = Button.new()
			backpack_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			backpack_button.custom_minimum_size = Vector2(0, int(round(44.0 * compact_scale)))
			backpack_button.text = _build_pseudo_inventory_item_text(backpack_entry, backpack_def, false)
			backpack_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var inv_id := str(backpack_entry.get("inventory_id", ""))
			backpack_button.pressed.connect(_on_pseudo_backpack_item_pressed.bind(inv_id))
			backpack_button.gui_input.connect(func(event):
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
					if pseudo_run_state.toggle_item_lock(inv_id):
						var locked: bool = pseudo_run_state.is_item_locked(inv_id)
						pseudo_build_status_text = "已%s融合锁。" % ("开启" if locked else "解除")
						_build_shop_build_ui()
			)
			backpack_button.mouse_entered.connect(_set_pseudo_hover_item.bind(backpack_item_id, inv_id))
			backpack_button.mouse_exited.connect(_clear_pseudo_hover_item)
			
			var is_selected := inv_id == pseudo_pending_shop_entry_id
			var rarity := str(backpack_def.get("rarity", "common"))
			var accent_base := _get_rarity_color(rarity)
			var accent := accent_base.lightened(0.3) if is_selected else accent_base
			_style_button(backpack_button, accent)
			if pseudo_run_state.is_item_locked(inv_id):
				backpack_button.text += " (已锁)"
			row.add_child(backpack_button)
			
			var sell_button = Button.new()
			sell_button.custom_minimum_size = Vector2(48, int(round(44.0 * compact_scale)))
			sell_button.text = "卖"
			sell_button.pressed.connect(_on_pseudo_sell_pressed.bind(str(backpack_entry.get("inventory_id", ""))))
			_style_button(sell_button, Color(0.75, 0.45, 0.45))
			row.add_child(sell_button)

	_create_pseudo_hover_tooltip()
	
	_pseudo_placement_preview_node = Node2D.new()
	_pseudo_placement_preview_node.z_index = 40
	menu_node.add_child(_pseudo_placement_preview_node)
	_update_pseudo_placement_preview()

func _get_rarity_color(rarity: String) -> Color:
	match rarity:
		"common": return Color(0.7, 0.7, 0.7)
		"rare": return Color(0.2, 0.6, 1.0)
		"epic": return Color(0.7, 0.3, 1.0)
		"legendary": return Color(1.0, 0.6, 0.2)
		"mythic": return Color(1.0, 0.2, 0.2)
		_: return Color(0.5, 0.5, 0.5)

func _get_rarity_name(rarity: String) -> String:
	match rarity:
		"common": return "基础" if current_language == "zh" else "Common"
		"rare": return "稀有" if current_language == "zh" else "Rare"
		"epic": return "史诗" if current_language == "zh" else "Epic"
		"legendary": return "传说" if current_language == "zh" else "Legendary"
		"mythic": return "神话" if current_language == "zh" else "Mythic"
		_: return "未知" if current_language == "zh" else "Unknown"

func _build_pseudo_shop_entry_text(entry: Dictionary, item_def: Dictionary) -> String:
	if bool(entry.get("sold", false)):
		return "已售出"
	if item_def.is_empty():
		return "未知道具"
	var category := str(item_def.get("category", ""))
	var rarity := str(item_def.get("rarity", "common"))
	var rarity_name := _get_rarity_name(rarity)
	var name := str(item_def.get("name", "道具"))
	var cost := int(item_def.get("cost", 0))
	var shape := str(item_def.get("shape", ""))
	
	if category == "hero_mod":
		return "%d金 | %s (%s)" % [cost, name, rarity_name]
	else:
		return "%d金 | %s [%s] (%s)" % [cost, name, shape, rarity_name]

func _build_pseudo_inventory_item_text(entry: Dictionary, item_def: Dictionary, equipped: bool) -> String:
	if item_def.is_empty():
		return "未知道具"
	var prefix := "已装备" if equipped else "背包"
	var category := str(item_def.get("category", ""))
	var rarity := str(item_def.get("rarity", "common"))
	var rarity_name := _get_rarity_name(rarity)
	var suffix := "点击卸下" if equipped else ("点击装备" if category == "hero_mod" else "点击选中")
	if category == "hero_mod":
		return "%s [%s]\n%s\n%s" % [
			prefix,
			rarity_name,
			str(item_def.get("name", "道具")),
			suffix,
		]
	else:
		return "%s [%s] | %s\n%s\n%s" % [
			prefix,
			rarity_name,
			str(item_def.get("shape", "?")),
			str(item_def.get("name", "道具")),
			suffix,
		]

func _clear_pseudo_placement_preview() -> void:
	if _pseudo_placement_preview_node != null and is_instance_valid(_pseudo_placement_preview_node):
		for child in _pseudo_placement_preview_node.get_children():
			child.queue_free()

func _draw_fusion_lines() -> void:
	# Clear old lines
	if menu_node == null or not is_instance_valid(menu_node):
		return
		
	for child in menu_node.get_children():
		if child.name.begins_with("fusion_line_"):
			child.queue_free()
			
	if (state != State.SHOP_BUILD and state != State.DEBUG_BUILD) or _pseudo_grid_container == null:
		return
		
	var opportunities = pseudo_run_state.get_all_fusion_opportunities()
	var cell_size: float = _pseudo_grid_cell_size
	var board_origin_node: Control = _pseudo_grid_container.get_child(0) as Control
	if board_origin_node == null: return
	var top_left: Vector2 = board_origin_node.global_position

	for i in range(opportunities.size()):
		var opt = opportunities[i]
		var line = Line2D.new()
		line.name = "fusion_line_%d" % i
		line.width = 4.0
		line.default_color = Color(1.0, 0.84, 0.0, 0.6) # Gold
		
		if opt.type == "board":
			var start_p = top_left + Vector2(opt.left_pos) * (cell_size + 1.0) + Vector2(cell_size/2.0, cell_size/2.0)
			var end_p = top_left + Vector2(opt.right_pos) * (cell_size + 1.0) + Vector2(cell_size/2.0, cell_size/2.0)
			line.add_point(start_p)
			line.add_point(end_p)
		elif opt.type == "roster":
			# Only draw if the opportunity belongs to the currently selected hero
			if opt.hero_idx == selected_roster_index:
				var btn_a = _pseudo_equipment_buttons.get(opt.inv_a)
				var btn_b = _pseudo_equipment_buttons.get(opt.inv_b)
				if btn_a and btn_b and is_instance_valid(btn_a) and is_instance_valid(btn_b):
					# Connect center of buttons
					line.add_point(btn_a.global_position + btn_a.size / 2.0)
					line.add_point(btn_b.global_position + btn_b.size / 2.0)
		
		if line.get_point_count() >= 2:
			line.z_index = 45
			menu_node.add_child(line)

func _get_pseudo_tooltip_text() -> String:
	if pseudo_hover_item_id == "":
		return ""
	var item_def := ItemCatalog.get_item(pseudo_hover_item_id)
	if item_def.is_empty():
		return "该道具说明暂时缺失。"
	var category := str(item_def.get("category", ""))
	var rarity := str(item_def.get("rarity", "common"))
	var rarity_name := _get_rarity_name(rarity)
	
	var body_text := ""
	if category == "hero_mod":
		body_text = "[%s] %s\n%s\n价格：%d\n\n效果：%s\n\n设计意图：%s" % [
			rarity_name,
			str(item_def.get("name", "道具")),
			_get_pseudo_item_category_text(category),
			int(item_def.get("cost", 0)),
			str(item_def.get("combat_text", "暂无局内效果说明。")),
			str(item_def.get("design_intent", "暂无设计意图说明。")),
		]
	else:
		body_text = "[%s] %s\n%s\n形状：%s   价格：%d\n\n效果：%s\n\n设计意图：%s" % [
			rarity_name,
			str(item_def.get("name", "道具")),
			_get_pseudo_item_category_text(category),
			str(item_def.get("shape", "?")),
			int(item_def.get("cost", 0)),
			str(item_def.get("combat_text", "暂无局内效果说明。")),
			str(item_def.get("design_intent", "暂无设计意图说明。")),
		]
		
	# Check for potential fusion recipes with the hovered item
	if pseudo_hover_item_id != "":
		var potential_partners: Array[String] = []
		
		# 1. Shop items (unsold)
		for shop_entry in pseudo_run_state.shop_entries:
			if not bool(shop_entry.get("sold", false)):
				var sid = str(shop_entry.get("item_id", ""))
				# If we're hovering a shop item, don't count itself as a partner unless there's another one
				if pseudo_hover_inventory_id == "" and sid == pseudo_hover_item_id:
					# This is tricky since shop entries don't have inventory_ids yet. 
					# Let's just collect all IDs and we'll handle self-fusion correctly.
					pass
				potential_partners.append(sid)
				
		# 2. Backpack items
		for bp_entry in pseudo_run_state.backpack_items:
			if str(bp_entry.get("inventory_id", "")) != pseudo_hover_inventory_id:
				potential_partners.append(str(bp_entry.get("item_id", "")))
				
		# 3. Board items
		for board_entry in pseudo_run_state.player_board.placed_items:
			if str(board_entry.get("inventory_id", "")) != pseudo_hover_inventory_id:
				potential_partners.append(str(board_entry.get("item_id", "")))
				
		# 4. Roster items
		for hero in pseudo_run_state.roster:
			var equipped = hero.get("equipped_items", [])
			for eq in equipped:
				if str(eq.get("inventory_id", "")) != pseudo_hover_inventory_id:
					potential_partners.append(str(eq.get("item_id", "")))

		# Deduplicate and check recipes
		var found_recipes := {} # partner_id -> output_id
		for partner_id in potential_partners:
			if partner_id == "": continue
			var ids = [pseudo_hover_item_id, partner_id]
			ids.sort()
			var recipe_key = "%s+%s" % [ids[0], ids[1]]
			var output_id = pseudo_run_state.player_board.FUSION_RECIPES.get(recipe_key, "")
			if output_id != "":
				found_recipes[partner_id] = output_id
				
		if not found_recipes.is_empty():
			body_text += "\n\n✨ [融合配方]"
			for partner_id in found_recipes:
				var partner_def = ItemCatalog.get_item(partner_id)
				var output_def = ItemCatalog.get_item(found_recipes[partner_id])
				body_text += "\n可与 [%s] 融合 ➔ %s" % [
					str(partner_def.get("name", "素材")),
					str(output_def.get("name", "新道具"))
				]

	return body_text

func _get_item_id_from_inventory(inv_id: String) -> String:
	# Search board
	for entry in pseudo_run_state.player_board.placed_items:
		if str(entry.get("inventory_id", "")) == inv_id:
			return str(entry.get("item_id", ""))
	# Search backpack
	for entry in pseudo_run_state.backpack_items:
		if str(entry.get("inventory_id", "")) == inv_id:
			return str(entry.get("item_id", ""))
	# Search roster
	for hero in pseudo_run_state.roster:
		var equipped = hero.get("equipped_items", [])
		for eq in equipped:
			if str(eq.get("inventory_id", "")) == inv_id:
				return str(eq.get("item_id", ""))
	return ""

func _get_pseudo_item_category_text(category: String) -> String:
	match category:
		"hero_mod":
			return "类型：主将装备，作用在球身上"
		"arena_fixture":
			return "类型：环境建筑，放在地图半场上"
		"consumable":
			return "类型：消耗品，通常是一次性使用"
		"expansion":
			return "类型：扩容件，用来解锁更多摆放空间"
		"floor_tile":
			return "类型：地板类道具，铺在地图地板上"
		_:
			return "类型：未分类道具"

func _set_pseudo_hover_item(item_id: String, inventory_id: String = "") -> void:
	pseudo_hover_item_id = item_id
	pseudo_hover_inventory_id = inventory_id
	_refresh_pseudo_tooltip_label()

func _update_pseudo_placement_preview() -> void:
	if _pseudo_placement_preview_node == null or not is_instance_valid(_pseudo_placement_preview_node):
		return
	
	for child in _pseudo_placement_preview_node.get_children():
		child.queue_free()
	
	if pseudo_pending_shop_entry_id == "" or pseudo_hovered_board_cell == Vector2i(-1, -1):
		return
		
	var entry: Dictionary = pseudo_run_state.get_backpack_item(pseudo_pending_shop_entry_id)
	if entry.is_empty():
		return
	var item_id: String = str(entry.get("item_id", ""))
	var item_def: Dictionary = ItemCatalog.get_item(item_id)
	var category := str(item_def.get("category", ""))
	if item_def.is_empty() or (category != "arena_fixture" and category != "floor_tile"):
		return
		
	var shape_cells: Array = item_def.get("shape_cells", [[0, 0]]) as Array
	var rotated_cells: Array = BoardState.get_rotated_shape_cells(shape_cells, pseudo_pending_rotation) as Array
	
	# Calculate global positions for these cells
	var preview_cells: Array[Vector2] = []
	var board_origin_node: Control = _pseudo_grid_container.get_child(0) as Control
	if board_origin_node == null: return
	
	var cell_size: float = _pseudo_grid_cell_size
	var top_left: Vector2 = board_origin_node.global_position
	
	for cell_offset in rotated_cells:
		var offset_vec: Vector2i = Vector2i(int(cell_offset[0]), int(cell_offset[1]))
		var board_cell: Vector2i = pseudo_hovered_board_cell + offset_vec
		# Visual center of the cell in the shop UI
		var cell_pos: Vector2 = top_left + Vector2(float(board_cell.x) * (cell_size + 1.0), float(board_cell.y) * (cell_size + 1.0)) + Vector2(cell_size/2.0, cell_size/2.0)
		preview_cells.append(cell_pos)
		
	# Draw the unified shape using the existing logic
	var can_place: bool = pseudo_run_state.player_board.can_place_item(item_id, pseudo_hovered_board_cell, pseudo_pending_rotation)
	var tint: Color = Color(0.42, 0.72, 0.92, 0.6) if can_place else Color(0.92, 0.32, 0.32, 0.6)
	var glow: Color = Color(0.62, 0.82, 1.0, 0.8) if can_place else Color(1.0, 0.52, 0.52, 0.8)
	
	_build_composite_visual_from_cells(_pseudo_placement_preview_node, preview_cells, cell_size, tint, glow, item_id)

func _clear_pseudo_hover_item() -> void:
	pseudo_hover_item_id = ""
	pseudo_hover_inventory_id = ""
	pseudo_hovered_board_cell = Vector2i(-1, -1)
	_update_pseudo_placement_preview()
	_draw_fusion_lines()
	_refresh_pseudo_tooltip_label()

func _clear_debug_hover_item() -> void:
	pseudo_hover_item_id = ""
	pseudo_hover_inventory_id = ""
	_refresh_pseudo_tooltip_label()

func _on_debug_board_cell_hovered(board: BoardState, cell: Vector2i) -> void:
	if not board.is_cell_unlocked(cell):
		_clear_debug_hover_item()
		return
	var entry: Dictionary = board.get_entry_at(cell)
	if entry.is_empty():
		_clear_debug_hover_item()
		return
	_set_pseudo_hover_item(str(entry.get("item_id", "")), str(entry.get("inventory_id", "")))

func _on_pseudo_board_cell_hovered(cell: Vector2i) -> void:
	pseudo_hovered_board_cell = cell
	_update_pseudo_placement_preview()
	_draw_fusion_lines()
	if not pseudo_run_state.player_board.is_cell_unlocked(cell):
		pseudo_hover_item_id = ""
		_refresh_pseudo_tooltip_label()
		return
	var entry: Dictionary = pseudo_run_state.player_board.get_entry_at(cell)
	if entry.is_empty():
		pseudo_hover_item_id = ""
		pseudo_hover_inventory_id = ""
		_refresh_pseudo_tooltip_label()
		return
	pseudo_hover_item_id = str(entry.get("item_id", ""))
	pseudo_hover_inventory_id = str(entry.get("inventory_id", ""))
	_refresh_pseudo_tooltip_label()

func _refresh_pseudo_tooltip_label() -> void:
	if pseudo_tooltip_body_label == null or not is_instance_valid(pseudo_tooltip_body_label) or pseudo_tooltip_panel == null or not is_instance_valid(pseudo_tooltip_panel):
		return
	var text := _get_pseudo_tooltip_text()
	pseudo_tooltip_body_label.text = text
	pseudo_tooltip_panel.visible = text != ""
	if text != "":
		_position_pseudo_hover_tooltip()

func _create_pseudo_hover_tooltip() -> void:
	pseudo_tooltip_panel = PanelContainer.new()
	pseudo_tooltip_panel.visible = false
	pseudo_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pseudo_tooltip_panel.z_index = 50
	pseudo_tooltip_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR.darkened(0.06), UI_PANEL_BORDER.lightened(0.08)))
	menu_node.add_child(pseudo_tooltip_panel)

	pseudo_tooltip_body_label = Label.new()
	pseudo_tooltip_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pseudo_tooltip_body_label.custom_minimum_size = Vector2(240, 0)
	_style_label(pseudo_tooltip_body_label, 14, UI_TEXT_COLOR, 3)
	pseudo_tooltip_panel.add_child(pseudo_tooltip_body_label)

func _position_pseudo_hover_tooltip() -> void:
	if pseudo_tooltip_panel == null or not is_instance_valid(pseudo_tooltip_panel):
		return
	var mouse_pos := get_viewport().get_mouse_position()
	var viewport_size := get_viewport_rect().size
	var tooltip_size := pseudo_tooltip_panel.get_combined_minimum_size() + Vector2(20, 20)
	pseudo_tooltip_panel.size = tooltip_size
	var desired_pos := mouse_pos + Vector2(18, 18)
	desired_pos.x = minf(desired_pos.x, viewport_size.x - tooltip_size.x - 12.0)
	desired_pos.y = minf(desired_pos.y, viewport_size.y - tooltip_size.y - 12.0)
	pseudo_tooltip_panel.position = desired_pos

func _get_pseudo_build_status_label() -> String:
	if pseudo_pending_shop_entry_id != "":
		var entry: Dictionary = pseudo_run_state.get_backpack_item(pseudo_pending_shop_entry_id)
		var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
		if not item_def.is_empty():
			return "已选中：%s  |  当前旋转：%d  |  环境件点击地块放置，按 Q/E 或 R 旋转，按 Esc 取消选中" % [
				str(item_def.get("name", "道具")),
				pseudo_pending_rotation,
			]
	if pseudo_build_status_text != "":
		return pseudo_build_status_text
	return "先买道具放进背包。环境件从背包选中后放进半场；主将装备在背包里直接装备。"

func _show_shop_build_phase() -> void:
	state = State.SHOP_BUILD
	match_active = false
	pseudo_in_self_test = false
	result_label.text = ""
	restart_label.text = ""
	restart_label.visible = false
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.visible = false
	left_stats.text = ""
	right_stats.text = ""
	_build_shop_build_ui()

func _reset_debug_mode() -> void:
	debug_player_state = RunState.new()
	debug_enemy_state = RunState.new()
	debug_item_catalog = ItemCatalog.get_all_items()
	debug_selected_side = 0
	debug_catalog_filter = "all"
	debug_pending_inventory_id = ""
	debug_pending_rotation = 0
	debug_build_status_text = ""
	debug_in_match = false
	_ensure_debug_side_initialized(0)
	_ensure_debug_side_initialized(1)
	if not _load_debug_mode_cache():
		debug_player_state.roster[0]["hero_id"] = "Justice"
		debug_enemy_state.roster[0]["hero_id"] = "Justice"
		_save_debug_mode_cache()

func _get_debug_mode_cache_path() -> String:
	return DEBUG_MODE_CACHE_PATH

func _save_debug_mode_cache() -> void:
	var path := _get_debug_mode_cache_path()
	var payload := {
		"player": debug_player_state.to_dict(),
		"enemy": debug_enemy_state.to_dict(),
		"selected_side": debug_selected_side,
		"catalog_filter": debug_catalog_filter,
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "  "))
		file.close()

func _load_debug_mode_cache() -> bool:
	var path := _get_debug_mode_cache_path()
	var json_text := ""
	if FileAccess.file_exists(path):
		json_text = FileAccess.get_file_as_string(path)
	elif FileAccess.file_exists(DEBUG_MODE_CACHE_INTERNAL_PATH):
		json_text = FileAccess.get_file_as_string(DEBUG_MODE_CACHE_INTERNAL_PATH)
	else:
		var legacy_path := OS.get_executable_path().get_base_dir().path_join("debug_mode_cache.json")
		if FileAccess.file_exists(legacy_path):
			json_text = FileAccess.get_file_as_string(legacy_path)
	if json_text == "":
		return false
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var player_data = parsed.get("player", {})
	if typeof(player_data) == TYPE_DICTIONARY:
		debug_player_state = RunState.from_dict(player_data)
	var enemy_data = parsed.get("enemy", {})
	if typeof(enemy_data) == TYPE_DICTIONARY:
		debug_enemy_state = RunState.from_dict(enemy_data)
	debug_selected_side = clampi(int(parsed.get("selected_side", 0)), 0, 1)
	debug_catalog_filter = str(parsed.get("catalog_filter", "all"))
	_ensure_debug_side_initialized(0)
	_ensure_debug_side_initialized(1)
	return true

func _get_debug_catalog_filter_label(filter_id: String) -> String:
	match filter_id:
		"hero_mod":
			return "主将装备"
		"arena_fixture":
			return "建筑"
		"floor_tile":
			return "地块"
		_:
			return "全部"

func _get_debug_filtered_catalog() -> Array[Dictionary]:
	var filtered: Array[Dictionary] = []
	for item_def in debug_item_catalog:
		var category := str(item_def.get("category", ""))
		if category == "hero_ball":
			continue
		if debug_catalog_filter != "all" and category != debug_catalog_filter:
			continue
		filtered.append(item_def)
	return filtered

func _ensure_debug_side_initialized(side: int) -> void:
	var state_ref := _get_debug_state(side)
	if state_ref.roster.is_empty():
		state_ref.add_hero_to_roster("Justice")

func _get_debug_state(side: int) -> RunState:
	return debug_player_state if side == 0 else debug_enemy_state

func _get_debug_side_name(side: int) -> String:
	return "左方" if side == 0 else "右方"

func _get_debug_hero_id(side: int) -> String:
	var state_ref := _get_debug_state(side)
	if state_ref.roster.is_empty():
		return ""
	return str(state_ref.roster[0].get("hero_id", ""))

func _set_debug_hero(side: int, hero_id: String) -> void:
	var state_ref := _get_debug_state(side)
	_ensure_debug_side_initialized(side)
	state_ref.roster[0]["hero_id"] = hero_id
	_save_debug_mode_cache()

func _clear_debug_side(side: int) -> void:
	var state_ref := _get_debug_state(side)
	var current_hero := _get_debug_hero_id(side)
	state_ref.player_board = BoardState.new()
	state_ref.backpack_items.clear()
	state_ref.shop_entries.clear()
	state_ref.locked_shop_entry_ids.clear()
	state_ref.pending_fusions.clear()
	state_ref.roster.clear()
	state_ref.next_inventory_id = 1
	state_ref.add_hero_to_roster(current_hero if current_hero != "" else "Justice")
	_save_debug_mode_cache()

func _show_debug_build_phase() -> void:
	if debug_item_catalog.is_empty():
		_reset_debug_mode()
	_ensure_debug_side_initialized(0)
	_ensure_debug_side_initialized(1)
	state = State.DEBUG_BUILD
	match_active = false
	pseudo_in_self_test = false
	debug_in_match = false
	result_label.text = ""
	restart_label.text = ""
	restart_label.visible = false
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.visible = false
	left_stats.text = ""
	right_stats.text = ""
	_build_debug_build_ui()

func _get_debug_build_status_label() -> String:
	if debug_pending_inventory_id != "":
		var state_ref := _get_debug_state(debug_selected_side)
		var entry: Dictionary = state_ref.get_backpack_item(debug_pending_inventory_id)
		var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
		if not item_def.is_empty():
			return "%s已选中：%s | 当前旋转：%d | 按 Q/E 或 R 旋转，按 Esc 取消" % [
				_get_debug_side_name(debug_selected_side),
				str(item_def.get("name", "道具")),
				debug_pending_rotation
			]
	if debug_build_status_text != "":
		return debug_build_status_text
	return "从左侧物品库把任意道具加入当前侧；英雄模组直接装备，建筑/地块先放入背包再点击网格摆放。"

func _capture_debug_scroll_state() -> void:
	if state != State.DEBUG_BUILD or menu_node == null or not is_instance_valid(menu_node):
		return
	var scrolls: Array = []
	for child in menu_node.find_children("*", "ScrollContainer", true, false):
		scrolls.append(child)
	if scrolls.size() >= 1:
		var library_scroll: ScrollContainer = scrolls[0]
		debug_library_scroll_value = library_scroll.scroll_vertical
	if scrolls.size() >= 2:
		var side_scroll: ScrollContainer = scrolls[1]
		debug_side_scroll_value = side_scroll.scroll_vertical

func _restore_debug_scroll_state(library_scroll: ScrollContainer, side_scroll: ScrollContainer) -> void:
	if is_instance_valid(library_scroll):
		library_scroll.set_deferred("scroll_vertical", debug_library_scroll_value)
	if is_instance_valid(side_scroll):
		side_scroll.set_deferred("scroll_vertical", debug_side_scroll_value)

func _sync_debug_pseudo_build_state() -> void:
	pseudo_run_state = _get_debug_state(debug_selected_side)
	pseudo_pending_shop_entry_id = debug_pending_inventory_id
	pseudo_pending_rotation = debug_pending_rotation

func _build_debug_build_ui() -> void:
	_capture_debug_scroll_state()
	_free_menu()
	menu_node = Control.new()
	menu_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)

	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UI_BG_COLOR
	menu_node.add_child(bg)

	_add_language_toggle_button(menu_node)
	_add_window_mode_button(menu_node)

	_sync_debug_pseudo_build_state()
	var active_state := pseudo_run_state
	var inactive_state := _get_debug_state(1 - debug_selected_side)
	if pseudo_tooltip_panel == null or not is_instance_valid(pseudo_tooltip_panel):
		_create_pseudo_hover_tooltip()
	var board_columns := active_state.player_board.width
	var board_rows := active_state.player_board.height
	var viewport_size := get_viewport_rect().size
	var panel_gap := 12
	var section_margin := 14
	var library_panel_width := int(clampf(viewport_size.x * 0.15, 180.0, 220.0))
	var side_panel_width := int(clampf(viewport_size.x * 0.19, 220.0, 290.0))
	var board_available_width := viewport_size.x - section_margin * 2 - library_panel_width - side_panel_width - panel_gap * 2 - 20
	var board_available_height := viewport_size.y - 230
	var cell_sz := int(clampf(minf(float(board_available_width) / float(board_columns), float(board_available_height) / float(board_rows)), 14.0, 32.0))
	var grid_full_width := cell_sz * board_columns

	var title = Label.new()
	title.text = "调试模式"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = section_margin
	title.offset_top = 4
	title.offset_right = -section_margin
	title.offset_bottom = 40
	_style_label(title, 26, UI_TEXT_COLOR, 5)
	menu_node.add_child(title)

	var sub = Label.new()
	sub.text = "单局测试：双方各 1 个主将，可任意配置 3 件装备与半场建筑。"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_left = section_margin
	sub.offset_top = 40
	sub.offset_right = -section_margin
	sub.offset_bottom = 72
	_style_label(sub, 16, UI_MUTED_TEXT_COLOR, 3)
	menu_node.add_child(sub)

	var toolbar = HFlowContainer.new()
	toolbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toolbar.offset_left = section_margin
	toolbar.offset_top = 84
	toolbar.offset_right = -section_margin
	toolbar.offset_bottom = 124
	toolbar.add_theme_constant_override("separation", 10)
	toolbar.alignment = FlowContainer.ALIGNMENT_CENTER
	menu_node.add_child(toolbar)

	var left_button = Button.new()
	left_button.text = "编辑左方"
	left_button.custom_minimum_size = Vector2(120, 34)
	_style_button(left_button, Color(0.42, 0.72, 0.92) if debug_selected_side == 0 else Color(0.28, 0.33, 0.42))
	left_button.pressed.connect(func() -> void:
		debug_selected_side = 0
		debug_pending_inventory_id = ""
		debug_pending_rotation = 0
		_save_debug_mode_cache()
		_build_debug_build_ui()
	)
	toolbar.add_child(left_button)

	var right_button = Button.new()
	right_button.text = "编辑右方"
	right_button.custom_minimum_size = Vector2(120, 34)
	_style_button(right_button, Color(0.92, 0.52, 0.52) if debug_selected_side == 1 else Color(0.42, 0.28, 0.30))
	right_button.pressed.connect(func() -> void:
		debug_selected_side = 1
		debug_pending_inventory_id = ""
		debug_pending_rotation = 0
		_save_debug_mode_cache()
		_build_debug_build_ui()
	)
	toolbar.add_child(right_button)

	var rotate_button = Button.new()
	rotate_button.text = "旋转已选环境件"
	rotate_button.custom_minimum_size = Vector2(140, 34)
	rotate_button.disabled = debug_pending_inventory_id == ""
	rotate_button.pressed.connect(func() -> void:
		debug_pending_rotation = posmod(debug_pending_rotation + 1, 4)
		_build_debug_build_ui()
	)
	_style_button(rotate_button, Color(0.70, 0.82, 0.74))
	toolbar.add_child(rotate_button)

	var clear_button = Button.new()
	clear_button.text = "清空当前侧"
	clear_button.custom_minimum_size = Vector2(120, 34)
	clear_button.pressed.connect(func() -> void:
		_clear_debug_side(debug_selected_side)
		debug_pending_inventory_id = ""
		debug_pending_rotation = 0
		debug_build_status_text = "已清空%s配置。" % _get_debug_side_name(debug_selected_side)
		_build_debug_build_ui()
	)
	_style_button(clear_button, Color(0.78, 0.60, 0.44))
	toolbar.add_child(clear_button)

	var start_button = Button.new()
	start_button.text = "开始调试对局"
	start_button.custom_minimum_size = Vector2(150, 34)
	start_button.pressed.connect(_start_debug_match)
	_style_button(start_button, Color(0.86, 0.72, 0.42))
	toolbar.add_child(start_button)

	var back_button = Button.new()
	back_button.text = "返回主菜单"
	back_button.custom_minimum_size = Vector2(120, 34)
	back_button.pressed.connect(_show_menu)
	_style_button(back_button, Color(0.78, 0.68, 0.68))
	toolbar.add_child(back_button)

	var status_label = Label.new()
	status_label.text = _get_debug_build_status_label()
	status_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	status_label.offset_left = section_margin
	status_label.offset_top = 126
	status_label.offset_right = -section_margin
	status_label.offset_bottom = 158
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(status_label, 14, UI_MUTED_TEXT_COLOR, 3)
	menu_node.add_child(status_label)

	var layout = HBoxContainer.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = section_margin
	layout.offset_top = 164
	layout.offset_right = -section_margin
	layout.offset_bottom = -section_margin
	layout.add_theme_constant_override("separation", panel_gap)
	menu_node.add_child(layout)

	var library_panel = PanelContainer.new()
	library_panel.custom_minimum_size = Vector2(library_panel_width, 0)
	library_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	library_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	library_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(library_panel)

	var library_scroll = ScrollContainer.new()
	library_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	library_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	library_panel.add_child(library_scroll)

	var library_root = VBoxContainer.new()
	library_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	library_root.add_theme_constant_override("separation", 8)
	library_scroll.add_child(library_root)

	var library_title = Label.new()
	library_title.text = "物品库"
	library_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(library_title, 20, UI_TEXT_COLOR, 4)
	library_root.add_child(library_title)

	var filter_row = HFlowContainer.new()
	filter_row.alignment = FlowContainer.ALIGNMENT_CENTER
	filter_row.add_theme_constant_override("separation", 6)
	library_root.add_child(filter_row)

	for filter_id in ["all", "hero_mod", "arena_fixture", "floor_tile"]:
		var filter_button = Button.new()
		filter_button.text = _get_debug_catalog_filter_label(filter_id)
		filter_button.custom_minimum_size = Vector2(0, 28)
		_style_button(filter_button, Color(0.62, 0.74, 0.92) if debug_catalog_filter == filter_id else Color(0.26, 0.30, 0.36))
		filter_button.pressed.connect(func() -> void:
			debug_catalog_filter = filter_id
			_save_debug_mode_cache()
			_build_debug_build_ui()
		)
		filter_row.add_child(filter_button)

	for item_def in _get_debug_filtered_catalog():
		var item_id := str(item_def.get("id", ""))
		if item_id == "":
			continue
		var item_button = Button.new()
		item_button.custom_minimum_size = Vector2(0, 34)
		item_button.text = str(item_def.get("name", item_id))
		item_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item_button.pressed.connect(_on_debug_catalog_item_pressed.bind(item_id))
		item_button.mouse_entered.connect(_set_pseudo_hover_item.bind(item_id))
		item_button.mouse_exited.connect(_clear_debug_hover_item)
		_style_button(item_button, _get_rarity_color(str(item_def.get("rarity", "common"))))
		library_root.add_child(item_button)

	var board_panel = PanelContainer.new()
	board_panel.custom_minimum_size = Vector2(grid_full_width + 16, 0)
	board_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(board_panel)

	var board_root = VBoxContainer.new()
	board_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_root.add_theme_constant_override("separation", 10)
	board_root.alignment = BoxContainer.ALIGNMENT_CENTER
	board_panel.add_child(board_root)

	var board_title = Label.new()
	board_title.text = "%s战场网格" % _get_debug_side_name(debug_selected_side)
	board_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(board_title, 20, UI_TEXT_COLOR, 4)
	board_root.add_child(board_title)

	var grid = GridContainer.new()
	_pseudo_grid_container = grid
	_pseudo_grid_cell_size = float(cell_sz)
	grid.columns = board_columns
	grid.add_theme_constant_override("h_separation", 1)
	grid.add_theme_constant_override("v_separation", 1)
	board_root.add_child(grid)

	for y in range(board_rows):
		for x in range(board_columns):
			var cell := Vector2i(x, y)
			var cell_wrap = Control.new()
			cell_wrap.custom_minimum_size = Vector2(cell_sz, cell_sz)
			grid.add_child(cell_wrap)
			var cell_button = Button.new()
			cell_button.set_anchors_preset(Control.PRESET_FULL_RECT)
			cell_button.clip_text = true
			cell_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			cell_button.add_theme_font_size_override("font_size", maxi(9, int(cell_sz * 0.34)))
			cell_button.text = _get_board_cell_label_for(active_state.player_board, cell)
			cell_button.pressed.connect(_on_debug_board_cell_pressed.bind(cell))
			cell_button.mouse_entered.connect(_on_pseudo_board_cell_hovered.bind(cell))
			cell_button.mouse_exited.connect(_clear_pseudo_hover_item)
			var unlocked := active_state.player_board.is_cell_unlocked(cell)
			cell_button.disabled = not unlocked
			if unlocked:
				_style_grid_cell(cell_button, Color(0.44, 0.56, 0.70))
			else:
				_style_grid_cell(cell_button, Color(0.18, 0.19, 0.22))
			cell_wrap.add_child(cell_button)

	var side_panel = PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(side_panel_width, 0)
	side_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(side_panel)

	var side_scroll = ScrollContainer.new()
	side_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(side_scroll)

	var side_root = VBoxContainer.new()
	side_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_root.add_theme_constant_override("separation", 10)
	side_scroll.add_child(side_root)

	var side_title = Label.new()
	side_title.text = "%s配置" % _get_debug_side_name(debug_selected_side)
	side_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(side_title, 20, UI_TEXT_COLOR, 4)
	side_root.add_child(side_title)

	var hero_label = Label.new()
	hero_label.text = "主将"
	_style_label(hero_label, 14, UI_MUTED_TEXT_COLOR, 3)
	side_root.add_child(hero_label)

	var hero_select = OptionButton.new()
	hero_select.custom_minimum_size = Vector2(0, 36)
	var current_hero_id := _get_debug_hero_id(debug_selected_side)
	var selected_index := 0
	for i in range(fighters_data.size()):
		var fighter_id := str(fighters_data[i].get("name", ""))
		hero_select.add_item(_get_localized_fighter_name(fighter_id))
		hero_select.set_item_metadata(i, fighter_id)
		if fighter_id == current_hero_id:
			selected_index = i
	hero_select.selected = selected_index
	hero_select.item_selected.connect(func(index: int) -> void:
		var hero_id := str(hero_select.get_item_metadata(index))
		_set_debug_hero(debug_selected_side, hero_id)
		debug_build_status_text = "%s主将已切换为 %s。" % [_get_debug_side_name(debug_selected_side), _get_localized_fighter_name(hero_id)]
		_build_debug_build_ui()
	)
	side_root.add_child(hero_select)

	var equip_title = Label.new()
	equip_title.text = "已装备（最多 3 件）"
	_style_label(equip_title, 14, UI_MUTED_TEXT_COLOR, 3)
	side_root.add_child(equip_title)

	var equipped_list: Array = active_state.roster[0].get("equipped_items", [])
	for slot_index in range(RunState.MAX_EQUIPMENT_SLOTS):
		var equip_button = Button.new()
		equip_button.custom_minimum_size = Vector2(0, 48)
		if slot_index < equipped_list.size():
			var equipped_entry: Dictionary = equipped_list[slot_index]
			var equipped_def := ItemCatalog.get_item(str(equipped_entry.get("item_id", "")))
			equip_button.text = "卸下: %s" % str(equipped_def.get("name", "道具"))
			equip_button.pressed.connect(_on_debug_equipped_item_pressed.bind(str(equipped_entry.get("inventory_id", ""))))
			equip_button.mouse_entered.connect(_set_pseudo_hover_item.bind(str(equipped_entry.get("item_id", "")), str(equipped_entry.get("inventory_id", ""))))
			equip_button.mouse_exited.connect(_clear_debug_hover_item)
			_style_button(equip_button, _get_rarity_color(str(equipped_def.get("rarity", "common"))))
		else:
			equip_button.text = "空槽位"
			equip_button.disabled = true
			_style_button(equip_button, Color(0.24, 0.26, 0.30))
		side_root.add_child(equip_button)

	var backpack_title = Label.new()
	backpack_title.text = "背包"
	_style_label(backpack_title, 14, UI_MUTED_TEXT_COLOR, 3)
	side_root.add_child(backpack_title)

	if active_state.backpack_items.is_empty():
		var empty_label = Label.new()
		empty_label.text = "当前侧背包为空"
		_style_label(empty_label, 14, UI_MUTED_TEXT_COLOR, 3)
		side_root.add_child(empty_label)
	else:
		for backpack_entry in active_state.backpack_items:
			var inv_id := str(backpack_entry.get("inventory_id", ""))
			var backpack_def := ItemCatalog.get_item(str(backpack_entry.get("item_id", "")))
			var backpack_button = Button.new()
			backpack_button.custom_minimum_size = Vector2(0, 52)
			backpack_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var prefix := "取消选中: " if inv_id == debug_pending_inventory_id else ""
			backpack_button.text = "%s%s\n[%s]" % [
				prefix,
				str(backpack_def.get("name", "道具")),
				_get_pseudo_item_category_text(str(backpack_def.get("category", "")))
			]
			backpack_button.pressed.connect(_on_debug_backpack_item_pressed.bind(inv_id))
			backpack_button.mouse_entered.connect(_set_pseudo_hover_item.bind(str(backpack_entry.get("item_id", "")), inv_id))
			backpack_button.mouse_exited.connect(_clear_debug_hover_item)
			_style_button(backpack_button, _get_rarity_color(str(backpack_def.get("rarity", "common"))))
			side_root.add_child(backpack_button)

	var summary_title = Label.new()
	summary_title.text = "对侧概览"
	_style_label(summary_title, 14, UI_MUTED_TEXT_COLOR, 3)
	side_root.add_child(summary_title)

	var summary = Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.text = "%s主将：%s\n装备：%d 件\n背包：%d 件\n建筑：%d 件" % [
		_get_debug_side_name(1 - debug_selected_side),
		_get_localized_fighter_name(_get_debug_hero_id(1 - debug_selected_side)),
		inactive_state.roster[0].get("equipped_items", []).size(),
		inactive_state.backpack_items.size(),
		inactive_state.player_board.placed_items.size()
	]
	_style_label(summary, 14, UI_TEXT_COLOR, 3)
	side_root.add_child(summary)

	_pseudo_placement_preview_node = Node2D.new()
	_pseudo_placement_preview_node.z_index = 40
	menu_node.add_child(_pseudo_placement_preview_node)
	_update_pseudo_placement_preview()
	_draw_fusion_lines()
	_restore_debug_scroll_state(library_scroll, side_scroll)

func _start_pseudo_run(_index: int = -1) -> void:
	_clear_balls()
	run_active = false
	run_stage = 0
	pseudo_run_active = true
	pseudo_in_self_test = false
	pseudo_pending_shop_entry_id = ""
	pseudo_pending_rotation = 0
	pseudo_build_status_text = ""
	
	pseudo_run_state.begin_new_run()
	_show_starter_selection()

func _show_starter_selection() -> void:
	_free_menu()
	state = State.STARTER_SELECT
	menu_node = Control.new()
	menu_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)
	
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UI_BG_COLOR
	menu_node.add_child(bg)
	
	var title = Label.new()
	title.text = "选择你的起始主将"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 60
	_style_label(title, 36, UI_TEXT_COLOR, 5)
	menu_node.add_child(title)
	
	var container = HBoxContainer.new()
	container.set_anchors_preset(Control.PRESET_CENTER)
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", 40)
	# 确保容器足够宽以容纳 3 张卡片 (3 * 300 + 2 * 40 = 980)
	container.custom_minimum_size = Vector2(1100, 500)
	container.position = Vector2(-550, -250)
	menu_node.add_child(container)
	
	# Pick 3 random unique fighters
	var all_fighter_indices = []
	for i in range(fighters_data.size()):
		all_fighter_indices.append(i)
	all_fighter_indices.shuffle()
	var selection_indices = all_fighter_indices.slice(0, 3)
	
	for idx in selection_indices:
		var fighter = fighters_data[idx]
		var card = _create_fighter_selection_card(fighter, idx)
		container.add_child(card)

func _create_fighter_selection_card(fighter: Dictionary, idx: int) -> Control:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(280, 400)
	var style = _make_button_style(UI_PANEL_COLOR, fighter.get("color", UI_PANEL_BORDER))
	panel.add_theme_stylebox_override("panel", style)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)
	
	var name_label = Label.new()
	name_label.text = _get_localized_fighter_name(str(fighter.get("name", "")))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(name_label, 24, fighter.get("color", UI_TEXT_COLOR), 3)
	vbox.add_child(name_label)
	
	var desc_label = Label.new()
	desc_label.text = _get_localized_fighter_desc(fighter)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(desc_label, 16, UI_MUTED_TEXT_COLOR)
	vbox.add_child(desc_label)
	
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)
	
	var select_button = Button.new()
	select_button.text = "选择此主将"
	_style_button(select_button, fighter.get("color", UI_PANEL_BORDER))
	select_button.pressed.connect(_on_starter_selected.bind(idx))
	vbox.add_child(select_button)
	
	return panel

func _on_starter_selected(idx: int) -> void:
	var fighter_key := str(fighters_data[idx].get("name", ""))
	pseudo_run_state.add_hero_to_roster(fighter_key)
	
	# Start first round
	pseudo_run_state.begin_shop_round()
	pseudo_shop_system.refill_shop(pseudo_run_state)
	pseudo_build_status_text = "第 1 回合准备开始。主将已就位。"
	_show_shop_build_phase()

func _on_roster_reordered(from_idx: int, to_idx: int) -> void:
	pseudo_run_state.move_hero_in_roster(from_idx, to_idx)
	selected_roster_index = to_idx
	_build_shop_build_ui()

func _on_pseudo_reroll_pressed() -> void:
	if not pseudo_shop_system.reroll_shop(pseudo_run_state):
		pseudo_build_status_text = "金币不足，无法刷新商店。"
		_build_shop_build_ui()
		return
	pseudo_build_status_text = "商店已刷新。"
	_build_shop_build_ui()

func _on_pseudo_shop_entry_pressed(entry_id: String) -> void:
	var entry: Dictionary = pseudo_shop_system.get_entry(pseudo_run_state, entry_id)
	if entry.is_empty() or bool(entry.get("sold", false)):
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	if item_def.is_empty():
		pseudo_build_status_text = "该道具数据缺失。"
		_build_shop_build_ui()
		return
	var cost := int(item_def.get("cost", 0))
	if not pseudo_run_state.spend_gold(cost):
		pseudo_build_status_text = "金币不足，买不起 %s。" % str(item_def.get("name", "该道具"))
		_build_shop_build_ui()
		return
	pseudo_shop_system.mark_entry_sold(pseudo_run_state, entry_id)
	var inventory_id: String = pseudo_run_state.add_item_to_backpack(str(item_def.get("id", "")))
	pseudo_pending_shop_entry_id = inventory_id if str(item_def.get("category", "")) == "arena_fixture" else ""
	pseudo_pending_rotation = 0
	_update_pseudo_placement_preview()
	pseudo_build_status_text = "已购买 %s，并放入背包。" % str(item_def.get("name", "道具"))
	_build_shop_build_ui()

func _on_pseudo_lock_toggled(entry_id: String) -> void:
	var next_locked: bool = not pseudo_run_state.is_entry_locked(entry_id)
	pseudo_run_state.set_entry_locked(entry_id, next_locked)
	pseudo_build_status_text = "已锁定商店条目。" if next_locked else "已取消锁定。"
	_build_shop_build_ui()

func _rotate_pending_pseudo_item(dir_val: int = 1) -> void:
	if pseudo_pending_shop_entry_id == "":
		return
	pseudo_pending_rotation = posmod(pseudo_pending_rotation + dir_val, 4)
	_build_shop_build_ui()
	_update_pseudo_placement_preview()

func _on_pseudo_backpack_item_pressed(inventory_id: String) -> void:
	var entry: Dictionary = pseudo_run_state.get_backpack_item(inventory_id)
	if entry.is_empty():
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	if item_def.is_empty():
		return
	if str(item_def.get("category", "")) == "hero_mod":
		if pseudo_run_state.equip_backpack_item(inventory_id, selected_roster_index).is_empty():
			pseudo_build_status_text = "装备栏已满 (最多 3 件)！"
		else:
			if pseudo_pending_shop_entry_id == inventory_id:
				pseudo_pending_shop_entry_id = ""
			pseudo_build_status_text = "已将 %s 装备到当前主将。" % str(item_def.get("name", "道具"))
	elif str(item_def.get("category", "")) == "hero_ball":
		var hero_id := str(item_def.get("name_en", ""))
		if pseudo_run_state.add_hero_to_roster(hero_id):
			pseudo_run_state.remove_backpack_item(inventory_id)
			pseudo_build_status_text = "已将 %s 加入出战阵容。" % str(item_def.get("name", "主将"))
		else:
			pseudo_build_status_text = "出战阵容已满 (最多 3 人)！"
	else:
		if pseudo_pending_shop_entry_id == inventory_id:
			pseudo_pending_shop_entry_id = ""
			pseudo_build_status_text = "已取消选中 %s。" % str(item_def.get("name", "道具"))
		else:
			pseudo_pending_shop_entry_id = inventory_id
			pseudo_pending_rotation = 0
			pseudo_build_status_text = "已选中 %s，点击网格即可放置。" % str(item_def.get("name", "道具"))
	_update_pseudo_placement_preview()
	_build_shop_build_ui()

func _on_pseudo_equipped_item_pressed(inventory_id: String) -> void:
	var entry: Dictionary = pseudo_run_state.unequip_hero_item(inventory_id, selected_roster_index)
	if entry.is_empty():
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	pseudo_build_status_text = "已卸下 %s，并放回背包。" % str(item_def.get("name", "道具"))
	_build_shop_build_ui()

func _on_pseudo_sell_pressed(inventory_id: String) -> void:
	var entry: Dictionary = pseudo_run_state.get_backpack_item(inventory_id)
	if entry.is_empty():
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	var sell_price := int(floor(float(item_def.get("cost", 0)) / 2.0))
	
	pseudo_run_state.gold += sell_price
	pseudo_run_state.remove_backpack_item(inventory_id)
	pseudo_build_status_text = "以 %d 金币出售了 %s。" % [sell_price, str(item_def.get("name", "道具"))]
	_build_shop_build_ui()

func _on_pseudo_board_cell_pressed(cell: Vector2i) -> void:
	_draw_fusion_lines()
	if pseudo_pending_shop_entry_id != "":
		var entry := pseudo_run_state.get_backpack_item(pseudo_pending_shop_entry_id)
		var item_id := str(entry.get("item_id", ""))
		var item_def := ItemCatalog.get_item(item_id)
		if item_def.is_empty():
			pseudo_build_status_text = "已选中的背包道具数据丢失。"
			pseudo_pending_shop_entry_id = ""
			pseudo_pending_rotation = 0
			_build_shop_build_ui()
			return
		var category := str(item_def.get("category", ""))
		if category != "arena_fixture" and category != "floor_tile":
			pseudo_build_status_text = "%s 不是环境建筑或地块道具，请在背包里点击装备。" % str(item_def.get("name", "道具"))
			pseudo_pending_shop_entry_id = ""
			_build_shop_build_ui()
			return
		if not pseudo_run_state.player_board.can_place_item(item_id, cell, pseudo_pending_rotation):
			pseudo_build_status_text = "%s 无法放在这个位置。" % str(item_def.get("name", "道具"))
			_build_shop_build_ui()
			return
		pseudo_run_state.player_board.place_item(
			item_id,
			cell,
			pseudo_pending_rotation,
			{"inventory_id": pseudo_pending_shop_entry_id}
		)
		pseudo_run_state.remove_backpack_item(pseudo_pending_shop_entry_id)
		pseudo_pending_shop_entry_id = ""
		pseudo_pending_rotation = 0
		_update_pseudo_placement_preview()
		pseudo_build_status_text = "已放置 %s。" % str(item_def.get("name", "道具"))
		_build_shop_build_ui()
		return
	var removed := pseudo_run_state.player_board.remove_item_at(cell)
	if removed.is_empty():
		return
	var removed_def := ItemCatalog.get_item(str(removed.get("item_id", "")))
	pseudo_run_state.add_item_to_backpack(str(removed.get("item_id", "")), str(removed.get("inventory_id", "")))
	pseudo_build_status_text = "已将 %s 收回背包。" % str(removed_def.get("name", "道具"))
	_build_shop_build_ui()

func _get_pseudo_board_cell_label(cell: Vector2i) -> String:
	return _get_board_cell_label_for(pseudo_run_state.player_board, cell)

func _get_board_cell_label_for(board: BoardState, cell: Vector2i) -> String:
	if not board.is_cell_unlocked(cell):
		return ""
	var entries := board.get_entries_at(cell)
	if entries.is_empty():
		return ""
		
	# If there are multiple items, show a special indicator
	var label := ""
	if entries.size() > 1:
		label = "+"
	
	# Show the name of the top-most item (prioritizing fixture)
	var top_entry = board.get_entry_at(cell)
	var item_def := ItemCatalog.get_item(str(top_entry.get("item_id", "")))
	if item_def.is_empty():
		return label + "?"
		
	var origin := BoardState._read_cell(top_entry.get("origin", Vector2i.ZERO))
	if origin == cell:
		var item_name := str(item_def.get("name", "道具"))
		return label + item_name.substr(0, mini(item_name.length(), 2))
	return label + "■"

func _on_debug_catalog_item_pressed(item_id: String) -> void:
	var item_def := ItemCatalog.get_item(item_id)
	if item_def.is_empty():
		return
	var state_ref := _get_debug_state(debug_selected_side)
	state_ref.add_item_to_backpack(item_id)
	debug_build_status_text = "已向%s背包加入 %s。" % [_get_debug_side_name(debug_selected_side), str(item_def.get("name", "道具"))]
	_save_debug_mode_cache()
	_build_debug_build_ui()

func _on_debug_backpack_item_pressed(inventory_id: String) -> void:
	var state_ref := _get_debug_state(debug_selected_side)
	var entry: Dictionary = state_ref.get_backpack_item(inventory_id)
	if entry.is_empty():
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	if item_def.is_empty():
		return
	var category := str(item_def.get("category", ""))
	if category == "hero_mod":
		if state_ref.equip_backpack_item(inventory_id, 0).is_empty():
			debug_build_status_text = "%s装备栏已满（最多 3 件）。" % _get_debug_side_name(debug_selected_side)
		else:
			if debug_pending_inventory_id == inventory_id:
				debug_pending_inventory_id = ""
			debug_build_status_text = "已将 %s 装备到%s主将。" % [str(item_def.get("name", "道具")), _get_debug_side_name(debug_selected_side)]
			_save_debug_mode_cache()
		_build_debug_build_ui()
		return
	if category != "arena_fixture" and category != "floor_tile":
		debug_build_status_text = "%s 当前不支持放入调试场景。" % str(item_def.get("name", "道具"))
		_build_debug_build_ui()
		return
	if debug_pending_inventory_id == inventory_id:
		debug_pending_inventory_id = ""
		debug_pending_rotation = 0
		debug_build_status_text = "已取消选中 %s。" % str(item_def.get("name", "道具"))
	else:
		debug_pending_inventory_id = inventory_id
		debug_pending_rotation = 0
		debug_build_status_text = "已选中 %s，点击网格进行摆放。" % str(item_def.get("name", "道具"))
	_build_debug_build_ui()

func _on_debug_equipped_item_pressed(inventory_id: String) -> void:
	var state_ref := _get_debug_state(debug_selected_side)
	var entry: Dictionary = state_ref.unequip_hero_item(inventory_id, 0)
	if entry.is_empty():
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	debug_build_status_text = "已从%s主将卸下 %s。" % [_get_debug_side_name(debug_selected_side), str(item_def.get("name", "道具"))]
	_save_debug_mode_cache()
	_build_debug_build_ui()

func _on_debug_board_cell_pressed(cell: Vector2i) -> void:
	var state_ref := _get_debug_state(debug_selected_side)
	if debug_pending_inventory_id != "":
		var entry := state_ref.get_backpack_item(debug_pending_inventory_id)
		if entry.is_empty():
			debug_pending_inventory_id = ""
			debug_pending_rotation = 0
			debug_build_status_text = "选中的背包道具不存在。"
			_build_debug_build_ui()
			return
		var item_id := str(entry.get("item_id", ""))
		var item_def := ItemCatalog.get_item(item_id)
		if not state_ref.player_board.can_place_item(item_id, cell, debug_pending_rotation):
			debug_build_status_text = "%s 无法放在这个位置。" % str(item_def.get("name", "道具"))
			_build_debug_build_ui()
			return
		state_ref.player_board.place_item(item_id, cell, debug_pending_rotation, {"inventory_id": debug_pending_inventory_id})
		state_ref.remove_backpack_item(debug_pending_inventory_id)
		debug_build_status_text = "已在%s半场放置 %s。" % [_get_debug_side_name(debug_selected_side), str(item_def.get("name", "道具"))]
		debug_pending_inventory_id = ""
		debug_pending_rotation = 0
		_save_debug_mode_cache()
		_build_debug_build_ui()
		return
	var removed := state_ref.player_board.remove_item_at(cell)
	if removed.is_empty():
		return
	var removed_def := ItemCatalog.get_item(str(removed.get("item_id", "")))
	state_ref.add_item_to_backpack(str(removed.get("item_id", "")), str(removed.get("inventory_id", "")))
	debug_build_status_text = "已将 %s 收回%s背包。" % [str(removed_def.get("name", "道具")), _get_debug_side_name(debug_selected_side)]
	_save_debug_mode_cache()
	_build_debug_build_ui()

func _start_debug_match() -> void:
	_ensure_debug_side_initialized(0)
	_ensure_debug_side_initialized(1)
	_save_debug_mode_cache()
	pseudo_run_state = debug_player_state
	enemy_roster.clear()
	for hero_entry in debug_enemy_state.roster:
		enemy_roster.append(hero_entry.duplicate(true))
	current_enemy_board = debug_enemy_state.player_board
	current_match_plan = pseudo_combat_director.build_match_plan(
		debug_player_state,
		debug_enemy_state.player_board,
		_get_debug_hero_id(1),
		{
			"source": "debug_mode",
			"round_index": 1,
			"enemy_power": "调试模式",
			"hp_scale": 1.0,
			"damage_scale": 1.0
		}
	)
	_clear_balls()
	_begin_match()
	run_active = false
	pseudo_run_active = false
	pseudo_in_self_test = false
	debug_in_match = true
	player_roster_index = 0
	enemy_roster_index = 0
	player_active_ball = null
	enemy_active_ball = null
	result_label.text = "调试对局：%s vs %s" % [
		_get_localized_fighter_name(_get_debug_hero_id(0)),
		_get_localized_fighter_name(_get_debug_hero_id(1))
	]
	restart_label.visible = false
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.visible = false
	for fixture in current_match_plan.get("player_half", []):
		_spawn_pseudo_fixture_from_plan(fixture)
	for fixture in current_match_plan.get("opponent_half", []):
		_spawn_pseudo_fixture_from_plan(fixture)
	player_active_ball = _spawn_relay_ball(0, 0, current_match_plan)
	enemy_active_ball = _spawn_relay_ball(1, 0, current_match_plan)
	_check_lucky_copper_bell_trigger()
	_update_stats()

func _return_from_debug_match() -> void:
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.visible = false
	debug_in_match = false
	_save_debug_mode_cache()
	_cleanup_finished_match()
	_show_menu()

func _show_debug_match_result_and_wait(winner_team: int) -> void:
	if winner_team == 0:
		debug_build_status_text = "上一场调试结果：左方获胜。"
		result_label.text = "调试结果：左方胜利"
	elif winner_team == 1:
		debug_build_status_text = "上一场调试结果：右方获胜。"
		result_label.text = "调试结果：右方胜利"
	else:
		debug_build_status_text = "上一场调试结果：平局。"
		result_label.text = "调试结果：平局"
	restart_label.text = "点击下方按钮返回主菜单"
	restart_label.visible = true
	_cleanup_finished_match()
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.text = "返回主菜单"
		fight_result_return_button.visible = true
		fight_result_return_button.grab_focus()

func _on_fight_result_return_pressed() -> void:
	if debug_in_match:
		_return_from_debug_match()
	else:
		_return_from_pseudo_match()

func _start_pseudo_self_test() -> void:
	_clear_balls()
	_begin_match()
	pseudo_in_self_test = true
	
	# Reset relay state
	player_roster_index = 0
	enemy_roster_index = 0
	player_active_ball = null
	enemy_active_ball = null
	
	# Try to pick from mirror library
	var mirror_entry := MirrorLibrary.get_random_opponent(pseudo_run_state.round_index, pseudo_run_state.roster.size())
	
	# Save current player setup to mirror library AFTER picking opponent
	# to avoid fighting ourselves in the very first match.
	MirrorLibrary.save_player_setup(pseudo_run_state)
	var opponent_board: BoardState
	var opponent_hero_id := ""
	var meta: Dictionary = {}
	
	if not mirror_entry.is_empty():
		# Use mirror entry
		enemy_roster.clear()
		var raw_roster = mirror_entry.get("roster", [])
		for r in raw_roster:
			enemy_roster.append(r.duplicate(true))
		
		opponent_board = BoardState.from_dict(mirror_entry.get("board", {}))
		opponent_hero_id = str(enemy_roster[0].get("hero_id", ""))
		meta = {
			"source": "mirror_library",
			"round_index": mirror_entry.get("round_index", 0),
			"enemy_power": "历史幻影",
			"hp_scale": 1.0,
			"damage_scale": 1.0
		}
	else:
		# Generate enemy roster (1-3 heroes based on round)
		enemy_roster.clear()
		var enemy_count := 1
		if pseudo_run_state.round_index >= 6: enemy_count = 3
		elif pseudo_run_state.round_index >= 3: enemy_count = 2
		
		for i in range(enemy_count):
			enemy_roster.append({
				"hero_id": _pick_random_pseudo_enemy_hero(),
				"equipped_items": _pick_random_enemy_mods(pseudo_run_state.round_index)
			})
		
		opponent_board = pseudo_combat_director.build_random_enemy_board(pseudo_run_state.round_index)
		opponent_hero_id = str(enemy_roster[0].get("hero_id", ""))
		meta = {
			"source": "random_enemy",
			"round_index": pseudo_run_state.round_index,
			"enemy_power": pseudo_combat_director.get_enemy_power_label(pseudo_run_state.round_index),
			"hp_scale": pseudo_combat_director.get_enemy_hp_scale(pseudo_run_state.round_index),
			"damage_scale": pseudo_combat_director.get_enemy_damage_scale(pseudo_run_state.round_index),
		}

	var plan := pseudo_combat_director.build_match_plan(pseudo_run_state, opponent_board, opponent_hero_id, meta)
	current_enemy_board = opponent_board
	current_match_plan = plan
	
	result_label.text = "遭遇战：%s（%d 人轮换）" % [str(meta.get("enemy_power", "普通")), enemy_roster.size()]
	restart_label.visible = false
	
	for fixture in plan.get("player_half", []):
		_spawn_pseudo_fixture_from_plan(fixture)
	for fixture in plan.get("opponent_half", []):
		_spawn_pseudo_fixture_from_plan(fixture)
		
	# Initial spawn
	player_active_ball = _spawn_relay_ball(0, 0, current_match_plan)
	enemy_active_ball = _spawn_relay_ball(1, 0, current_match_plan)
	
	_check_lucky_copper_bell_trigger()
	_update_stats()

func _check_lucky_copper_bell_trigger() -> void:
	# Trigger coin drop for any ball that has the mod
	if is_instance_valid(player_active_ball) and player_active_ball.runtime_contact_mods.has("lucky_copper_bell"):
		if player_active_ball.has_method("_spawn_lucky_copper_coin"):
			player_active_ball.call("_spawn_lucky_copper_coin")
	
	if is_instance_valid(enemy_active_ball) and enemy_active_ball.runtime_contact_mods.has("lucky_copper_bell"):
		if enemy_active_ball.has_method("_spawn_lucky_copper_coin"):
			enemy_active_ball.call("_spawn_lucky_copper_coin")

func _spawn_relay_ball(team_id: int, roster_index: int, plan: Dictionary = {}) -> Ball:
	var hero_id := ""
	var pos := Vector2.ZERO
	var extra_mods := []
	var item_plan := []
	
	if team_id == 0: # Player
		if roster_index >= pseudo_run_state.roster.size():
			return null
		var hero_entry = pseudo_run_state.roster[roster_index]
		hero_id = str(hero_entry.get("hero_id", ""))
		pos = Vector2(plan.get("player_spawn", Vector2(-170, 0)))
		extra_mods = hero_entry.get("equipped_items", [])
		item_plan = plan.get("player_half", [])
	else: # Enemy
		if roster_index >= enemy_roster.size():
			return null
		var hero_entry = enemy_roster[roster_index]
		hero_id = str(hero_entry.get("hero_id", ""))
		pos = Vector2(plan.get("opponent_spawn", Vector2(170, 0)))
		extra_mods = hero_entry.get("equipped_items", [])
		item_plan = plan.get("opponent_half", [])
		
	# Anti-stuck detection
	_clear_spawn_area(pos)
	
	var ball: Ball = _spawn_pseudo_hero_ball(hero_id, pos, team_id, item_plan, extra_mods, plan.get("meta", {}))
	if is_instance_valid(ball):
		ball.apply_central_impulse(Vector2(randf_range(-380, 380), randf_range(-260, 260)))
	return ball

func _clear_spawn_area(pos: Vector2) -> void:
	# Push away any balls or objects in a small radius around spawn point
	var push_radius := 60.0
	var space_state := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = push_radius
	query.shape = circle
	query.transform = Transform2D(0, pos)
	query.collision_mask = 1 # Balls
	
	var results := space_state.intersect_shape(query)
	for result in results:
		var collider = result.get("collider")
		if collider is RigidBody2D:
			var push_dir: Vector2 = (collider.global_position - pos).normalized()
			if push_dir.length_squared() <= 0.001: push_dir = Vector2.RIGHT
			collider.apply_central_impulse(push_dir * 800.0)

func _spawn_pseudo_hero_ball(hero_id: String, pos: Vector2, team_id: int, item_plan: Array, extra_mods: Array = [], battle_meta: Dictionary = {}) -> Ball:
	var fighter_index := _find_fighter_index_by_name(hero_id)
	if fighter_index < 0:
		return null
	var ball: Ball = _spawn_fighter(fighters_data[fighter_index], pos)
	ball.team_id = team_id
	_apply_enemy_mirror_visual_variant(ball, hero_id, team_id)
	
	_apply_pseudo_hero_mods(ball, item_plan, extra_mods)
	
	if team_id == 1:
		var hp_scale := float(battle_meta.get("hp_scale", 1.0))
		var damage_scale := float(battle_meta.get("damage_scale", 1.0))
		if hp_scale < 0.999:
			ball.max_hp = maxf(8.0, ball.max_hp * hp_scale)
			ball.current_hp = minf(ball.current_hp, ball.max_hp)
		if damage_scale < 0.999:
			ball.weapon_damage = maxf(0.5, ball.weapon_damage * damage_scale)
			ball.dash_damage = maxf(0.5, ball.dash_damage * damage_scale)
			ball.sigil_damage = maxf(0.5, ball.sigil_damage * damage_scale)
			ball.death_slash_damage = maxf(0.5, ball.death_slash_damage * damage_scale)
			ball.hermit_gaze_tick_damage = maxf(0.2, ball.hermit_gaze_tick_damage * damage_scale)
			ball.sun_aura_damage_per_second = maxf(1.0, ball.sun_aura_damage_per_second * damage_scale)
			ball.hanged_thread_damage = maxf(0.2, ball.hanged_thread_damage * damage_scale)
			ball.moon_afterimage_damage = maxf(0.5, ball.moon_afterimage_damage * damage_scale)
			ball.laser_damage = maxf(0.01, ball.laser_damage * damage_scale)
			if ball.is_chariot_type:
				ball.contact_damage_base = ball.dash_damage
		ball._update_hp_display()
	return ball

func _player_roster_has_hero(hero_id: String) -> bool:
	for hero_entry in pseudo_run_state.roster:
		if str(hero_entry.get("hero_id", "")) == hero_id:
			return true
	return false

func _get_board_for_team(team: int) -> BoardState:
	if team == 0:
		return pseudo_run_state.player_board
	return current_enemy_board

func _board_cell_to_world(board: BoardState, cell: Vector2i, mirror_x: bool) -> Vector2:
	var half_width := float(board.width) * CombatDirector.GRID_CELL_SIZE.x
	var half_height := float(board.height) * CombatDirector.GRID_CELL_SIZE.y
	var origin_x := 0.0 if mirror_x else -half_width
	var resolved_x := board.width - 1 - cell.x if mirror_x else cell.x
	# For central symmetry (point symmetry), mirror both X and Y
	var resolved_y := board.height - 1 - cell.y if mirror_x else cell.y
	return Vector2(
		origin_x + (float(resolved_x) + 0.5) * CombatDirector.GRID_CELL_SIZE.x,
		-half_height * 0.5 + (float(resolved_y) + 0.5) * CombatDirector.GRID_CELL_SIZE.y
	)

func _board_cell_has_arena_fixture(board: BoardState, cell: Vector2i) -> bool:
	for entry in board.get_entries_at(cell):
		if str(entry.get("category", "")) == "arena_fixture":
			return true
	return false

func _find_nearest_open_fixture_cell_world_pos(team: int, world_pos: Vector2) -> Vector2:
	var board := _get_board_for_team(team)
	if board == null:
		return world_pos
	var nearest_pos := world_pos
	var nearest_dist_sq := INF
	var mirror_x := team != 0
	for x in range(board.active_width):
		for y in range(board.active_height):
			var cell := Vector2i(x, y)
			if not board.is_cell_unlocked(cell):
				continue
			if _board_cell_has_arena_fixture(board, cell):
				continue
			var cell_world_pos := _board_cell_to_world(board, cell, mirror_x)
			var dist_sq := world_pos.distance_squared_to(cell_world_pos)
			if dist_sq < nearest_dist_sq:
				nearest_dist_sq = dist_sq
				nearest_pos = cell_world_pos
	return nearest_pos

func _get_random_unlocked_cell_pos(team: int) -> Vector2:
	var board := _get_board_for_team(team)
	if not board:
		return Vector2.ZERO
		
	var unlocked_cells = []
	for x in range(board.active_width):
		for y in range(board.active_height):
			var cell = Vector2i(x, y)
			if board.is_cell_unlocked(cell) and not _board_cell_has_arena_fixture(board, cell):
				unlocked_cells.append(cell)
				
	if unlocked_cells.is_empty():
		return Vector2.ZERO
		
	var random_cell = unlocked_cells[randi() % unlocked_cells.size()]
	return _board_cell_to_world(board, random_cell, team != 0)

func _make_enemy_mirror_color(base_color: Color) -> Color:
	var shifted_hue := fposmod(base_color.h + ENEMY_MIRROR_HUE_SHIFT, 1.0)
	var shifted_sat := clampf(base_color.s * (1.0 + ENEMY_MIRROR_SAT_BOOST), 0.25, 1.0)
	var shifted_val := clampf(lerpf(base_color.v, 0.9, ENEMY_MIRROR_VALUE_BLEND), 0.18, 1.0)
	return Color.from_hsv(shifted_hue, shifted_sat, shifted_val, base_color.a)

func _make_laser_color(base_color: Color) -> Color:
	var glow := base_color.lightened(0.22)
	return Color(glow.r, glow.g, glow.b, 0.82)

func _refresh_ball_team_colors(ball: Ball) -> void:
	if not is_instance_valid(ball):
		return
	if ball.is_laser_type:
		var laser_base: Color = ball.ball_color
		if ball.weapon_color.a > 0.01:
			laser_base = ball.weapon_color
		ball.laser_color = _make_laser_color(laser_base)

func _apply_enemy_mirror_visual_variant(ball: Ball, hero_id: String, team_id: int) -> void:
	if not is_instance_valid(ball):
		return
	if team_id != 1 or not _player_roster_has_hero(hero_id):
		_refresh_ball_team_colors(ball)
		return
	ball.ball_color = _make_enemy_mirror_color(ball.ball_color)
	if ball.weapon_color.a > 0.01:
		ball.weapon_color = _make_enemy_mirror_color(ball.weapon_color)
	_refresh_ball_team_colors(ball)
	ball._update_visuals()

func _apply_pseudo_hero_mods(ball: Ball, item_plan: Array, extra_mods: Array = []) -> void:
	if not is_instance_valid(ball):
		return
	var mod_ids: Array[String] = []
	# From grid
	for entry in item_plan:
		var item_id := str(entry.get("item_id", ""))
		if item_id == "":
			continue
		var category := str(entry.get("category", ""))
		if category == "hero_mod":
			mod_ids.append(item_id)
			# 注意：英雄组件（Hero Mods）虽然在格子里占位，但不产生物理碰撞挂件
			# 它们仅通过 set_runtime_contact_mods 提供属性加成

	# From equipment slots
	for entry in extra_mods:
		var item_id := str(entry.get("item_id", ""))
		if item_id != "":
			mod_ids.append(item_id)
	ball.set_runtime_contact_mods(mod_ids)

func _pick_random_pseudo_enemy_hero() -> String:
	var player_hero_ids: Array[String] = []
	for entry in pseudo_run_state.roster:
		player_hero_ids.append(str(entry.get("hero_id", "")))
		
	var early_pool := ["Justice", "Hermit", "Magician", "Strength"]
	var full_pool: Array[String] = []
	if pseudo_run_state.round_index <= 2:
		for hero_id in early_pool:
			if not hero_id in player_hero_ids and _find_fighter_index_by_name(hero_id) >= 0:
				full_pool.append(hero_id)
	if full_pool.is_empty():
		for fighter in fighters_data:
			var hero_id := str(fighter.get("name", ""))
			if hero_id == "" or hero_id in player_hero_ids:
				continue
			full_pool.append(hero_id)
	if full_pool.is_empty():
		return player_hero_ids[0] if not player_hero_ids.is_empty() else "Justice"
	return full_pool[randi() % full_pool.size()]

func _spawn_pseudo_fixture_from_plan(fixture_plan: Dictionary) -> void:
	var category := str(fixture_plan.get("category", ""))
	if category == "floor_tile":
		_spawn_floor_tile_logic(fixture_plan)
		return
	if category != "arena_fixture":
		return
	var item_id := str(fixture_plan.get("item_id", ""))
	var item_def := ItemCatalog.get_item(item_id)
	var item_name := str(item_def.get("name", "障碍物"))
	
	var body = StaticBody2D.new()
	body.position = Vector2.ZERO
	body.collision_layer = 4
	body.collision_mask = 0
	
	var fixture_mat := PhysicsMaterial.new()
	fixture_mat.bounce = 1.0
	fixture_mat.friction = 0.0
	fixture_mat.rough = false
	fixture_mat.absorbent = false
	body.physics_material_override = fixture_mat
	
	body.add_to_group("pseudo_fixture")
	body.set_meta("item_id", item_id)
	var team_id := int(fixture_plan.get("team_id", 0))
	body.set_meta("team_id", team_id)
	
	var all_centers = fixture_plan.get("cell_centers", [])
	var avg_center := Vector2.ZERO
	if not all_centers.is_empty():
		for c in all_centers:
			avg_center += Vector2(c)
		avg_center /= float(all_centers.size())

	if item_id == "castle_ballista":
		body.set_script(load("res://scripts/castle_ballista.gd"))
		body.call("setup_ballista", item_def, team_id, avg_center)
	elif item_id == "prism_ballista":
		body.set_script(load("res://scripts/prism_ballista.gd"))
		body.call("setup_fixture", item_def, team_id, avg_center)
	elif item_id == "trapping_ballista":
		body.set_script(load("res://scripts/trapping_ballista.gd"))
		body.call("setup_ballista", item_def, team_id, avg_center)
	elif item_id == "rose_trapping_pillar":
		body.set_script(load("res://scripts/rose_trapping_pillar.gd"))
		body.call("setup_fixture", item_def, team_id, avg_center)
	elif item_id == "dark_altar":
		body.set_script(load("res://scripts/dark_altar.gd"))
		body.call("setup_fixture", item_def, team_id, avg_center)
	elif item_id == "abyssal_anchor_gun":
		body.set_script(load("res://scripts/abyssal_anchor_gun.gd"))
		body.call("setup_fixture", item_def, team_id, avg_center)
	elif item_id == "particle_diffusion_tower":
		body.set_script(load("res://scripts/particle_diffusion_tower.gd"))
		body.call("setup_fixture", item_def, team_id, avg_center)

	var tint := Color(0.42, 0.72, 0.92, 0.92) if team_id == 0 else Color(0.94, 0.46, 0.46, 0.92)
	var glow := tint.lightened(0.28)
	var cell_size := CombatDirector.GRID_CELL_SIZE * 0.78
	
	var shape_cells = fixture_plan.get("shape_cells", [])
	var origin_cell: Vector2i = fixture_plan.get("origin_cell", Vector2i.ZERO)
	var anchor: Vector2 = fixture_plan.get("anchor", Vector2.ZERO)

	var local_cells := _fixture_plan_to_local_cells(shape_cells, origin_cell, anchor, fixture_plan.get("mirror_x", false))

	# Visuals and collision are both generated from the same local grid cells.
	_build_composite_visual_from_cells(body, local_cells, CombatDirector.GRID_CELL_SIZE.x, tint, glow, item_id)

	# Apply collision generation from the same local grid cells.
	_build_collision_shapes_from_cells(body, local_cells, CombatDirector.GRID_CELL_SIZE.x)
	
	# Setup durability and respawn logic
	var stats: Dictionary = item_def.get("stats", {})
	var max_durability := float(stats.get("durability", 0.0))
	if max_durability > 0.0:
		body.set_meta("max_durability", max_durability)
		body.set_meta("current_durability", max_durability)
		var respawn_time := float(stats.get("respawn_time", 0.0))
		body.set_meta("respawn_time", respawn_time)
		
		# We need a way to detect hits. Since it's a StaticBody2D, we can use a signal if it was an Area2D,
		# but for physics collisions, we'll rely on the Ball script calling a method on the obstacle.
		# Let's add a method or metadata that Ball.gd can check.
		body.set_meta("is_destructible", true)
	
	if not all_centers.is_empty():
		var label = Label.new()
		label.text = item_name
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = avg_center + Vector2(-100, cell_size.y * 0.5 + 4)
		label.size = Vector2(200, 20)
		_style_label(label, 14, UI_TEXT_COLOR, 3)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(label)
		
	arena_node.add_child(body)

func _spawn_floor_tile_logic(fixture_plan: Dictionary) -> void:
	var item_id := str(fixture_plan.get("item_id", ""))
	var item_def := ItemCatalog.get_item(item_id)
	var item_name := str(item_def.get("name", "地块"))
	
	var area = Area2D.new()
	area.position = Vector2.ZERO
	area.collision_layer = 0
	area.collision_mask = 1 | 8 # Balls and Projectiles
	
	area.add_to_group("pseudo_floor_tile")
	area.set_meta("item_id", item_id)
	var team_id = int(fixture_plan.get("team_id", 0))
	area.set_meta("team_id", team_id)
	
	# Floor tiles are more transparent
	var tint := Color(0.42, 0.72, 0.92, 0.25) if team_id == 0 else Color(0.94, 0.46, 0.46, 0.25)
	var glow := tint.lightened(0.15)
	glow.a = 0.4
	
	var all_centers = fixture_plan.get("cell_centers", [])
	var shape_cells = fixture_plan.get("shape_cells", [])
	var origin_cell: Vector2i = fixture_plan.get("origin_cell", Vector2i.ZERO)
	var anchor: Vector2 = fixture_plan.get("anchor", Vector2.ZERO)
	var avg_center := Vector2.ZERO
	if not all_centers.is_empty():
		for c in all_centers:
			avg_center += Vector2(c)
		avg_center /= float(all_centers.size())

	var local_cells := _fixture_plan_to_local_cells(shape_cells, origin_cell, anchor, fixture_plan.get("mirror_x", false))

	_build_composite_visual_from_cells(area, local_cells, CombatDirector.GRID_CELL_SIZE.x, tint, glow, item_id)
	_build_collision_shapes_from_cells(area, local_cells, CombatDirector.GRID_CELL_SIZE.x)
	
	# Add direction indicator for testing (only for directional tiles)
	if item_id in ["rolling_log", "castle_ballista"]:
		var dir_node = Node2D.new()
		dir_node.position = avg_center
		area.add_child(dir_node)
		dir_node.set_script(load("res://scripts/direction_indicator.gd"))
		dir_node.set_meta("direction", Vector2.RIGHT if team_id == 0 else Vector2.LEFT)
		dir_node.set_meta("color", Color(1, 1, 1, 0.6))

	if item_id == "rolling_log":
		var stats = item_def.get("stats", {})
		area.set_meta("next_trigger_time", 0.0)
		area.body_entered.connect(func(body):
			if not body is Ball: return
			var now = Time.get_ticks_msec() * 0.001
			if now < area.get_meta("next_trigger_time", 0.0):
				return
			
			var log_dir = Vector2.RIGHT if team_id == 0 else Vector2.LEFT
			_launch_rolling_log(avg_center, log_dir, team_id, stats)
			area.set_meta("next_trigger_time", now + float(stats.get("cooldown", 3.0)))
		)
	elif item_id == "quicksand_trap":
		var stats = item_def.get("stats", {})
		var slow_mult = float(stats.get("slow_multiplier", 0.4))
		var trap_id = "quicksand_%d" % area.get_instance_id()
		
		area.body_entered.connect(func(body):
			if not body is Ball: return
			if body.team_id != team_id:
				if body.has_method("add_external_speed_modifier"):
					body.add_external_speed_modifier(trap_id, slow_mult)
				else:
					# Fallback if method doesn't exist yet or is defined differently
					body.external_speed_modifiers[trap_id] = slow_mult
		)
		area.body_exited.connect(func(body):
			if not body is Ball: return
			if body.has_method("remove_external_speed_modifier"):
				body.remove_external_speed_modifier(trap_id)
			else:
				body.external_speed_modifiers.erase(trap_id)
		)
	elif item_id == "vulnerability_trap":
		var stats = item_def.get("stats", {})
		var v_duration = float(stats.get("duration", 5.0))
		var v_mult = float(stats.get("multiplier", 1.25))
		
		area.body_entered.connect(func(body):
			if not body is Ball: return
			if body.team_id != team_id:
				if body.has_method("apply_vulnerability"):
					body.apply_vulnerability(v_duration, v_mult)
		)
	elif item_id == "spike_mine_trap":
		var stats = item_def.get("stats", {})
		var damage = float(stats.get("damage", 10.0))
		var b_dur = float(stats.get("bleed_duration", 4.2))
		var b_stacks = int(stats.get("bleed_stacks", 2))
		var b_max = int(stats.get("bleed_max_stacks", 5))
		area.set_meta("is_triggered", false)
		
		area.body_entered.connect(func(body):
			if not body is Ball or area.get_meta("is_triggered", false): return
			if body.team_id != team_id and not body.is_dead:
				area.set_meta("is_triggered", true)
				# Trigger explosion effect via ball's helper if available
				if body.has_method("_spawn_world_effect_pulse"):
					body.call("_spawn_world_effect_pulse", body.global_position, Color(1.0, 0.3, 0.1, 0.9), 60.0, 0.3)
				
				# Deal damage and bleed
				body.take_damage(damage)
				body.apply_speed_bleed(b_stacks, b_dur, b_max)
				
				# One-time use: Remove the mine
				area.queue_free()
		)
	elif item_id == "prism_guide":
		var stats = item_def.get("stats", {})
		var speed_multiplier = float(stats.get("speed_multiplier", 1.2))
		area.area_entered.connect(func(other):
			if other.is_in_group("projectiles"):
				var source_ball = other.get("source_ball")
				var projectile_team_id := -999
				if source_ball != null and is_instance_valid(source_ball):
					projectile_team_id = int(source_ball.team_id)
				elif other.get("team_id") != null:
					projectile_team_id = int(other.get("team_id"))
				elif other.get("source_team_id") != null:
					projectile_team_id = int(other.get("source_team_id"))
				if projectile_team_id == -999 or projectile_team_id != team_id:
					return
				
				# Find nearest enemy ball
				var target = null
				var min_dist = 999999.0
				for b in balls:
					if is_instance_valid(b) and not b.is_dead:
						if projectile_team_id != -999 and b.team_id == projectile_team_id:
							continue
						
						var dist = other.global_position.distance_to(b.global_position)
						if dist < min_dist:
							min_dist = dist
							target = b
				
				if target:
					var desired_dir: Vector2 = (target.global_position - other.global_position).normalized()
					if desired_dir.length_squared() <= 0.001:
						return
					var current_speed := 0.0
					if other.get("velocity") != null:
						var current_velocity: Vector2 = other.get("velocity")
						current_speed = current_velocity.length()
						if other.get("speed") != null:
							current_speed = maxf(current_speed, float(other.get("speed")))
						other.set("velocity", desired_dir * maxf(1.0, current_speed) * speed_multiplier)
					if other.get("direction") != null:
						other.set("direction", desired_dir)
						if other.get("speed") != null:
							var boosted_speed := maxf(float(other.get("speed")) * speed_multiplier, 1.0)
							other.set("speed", boosted_speed)
					if other.has_meta("homing_target"):
						other.remove_meta("homing_target")
					if other.has_meta("homing_strength"):
						other.remove_meta("homing_strength")
					if other.get("rotation") != null:
						other.set("rotation", desired_dir.angle())
					
					# Visual feedback: subtle flash
					if other.has_method("queue_redraw"):
						other.queue_redraw()
		)
	elif item_id == "sandworm_maw":
		area.set_script(load("res://scripts/sandworm_maw.gd"))
		area.call("setup_fixture", item_def, team_id, avg_center)
	elif item_id == "gravity_anchor":
		var stats = item_def.get("stats", {})
		area.set_meta("next_trigger_time", 0.0)
		# We'll use a script for the anchor itself to handle the 10s cycle
		area.set_script(load("res://scripts/gravity_anchor_floor.gd"))
		area.call("setup_anchor", team_id, stats, avg_center)
	elif item_id == "wolftrap_jaw":
		var stats = item_def.get("stats", {})
		area.set_script(load("res://scripts/wolftrap_jaw_fixture.gd"))
		area.call("setup_trap", team_id, stats, avg_center)

	if not all_centers.is_empty():
		var label = Label.new()
		label.text = item_name
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = avg_center + Vector2(-100, (CombatDirector.GRID_CELL_SIZE.y * 0.78) * 0.5 + 4)
		label.size = Vector2(200, 20)
		_style_label(label, 14, UI_TEXT_COLOR.lerp(tint, 0.5), 2)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		area.add_child(label)
		
	arena_node.add_child(area)

func _launch_rolling_log(pos: Vector2, direction: Vector2, team: int, stats: Dictionary) -> void:
	if rolling_log_projectile_script == null:
		return
	var log = rolling_log_projectile_script.new()
	log.position = pos
	log.velocity = direction * float(stats.get("speed", 950.0))
	log.team_id = team
	log.damage = float(stats.get("damage", 12.0))
	log.knockback = float(stats.get("knockback", 1200.0))
	log.width = float(stats.get("width", 160.0))
	log.lifetime = float(stats.get("duration", 2.5))
	arena_node.add_child(log)

func _spawn_martyr_thorns_pillar(pos: Vector2, team_id: int, source_ball: Ball) -> void:
	var item_def := ItemCatalog.get_item("martyr_thorns")
	var stats: Dictionary = item_def.get("stats", {})
	var pillar := StaticBody2D.new()
	pillar.set_script(load("res://scripts/martyr_thorns_pillar.gd"))
	pillar.global_position = _find_nearest_open_fixture_cell_world_pos(team_id, pos)
	pillar.team_id = team_id
	pillar.source_ball = source_ball
	pillar.needle_interval = float(stats.get("needle_interval", 1.6))
	pillar.needle_damage = float(stats.get("needle_damage", 2.2))
	pillar.needle_speed = float(stats.get("needle_speed", 420.0))
	pillar.needle_turn_speed = float(stats.get("needle_turn_speed", 1.55))
	pillar.bleed_duration = float(stats.get("bleed_duration", 4.2))
	pillar.bleed_max_stacks = int(stats.get("bleed_max_stacks", 3))
	arena_node.add_child(pillar)

func _fixture_plan_to_local_cells(shape_cells: Array, origin_cell: Vector2i, anchor: Vector2, mirror_x: bool) -> Array[Vector2]:
	var local_cells: Array[Vector2] = []
	var cell_size := CombatDirector.GRID_CELL_SIZE
	for raw_cell in shape_cells:
		var cell := BoardState._read_cell(raw_cell)
		# `shape_cells` is already normalized local shape data.
		# `anchor` is the world-space center of the origin cell, so we only need local offsets here.
		var offset_x := float(cell.x) * cell_size.x
		var offset_y := float(cell.y) * cell_size.y
		if mirror_x:
			# For central symmetry (point symmetry), flip both X and Y offsets for the opponent
			offset_x *= -1.0
			offset_y *= -1.0
		local_cells.append(anchor + Vector2(offset_x, offset_y))
	return local_cells

func _build_collision_shapes_from_cells(body: Node2D, cells: Array, cell_size: float) -> void:
	var r := cell_size / 2.0
	var cell_set := {}
	for pos in cells:
		var p := Vector2(pos)
		cell_set[p] = true

	var make_fillet = func(corner_pos: Vector2, dir_x: float, dir_y: float):
		var poly = CollisionPolygon2D.new()
		var pts = PackedVector2Array()
		pts.append(corner_pos)
		var circle_center = corner_pos + Vector2(dir_x * r, dir_y * r)
		var start_angle = Vector2(-dir_x, 0).angle()
		var end_angle = Vector2(0, -dir_y).angle()
		var steps := 8
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var angle := lerp_angle(start_angle, end_angle, t)
			pts.append(circle_center + Vector2(cos(angle), sin(angle)) * r)
		poly.polygon = pts
		return poly

	for cell in cells:
		var center := Vector2(cell)
		var circle = CollisionShape2D.new()
		var circle_shape = CircleShape2D.new()
		circle_shape.radius = r
		circle.shape = circle_shape
		circle.position = center
		body.add_child(circle)

		if cell_set.has(center + Vector2(cell_size, 0)):
			var rect_h = CollisionShape2D.new()
			var shape_h = RectangleShape2D.new()
			shape_h.size = Vector2(cell_size, cell_size)
			rect_h.shape = shape_h
			rect_h.position = center + Vector2(r, 0)
			body.add_child(rect_h)

		if cell_set.has(center + Vector2(0, cell_size)):
			var rect_v = CollisionShape2D.new()
			var shape_v = RectangleShape2D.new()
			shape_v.size = Vector2(cell_size, cell_size)
			rect_v.shape = shape_v
			rect_v.position = center + Vector2(0, r)
			body.add_child(rect_v)

		if cell_set.has(center + Vector2(cell_size, 0)) and cell_set.has(center + Vector2(0, cell_size)) and cell_set.has(center + Vector2(cell_size, cell_size)):
			var rect_center = CollisionShape2D.new()
			var shape_center = RectangleShape2D.new()
			shape_center.size = Vector2(cell_size, cell_size)
			rect_center.shape = shape_center
			rect_center.position = center + Vector2(r, r)
			body.add_child(rect_center)

		var right := cell_set.has(center + Vector2(cell_size, 0))
		var left := cell_set.has(center + Vector2(-cell_size, 0))
		var down := cell_set.has(center + Vector2(0, cell_size))
		var up := cell_set.has(center + Vector2(0, -cell_size))
		var down_right := cell_set.has(center + Vector2(cell_size, cell_size))
		var down_left := cell_set.has(center + Vector2(-cell_size, cell_size))
		var up_right := cell_set.has(center + Vector2(cell_size, -cell_size))
		var up_left := cell_set.has(center + Vector2(-cell_size, -cell_size))

		if right and down and not down_right:
			body.add_child(make_fillet.call(center + Vector2(r, r), 1.0, 1.0))
		if left and down and not down_left:
			body.add_child(make_fillet.call(center + Vector2(-r, r), -1.0, 1.0))
		if right and up and not up_right:
			body.add_child(make_fillet.call(center + Vector2(r, -r), 1.0, -1.0))
		if left and up and not up_left:
			body.add_child(make_fillet.call(center + Vector2(-r, -r), -1.0, -1.0))

func _build_composite_visual_from_cells(body: Node2D, cells: Array, cell_size: float, tint: Color, glow: Color, item_id: String = "") -> void:
	var visual_root := Node2D.new()
	visual_root.modulate = Color(1.0, 1.0, 1.0, tint.a)
	body.add_child(visual_root)
	var fill_tint := Color(tint.r, tint.g, tint.b, 1.0)
	var outline_glow := Color(glow.r, glow.g, glow.b, 1.0)
	
	# Use specific colors for arena fixtures if configured, otherwise use tint
	var final_fill_color := fill_tint
	if item_id != "" and FIXTURE_STYLE_CONFIGS.has(item_id):
		final_fill_color = FIXTURE_STYLE_CONFIGS[item_id].get("base_color", fill_tint)

	var r := cell_size / 2.0
	var cell_set := {}
	for pos in cells:
		cell_set[Vector2(pos)] = true
	var shape_polygons: Array = []

	for cell in cells:
		var center := Vector2(cell)
		shape_polygons.append(_translate_polygon(_get_circle_points(r, 24), center))

		if cell_set.has(center + Vector2(cell_size, 0)):
			shape_polygons.append(_make_rect_polygon(center + Vector2(r, 0), Vector2(r, r)))

		if cell_set.has(center + Vector2(0, cell_size)):
			shape_polygons.append(_make_rect_polygon(center + Vector2(0, r), Vector2(r, r)))

		if cell_set.has(center + Vector2(cell_size, 0)) and cell_set.has(center + Vector2(0, cell_size)) and cell_set.has(center + Vector2(cell_size, cell_size)):
			shape_polygons.append(_make_rect_polygon(center + Vector2(r, r), Vector2(r, r)))

		var right := cell_set.has(center + Vector2(cell_size, 0))
		var left := cell_set.has(center + Vector2(-cell_size, 0))
		var down := cell_set.has(center + Vector2(0, cell_size))
		var up := cell_set.has(center + Vector2(0, -cell_size))
		var down_right := cell_set.has(center + Vector2(cell_size, cell_size))
		var down_left := cell_set.has(center + Vector2(-cell_size, cell_size))
		var up_right := cell_set.has(center + Vector2(cell_size, -cell_size))
		var up_left := cell_set.has(center + Vector2(-cell_size, -cell_size))

		if right and down and not down_right:
			shape_polygons.append(_make_corner_fillet_polygon(center + Vector2(r, r), 1.0, 1.0, r))
		if left and down and not down_left:
			shape_polygons.append(_make_corner_fillet_polygon(center + Vector2(-r, r), -1.0, 1.0, r))
		if right and up and not up_right:
			shape_polygons.append(_make_corner_fillet_polygon(center + Vector2(r, -r), 1.0, -1.0, r))
		if left and up and not up_left:
			shape_polygons.append(_make_corner_fillet_polygon(center + Vector2(-r, -r), -1.0, -1.0, r))

	var merged_polygons := _merge_visual_polygons(shape_polygons)
	for polygon in merged_polygons:
		if polygon.size() < 3:
			continue
		var fill := Polygon2D.new()
		fill.color = final_fill_color
		fill.polygon = polygon
		visual_root.add_child(fill)
		_add_outline_loop(visual_root, polygon, outline_glow)

func _translate_polygon(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var translated := PackedVector2Array()
	for point in points:
		translated.append(point + offset)
	return translated

func _make_rect_polygon(center: Vector2, half_extents: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(-half_extents.x, -half_extents.y),
		center + Vector2(half_extents.x, -half_extents.y),
		center + Vector2(half_extents.x, half_extents.y),
		center + Vector2(-half_extents.x, half_extents.y),
	])

func _make_corner_fillet_polygon(corner_pos: Vector2, dir_x: float, dir_y: float, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(corner_pos)
	var circle_center = corner_pos + Vector2(dir_x * radius, dir_y * radius)
	var start_angle = Vector2(-dir_x, 0).angle()
	var end_angle = Vector2(0, -dir_y).angle()
	var steps := 12
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle := lerp_angle(start_angle, end_angle, t)
		pts.append(circle_center + Vector2(cos(angle), sin(angle)) * radius)
	return pts

func _merge_visual_polygons(polygons: Array) -> Array:
	var merged: Array = []
	for raw_polygon in polygons:
		var candidate: PackedVector2Array = raw_polygon
		if candidate.size() < 3:
			continue
		var index := 0
		while index < merged.size():
			var union: Array = Geometry2D.merge_polygons(merged[index], candidate)
			if union.size() == 1:
				candidate = union[0]
				merged.remove_at(index)
				index = 0
				continue
			index += 1
		merged.append(candidate)
	return merged

func _add_outline_loop(body: Node2D, polygon: PackedVector2Array, color: Color) -> void:
	var outline := Line2D.new()
	outline.default_color = color
	outline.width = 2.0
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	outline.closed = true
	outline.points = polygon
	body.add_child(outline)

func _collect_pseudo_fixture_rewards() -> String:
	var earned_gold := 0
	for child in arena_node.get_children():
		if not child.is_in_group("pseudo_fixture"):
			continue
		var fixture := child as StaticBody2D
		if fixture == null:
			continue
		if str(fixture.get_meta("item_id", "")) != "coin_ladybug":
			continue
		var pending_count := int(fixture.get_meta("coin_pending_0", 0))
		earned_gold += pending_count
	if earned_gold > 0:
		pseudo_run_state.add_gold(earned_gold)
		return "投币瓢虫在这场自测后产出 %d 金。" % earned_gold
	return ""

func _find_fighter_index_by_name(fighter_name: String) -> int:
	for index in range(fighters_data.size()):
		if str(fighters_data[index].get("name", "")) == fighter_name:
			return index
	return -1

func _return_from_pseudo_match() -> void:
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.visible = false
	pseudo_in_self_test = false
	_cleanup_finished_match()
	var previous_status := pseudo_build_status_text
	var payout: int = pseudo_run_state.begin_shop_round()
	pseudo_shop_system.refill_shop(pseudo_run_state)
	var status_parts: PackedStringArray = []
	if previous_status != "":
		status_parts.append(previous_status)
	status_parts.append("新回合开始：获得 %d 金，商店已刷新。" % payout)
	pseudo_build_status_text = "\n".join(status_parts)
	_show_shop_build_phase()

func _pick_random_enemy_mods(round_idx: int) -> Array:
	var mods := []
	var mod_count := 0
	if round_idx >= 7: mod_count = 3
	elif round_idx >= 4: mod_count = 2
	elif round_idx >= 2: mod_count = 1
	
	if mod_count == 0:
		return mods
		
	var pool: Array[String] = []
	pool.append_array(CombatDirector.EASY_MOD_POOL)
	if round_idx >= 4:
		pool.append_array(CombatDirector.MID_MOD_POOL)
	if round_idx >= 7:
		pool.append_array(CombatDirector.HARD_MOD_POOL)
		
	pool.shuffle()
	for i in range(min(mod_count, pool.size())):
		mods.append({"item_id": pool[i]})
	return mods

func _ready() -> void:
	add_to_group("game_manager")
	_load_fighters_data()
	Engine.time_scale = 1.0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_build_arena()
	_style_hud()
	_build_fight_pause_ui()
	_bootstrap_pseudo_pvp_foundation()
	_show_menu()

func _get_actual_fighters_path() -> String:
	var internal_path := "res://data/fighters.json"
	if OS.has_feature("editor"):
		return internal_path
	else:
		return OS.get_executable_path().get_base_dir().path_join("fighters.json")

func _load_fighters_data() -> void:
	var path := _get_actual_fighters_path()
	if not FileAccess.file_exists(path):
		var internal_path := "res://data/fighters.json"
		if path != internal_path and FileAccess.file_exists(internal_path):
			path = internal_path
		else:
			fighters_data = FIGHTERS # Fallback to constant
			return
		
	var json_text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("fighters"):
		var raw_list = parsed.get("fighters", [])
		fighters_data.clear()
		for raw_f in raw_list:
			var f: Dictionary = raw_f.duplicate(true)
			# Convert [r,g,b,a] array back to Color
			if f.has("color") and typeof(f["color"]) == TYPE_ARRAY:
				var c = f["color"]
				f["color"] = Color(c[0], c[1], c[2], c[3])
			if f.has("weapon_color") and typeof(f["weapon_color"]) == TYPE_ARRAY:
				var c = f["weapon_color"]
				f["weapon_color"] = Color(c[0], c[1], c[2], c[3])
			fighters_data.append(f)
	else:
		fighters_data = FIGHTERS

func _save_fighters_data() -> void:
	var path := _get_actual_fighters_path()
	var export_list := []
	for f in fighters_data:
		var copy = f.duplicate(true)
		# Convert Color to [r,g,b,a] array for JSON
		if copy.has("color") and typeof(copy["color"]) == TYPE_COLOR:
			var c = copy["color"]
			copy["color"] = [c.r, c.g, c.b, c.a]
		if copy.has("weapon_color") and typeof(copy["weapon_color"]) == TYPE_COLOR:
			var c = copy["weapon_color"]
			copy["weapon_color"] = [c.r, c.g, c.b, c.a]
		export_list.append(copy)
		
	var data := {"fighters": export_list}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))
		file.close()
	else:
		printerr("[GameManager] Failed to save fighters to %s" % path)

func _bootstrap_pseudo_pvp_foundation() -> void:
	pseudo_run_state = RunState.new()
	pseudo_combat_director = CombatDirector.new()
	pseudo_shop_system = ShopSystem.new()
	pseudo_item_catalog = ItemCatalog.get_all_items()
	if pseudo_item_catalog.is_empty():
		printerr("[PseudoPvp] Item catalog is empty")

func _physics_process(delta: float) -> void:
	if state != State.FIGHTING or not match_active:
		return
	match_time += delta
	if gravity_ramp_time <= 0.0:
		current_gravity = max_gravity
	else:
		var t = clampf(match_time / gravity_ramp_time, 0.0, 1.0)
		current_gravity = lerpf(initial_gravity, max_gravity, t)
	# Gravity removed as requested
	# for ball in balls:
	# 	if is_instance_valid(ball) and not ball.is_dead:
	# 		ball.apply_central_force(Vector2(0, current_gravity * ball.mass))
	_update_emperor_grid(delta)
	_update_mud_zones(delta)
	_update_stats()

func _input(event: InputEvent) -> void:
	if state == State.SHOP_BUILD and is_instance_valid(menu_node):
		if event is InputEventKey:
			var build_key := event as InputEventKey
			if build_key.pressed and not build_key.echo:
				if (build_key.physical_keycode == KEY_R or build_key.physical_keycode == KEY_E) and pseudo_pending_shop_entry_id != "":
					_rotate_pending_pseudo_item(1)
					return
				if build_key.physical_keycode == KEY_Q and pseudo_pending_shop_entry_id != "":
					_rotate_pending_pseudo_item(-1)
					return
				if build_key.physical_keycode == KEY_ESCAPE and pseudo_pending_shop_entry_id != "":
					pseudo_pending_shop_entry_id = ""
					pseudo_pending_rotation = 0
					_update_pseudo_placement_preview()
					pseudo_build_status_text = "已取消当前背包选中。"
					_build_shop_build_ui()
					return
	if state == State.DEBUG_BUILD and is_instance_valid(menu_node):
		if event is InputEventKey:
			var debug_key := event as InputEventKey
			if debug_key.pressed and not debug_key.echo:
				if (debug_key.physical_keycode == KEY_R or debug_key.physical_keycode == KEY_E) and debug_pending_inventory_id != "":
					debug_pending_rotation = posmod(debug_pending_rotation + 1, 4)
					_build_debug_build_ui()
					return
				if debug_key.physical_keycode == KEY_Q and debug_pending_inventory_id != "":
					debug_pending_rotation = posmod(debug_pending_rotation - 1, 4)
					_build_debug_build_ui()
					return
				if debug_key.physical_keycode == KEY_ESCAPE and debug_pending_inventory_id != "":
					debug_pending_inventory_id = ""
					debug_pending_rotation = 0
					debug_build_status_text = "已取消当前调试摆放选中。"
					_build_debug_build_ui()
					return
	if event.is_action_pressed("ui_accept") and state == State.FIGHTING:
		if not match_active or ((pseudo_in_self_test or debug_in_match) and is_instance_valid(fight_result_return_button) and fight_result_return_button.visible):
			if debug_in_match:
				_return_from_debug_match()
			elif pseudo_in_self_test or pseudo_run_active:
				_return_from_pseudo_match()
			else:
				_show_menu()
			return
	if state == State.FIGHTING and match_active and event is InputEventKey:
		var fight_key := event as InputEventKey
		if fight_key.pressed and not fight_key.echo and fight_key.physical_keycode == KEY_ESCAPE:
			_toggle_fight_pause()
			return
	if state != State.FIGHTING or not run_active or not match_active:
		return

func _update_emperor_grid(delta: float) -> void:
	if not match_active or not _has_emperor():
		emperor_cleansing_timer = 0.0
		emperor_warning_timer = 0.0
		is_emperor_warning = false
		active_grid_cells.clear()
		return

	if is_emperor_warning:
		emperor_warning_timer -= delta
		if emperor_warning_timer <= 0.0:
			_trigger_emperor_blast()
			is_emperor_warning = false
			emperor_cleansing_timer = EMPEROR_CLEANSE_INTERVAL
		queue_redraw()
	else:
		emperor_cleansing_timer -= delta
		if emperor_cleansing_timer <= 0.0:
			_start_emperor_warning()

func _has_emperor() -> bool:
	for ball in balls:
		if is_instance_valid(ball) and not ball.is_dead and ball.is_emperor_type:
			return true
	return false

func _start_emperor_warning() -> void:
	is_emperor_warning = true
	emperor_warning_timer = EMPEROR_WARNING_DURATION
	active_grid_cells.clear()
	
	var all_cells = range(9)
	all_cells.shuffle()
	
	for i in range(min(emperor_cleansing_count, 6)):
		active_grid_cells.append(all_cells[i])
	
	# Increase count for next time
	emperor_cleansing_count = min(emperor_cleansing_count + 1, 6)
	queue_redraw()

func _trigger_emperor_blast() -> void:
	var cell_size = arena_size / 3.0
	var arena_top_left = -arena_size / 2.0
	
	var emperor_ball = _find_emperor_ball()
	var has_scorched_earth = is_instance_valid(emperor_ball) and emperor_ball.has_emperor_scorched_earth

	for cell_index in active_grid_cells:
		var row = cell_index / 3
		var col = cell_index % 3
		var cell_rect = Rect2(arena_top_left + Vector2(col * cell_size.x, row * cell_size.y), cell_size)
		var cell_center = cell_rect.get_center()
		
		if has_scorched_earth:
			mud_zones[cell_index] = 5.0 # 5 seconds of scorched earth

		# Apply damage and impulse to balls in this cell
		for ball in balls:
			if not is_instance_valid(ball) or ball.is_dead:
				continue
			
			if cell_rect.has_point(ball.global_position):
				if not ball.is_emperor_type:
					ball.take_damage(EMPEROR_BLAST_DAMAGE)
				var blast_dir = (ball.global_position - cell_center).normalized()
				if blast_dir.length() < 0.1:
					blast_dir = Vector2.UP.rotated(randf() * TAU)
				if ball.has_method("apply_external_impulse"):
					ball.apply_external_impulse(blast_dir * EMPEROR_BLAST_IMPULSE)
				else:
					ball.apply_central_impulse(blast_dir * EMPEROR_BLAST_IMPULSE)
	
	active_grid_cells.clear()
	queue_redraw()

func _find_emperor_ball() -> Ball:
	for ball in balls:
		if is_instance_valid(ball) and not ball.is_dead and ball.is_emperor_type:
			return ball
	return null

func _update_mud_zones(delta: float) -> void:
	if mud_zones.is_empty():
		return
		
	var cell_size = arena_size / 3.0
	var arena_top_left = -arena_size / 2.0
	var expired = []
	
	for cell_index in mud_zones:
		mud_zones[cell_index] -= delta
		if mud_zones[cell_index] <= 0:
			expired.append(cell_index)
		else:
			var row = cell_index / 3
			var col = cell_index % 3
			var cell_rect = Rect2(arena_top_left + Vector2(col * cell_size.x, row * cell_size.y), cell_size)
			
			for ball in balls:
				if not is_instance_valid(ball) or ball.is_dead or ball.is_emperor_type:
					continue
				if cell_rect.has_point(ball.global_position):
					# Scorched Earth effect: slow and dot
					if not ball.runtime_contact_mods.has("leaden_heart"):
						ball.linear_velocity *= (1.0 - delta * 2.5)
					ball.take_damage(4.0 * delta)
	
	for cell in expired:
		mud_zones.erase(cell)
	queue_redraw()

func _draw_mud_zones() -> void:
	if mud_zones.is_empty():
		return
	var cell_size = arena_size / 3.0
	var arena_top_left = -arena_size / 2.0
	var mud_color = Color(0.4, 0.25, 0.1, 0.45)
	for cell_index in mud_zones:
		var row = cell_index / 3
		var col = cell_index % 3
		var cell_rect = Rect2(arena_top_left + Vector2(col * cell_size.x, row * cell_size.y), cell_size)
		draw_rect(cell_rect, mud_color, true)
		# Draw bubbling or rough texture? Simple dots for now
		for i in range(12):
			var rx = randf_range(cell_rect.position.x, cell_rect.end.x)
			var ry = randf_range(cell_rect.position.y, cell_rect.end.y)
			draw_circle(Vector2(rx, ry), randf_range(4.0, 10.0), Color(0.3, 0.18, 0.08, 0.35))

func _draw_emperor_grid() -> void:
	if not is_emperor_warning:
		return
		
	var cell_size = arena_size / 3.0
	var arena_top_left = -arena_size / 2.0
	
	# Draw active cells
	var warn_color = Color(1.0, 0.1, 0.1, 0.3)
	# Flash effect
	if fmod(emperor_warning_timer, 0.4) < 0.2:
		warn_color.a = 0.5
		
	for cell_index in active_grid_cells:
		var row = cell_index / 3
		var col = cell_index % 3
		var cell_rect = Rect2(arena_top_left + Vector2(col * cell_size.x, row * cell_size.y), cell_size)
		draw_rect(cell_rect, warn_color, true)
		# Draw border for active cell
		draw_rect(cell_rect, Color(1, 0, 0, 0.8), false, 4.0)

func _draw() -> void:
	if state != State.FIGHTING:
		return
		
	_draw_mud_zones()

	if _has_emperor():
		_draw_emperor_grid()

func _build_arena() -> void:
	var wall_color = Color(0.25, 0.25, 0.3)
	_create_wall(Vector2(0, -arena_size.y / 2.0 - wall_thickness / 2.0), Vector2(arena_size.x + wall_thickness * 2, wall_thickness), wall_color)
	_create_wall(Vector2(0, arena_size.y / 2.0 + wall_thickness / 2.0), Vector2(arena_size.x + wall_thickness * 2, wall_thickness), wall_color)
	_create_wall(Vector2(-arena_size.x / 2.0 - wall_thickness / 2.0, 0), Vector2(wall_thickness, arena_size.y), wall_color)
	_create_wall(Vector2(arena_size.x / 2.0 + wall_thickness / 2.0, 0), Vector2(wall_thickness, arena_size.y), wall_color)

func _create_wall(pos: Vector2, size: Vector2, color: Color) -> void:
	var body = StaticBody2D.new()
	body.add_to_group("arena_boundary")
	body.position = pos
	body.collision_layer = 4
	body.collision_mask = 0
	var wall_mat = PhysicsMaterial.new()
	wall_mat.bounce = 1.0
	wall_mat.friction = 0.0
	wall_mat.rough = false
	wall_mat.absorbent = false
	body.physics_material_override = wall_mat
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	var visual = ColorRect.new()
	visual.size = size
	visual.position = -size / 2.0
	visual.color = color
	body.add_child(visual)
	arena_node.add_child(body)

func _style_hud() -> void:
	_style_label(result_label, 34, UI_TEXT_COLOR, 5)
	_style_label(restart_label, 22, UI_MUTED_TEXT_COLOR, 4)
	
	if fight_result_return_button == null:
		fight_result_return_button = Button.new()
		fight_result_return_button.name = "FightResultReturnButton"
		fight_result_return_button.text = "返回准备阶段"
		fight_result_return_button.custom_minimum_size = Vector2(240, 60)
		fight_result_return_button.visible = false
		fight_result_return_button.process_mode = Node.PROCESS_MODE_ALWAYS
		fight_result_return_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		fight_result_return_button.position = Vector2(-120, -140)
		fight_result_return_button.pressed.connect(_on_fight_result_return_pressed)
		_style_button(fight_result_return_button, Color(0.42, 0.72, 0.92))
		$UI.add_child(fight_result_return_button)
	
	var viewport_width := get_viewport_rect().size.x
	
	_style_label(left_stats, 18, UI_TEXT_COLOR, 4)
	left_stats.custom_minimum_size = Vector2(340, 400)
	left_stats.position = Vector2(24, 84)
	left_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	_style_label(right_stats, 18, UI_TEXT_COLOR, 4)
	right_stats.custom_minimum_size = Vector2(340, 400)
	# Position relative to screen width: width - margin - label_width
	right_stats.position = Vector2(viewport_width - 24 - 340, 84)
	right_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _style_label(control: Control, font_size: int, font_color: Color, outline_size: int = 2) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_theme_font_size_override("font_size", font_size)
	control.add_theme_constant_override("outline_size", outline_size)
	control.add_theme_color_override("font_color", font_color)
	control.add_theme_color_override("font_outline_color", UI_OUTLINE_COLOR)

func _style_button(button: Button, accent: Color) -> void:
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_constant_override("outline_size", 2)
	button.add_theme_color_override("font_color", UI_TEXT_COLOR)
	button.add_theme_color_override("font_outline_color", UI_OUTLINE_COLOR)
	button.add_theme_stylebox_override("normal", _make_button_style(UI_PANEL_COLOR, accent))
	button.add_theme_stylebox_override("hover", _make_button_style(UI_PANEL_COLOR.lightened(0.05), accent.lightened(0.1)))
	button.add_theme_stylebox_override("pressed", _make_button_style(UI_PANEL_COLOR.darkened(0.08), accent))
	button.add_theme_stylebox_override("focus", _make_button_style(UI_PANEL_COLOR, accent.lightened(0.2)))

func _get_circle_points(radius: float, segments: int = 16) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(segments):
		var angle := float(i) / float(segments) * TAU
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points

func _build_fight_pause_ui() -> void:
	fight_ui_root = Control.new()
	fight_ui_root.name = "FightUiRoot"
	fight_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	fight_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fight_ui_root.process_mode = Node.PROCESS_MODE_ALWAYS
	$UI.add_child(fight_ui_root)

	# Speed Controls
	fight_speed_container = HBoxContainer.new()
	fight_speed_container.name = "FightSpeedContainer"
	fight_speed_container.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	# Position it to the left of the pause button
	fight_speed_container.position = Vector2(-540, 18)
	fight_speed_container.size = Vector2(390, 40)
	fight_speed_container.visible = false
	fight_speed_container.alignment = BoxContainer.ALIGNMENT_END
	fight_speed_container.add_theme_constant_override("separation", 6)
	fight_speed_container.process_mode = Node.PROCESS_MODE_ALWAYS
	fight_ui_root.add_child(fight_speed_container)

	var speeds = [0.25, 0.5, 0.75, 1.0, 2.0, 4.0]
	for s in speeds:
		var btn = Button.new()
		btn.text = str(s) + "x"
		btn.custom_minimum_size = Vector2(54, 34)
		btn.pressed.connect(_change_user_time_scale.bind(s))
		_style_button(btn, Color(0.42, 0.65, 0.82))
		fight_speed_container.add_child(btn)
		fight_speed_buttons[s] = btn
	
	_refresh_speed_button_styles()

	fight_pause_button = Button.new()
	fight_pause_button.name = "FightPauseButton"
	fight_pause_button.text = "暂停"
	fight_pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fight_pause_button.position = Vector2(-138, 18)
	fight_pause_button.size = Vector2(118, 40)
	fight_pause_button.visible = false
	fight_pause_button.mouse_filter = Control.MOUSE_FILTER_STOP
	fight_pause_button.process_mode = Node.PROCESS_MODE_ALWAYS
	fight_pause_button.pressed.connect(_toggle_fight_pause)
	_style_button(fight_pause_button, Color(0.88, 0.72, 0.46))
	fight_ui_root.add_child(fight_pause_button)

	fight_pause_overlay = Control.new()
	fight_pause_overlay.name = "FightPauseOverlay"
	fight_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	fight_pause_overlay.visible = false
	fight_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	fight_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	fight_ui_root.add_child(fight_pause_overlay)

	var overlay_bg := ColorRect.new()
	overlay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_bg.color = Color(0.04, 0.05, 0.07, 0.72)
	fight_pause_overlay.add_child(overlay_bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-190, -150)
	panel.size = Vector2(380, 300)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	fight_pause_overlay.add_child(panel)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 14)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(root)

	var title := Label.new()
	title.text = "战斗已暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size = Vector2(0, 40)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(title, 28, UI_TEXT_COLOR, 5)
	root.add_child(title)

	var sub := Label.new()
	sub.text = "你可以继续战斗，或直接返回主菜单。"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(0, 44)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(sub, 18, UI_MUTED_TEXT_COLOR, 4)
	root.add_child(sub)

	var resume_button := Button.new()
	resume_button.text = "继续战斗"
	resume_button.custom_minimum_size = Vector2(0, 48)
	resume_button.mouse_filter = Control.MOUSE_FILTER_STOP
	resume_button.process_mode = Node.PROCESS_MODE_ALWAYS
	resume_button.pressed.connect(_resume_fight_from_pause)
	_style_button(resume_button, Color(0.54, 0.82, 0.62))
	root.add_child(resume_button)

	var win_button := Button.new()
	win_button.text = _ui_text("window_mode")
	win_button.custom_minimum_size = Vector2(0, 48)
	win_button.mouse_filter = Control.MOUSE_FILTER_STOP
	win_button.process_mode = Node.PROCESS_MODE_ALWAYS
	win_button.pressed.connect(_toggle_window_mode)
	_style_button(win_button, Color(0.42, 0.72, 0.80))
	root.add_child(win_button)

	var menu_button := Button.new()
	menu_button.text = "返回主菜单"
	menu_button.custom_minimum_size = Vector2(0, 48)
	menu_button.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_button.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_button.pressed.connect(_return_to_menu_from_pause)
	_style_button(menu_button, Color(0.82, 0.62, 0.62))
	root.add_child(menu_button)

func _is_fight_pause_open() -> bool:
	return is_instance_valid(fight_pause_overlay) and fight_pause_overlay.visible

func _set_fight_pause_button_visible(visible: bool) -> void:
	if is_instance_valid(fight_pause_button):
		fight_pause_button.visible = visible
	if is_instance_valid(fight_speed_container):
		fight_speed_container.visible = visible

func _change_user_time_scale(scale: float) -> void:
	user_time_scale = scale
	Engine.time_scale = user_time_scale
	_refresh_speed_button_styles()

func _refresh_speed_button_styles() -> void:
	for s in fight_speed_buttons:
		var btn = fight_speed_buttons[s] as Button
		if btn == null or not is_instance_valid(btn):
			continue
		if abs(s - user_time_scale) < 0.01:
			_style_button(btn, Color(0.92, 0.82, 0.32)) # Gold for active
		else:
			_style_button(btn, Color(0.42, 0.65, 0.82)) # Normal blue

func _close_fight_pause() -> void:
	if is_instance_valid(fight_pause_overlay):
		fight_pause_overlay.visible = false
	if is_instance_valid(fight_pause_button):
		fight_pause_button.text = "暂停"
	get_tree().paused = false

func _toggle_fight_pause() -> void:
	if state != State.FIGHTING or not match_active:
		return
	if _is_fight_pause_open():
		_resume_fight_from_pause()
		return
	if is_instance_valid(fight_pause_overlay):
		fight_pause_overlay.visible = true
	if is_instance_valid(fight_pause_button):
		fight_pause_button.text = "继续"
	get_tree().paused = true

func _resume_fight_from_pause() -> void:
	_close_fight_pause()

func _return_to_menu_from_pause() -> void:
	_close_fight_pause()
	_show_menu()

func _make_button_style(fill_color: Color, border_color: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = border_color
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

func _style_grid_cell(button: Button, accent: Color) -> void:
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_color_override("font_color", UI_TEXT_COLOR)
	button.add_theme_stylebox_override("normal", _make_grid_cell_style(UI_PANEL_COLOR, accent))
	button.add_theme_stylebox_override("hover", _make_grid_cell_style(UI_PANEL_COLOR.lightened(0.08), accent.lightened(0.15)))
	button.add_theme_stylebox_override("pressed", _make_grid_cell_style(UI_PANEL_COLOR.darkened(0.08), accent))
	button.add_theme_stylebox_override("focus", _make_grid_cell_style(UI_PANEL_COLOR, accent.lightened(0.2)))

func _make_grid_cell_style(fill_color: Color, border_color: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border_color
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_right = 0
	style.corner_radius_bottom_left = 0
	style.content_margin_left = 1
	style.content_margin_right = 1
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style

func _clear_balls() -> void:
	for ball in balls:
		if is_instance_valid(ball):
			ball.queue_free()
	balls.clear()
	player_active_ball = null
	enemy_active_ball = null
	_clear_arena_effects()

func _clear_arena_effects() -> void:
	for child in arena_node.get_children():
		if child is Ball:
			continue
		if child is Node and child.is_in_group("arena_boundary"):
			continue
		child.queue_free()

func _show_game_over(is_victory: bool) -> void:
	match_active = false
	_cleanup_finished_match(null)
	
	# Clear UI and show final screen
	if is_instance_valid(menu_node):
		menu_node.queue_free()
	
	menu_node = Control.new()
	menu_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)
	
	var bg = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 0.85)
	menu_node.add_child(bg)
	
	var vbc = VBoxContainer.new()
	vbc.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbc.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_node.add_child(vbc)
	
	var title = Label.new()
	title.text = "最终胜利！" if is_victory else "气数已尽..."
	title.add_theme_font_size_override("font_size", 72)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbc.add_child(title)
	
	var sub = Label.new()
	sub.text = "你成功收集了 10 个奖杯，成为了竞技场的传说。" if is_victory else "你的生命值已耗尽，旅途在此终结。"
	sub.add_theme_font_size_override("font_size", 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbc.add_child(sub)
	
	var spacer = Control.new()
	spacer.custom_minimum_size.y = 40
	vbc.add_child(spacer)
	
	var btn = Button.new()
	btn.text = "返回主菜单"
	btn.custom_minimum_size = Vector2(240, 60)
	btn.process_mode = Node.PROCESS_MODE_ALWAYS
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.pressed.connect(_show_menu)
	vbc.add_child(btn)
	_style_button(btn, Color(0.82, 0.62, 0.62))
	btn.grab_focus()
	
	# Reset state
	pseudo_run_active = false
	pseudo_in_self_test = false

func _cleanup_finished_match(preserve_ball: Ball = null) -> void:
	_close_fight_pause()
	_set_fight_pause_button_visible(false)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_clear_arena_effects()
	var kept_balls: Array[Ball] = []
	for ball in balls:
		if not is_instance_valid(ball):
			continue
		ball.reset_combat_state()
		if preserve_ball != null and ball == preserve_ball and not ball.is_dead:
			ball.set_deferred("freeze", true)
			ball.set_deferred("linear_velocity", Vector2.ZERO)
			ball.set_deferred("angular_velocity", 0.0)
			kept_balls.append(ball)
			continue
		ball.call_deferred("queue_free")
	balls = kept_balls
	player_active_ball = null
	enemy_active_ball = null
	_update_stats()

func _free_menu() -> void:
	menu_preview_ball = null
	pseudo_tooltip_panel = null
	pseudo_tooltip_body_label = null
	_pseudo_placement_preview_node = null
	if is_instance_valid(menu_node):
		menu_node.queue_free()
	menu_node = null

func _begin_match() -> void:
	_free_menu()
	mud_zones.clear()
	_close_fight_pause()
	Engine.time_scale = user_time_scale
	state = State.FIGHTING
	match_active = true
	match_time = 0.0
	match_lucky_coins = 0
	current_gravity = initial_gravity
	emperor_cleansing_timer = EMPEROR_CLEANSE_INTERVAL
	emperor_warning_timer = 0.0
	emperor_cleansing_count = 1
	is_emperor_warning = false
	active_grid_cells.clear()
	result_label.text = ""
	restart_label.text = ""
	restart_label.visible = false
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.text = "返回准备阶段"
	left_stats.text = ""
	right_stats.text = ""
	_set_fight_pause_button_visible(true)

func _show_menu() -> void:
	_close_fight_pause()
	_set_fight_pause_button_visible(false)
	Engine.time_scale = 1.0
	user_time_scale = 1.0
	if is_instance_valid(fight_result_return_button):
		fight_result_return_button.visible = false
	_refresh_speed_button_styles()
	state = State.MENU
	debug_in_match = false
	pseudo_run_active = false
	pseudo_in_self_test = false
	pseudo_pending_shop_entry_id = ""
	pseudo_pending_rotation = 0
	pseudo_build_status_text = ""
	pseudo_hover_item_id = ""
	pseudo_run_state = RunState.new()
	match_time = 0.0
	current_gravity = 0.0
	run_active = false
	run_stage = 0
	player_roster_index = 0
	enemy_roster_index = 0
	player_active_ball = null
	enemy_active_ball = null
	run_player_snapshot = {}
	run_seen_arsenal_reward = false
	current_reward_choices.clear()
	_clear_balls()
	result_label.text = ""
	restart_label.text = ""
	restart_label.visible = false
	left_stats.text = ""
	right_stats.text = ""
	match_active = false
	menu_fighter_index = 0
	_build_main_menu_ui()

func _start_run(_index: int = 0) -> void:
	run_active = true
	run_stage = 0
	player_roster_index = 0
	enemy_roster_index = 0
	player_active_ball = null
	enemy_active_ball = null
	run_player_snapshot = {}
	run_seen_arsenal_reward = false
	_advance_run_stage()

func _advance_run_stage() -> void:
	run_stage += 1
	_start_pseudo_self_test()

func _spawn_run_enemies() -> void:
	pass

func _get_run_enemy_count(stage_number: int) -> int:
	if stage_number >= 5:
		return 2
	return 1

func _get_run_enemy_positions(count: int) -> Array[Vector2]:
	match count:
		1:
			return [Vector2(190, 0)]
		2:
			return [Vector2(190, -120), Vector2(190, 120)]
		_:
			return [Vector2(220, -140), Vector2(220, 140), Vector2(80, 0)]

func _scale_enemy_for_stage(ball: Ball, stage_number: int) -> void:
	var hp_scale: float = _get_enemy_hp_scale(stage_number)
	var dmg_scale: float = _get_enemy_damage_scale(stage_number)
	var move_scale: float = _get_enemy_speed_scale(stage_number)
	var special_bonus: float = maxf(0.0, float(stage_number - 4))
	ball.max_hp *= hp_scale
	ball.current_hp = ball.max_hp
	ball.weapon_damage *= dmg_scale
	ball.max_speed *= move_scale
	ball.min_speed = minf(ball.max_speed * 0.6, 260.0)
	if ball.has_weapon:
		ball.weapon_spin_speed *= move_scale
	if ball.is_shotgun_type:
		ball.shotgun_cooldown = maxf(1.0, ball.shotgun_cooldown - special_bonus * 0.08)
		ball.shotgun_bullet_damage += special_bonus * 0.35
	if ball.is_laser_type:
		ball.laser_damage += special_bonus * 0.01
	if ball.is_vampire_type:
		ball.drain_per_second += special_bonus * 0.35
	if ball.is_stinger_type:
		ball.sting_poison_damage += special_bonus * 0.45
	if ball.is_death_type:
		ball.death_slash_damage += special_bonus * 0.18
		ball.death_gutted_speed_bleed_per_second += special_bonus * 0.04
		ball.death_detection_radius += special_bonus * 3.0
	if ball.is_priestess_type:
		ball.sigil_damage += special_bonus * 0.35
		ball.sigil_orbit += special_bonus * 2.5
	if ball.is_strength_type:
		ball.strength_axe_damage_max += special_bonus * 3.5
		ball.strength_axe_range_max += special_bonus * 8.0
		ball.strength_axe_dash_force += special_bonus * 40.0
	if ball.is_hermit_type:
		ball.hermit_gaze_tick_damage += special_bonus * 0.04
		ball.hermit_gaze_range += special_bonus * 8.0
	if ball.is_empress_type:
		ball.empress_attach_damage_per_second += special_bonus * 0.18
		ball.empress_spawnling_hp += special_bonus * 0.35
		ball.empress_spawn_cooldown_max = maxf(1.35, ball.empress_spawn_cooldown_max - special_bonus * 0.03)
	if ball.is_sun_type:
		ball.sun_aura_damage_per_second += special_bonus * 0.9
		ball.sun_aura_radius += special_bonus * 6.0
	if ball.is_hanged_man_type:
		ball.hanged_thread_max_count = mini(ball.hanged_thread_max_count + int(special_bonus), 12)
		ball.hanged_thread_radius += special_bonus * 0.5
	if ball.is_moon_type:
		ball.moon_afterimage_damage += special_bonus * 0.35
		ball.moon_afterimage_duration += special_bonus * 0.28
		ball.moon_afterimage_spacing = maxf(16.0, ball.moon_afterimage_spacing - special_bonus * 0.4)
		ball.moon_afterimage_radius += special_bonus * 1.5
	if ball.is_chariot_type:
		ball.dash_cooldown = maxf(3.1, ball.dash_cooldown - special_bonus * 0.12)
		ball.dash_damage += special_bonus * 0.45
	for child in ball.get_children():
		if child is BallAI:
			child.chase_force *= move_scale
			child.max_speed *= move_scale
	ball._update_hp_display()

func _get_enemy_hp_scale(stage_number: int) -> float:
	match stage_number:
		1:
			return 0.42
		2:
			return 0.56
		3:
			return 0.70
		4:
			return 0.86
		5:
			return 1.02
		_:
			return 1.18

func _get_enemy_damage_scale(stage_number: int) -> float:
	match stage_number:
		1:
			return 0.62
		2:
			return 0.74
		3:
			return 0.86
		4:
			return 0.96
		5:
			return 1.04
		_:
			return 1.12

func _get_enemy_speed_scale(stage_number: int) -> float:
	match stage_number:
		1:
			return 0.88
		2:
			return 0.93
		3:
			return 0.98
		4:
			return 1.02
		5:
			return 1.07
		_:
			return 1.12

func _get_stage_recovery_amount(ball: Ball) -> float:
	return maxf(18.0, ball.max_hp * 0.22)

func _capture_ball_snapshot(ball: Ball) -> Dictionary:
	return {
		"max_hp": ball.max_hp,
		"current_hp": ball.current_hp,
		"ball_radius": ball.ball_radius,
		"min_speed": ball.min_speed,
		"max_speed": ball.max_speed,
		"weapon_count": ball.weapon_count,
		"weapon_damage": ball.weapon_damage,
		"weapon_spin_speed": ball.weapon_spin_speed,
		"weapon_length": ball.weapon_length,
		"weapon_width": ball.weapon_width,
		"weapon_orbit": ball.weapon_orbit,
		"weapon_knockback": ball.weapon_knockback,
		"weapon_hit_cooldown": ball.weapon_hit_cooldown,
		"damage_per_hit_increase": ball.damage_per_hit_increase,
		"speed_per_hit_increase": ball.speed_per_hit_increase,
		"length_per_hit_increase": ball.length_per_hit_increase,
		"width_per_hit_increase": ball.width_per_hit_increase,
		"orbit_per_hit_increase": ball.orbit_per_hit_increase,
		"knockback_per_hit_increase": ball.knockback_per_hit_increase,
		"cooldown_per_hit_change": ball.cooldown_per_hit_change,
		"laser_damage": ball.laser_damage,
		"shotgun_cooldown": ball.shotgun_cooldown,
		"shotgun_bullet_damage": ball.shotgun_bullet_damage,
		"shotgun_pellet_count": ball.shotgun_pellet_count,
		"shotgun_spread": ball.shotgun_spread,
		"grab_duration": ball.grab_duration,
		"grab_cooldown_max": ball.grab_cooldown_max,
		"drain_per_second": ball.drain_per_second,
		"sting_immediate_damage": ball.sting_immediate_damage,
		"sting_poison_damage": ball.sting_poison_damage,
		"sting_poison_duration": ball.sting_poison_duration,
		"sting_radius": ball.sting_radius,
		"justice_shield_arc": ball.justice_shield_arc,
		"justice_shield_turn_speed": ball.justice_shield_turn_speed,
		"justice_shield_radius": ball.justice_shield_radius,
		"justice_guard_energy_needed": ball.justice_guard_energy_needed,
		"justice_guard_energy_decay": ball.justice_guard_energy_decay,
		"justice_retribution_scale": ball.justice_retribution_scale,
		"justice_counter_base_damage": ball.justice_counter_base_damage,
		"justice_counter_duration": ball.justice_counter_duration,
		"justice_counter_cooldown_max": ball.justice_counter_cooldown_max,
		"justice_counter_range": ball.justice_counter_range,
		"justice_counter_knockback": ball.justice_counter_knockback,
		"justice_shield_pushback": ball.justice_shield_pushback,
		"justice_heavy_block_threshold": ball.justice_heavy_block_threshold,
		"death_detection_radius": ball.death_detection_radius,
		"death_windup_time": ball.death_windup_time,
		"death_slash_duration": ball.death_slash_duration,
		"death_recover_time": ball.death_recover_time,
		"death_slash_damage": ball.death_slash_damage,
		"death_slash_knockback": ball.death_slash_knockback,
		"death_gutted_duration": ball.death_gutted_duration,
		"death_gutted_base_bleed_per_second": ball.death_gutted_base_bleed_per_second,
		"death_gutted_speed_bleed_per_second": ball.death_gutted_speed_bleed_per_second,
		"death_gutted_max_stacks": ball.death_gutted_max_stacks,
		"death_scythe_orbit": ball.death_scythe_orbit,
		"death_scythe_length": ball.death_scythe_length,
		"death_scythe_blade_radius": ball.death_scythe_blade_radius,
		"sigil_count": ball.sigil_count,
		"sigil_damage": ball.sigil_damage,
		"sigil_radius": ball.sigil_radius,
		"sigil_orbit": ball.sigil_orbit,
		"sigil_spin_speed": ball.sigil_spin_speed,
		"sigil_hit_cooldown": ball.sigil_hit_cooldown,
		"strength_axe_damage_min": ball.strength_axe_damage_min,
		"strength_axe_damage_max": ball.strength_axe_damage_max,
		"strength_axe_cooldown_min": ball.strength_axe_cooldown_min,
		"strength_axe_cooldown_max": ball.strength_axe_cooldown_max,
		"strength_axe_range_min": ball.strength_axe_range_min,
		"strength_axe_range_max": ball.strength_axe_range_max,
		"strength_axe_dash_force": ball.strength_axe_dash_force,
		"hermit_gaze_range": ball.hermit_gaze_range,
		"hermit_gaze_arc": ball.hermit_gaze_arc,
		"hermit_gaze_rotation_period": ball.hermit_gaze_rotation_period,
		"hermit_gaze_freeze_duration": ball.hermit_gaze_freeze_duration,
		"hermit_gaze_tick_damage": ball.hermit_gaze_tick_damage,
		"hermit_gaze_tick_interval": ball.hermit_gaze_tick_interval,
		"hermit_gaze_release_impulse": ball.hermit_gaze_release_impulse,
		"hermit_gaze_retrigger_delay": ball.hermit_gaze_retrigger_delay,
		"empress_spawn_cooldown_max": ball.empress_spawn_cooldown_max,
		"empress_spawn_max_count": ball.empress_spawn_max_count,
		"empress_spawnling_hp": ball.empress_spawnling_hp,
		"empress_spawnling_speed": ball.empress_spawnling_speed,
		"empress_spawnling_radius": ball.empress_spawnling_radius,
		"empress_spawnling_impact_damage": ball.empress_spawnling_impact_damage,
		"empress_attach_damage_per_second": ball.empress_attach_damage_per_second,
		"empress_attach_duration": ball.empress_attach_duration,
		"sun_aura_radius": ball.sun_aura_radius,
		"sun_aura_damage_per_second": ball.sun_aura_damage_per_second,
		"sun_core_multiplier": ball.sun_core_multiplier,
		"hanged_thread_duration": ball.hanged_thread_duration,
		"hanged_thread_max_count": ball.hanged_thread_max_count,
		"hanged_thread_damage": ball.hanged_thread_damage,
		"hanged_thread_slow": ball.hanged_thread_slow,
		"hanged_thread_radius": ball.hanged_thread_radius,
		"hanged_thread_max_length": ball.hanged_thread_max_length,
		"hanged_thread_target_cooldown": ball.hanged_thread_target_cooldown,
		"hanged_thread_spawn_cooldown_max": ball.hanged_thread_spawn_cooldown_max,
		"moon_afterimage_min_speed": ball.moon_afterimage_min_speed,
		"moon_afterimage_spacing": ball.moon_afterimage_spacing,
		"moon_afterimage_duration": ball.moon_afterimage_duration,
		"moon_afterimage_max_count": ball.moon_afterimage_max_count,
		"moon_afterimage_damage": ball.moon_afterimage_damage,
		"moon_afterimage_root_duration": ball.moon_afterimage_root_duration,
		"moon_afterimage_radius": ball.moon_afterimage_radius,
		"moon_afterimage_target_cooldown": ball.moon_afterimage_target_cooldown,
		"dash_cooldown": ball.dash_cooldown,
		"dash_prepare_time": ball.dash_prepare_time,
		"dash_damage": ball.dash_damage,
		"hit_count": ball.hit_count,
		"has_360_justice_counter": ball.has_360_justice_counter,
		"has_death_shadow_slash": ball.has_death_shadow_slash,
		"has_thorns_armor": ball.has_thorns_armor,
		"has_frost_core": ball.has_frost_core,
		"has_gravity_vortex": ball.has_gravity_vortex,
		"has_berserker_blood": ball.has_berserker_blood,
		"has_phase_shift": ball.has_phase_shift,
		"has_overcharge_shield": ball.has_overcharge_shield,
		"has_vampire_leech_all": ball.has_vampire_leech_all,
		"has_chariot_fire_trail": ball.has_chariot_fire_trail,
		"has_hermit_omni_gaze": ball.has_hermit_omni_gaze,
		"has_magician_prism_lattice": ball.has_magician_prism_lattice,
	}

func _apply_ball_snapshot(ball: Ball, snapshot: Dictionary) -> void:
	for key in snapshot.keys():
		ball.set(key, snapshot[key])
	ball._refresh_contact_monitor()
	ball._update_visuals()
	ball._update_hp_display()

func _get_reward_choices() -> Array:
	var pool = RUN_REWARD_POOL.duplicate(true)
	var choices: Array = []
	if run_seen_arsenal_reward:
		pool = pool.filter(func(reward: Dictionary): return reward["id"] != "arsenal")
	pool.shuffle()
	for reward in pool:
		if choices.size() >= 3:
			break
		choices.append(reward)
	return choices.slice(0, mini(3, choices.size()))

func _get_reward_data(ball: Ball, reward_id: String) -> Dictionary:
	var data := {"name": "", "desc": ""}
	match reward_id:
		"vitality":
			data.name = "TITAN HEART" if current_language == "en" else "巨神之心"
			data.desc = "Max HP +60 and full heal" if current_language == "en" else "最大生命 +60，并立刻回满"
		"arsenal":
			if ball.is_justice_type:
				data.name = "ABSOLUTE FIELD" if current_language == "en" else "绝对领域"
				data.desc = "Counter waves explode in 360 degrees" if current_language == "en" else "防反波会以 360 度爆发"
			elif ball.is_laser_type:
				data.name = "PRISM LATTICE" if current_language == "en" else "棱镜迷阵"
				data.desc = "Laser walls gain mirrored side-beams, heavier damage, and brief root" if current_language == "en" else "激光墙会生成两侧棱镜副光束，伤害更高，并附带短暂定身"
			elif ball.is_strength_type:
				data.name = "TITAN SLAM" if current_language == "en" else "泰坦重击"
				data.desc = "Axe hits trigger a localized shockwave" if current_language == "en" else "斧头命中时会额外触发一次范围震荡波"
			elif ball.is_death_type:
				data.name = "SOUL REAP" if current_language == "en" else "灵魂收割"
				data.desc = "Scythe leaves a shadow that slashes again" if current_language == "en" else "镰刀会留下残影并再次挥斩"
			elif ball.is_chariot_type:
				data.name = "INFERNO DASH" if current_language == "en" else "炼狱冲锋"
				data.desc = "Leave a trail of fire while dashing" if current_language == "en" else "冲刺时留下灼烧火痕"
			elif ball.is_vampire_type:
				data.name = "SANGUINE LINK" if current_language == "en" else "猩红连结"
				data.desc = "Heal from ALL damage dealt" if current_language == "en" else "所有造成的伤害都能吸血"
			elif ball.is_hermit_type:
				data.name = "OMNI-GAZE" if current_language == "en" else "全视凝望"
				data.desc = "Gaze becomes a 360 degree aura, but with heavily reduced radius" if current_language == "en" else "凝视扩展为 360 度光环，但半径会大幅缩短"
			elif ball.is_empress_type:
				data.name = "SWARM THRONE" if current_language == "en" else "巢群王座"
				data.desc = "Spawnlings explode and split into 2 smaller ones on death" if current_language == "en" else "幼体死亡或结束时会自爆并分裂成 2 只更快的幼体"
			elif ball.is_emperor_type:
				data.name = "SCORCHED EARTH" if current_language == "en" else "焦土政策"
				data.desc = "Blasts leave a Mud Zone that slows and damages enemies" if current_language == "en" else "爆炸后的格子会变成持续 5 秒的焦土，减速并持续伤敌"
			elif ball.is_shotgun_type:
				data.name = "COLLAPSE SALVO" if current_language == "en" else "崩塌齐射"
				data.desc = "Shotgun pellets split once upon hitting walls or enemies" if current_language == "en" else "霰弹在撞击墙壁或敌人时会产生二次爆裂分裂"
			elif ball.is_hanged_man_type:
				data.name = "FATE NOOSE" if current_language == "en" else "命运绞索"
				data.desc = "Touching 2+ threads simultaneously causes root and heavy damage" if current_language == "en" else "同时触碰 2 根以上丝线将被定身并受到重创"
			elif ball.is_moon_type:
				data.name = "LUNAR ECLIPSE" if current_language == "en" else "月蚀残界"
				data.desc = "Afterimage radius doubles; overlapping areas amplify damage" if current_language == "en" else "残影范围翻倍，且多重重叠区域会指数级放大伤害"
			elif ball.is_sun_type:
				data.name = "GRAVITY COLLAPSE" if current_language == "en" else "引力坍缩"
				data.desc = "Aura pulls enemies in; staying in center causes a massive burst" if current_language == "en" else "光环会周期性向内拉扯敌人，停留中心会触发日冕爆裂"
			else:
				data.name = "Signature Shift" if current_language == "en" else "命途转相"
				data.desc = "Evolve your core class mechanics" if current_language == "en" else "让你的核心职业机制发生质变"
		"mutation":
			data.name = "Mechanical Mutant" if current_language == "en" else "机械突变"
			var mutations = []
			if current_language == "en":
				mutations = [
					"THORNS: Wall bounces trigger a needle burst",
					"FROST CORE: Being hit freezes the attacker",
					"GRAVITY VORTEX: Pull nearby enemies while moving",
					"PHASE SHIFT: Invincible for 0.5s after wall bounce",
					"OVERCHARGE: Passive shield blocks one hit every 5s"
				]
			else:
				mutations = [
					"荆棘装甲：撞墙时向周围爆发针刺",
					"冰霜核心：受击时冻结攻击者",
					"引力涡流：移动时缓慢拉扯附近敌人",
					"相位偏移：撞墙后 0.5 秒无敌",
					"过载护盾：每 5 秒自动挡下一次伤害"
				]
			data.desc = mutations[run_stage % mutations.size()]
		"overdrive":
			data.name = "Overdrive" if current_language == "en" else "超载驱动"
			data.desc = "BERSERKER BLOOD: +50% Speed/Spin, but -40 Max HP" if current_language == "en" else "狂战之血：速度/频率 +50%，但最大生命 -40"
		_:
			data.name = "Upgrade"
			data.desc = "Gain a game-changing combat upgrade" if current_language == "en" else "获得一次足以改变战斗节奏的强化"
	return data

func _show_reward_selection() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	state = State.REWARD
	current_reward_choices = _get_reward_choices()
	for reward in current_reward_choices:
		if str(reward.get("id", "")) == "arsenal":
			run_seen_arsenal_reward = true
			break
	_build_reward_selection_ui(current_reward_choices)

func _on_reward_picked(reward_id: String) -> void:
	if not is_instance_valid(player_active_ball):
		_show_menu()
		return
	_apply_reward(player_active_ball, reward_id)
	current_reward_choices.clear()
	_free_menu()
	_advance_run_stage()

func _apply_reward(ball: Ball, reward_id: String) -> void:
	match reward_id:
		"vitality":
			ball.max_hp += 60.0
			ball.current_hp = ball.max_hp
			ball._update_hp_display()
		"arsenal":
			if ball.is_justice_type:
				ball.has_360_justice_counter = true
			elif ball.is_laser_type:
				ball.has_magician_prism_lattice = true
			elif ball.is_strength_type:
				ball.has_berserker_blood = true # Reusing this flag for Titan Slam
			elif ball.is_death_type:
				ball.has_death_shadow_slash = true
			elif ball.is_chariot_type:
				ball.has_chariot_fire_trail = true
			elif ball.is_vampire_type:
				ball.has_vampire_leech_all = true
			elif ball.is_hermit_type:
				ball.has_hermit_omni_gaze = true
				ball.hermit_gaze_arc = TAU
				ball.hermit_gaze_range *= 0.5 # Balance: 360 coverage trades away a lot of radius
			elif ball.is_empress_type:
				ball.has_empress_swarm_throne = true
			elif ball.is_emperor_type:
				ball.has_emperor_scorched_earth = true
			elif ball.is_shotgun_type:
				ball.has_tower_collapse_salvo = true
			elif ball.is_hanged_man_type:
				ball.has_hanged_fate_noose = true
			elif ball.is_moon_type:
				ball.has_moon_lunar_eclipse = true
			elif ball.is_sun_type:
				ball.has_sun_gravity_collapse = true
		"mutation":
			var mutations = ["thorns", "frost", "vortex", "phase", "overcharge"]
			var picked = mutations[run_stage % mutations.size()]
			match picked:
				"thorns":
					ball.has_thorns_armor = true
					ball._refresh_contact_monitor()
				"frost":
					ball.has_frost_core = true
				"vortex":
					ball.has_gravity_vortex = true
				"phase":
					ball.has_phase_shift = true
				"overcharge":
					ball.has_overcharge_shield = true
		"overdrive":
			ball.max_hp -= 40.0
			ball.current_hp = minf(ball.current_hp, ball.max_hp)
			ball.max_speed *= 1.5
			ball.min_speed *= 1.5
			if ball.has_weapon:
				ball.weapon_spin_speed *= 1.5
			ball._update_hp_display()
	
	ball._update_visuals()
	ball._update_hp_display()

func _spawn_fighter(fighter: Dictionary, pos: Vector2) -> Ball:
	var ball = _spawn_ball(fighter["name"], fighter["color"], pos, fighter.get("is_laser_type", false), fighter.get("is_vampire_type", false), fighter.get("is_stinger_type", false), fighter.get("is_chariot_type", false))
	ball.set_meta("fighter_key", fighter["name"])
	_configure_fighter_ball(ball, fighter)
	return ball

func _configure_fighter_ball(ball: Ball, fighter: Dictionary, include_ai: bool = true) -> void:
	_apply_ball_display_name(ball, str(fighter.get("name", ball.ball_name)))
	ball.has_weapon = fighter.get("has_weapon", true)
	ball.is_shotgun_type = fighter.get("is_shotgun_type", false)
	ball.is_priestess_type = fighter.get("is_priestess_type", false)
	ball.is_strength_type = fighter.get("is_strength_type", false)
	ball.is_hermit_type = fighter.get("is_hermit_type", false)
	ball.is_justice_type = fighter.get("is_justice_type", false)
	ball.is_death_type = fighter.get("is_death_type", false)
	ball.is_empress_type = fighter.get("is_empress_type", false)
	ball.is_sun_type = fighter.get("is_sun_type", false)
	ball.is_hanged_man_type = fighter.get("is_hanged_man_type", false)
	ball.is_moon_type = fighter.get("is_moon_type", false)
	ball.is_emperor_type = fighter.get("is_emperor_type", false)
	ball._refresh_contact_monitor()
	if include_ai and fighter.get("has_ai", false):
		var ai = ball_ai_script.new()
		ai.chase_force = fighter.get("chase_force", 300.0)
		ai.max_speed = fighter.get("max_speed", 800.0)
		ball.add_child(ai)
	ball.max_speed = fighter.get("max_speed", 800.0)
	ball.min_speed = min(ball.max_speed * 0.6, 260.0)
	ball.weapon_type = fighter["weapon_type"]
	ball.weapon_color = fighter["weapon_color"]
	ball.weapon_damage = fighter["weapon_damage"]
	ball.weapon_spin_speed = fighter["weapon_spin_speed"]
	ball.weapon_length = fighter["weapon_length"]
	ball.weapon_width = fighter["weapon_width"]
	ball.weapon_orbit = fighter["weapon_orbit"]
	ball.weapon_knockback = fighter["weapon_knockback"]
	ball.weapon_hit_cooldown = fighter["weapon_hit_cooldown"]
	ball.max_hp = fighter["max_hp"]
	ball.current_hp = fighter["max_hp"]
	ball.contact_damage_base = 0.0
	ball.contact_damage_bonus = 0.0
	if ball.is_chariot_type:
		ball.contact_damage_base = ball.dash_damage
	ball.scaling_mode = fighter["scaling_mode"]
	ball.damage_per_hit_increase = fighter["damage_per_hit_increase"]
	ball.speed_per_hit_increase = fighter["speed_per_hit_increase"]
	ball.length_per_hit_increase = fighter["length_per_hit_increase"]
	ball.width_per_hit_increase = fighter["width_per_hit_increase"]
	ball.orbit_per_hit_increase = fighter["orbit_per_hit_increase"]
	ball.knockback_per_hit_increase = fighter["knockback_per_hit_increase"]
	ball.cooldown_per_hit_change = fighter["cooldown_per_hit_change"]
	for special_key in [
		"justice_shield_arc",
		"justice_shield_turn_speed",
		"justice_shield_radius",
		"justice_guard_energy_needed",
		"justice_guard_energy_decay",
		"justice_retribution_scale",
		"justice_counter_base_damage",
		"justice_counter_duration",
		"justice_counter_cooldown_max",
		"justice_counter_range",
		"justice_counter_knockback",
		"justice_shield_pushback",
		"justice_heavy_block_threshold",
		"sigil_count",
		"sigil_damage",
		"sigil_radius",
		"sigil_orbit",
		"sigil_spin_speed",
		"sigil_hit_cooldown",
		"hermit_gaze_range",
		"hermit_gaze_arc",
		"hermit_gaze_rotation_period",
		"hermit_gaze_freeze_duration",
		"hermit_gaze_tick_damage",
		"hermit_gaze_tick_interval",
		"hermit_gaze_release_impulse",
		"hermit_gaze_retrigger_delay",
		"death_detection_radius",
		"death_windup_time",
		"death_slash_duration",
		"death_recover_time",
		"death_slash_damage",
		"death_slash_knockback",
		"death_gutted_duration",
		"death_gutted_base_bleed_per_second",
		"death_gutted_speed_bleed_per_second",
		"death_gutted_max_stacks",
		"death_scythe_orbit",
		"death_scythe_length",
		"death_scythe_blade_radius",
		"empress_spawn_cooldown_max",
		"empress_spawn_max_count",
		"empress_spawnling_hp",
		"empress_spawnling_speed",
		"empress_spawnling_radius",
		"empress_spawnling_impact_damage",
		"empress_attach_damage_per_second",
		"empress_attach_duration",
		"sun_aura_radius",
		"sun_aura_damage_per_second",
		"sun_core_multiplier",
		"hanged_thread_duration",
		"hanged_thread_max_count",
		"hanged_thread_damage",
		"hanged_thread_slow",
		"hanged_thread_radius",
		"hanged_thread_max_length",
		"hanged_thread_target_cooldown",
		"hanged_thread_spawn_cooldown_max",
		"moon_afterimage_min_speed",
		"moon_afterimage_spacing",
		"moon_afterimage_duration",
		"moon_afterimage_max_count",
		"moon_afterimage_damage",
		"moon_afterimage_root_duration",
		"moon_afterimage_radius",
		"moon_afterimage_target_cooldown",
		"strength_axe_damage_min",
		"strength_axe_damage_max",
		"strength_axe_cooldown_min",
		"strength_axe_cooldown_max",
		"strength_axe_range_min",
		"strength_axe_range_max",
		"strength_axe_dash_force",
		"has_360_justice_counter",
		"has_death_shadow_slash",
		"has_thorns_armor",
		"has_frost_core",
		"has_gravity_vortex",
		"has_berserker_blood",
		"has_phase_shift",
		"has_overcharge_shield",
		"has_vampire_leech_all",
		"has_chariot_fire_trail",
		"has_hermit_omni_gaze",
		"has_magician_prism_lattice",
	]:
		if fighter.has(special_key):
			ball.set(special_key, fighter[special_key])
	
	if include_ai and fighter.get("has_ai", false):
		var ai = Node2D.new()
		ai.set_script(ball_ai_script)
		if "chase_force" in fighter:
			ai.chase_force = fighter["chase_force"]
		if "max_speed" in fighter:
			ai.max_speed = fighter["max_speed"]
		if "ai_behavior" in fighter:
			ai.behavior_mode = fighter["ai_behavior"]
		ball.add_child(ai)
	if ball.is_chariot_type:
		ball.contact_damage_base = ball.dash_damage
	
	_refresh_ball_team_colors(ball)
	ball._update_visuals()
	ball._update_hp_display()

func _spawn_ball(ball_name: String, color: Color, pos: Vector2, is_laser: bool = false, is_vampire: bool = false, is_stinger: bool = false, is_chariot: bool = false) -> Ball:
	var ball = ball_scene.instantiate() as Ball
	ball.ball_name = ball_name
	ball.ball_color = color
	ball.position = pos
	ball.freeze = false
	ball.is_laser_type = is_laser
	ball.is_vampire_type = is_vampire
	ball.is_stinger_type = is_stinger
	ball.is_chariot_type = is_chariot
	ball.add_to_group("balls")
	ball.died.connect(_on_ball_died)
	arena_node.add_child(ball)
	balls.append(ball)
	var name_label = ball.get_node("NameLabel") as Label
	name_label.text = ball_name
	return ball

func _format_stat_value(value: float, step: float = 0.1) -> String:
	var display_value: float = snapped(value, step)
	if is_equal_approx(display_value, round(display_value)):
		return str(int(round(display_value)))
	return str(display_value)

func _get_ball_summary(ball: Ball) -> String:
	var status: String = ball.ball_name
	if ball.is_dead:
		status += "  " + _ui_text("dead_tag")
	else:
		status += "  HP: %d/%d" % [ceili(ball.current_hp), ceili(ball.max_hp)]
	
	# Add equipment info
	if not ball.runtime_contact_mods.is_empty():
		var mod_names: Array[String] = []
		for mod_id in ball.runtime_contact_mods:
			var item_def := ItemCatalog.get_item(mod_id)
			if not item_def.is_empty():
				mod_names.append(str(item_def.get("name", "道具")))
			else:
				mod_names.append(mod_id) # Fallback to ID
		if not mod_names.is_empty():
			status += "\n  装备: [" + ", ".join(mod_names) + "]"

	if ball.is_justice_type:
		status += "  JDG:" + _format_stat_value(ball.justice_counter_base_damage, 0.1)
	elif ball.has_weapon:
		if ball.weapon_count > 1:
			status += "  WPN:" + str(ball.weapon_count)
		match ball.scaling_mode:
			"damage":
				status += "  DMG:" + _format_stat_value(ball.weapon_damage)
			"speed":
				status += "  SPD:" + _format_stat_value(abs(ball.weapon_spin_speed))
			"length":
				status += "  LEN:" + _format_stat_value(ball.weapon_length)
			"width":
				status += "  WID:" + _format_stat_value(ball.weapon_width)
			"orbit":
				status += "  ORB:" + _format_stat_value(ball.weapon_orbit)
			"knockback":
				status += "  KB:" + _format_stat_value(ball.weapon_knockback)
			"cooldown":
				status += "  CD:" + _format_stat_value(ball.weapon_hit_cooldown, 0.01)
			_:
				status += "  DMG:" + _format_stat_value(ball.weapon_damage)
	elif ball.is_shotgun_type:
		status += "  SHOT:" + _format_stat_value(ball.shotgun_bullet_damage)
	elif ball.is_laser_type:
		status += "  LAS:" + _format_stat_value(ball.laser_damage, 0.01)
	elif ball.is_vampire_type:
		status += "  DRN:" + _format_stat_value(ball.drain_per_second)
	elif ball.is_stinger_type:
		status += "  PSN:" + _format_stat_value(ball.sting_poison_damage)
	elif ball.is_death_type:
		status += "  REAP:" + _format_stat_value(ball.death_slash_damage)
	elif ball.is_priestess_type:
		status += "  SIG:" + _format_stat_value(ball.sigil_damage)
	elif ball.is_strength_type:
		var hp_ratio = clampf(ball.current_hp / ball.max_hp, 0.0, 1.0)
		var berserk_factor = 1.0 - hp_ratio
		var current_damage = lerpf(ball.strength_axe_damage_min, ball.strength_axe_damage_max, berserk_factor * berserk_factor)
		status += "  AXE:" + _format_stat_value(current_damage)
	elif ball.is_hermit_type:
		status += "  GAZE:" + _format_stat_value(ball.hermit_gaze_tick_damage, 0.1)
	elif ball.is_empress_type:
		status += "  BROOD:" + str(ball.empress_spawn_max_count)
	elif ball.is_sun_type:
		status += "  AUR:" + _format_stat_value(ball.sun_aura_damage_per_second)
	elif ball.is_hanged_man_type:
		status += "  THREAD:" + _format_stat_value(ball.hanged_thread_damage, 0.1)
	elif ball.is_moon_type:
		status += "  SHADE:" + _format_stat_value(ball.moon_afterimage_damage)
	elif ball.is_chariot_type:
		status += "  DSH:" + _format_stat_value(ball.dash_damage)
	elif ball.is_emperor_type:
		status += "  EMP"
	return status

func _build_ball_detailed_stats(ball: Ball) -> String:
	var fighter_key: String = str(ball.get_meta("fighter_key", ""))
	var fighter_idx := _find_fighter_index_by_name(fighter_key)
	if fighter_idx < 0:
		return _get_ball_summary(ball)
		
	var fighter: Dictionary = fighters_data[fighter_idx]
	var lines: Array[String] = []
	
	var team_tag := "【己方】" if ball.team_id == 0 else "【敌方】"
	lines.append(team_tag + ball.ball_name)
	lines.append("HP: %d/%d" % [ceili(ball.current_hp), ceili(ball.max_hp)])
	
	# Add equipment info
	if not ball.runtime_contact_mods.is_empty():
		var mod_names: Array[String] = []
		for mod_id in ball.runtime_contact_mods:
			var item_def := ItemCatalog.get_item(mod_id)
			if not item_def.is_empty():
				mod_names.append(str(item_def.get("name", "道具")))
			else:
				mod_names.append(mod_id) # Fallback to ID
		if not mod_names.is_empty():
			lines.append("装备: [" + ", ".join(mod_names) + "]")
	
	lines.append("速度: %d" % ceili(ball.linear_velocity.length()))
	
	var primary_dmg := 0.0
	if ball.has_weapon:
		primary_dmg = ball.weapon_damage
	elif ball.is_justice_type:
		primary_dmg = ball.justice_counter_base_damage
	elif ball.is_shotgun_type:
		primary_dmg = ball.shotgun_bullet_damage
	elif ball.is_laser_type:
		primary_dmg = ball.laser_damage
	elif ball.is_death_type:
		primary_dmg = ball.death_slash_damage
	elif ball.is_priestess_type:
		primary_dmg = ball.sigil_damage
	elif ball.is_strength_type:
		primary_dmg = ball.strength_axe_damage_min
	elif ball.is_sun_type:
		primary_dmg = ball.sun_aura_damage_per_second
	
	if primary_dmg > 0:
		lines.append("攻击: %d" % ceili(primary_dmg))
	
	return "\n".join(lines)

func _update_stats() -> void:
	if state == State.SHOP_BUILD and pseudo_run_active:
		var placed_count: int = pseudo_run_state.player_board.placed_items.size()
		var backpack_count: int = pseudo_run_state.backpack_items.size()
		
		var lines: Array[String] = []
		lines.append("【当前阵容】")
		for i in range(pseudo_run_state.roster.size()):
			var prefix := "▶" if i == selected_roster_index else "  "
			var hero_entry = pseudo_run_state.roster[i]
			var hero_id := str(hero_entry.get("hero_id", ""))
			var hero_line := "%s %d. %s" % [prefix, i+1, _get_localized_fighter_name(hero_id)]
			
			var mods: Array = hero_entry.get("equipped_items", [])
			if not mods.is_empty():
				var mod_names: Array[String] = []
				for m in mods:
					var m_id = str(m.get("item_id", ""))
					var m_def = ItemCatalog.get_item(m_id)
					mod_names.append(str(m_def.get("name", m_id)))
				hero_line += " [%s]" % ",".join(mod_names)
			lines.append(hero_line)
			
		lines.append("")
		lines.append("金币：%d  奖杯：%d/%d  生命：%d" % [
			pseudo_run_state.gold,
			pseudo_run_state.trophies,
			RunState.TARGET_TROPHIES,
			pseudo_run_state.hearts,
		])
		left_stats.text = "\n".join(lines)
		left_stats.visible = true
		
		right_stats.text = "已摆放建筑：%d/%d\n背包道具：%d\n\n操作说明：\n1. 点击主将切换当前操作对象\n2. 点击背包道具进行装备或放置\n3. 放置道具时可用 R/E 旋转，Q 撤回\n4. 装备满 3 件后无法继续装备" % [
			placed_count, 
			BoardState.MAX_FIXTURES,
			backpack_count
		]
		right_stats.visible = true
		return
		
	if not match_active:
		return
		
	if is_instance_valid(player_active_ball):
		left_stats.text = _build_player_relay_stats(player_active_ball)
		left_stats.visible = true
	else:
		left_stats.text = "【己方阵容】\n等待接力..."
		
	if is_instance_valid(enemy_active_ball):
		right_stats.text = _build_enemy_relay_stats(enemy_active_ball)
		right_stats.visible = true
	else:
		right_stats.text = "【敌方阵容】\n等待接力..."

func _build_player_relay_stats(ball: Ball) -> String:
	var lines: Array[String] = []
	lines.append("【己方阵容】")
	for i in range(pseudo_run_state.roster.size()):
		var prefix := "▶" if i == player_roster_index else "  "
		var hero_entry = pseudo_run_state.roster[i]
		var hero_id := str(hero_entry.get("hero_id", ""))
		var hero_line := "%s %d. %s" % [prefix, i+1, _get_localized_fighter_name(hero_id)]
		
		# Show equipment for roster heroes
		var mods: Array = hero_entry.get("equipped_items", [])
		if not mods.is_empty():
			var mod_names: Array[String] = []
			for m in mods:
				var m_id = str(m.get("item_id", ""))
				var m_def = ItemCatalog.get_item(m_id)
				mod_names.append(str(m_def.get("name", m_id)))
			hero_line += " (%s)" % ",".join(mod_names)
		
		lines.append(hero_line)
	
	lines.append("")
	lines.append(_build_ball_detailed_stats(ball))
	return "\n".join(lines)

func _build_enemy_relay_stats(ball: Ball) -> String:
	var lines: Array[String] = []
	lines.append("【敌方阵容】")
	for i in range(enemy_roster.size()):
		var prefix := "▶" if i == enemy_roster_index else "  "
		var hero_entry = enemy_roster[i]
		var hero_id := str(hero_entry.get("hero_id", ""))
		var hero_line := "%s %d. %s" % [prefix, i+1, _get_localized_fighter_name(hero_id)]
		
		# Show equipment for roster heroes
		var mods: Array = hero_entry.get("equipped_items", [])
		if not mods.is_empty():
			var mod_names: Array[String] = []
			for m in mods:
				var m_id = str(m.get("item_id", ""))
				var m_def = ItemCatalog.get_item(m_id)
				mod_names.append(str(m_def.get("name", m_id)))
			hero_line += " (%s)" % ",".join(mod_names)
			
		lines.append(hero_line)
	
	lines.append("")
	lines.append(_build_ball_detailed_stats(ball))
	return "\n".join(lines)

func _on_ball_died(dead_ball: Ball) -> void:
	if not match_active and (player_active_ball != dead_ball and enemy_active_ball != dead_ball):
		return
	_try_trigger_ball_kill_heal(dead_ball)
	if is_instance_valid(dead_ball) and dead_ball.has_martyr_thorns:
		_spawn_martyr_thorns_pillar(dead_ball.global_position, dead_ball.team_id, dead_ball)
		
	# Find which side died
	if dead_ball == player_active_ball:
		if is_instance_valid(player_active_ball):
			match_lucky_coins += player_active_ball._lucky_coins_collected
		player_active_ball = null
		player_roster_index += 1
		if player_roster_index < pseudo_run_state.roster.size():
			_schedule_relay_spawn(0, player_roster_index)
		else:
			_check_match_end()
	elif dead_ball == enemy_active_ball:
		enemy_active_ball = null
		enemy_roster_index += 1
		if enemy_roster_index < enemy_roster.size():
			_schedule_relay_spawn(1, enemy_roster_index)
		else:
			_check_match_end()

func _try_trigger_ball_kill_heal(dead_ball: Ball) -> void:
	if not is_instance_valid(dead_ball):
		return
	for ball_node in get_tree().get_nodes_in_group("balls"):
		if not (ball_node is Ball):
			continue
		var ball: Ball = ball_node
		if ball.is_dead or ball == dead_ball:
			continue
		if not ball.is_hostile_to_ball(dead_ball):
			continue
		if ball.runtime_contact_mods.has("triumph_blood_goblet"):
			var heal_amount := maxf(0.0, ball.kill_heal_amount)
			if heal_amount > 0.0:
				ball.current_hp = minf(ball.max_hp, ball.current_hp + heal_amount)
				ball._update_hp_display()
				ball.hp_changed.emit(ball, ball.current_hp)
				if ball.has_method("_spawn_contact_effect_pulse"):
					ball.call("_spawn_contact_effect_pulse", Color(0.88, 0.16, 0.22, 0.94), ball.ball_radius * 1.6, 0.24)
		
		# Polished Lens: Refresh mirror shield on kill
		if ball.runtime_contact_mods.has("polished_lens") and ball.has_method("refresh_mirror_shield"):
			ball.refresh_mirror_shield()

func _schedule_relay_spawn(team_id: int, index: int) -> void:
	# Wait 1.2s before spawning next ball
	await get_tree().create_timer(1.2).timeout
	if not match_active: return
	
	var ball := _spawn_relay_ball(team_id, index)
	if team_id == 0:
		player_active_ball = ball
	else:
		enemy_active_ball = ball
	
	_check_lucky_copper_bell_trigger()

func _check_match_end() -> void:
	# Check if both sides have exhausted their roster
	var player_done = player_roster_index >= pseudo_run_state.roster.size() and player_active_ball == null
	var enemy_done = enemy_roster_index >= enemy_roster.size() and enemy_active_ball == null
	
	if player_done or enemy_done:
		match_active = false
		var winner_team := -1
		if not player_done: winner_team = 0
		elif not enemy_done: winner_team = 1
		
		# Display result
		if debug_in_match:
			_show_debug_match_result_and_wait(winner_team)
			return
		elif winner_team == 0:
			if is_instance_valid(player_active_ball):
				match_lucky_coins += player_active_ball._lucky_coins_collected
			
			var lucky_gold := match_lucky_coins
			result_label.text = "胜利！己方主将存活"
			if lucky_gold > 0:
				result_label.text += "\n幸运铜币转化：%d 金" % lucky_gold
				pseudo_run_state.add_gold(lucky_gold)
			
			pseudo_run_state.add_trophy(1)
			if pseudo_run_state.is_run_won():
				_show_game_over(true)
				return
		elif winner_team == 1:
			result_label.text = "败北！己方阵容全灭"
			pseudo_run_state.lose_heart(1)
			if pseudo_run_state.is_run_lost():
				_show_game_over(false)
				return
		else:
			result_label.text = "平局！同归于尽"
			
		restart_label.text = "战斗结束"
		restart_label.visible = true
		if is_instance_valid(fight_result_return_button):
			fight_result_return_button.visible = true

			fight_result_return_button.grab_focus()
		
		# Cleanup
		_cleanup_finished_match(null)

func _spawn_floating_text(pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	var lbl = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.z_index = 100
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_font_size_override("font_size", 22)
	
	add_child(lbl)
	lbl.global_position = pos - Vector2(50, 25) # Center approximately
	
	var tween = create_tween()
	tween.tween_property(lbl, "global_position:y", pos.y - 100.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(lbl, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.chain().tween_callback(lbl.queue_free)
