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

var ball_scene: PackedScene = preload("res://scenes/ball/ball.tscn")
var ball_ai_script: GDScript = preload("res://scripts/ball_ai.gd")
const SKILL_VORTEX_SCRIPT_PATH = "res://scripts/skill_vortex.gd"
const SKILL_BARRIER_SCRIPT_PATH = "res://scripts/skill_barrier.gd"
const SKILL_STASIS_SCRIPT_PATH = "res://scripts/skill_stasis_field.gd"
const SKILL_SHOCKWAVE_SCRIPT_PATH = "res://scripts/skill_shockwave.gd"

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
var pseudo_tooltip_panel: PanelContainer = null
var pseudo_tooltip_body_label: Label = null
var _pseudo_placement_preview_node: Node2D = null
var _pseudo_grid_cell_size: float = 32.0
var _pseudo_grid_container: GridContainer = null

var balls: Array[Ball] = []
var match_active: bool = false
var match_time: float = 0.0
var current_gravity: float = 0.0

# Menu / run state
enum State { MENU, SHOP_BUILD, FIGHTING, REWARD, SKILL_DRAFT }
var state: int = State.MENU
var pick_left: int = -1
var pick_right: int = -1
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
var run_active: bool = false
var run_stage: int = 0
var run_player_fighter_index: int = -1
var run_player_ball: Ball = null
var run_player_snapshot: Dictionary = {}
var run_player_skills: Array[String] = []
var mud_zones: Dictionary = {} # Vector2i -> float (time left)
var run_skill_cooldowns: Dictionary = {}
var run_skill_levels: Dictionary = {}
var skill_draft_context: String = ""
var targeting_skill_id: String = ""
var barrier_anchor_point: Vector2 = Vector2.ZERO
var barrier_has_anchor: bool = false
var skill_status_text: String = ""
var current_reward_choices: Array = []
var current_skill_choices: Array = []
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
		"menu_subtitle": "Pick a tarot starter, choose 1 arcana skill for Q, then upgrade it between rounds.",
		"menu_prompt": "Choose your starter",
		"menu_hint": "",
		"start_as": "START AS %s",
		"quit_game": "QUIT GAME",
		"window_mode": "FULLSCREEN / WINDOW",
		"language_toggle": "ZH / EN",
		"choose_arcana_title": "CHOOSE ARCANA SKILL",
		"choose_arcana_sub": "Pick 1 skill for Q. Arcana Bloom rewards upgrade it instead of adding more buttons.",
		"starter_skill_first": "Choose a starting arcana skill first",
		"skill_fully_awakened": "%s is already fully awakened",
		"skill_next_level": "%s Lv%d: %s",
		"skill_awakened": "%s awakened to Lv%d",
		"skill_cooldown_now": "%s Lv%d %.1fs",
		"skill_ready_in": "%s Lv%d ready in %.1fs",
		"phase_wall_step_1": "Phase Wall: Left click 2 points, right click cancel",
		"phase_wall_step_2": "Phase Wall: Pick the second point",
		"failed_singularity": "Failed to create Singularity",
		"failed_stasis": "Failed to load Stasis Field",
		"failed_shockwave": "Failed to load Shockwave",
		"failed_barrier": "Failed to load Phase Wall",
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
		"skill_tag": "SKILL",
		"ready": "READY",
		"skill_upgrade_suffix": "%s Upgrade",
		"skill_card_cd": "CD %.1fs"
	},
	"zh": {
		"menu_subtitle": "选择一个塔罗角色作为开局，并为 Q 键挑选 1 个奥秘技能，之后每回合之间继续强化。",
		"menu_prompt": "选择你的起始角色",
		"menu_hint": "",
		"start_as": "以 %s 开局",
		"quit_game": "退出游戏",
		"window_mode": "全屏 / 窗口",
		"language_toggle": "中文 / EN",
		"choose_arcana_title": "选择奥秘技能",
		"choose_arcana_sub": "先为 Q 键选择 1 个技能。后续拿到 Arcana Bloom 时会升级它，而不是增加更多按键。",
		"starter_skill_first": "请先选择一个起始奥秘技能",
		"skill_fully_awakened": "%s 已经满级觉醒",
		"skill_next_level": "%s Lv%d：%s",
		"skill_awakened": "%s 已觉醒至 Lv%d",
		"skill_cooldown_now": "%s Lv%d %.1f秒",
		"skill_ready_in": "%s Lv%d %.1f秒后就绪",
		"phase_wall_step_1": "相位墙：左键选择两个点，右键取消",
		"phase_wall_step_2": "相位墙：请选择第二个点",
		"failed_singularity": "奇点创建失败",
		"failed_stasis": "静滞场加载失败",
		"failed_shockwave": "震荡波加载失败",
		"failed_barrier": "相位墙加载失败",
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
		"skill_tag": "技能",
		"ready": "就绪",
		"skill_upgrade_suffix": "%s 升级",
		"skill_card_cd": "冷却 %.1f秒"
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
	"overdrive": {"zh_name": "超载驱动"},
	"skill": {"zh_name": "秘仪绽放"}
}

const SKILL_LOCALIZATION := {
	"vortex": {
		"zh_name": "奇点",
		"zh_desc": "在目标点坍缩空间",
		"zh_levels": [
			"高吸力奇点，强拉敌人与子弹并持续撕扯",
			"更大的奇点，拉扯更凶，中心会持续定身碾压",
			"巨型奇点，猛烈扭曲弹道并几乎锁死中心区域"
		]
	},
	"barrier": {
		"zh_name": "相位墙",
		"zh_desc": "冻结片刻时间，用两次点击架起一堵墙",
		"zh_levels": [
			"在时间减缓中放置一面临时墙体",
			"墙体更长、持续更久、冷却更快",
			"更厚的墙体，拥有极高的场地控制力"
		]
	},
	"stasis": {
		"zh_name": "静滞场",
		"zh_desc": "向目标区域投射减速力场",
		"zh_levels": [
			"生成一个强减速并持续压血的领域",
			"领域更大，压制更强，中心会更频繁定身",
			"压制级领域，持续更久，几乎钉死中心目标"
		]
	},
	"shockwave": {
		"zh_name": "震荡波",
		"zh_desc": "向外爆发，震散附近威胁",
		"zh_levels": [
			"近距离重爆发，造成高伤害并强力清场",
			"范围更广，伤害更高，击退与清弹都更凶",
			"超大爆发，直接强行重置附近混战"
		]
	}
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
	{
		"id": "skill",
		"name": "Arcana Bloom",
		"desc": "Upgrade your active skill by 1 tier"
	},
]

const ACTIVE_SKILLS = [
	{
		"id": "vortex",
		"name": "Singularity",
		"desc": "Collapse space around a target point",
		"levels": [
			{"cooldown": 13.0, "desc": "High-gravity vortex that drags enemies, bullets, and chews through the center"},
			{"cooldown": 11.5, "desc": "Bigger singularity with brutal pull, longer linger, and near-center lockdown"},
			{"cooldown": 10.0, "desc": "Massive singularity that nearly traps the center and mangles bullet paths"},
		]
	},
	{
		"id": "barrier",
		"name": "Phase Wall",
		"desc": "Freeze the moment and place a wall with 2 clicks",
		"levels": [
			{"cooldown": 17.0, "desc": "Place a temporary wall while time crawls"},
			{"cooldown": 15.5, "desc": "Longer wall that lasts longer and comes back faster"},
			{"cooldown": 14.0, "desc": "Thicker wall with major uptime for arena control"},
		]
	},
	{
		"id": "stasis",
		"name": "Stasis Field",
		"desc": "Project a slowing field over a target area",
		"levels": [
			{"cooldown": 14.0, "desc": "Field that heavily slows, grinds, and chips away at enemies"},
			{"cooldown": 12.5, "desc": "Bigger field with much deeper drag and stronger center control"},
			{"cooldown": 11.0, "desc": "Oppressive field that almost pins targets in the core"},
		]
	},
	{
		"id": "shockwave",
		"name": "Shockwave",
		"desc": "Burst outward and scatter nearby threats",
		"levels": [
			{"cooldown": 10.0, "desc": "Heavy blast that chunks nearby threats and forcefully clears space"},
			{"cooldown": 8.8, "desc": "Wider blast with heavier damage and violent knockback"},
			{"cooldown": 7.8, "desc": "Huge blast that brutally resets nearby scrambles"},
		]
	},
]

const SKILL_SLOT_KEYS = [KEY_Q]
const SKILL_SLOT_LABELS = ["Q"]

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

func _get_localized_skill_name(skill_id: String) -> String:
	var skill_def := _get_skill_def(skill_id)
	if current_language == "zh":
		var loc: Dictionary = SKILL_LOCALIZATION.get(skill_id, {})
		return str(loc.get("zh_name", skill_def.get("name", skill_id)))
	return str(skill_def.get("name", skill_id))

func _get_localized_skill_summary(skill_id: String, level: int = -1) -> String:
	var skill_def := _get_skill_def(skill_id)
	if current_language == "zh":
		var loc: Dictionary = SKILL_LOCALIZATION.get(skill_id, {})
		if level > 0:
			var levels: Array = loc.get("zh_levels", [])
			if not levels.is_empty():
				return str(levels[clampi(level - 1, 0, levels.size() - 1)])
		return str(loc.get("zh_desc", skill_def.get("desc", "")))
	var levels: Array = skill_def.get("levels", [])
	if level > 0 and not levels.is_empty():
		return str(levels[clampi(level - 1, 0, levels.size() - 1)].get("desc", ""))
	return str(skill_def.get("desc", ""))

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
		State.SKILL_DRAFT:
			_build_skill_selection_ui(current_skill_choices)
		State.REWARD:
			_build_reward_selection_ui(current_reward_choices)
		State.FIGHTING:
			if run_active and match_active:
				result_label.text = _ui_text("stage", [run_stage])
			elif restart_label.visible:
				if run_stage > 0:
					if is_instance_valid(run_player_ball) and not run_player_ball.is_dead:
						result_label.text = _ui_text("run_clear")
					else:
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
	title.position = Vector2(-280, 18)
	title.size = Vector2(560, 54)
	_style_label(title, 40, UI_TEXT_COLOR, 6)
	menu_node.add_child(title)

	var sub = Label.new()
	sub.text = _ui_text("menu_subtitle")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-320, 68)
	sub.size = Vector2(640, 34)
	_style_label(sub, 20, UI_MUTED_TEXT_COLOR, 4)
	menu_node.add_child(sub)

	var panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-360, -176)
	panel.size = Vector2(720, 420)
	panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	menu_node.add_child(panel)

	var root = VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	var prompt = Label.new()
	prompt.text = _ui_text("menu_prompt")
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.custom_minimum_size = Vector2(0, 30)
	_style_label(prompt, 24, UI_TEXT_COLOR, 4)
	root.add_child(prompt)

	var carousel = HBoxContainer.new()
	carousel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carousel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	carousel.alignment = BoxContainer.ALIGNMENT_CENTER
	carousel.add_theme_constant_override("separation", 16)
	root.add_child(carousel)

	var left_arrow = Button.new()
	left_arrow.text = "<"
	left_arrow.custom_minimum_size = Vector2(74, 88)
	left_arrow.pressed.connect(_shift_menu_fighter_selection.bind(-1))
	_style_button(left_arrow, Color(0.74, 0.76, 0.82))
	left_arrow.add_theme_font_size_override("font_size", 34)
	carousel.add_child(left_arrow)

	var fighter_card = PanelContainer.new()
	fighter_card.custom_minimum_size = Vector2(500, 214)
	fighter_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fighter_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fighter_card.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR.darkened(0.05), UI_PANEL_BORDER))
	carousel.add_child(fighter_card)

	var card_body = VBoxContainer.new()
	card_body.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_body.add_theme_constant_override("separation", 10)
	fighter_card.add_child(card_body)

	var fighter_name = Label.new()
	fighter_name.name = "FighterNameLabel"
	fighter_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fighter_name.custom_minimum_size = Vector2(0, 40)
	_style_label(fighter_name, 30, UI_TEXT_COLOR, 5)
	card_body.add_child(fighter_name)

	var preview_holder = SubViewportContainer.new()
	preview_holder.custom_minimum_size = Vector2(0, 176)
	preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.stretch = true
	card_body.add_child(preview_holder)

	var preview_viewport = SubViewport.new()
	preview_viewport.name = "FighterPreviewViewport"
	preview_viewport.size = Vector2i(320, 224)
	preview_viewport.transparent_bg = true
	preview_viewport.disable_3d = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_holder.add_child(preview_viewport)

	var preview_root = Node2D.new()
	preview_root.name = "FighterPreviewRoot"
	preview_viewport.add_child(preview_root)

	var fighter_desc = Label.new()
	fighter_desc.name = "FighterDescLabel"
	fighter_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fighter_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fighter_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fighter_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fighter_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(fighter_desc, 19, UI_MUTED_TEXT_COLOR, 4)
	card_body.add_child(fighter_desc)

	var fighter_page = Label.new()
	fighter_page.name = "FighterPageLabel"
	fighter_page.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fighter_page.custom_minimum_size = Vector2(0, 22)
	_style_label(fighter_page, 18, UI_MUTED_TEXT_COLOR, 3)
	card_body.add_child(fighter_page)

	var right_arrow = Button.new()
	right_arrow.text = ">"
	right_arrow.custom_minimum_size = Vector2(74, 88)
	right_arrow.pressed.connect(_shift_menu_fighter_selection.bind(1))
	_style_button(right_arrow, Color(0.74, 0.76, 0.82))
	right_arrow.add_theme_font_size_override("font_size", 34)
	carousel.add_child(right_arrow)

	var actions = HBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 12)
	root.add_child(actions)

	var pick_button = Button.new()
	pick_button.name = "PickStarterButton"
	pick_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick_button.custom_minimum_size = Vector2(0, 52)
	pick_button.pressed.connect(func() -> void:
		if not FIGHTERS.is_empty():
			_on_fighter_picked(menu_fighter_index)
	)
	actions.add_child(pick_button)

	var quit_button = Button.new()
	quit_button.name = "QuitGameButton"
	quit_button.text = _ui_text("quit_game")
	quit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_button.custom_minimum_size = Vector2(0, 52)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	_style_button(quit_button, Color(0.82, 0.46, 0.46))
	actions.add_child(quit_button)

	_refresh_menu_fighter_card()

func _build_skill_selection_ui(choices: Array) -> void:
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
	title.text = _ui_text("choose_arcana_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-300, 26)
	title.size = Vector2(600, 48)
	_style_label(title, 34, UI_TEXT_COLOR, 5)
	menu_node.add_child(title)

	var sub = Label.new()
	sub.text = _ui_text("choose_arcana_sub")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-360, 74)
	sub.size = Vector2(720, 34)
	_style_label(sub, 20, UI_MUTED_TEXT_COLOR, 4)
	menu_node.add_child(sub)

	var cards = HBoxContainer.new()
	cards.set_anchors_preset(Control.PRESET_CENTER)
	cards.position = Vector2(-480, -90)
	cards.size = Vector2(960, 260)
	cards.add_theme_constant_override("separation", 18)
	menu_node.add_child(cards)

	for skill in choices:
		var button = Button.new()
		button.text = _build_skill_card_text(str(skill["id"]))
		button.custom_minimum_size = Vector2(308, 240)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_skill_picked.bind(str(skill["id"])))
		_style_button(button, Color(0.48, 0.72, 0.96))
		cards.add_child(button)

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

	if is_instance_valid(run_player_ball):
		var stats_label = Label.new()
		stats_label.text = _build_player_stats(run_player_ball)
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
		var data := _get_reward_data(run_player_ball, reward_id)
		var reward_name: String = data.name
		var reward_desc: String = data.desc
		
		if reward_id == "skill" and not run_player_skills.is_empty():
			reward_name = _ui_text("skill_upgrade_suffix", [_get_localized_skill_name(run_player_skills[0])])
		
		button.text = reward_name + "\n\n" + reward_desc
		button.custom_minimum_size = Vector2(308, 240)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_reward_picked.bind(reward_id))
		_style_button(button, Color(0.45, 0.66, 0.88))
		cards.add_child(button)

func _build_shop_build_ui() -> void:
	_free_menu()
	menu_node = Control.new()
	menu_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(menu_node)

	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UI_BG_COLOR
	menu_node.add_child(bg)

	_add_language_toggle_button(menu_node)

	var hero_name := _get_localized_fighter_name(pseudo_run_state.player_hero_id)
	var viewport_size := get_viewport_rect().size
	var compact_scale: float = clampf(minf(viewport_size.x / 1600.0, viewport_size.y / 900.0), 0.65, 1.0)
	var panel_gap := int(round(10.0 * compact_scale))
	var section_margin := int(round(14.0 * compact_scale))
	var board_columns: int = 8
	var board_rows: int = 16
	var shop_panel_width := int(clampf(viewport_size.x * 0.16, 170.0, 250.0))
	var side_panel_width := int(clampf(viewport_size.x * 0.13, 150.0, 220.0))
	var board_available_width := viewport_size.x - section_margin * 2 - shop_panel_width - side_panel_width - panel_gap * 2 - 12
	var board_available_height := viewport_size.y - int(round(130.0 * compact_scale))
	var grid_h_gap := 1
	var grid_v_gap := 1
	var cell_raw_width: float = float(board_available_width - grid_h_gap * max(0, board_columns - 1)) / float(max(1, board_columns))
	var cell_raw_height: float = float(board_available_height - grid_v_gap * max(0, board_rows - 1)) / float(max(1, board_rows))
	var cell_sz: int = int(clampf(minf(cell_raw_width, cell_raw_height), 16.0, 38.0))
	_pseudo_grid_cell_size = float(cell_sz)
	var cell_width: int = cell_sz
	var cell_height: int = cell_sz

	var title = Label.new()
	title.text = "准备阶段"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = section_margin
	title.offset_top = 6
	title.offset_right = -section_margin
	title.offset_bottom = 6 + int(round(32.0 * compact_scale))
	_style_label(title, int(round(28.0 * compact_scale)), UI_TEXT_COLOR, 5)
	menu_node.add_child(title)

	var sub = Label.new()
	sub.text = "主将：%s    回合 %d    金币 %d    奖杯 %d / %d    生命 %d" % [
		hero_name,
		pseudo_run_state.round_index,
		pseudo_run_state.gold,
		pseudo_run_state.trophies,
		RunState.TARGET_TROPHIES,
		pseudo_run_state.hearts,
	]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_left = section_margin
	sub.offset_top = 38
	sub.offset_right = -section_margin
	sub.offset_bottom = 38 + int(round(24.0 * compact_scale))
	_style_label(sub, int(round(15.0 * compact_scale)), UI_MUTED_TEXT_COLOR, 4)
	menu_node.add_child(sub)

	var toolbar = HFlowContainer.new()
	toolbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toolbar.offset_left = section_margin
	toolbar.offset_top = 62
	toolbar.offset_right = -section_margin
	toolbar.offset_bottom = 62 + int(round(38.0 * compact_scale))
	toolbar.add_theme_constant_override("separation", 8)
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

	var status = Label.new()
	status.text = _get_pseudo_build_status_label()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.set_anchors_preset(Control.PRESET_TOP_WIDE)
	status.offset_left = section_margin
	status.offset_top = 104
	status.offset_right = -section_margin
	status.offset_bottom = 104 + int(round(30.0 * compact_scale))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(status, int(round(14.0 * compact_scale)), UI_TEXT_COLOR, 3)
	menu_node.add_child(status)

	var layout = HBoxContainer.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = section_margin
	layout.offset_top = 140
	layout.offset_right = -section_margin
	layout.offset_bottom = -section_margin
	layout.add_theme_constant_override("separation", panel_gap)
	menu_node.add_child(layout)

	var shop_panel = PanelContainer.new()
	shop_panel.custom_minimum_size = Vector2(shop_panel_width, 0)
	shop_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(shop_panel)

	var shop_scroll = ScrollContainer.new()
	shop_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_panel.add_child(shop_scroll)

	var shop_root = VBoxContainer.new()
	shop_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_root.add_theme_constant_override("separation", 10)
	shop_scroll.add_child(shop_root)

	var shop_title = Label.new()
	shop_title.text = "商店"
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title.custom_minimum_size = Vector2(0, 24)
	_style_label(shop_title, 20, UI_TEXT_COLOR, 4)
	shop_root.add_child(shop_title)

	for entry in pseudo_run_state.shop_entries:
		var item_id := str(entry.get("item_id", ""))
		var item_def := ItemCatalog.get_item(item_id)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		shop_root.add_child(row)

		var entry_button = Button.new()
		entry_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry_button.custom_minimum_size = Vector2(0, int(round(54.0 * compact_scale)))
		entry_button.text = _build_pseudo_shop_entry_text(entry, item_def)
		entry_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entry_button.disabled = bool(entry.get("sold", false))
		entry_button.pressed.connect(_on_pseudo_shop_entry_pressed.bind(str(entry.get("entry_id", ""))))
		entry_button.mouse_entered.connect(_set_pseudo_hover_item.bind(item_id))
		entry_button.mouse_exited.connect(_clear_pseudo_hover_item)
		
		var accent := UI_COLOR_HERO_MOD if str(item_def.get("category", "")) == "hero_mod" else UI_COLOR_ARENA_FIXTURE
		_style_button(entry_button, accent)
		row.add_child(entry_button)

		var lock_button = Button.new()
		lock_button.custom_minimum_size = Vector2(56, int(round(54.0 * compact_scale)))
		lock_button.text = "锁定" if not pseudo_run_state.is_entry_locked(str(entry.get("entry_id", ""))) else "已锁"
		lock_button.disabled = bool(entry.get("sold", false))
		lock_button.pressed.connect(_on_pseudo_lock_toggled.bind(str(entry.get("entry_id", ""))))
		lock_button.mouse_entered.connect(_set_pseudo_hover_item.bind(item_id))
		lock_button.mouse_exited.connect(_clear_pseudo_hover_item)
		_style_button(lock_button, Color(0.78, 0.72, 0.48))
		row.add_child(lock_button)

	var board_panel = PanelContainer.new()
	board_panel.custom_minimum_size = Vector2(0, 0)
	board_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(board_panel)

	var board_root = VBoxContainer.new()
	board_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_root.add_theme_constant_override("separation", 5)
	board_panel.add_child(board_root)

	var board_title = Label.new()
	board_title.text = "半场网格"
	board_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_title.custom_minimum_size = Vector2(0, 22)
	_style_label(board_title, 20, UI_TEXT_COLOR, 4)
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
			cell_button.custom_minimum_size = Vector2(cell_width, cell_height)
			cell_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var unlocked := pseudo_run_state.player_board.is_cell_unlocked(cell)
			cell_button.text = _get_pseudo_board_cell_label(cell)
			cell_button.pressed.connect(_on_pseudo_board_cell_pressed.bind(cell))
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
	side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_panel.add_theme_stylebox_override("panel", _make_button_style(UI_PANEL_COLOR, UI_PANEL_BORDER))
	layout.add_child(side_panel)

	var side_scroll = ScrollContainer.new()
	side_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(side_scroll)

	var side_root = VBoxContainer.new()
	side_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_root.add_theme_constant_override("separation", 6)
	side_scroll.add_child(side_root)

	var equip_title = Label.new()
	equip_title.text = "主将装备"
	equip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equip_title.custom_minimum_size = Vector2(0, 22)
	_style_label(equip_title, 17, UI_TEXT_COLOR, 4)
	side_root.add_child(equip_title)

	if pseudo_run_state.equipped_hero_items.is_empty():
		var empty_equip = Label.new()
		empty_equip.text = "暂无已装备道具"
		empty_equip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_equip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(empty_equip, 12, UI_MUTED_TEXT_COLOR, 3)
		side_root.add_child(empty_equip)
	else:
		for equipped_entry in pseudo_run_state.equipped_hero_items:
			var equipped_item_id := str(equipped_entry.get("item_id", ""))
			var equipped_def := ItemCatalog.get_item(equipped_item_id)
			var equipped_button = Button.new()
			equipped_button.custom_minimum_size = Vector2(0, int(round(42.0 * compact_scale)))
			equipped_button.text = _build_pseudo_inventory_item_text(equipped_entry, equipped_def, true)
			equipped_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			equipped_button.pressed.connect(_on_pseudo_equipped_item_pressed.bind(str(equipped_entry.get("inventory_id", ""))))
			equipped_button.mouse_entered.connect(_set_pseudo_hover_item.bind(equipped_item_id))
			equipped_button.mouse_exited.connect(_clear_pseudo_hover_item)
			_style_button(equipped_button, UI_COLOR_HERO_MOD)
			side_root.add_child(equipped_button)

	var backpack_title = Label.new()
	backpack_title.text = "背包"
	backpack_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	backpack_title.custom_minimum_size = Vector2(0, 22)
	_style_label(backpack_title, 17, UI_TEXT_COLOR, 4)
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
			var backpack_button = Button.new()
			backpack_button.custom_minimum_size = Vector2(0, int(round(44.0 * compact_scale)))
			backpack_button.text = _build_pseudo_inventory_item_text(backpack_entry, backpack_def, false)
			backpack_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			backpack_button.pressed.connect(_on_pseudo_backpack_item_pressed.bind(str(backpack_entry.get("inventory_id", ""))))
			backpack_button.mouse_entered.connect(_set_pseudo_hover_item.bind(backpack_item_id))
			backpack_button.mouse_exited.connect(_clear_pseudo_hover_item)
			
			var is_selected := str(backpack_entry.get("inventory_id", "")) == pseudo_pending_shop_entry_id
			var accent_base := UI_COLOR_HERO_MOD if str(backpack_def.get("category", "")) == "hero_mod" else UI_COLOR_ARENA_FIXTURE
			var accent := accent_base.lightened(0.3) if is_selected else accent_base
			
			_style_button(backpack_button, accent)
			side_root.add_child(backpack_button)

	_create_pseudo_hover_tooltip()
	
	_pseudo_placement_preview_node = Node2D.new()
	_pseudo_placement_preview_node.z_index = 40
	menu_node.add_child(_pseudo_placement_preview_node)
	_update_pseudo_placement_preview()

func _build_pseudo_shop_entry_text(entry: Dictionary, item_def: Dictionary) -> String:
	if bool(entry.get("sold", false)):
		return "已售出"
	if item_def.is_empty():
		return "未知道具"
	var tag_text := ", ".join(PackedStringArray(item_def.get("tags", [])))
	var category := str(item_def.get("category", ""))
	if category == "hero_mod":
		return "%s\n%d金\n%s" % [
			str(item_def.get("name", "道具")),
			int(item_def.get("cost", 0)),
			tag_text,
		]
	else:
		return "%s\n%s  %d金\n%s" % [
			str(item_def.get("name", "道具")),
			str(item_def.get("shape", "?")),
			int(item_def.get("cost", 0)),
			tag_text,
		]

func _build_pseudo_inventory_item_text(entry: Dictionary, item_def: Dictionary, equipped: bool) -> String:
	if item_def.is_empty():
		return "未知道具"
	var prefix := "已装备" if equipped else "背包"
	var category := str(item_def.get("category", ""))
	var suffix := "点击卸下" if equipped else ("点击装备" if category == "hero_mod" else "点击选中")
	if category == "hero_mod":
		return "%s\n%s\n%s" % [
			prefix,
			str(item_def.get("name", "道具")),
			suffix,
		]
	else:
		return "%s | %s\n%s\n%s" % [
			prefix,
			str(item_def.get("shape", "?")),
			str(item_def.get("name", "道具")),
			suffix,
		]

func _get_pseudo_tooltip_text() -> String:
	if pseudo_hover_item_id == "":
		return ""
	var item_def := ItemCatalog.get_item(pseudo_hover_item_id)
	if item_def.is_empty():
		return "该道具说明暂时缺失。"
	var tags := PackedStringArray(item_def.get("tags", []))
	var tag_text := "无标签" if tags.is_empty() else ", ".join(tags)
	var category := str(item_def.get("category", ""))
	if category == "hero_mod":
		return "%s\n%s\n价格：%d\n标签：%s\n\n效果：%s\n\n设计意图：%s" % [
			str(item_def.get("name", "道具")),
			_get_pseudo_item_category_text(category),
			int(item_def.get("cost", 0)),
			tag_text,
			str(item_def.get("combat_text", "暂无局内效果说明。")),
			str(item_def.get("design_intent", "暂无设计意图说明。")),
		]
	else:
		return "%s\n%s\n形状：%s   价格：%d\n标签：%s\n\n效果：%s\n\n设计意图：%s" % [
			str(item_def.get("name", "道具")),
			_get_pseudo_item_category_text(category),
			str(item_def.get("shape", "?")),
			int(item_def.get("cost", 0)),
			tag_text,
			str(item_def.get("combat_text", "暂无局内效果说明。")),
			str(item_def.get("design_intent", "暂无设计意图说明。")),
		]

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
		_:
			return "类型：未分类道具"

func _set_pseudo_hover_item(item_id: String) -> void:
	pseudo_hover_item_id = item_id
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
	if item_def.is_empty() or str(item_def.get("category", "")) != "arena_fixture":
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
	
	_build_composite_visual_from_cells(_pseudo_placement_preview_node, preview_cells, cell_size, tint, glow)

func _clear_pseudo_hover_item() -> void:
	pseudo_hover_item_id = ""
	pseudo_hovered_board_cell = Vector2i(-1, -1)
	_update_pseudo_placement_preview()
	_refresh_pseudo_tooltip_label()

func _on_pseudo_board_cell_hovered(cell: Vector2i) -> void:
	pseudo_hovered_board_cell = cell
	_update_pseudo_placement_preview()
	if not pseudo_run_state.player_board.is_cell_unlocked(cell):
		pseudo_hover_item_id = ""
		_refresh_pseudo_tooltip_label()
		return
	var entry := pseudo_run_state.player_board.get_entry_at(cell)
	if entry.is_empty():
		pseudo_hover_item_id = ""
		_refresh_pseudo_tooltip_label()
		return
	pseudo_hover_item_id = str(entry.get("item_id", ""))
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
		var entry := pseudo_run_state.get_backpack_item(pseudo_pending_shop_entry_id)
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
	left_stats.text = ""
	right_stats.text = ""
	_build_shop_build_ui()

func _start_pseudo_run(index: int) -> void:
	if index < 0 or index >= FIGHTERS.size():
		return
	_cancel_skill_targeting()
	_clear_balls()
	run_active = false
	run_stage = 0
	run_player_fighter_index = -1
	pseudo_run_active = true
	pseudo_in_self_test = false
	pseudo_pending_shop_entry_id = ""
	pseudo_pending_rotation = 0
	pseudo_build_status_text = ""
	var fighter_key := str(FIGHTERS[index].get("name", ""))
	pseudo_run_state.begin_new_run(fighter_key)
	pseudo_run_state.begin_shop_round()
	pseudo_shop_system.refill_shop(pseudo_run_state)
	pseudo_build_status_text = "新一轮准备开始。先买道具放进背包，再从背包里装备或摆放。"
	_show_shop_build_phase()

func _on_pseudo_reroll_pressed() -> void:
	if not pseudo_shop_system.reroll_shop(pseudo_run_state):
		pseudo_build_status_text = "金币不足，无法刷新商店。"
		_build_shop_build_ui()
		return
	pseudo_build_status_text = "商店已刷新。"
	_build_shop_build_ui()

func _on_pseudo_shop_entry_pressed(entry_id: String) -> void:
	var entry := pseudo_shop_system.get_entry(pseudo_run_state, entry_id)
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
	var inventory_id := pseudo_run_state.add_item_to_backpack(str(item_def.get("id", "")))
	pseudo_pending_shop_entry_id = inventory_id if str(item_def.get("category", "")) == "arena_fixture" else ""
	pseudo_pending_rotation = 0
	_update_pseudo_placement_preview()
	pseudo_build_status_text = "已购买 %s，并放入背包。" % str(item_def.get("name", "道具"))
	_build_shop_build_ui()

func _on_pseudo_lock_toggled(entry_id: String) -> void:
	var next_locked := not pseudo_run_state.is_entry_locked(entry_id)
	pseudo_run_state.set_entry_locked(entry_id, next_locked)
	pseudo_build_status_text = "已锁定商店条目。" if next_locked else "已取消锁定。"
	_build_shop_build_ui()

func _rotate_pending_pseudo_item(dir: int = 1) -> void:
	if pseudo_pending_shop_entry_id == "":
		return
	pseudo_pending_rotation = posmod(pseudo_pending_rotation + dir, 4)
	_build_shop_build_ui()
	_update_pseudo_placement_preview()

func _on_pseudo_backpack_item_pressed(inventory_id: String) -> void:
	var entry := pseudo_run_state.get_backpack_item(inventory_id)
	if entry.is_empty():
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	if item_def.is_empty():
		return
	if str(item_def.get("category", "")) == "hero_mod":
		pseudo_run_state.equip_backpack_item(inventory_id)
		if pseudo_pending_shop_entry_id == inventory_id:
			pseudo_pending_shop_entry_id = ""
		pseudo_build_status_text = "已将 %s 装备到主将。" % str(item_def.get("name", "道具"))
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
	var entry := pseudo_run_state.unequip_hero_item(inventory_id)
	if entry.is_empty():
		return
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	pseudo_build_status_text = "已卸下 %s，并放回背包。" % str(item_def.get("name", "道具"))
	_build_shop_build_ui()

func _on_pseudo_board_cell_pressed(cell: Vector2i) -> void:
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
		if str(item_def.get("category", "")) != "arena_fixture":
			pseudo_build_status_text = "%s 不是地块环境件，请在背包里点击装备。" % str(item_def.get("name", "道具"))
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
	if not pseudo_run_state.player_board.is_cell_unlocked(cell):
		return ""
	var entry := pseudo_run_state.player_board.get_entry_at(cell)
	if entry.is_empty():
		return ""
	var item_def := ItemCatalog.get_item(str(entry.get("item_id", "")))
	if item_def.is_empty():
		return "?"
	var origin := BoardState._read_cell(entry.get("origin", Vector2i.ZERO))
	if origin == cell:
		var item_name := str(item_def.get("name", "道具"))
		return item_name.substr(0, mini(item_name.length(), 2))
	return "■"

func _start_pseudo_self_test() -> void:
	_clear_balls()
	_begin_match()
	pseudo_in_self_test = true
	var opponent_hero_id := _pick_random_pseudo_enemy_hero()
	var plan := pseudo_combat_director.build_random_enemy_match(pseudo_run_state, opponent_hero_id)
	var meta: Dictionary = plan.get("meta", {})
	result_label.text = "遭遇战：随机敌人（强度 %s）" % str(meta.get("enemy_power", "普通"))
	restart_label.visible = false
	for fixture in plan.get("player_half", []):
		_spawn_pseudo_fixture_from_plan(fixture)
	for fixture in plan.get("opponent_half", []):
		_spawn_pseudo_fixture_from_plan(fixture)
	var player_ball := _spawn_pseudo_hero_ball(str(plan.get("player_hero_id", "")), Vector2(plan.get("player_spawn", Vector2(-170, 0))), 0, plan.get("player_half", []), pseudo_run_state.equipped_hero_items)
	var enemy_ball := _spawn_pseudo_hero_ball(
		str(plan.get("opponent_hero_id", "")),
		Vector2(plan.get("opponent_spawn", Vector2(170, 0))),
		1,
		plan.get("opponent_half", []),
		[],
		meta
	)
	if is_instance_valid(player_ball):
		player_ball.apply_central_impulse(Vector2(randf_range(-380, 380), randf_range(-260, 260)))
	if is_instance_valid(enemy_ball):
		enemy_ball.apply_central_impulse(Vector2(randf_range(-380, 380), randf_range(-260, 260)))
	_update_stats()

func _spawn_pseudo_hero_ball(hero_id: String, pos: Vector2, team_id: int, item_plan: Array, extra_mods: Array = [], battle_meta: Dictionary = {}) -> Ball:
	var fighter_index := _find_fighter_index_by_name(hero_id)
	if fighter_index < 0:
		return null
	var ball := _spawn_fighter(FIGHTERS[fighter_index], pos)
	ball.team_id = team_id
	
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
	var early_pool := ["Justice", "Hermit", "Magician", "Strength"]
	var full_pool: Array[String] = []
	if pseudo_run_state.round_index <= 2:
		for hero_id in early_pool:
			if hero_id != pseudo_run_state.player_hero_id and _find_fighter_index_by_name(hero_id) >= 0:
				full_pool.append(hero_id)
	if full_pool.is_empty():
		for fighter in FIGHTERS:
			var hero_id := str(fighter.get("name", ""))
			if hero_id == "" or hero_id == pseudo_run_state.player_hero_id:
				continue
			full_pool.append(hero_id)
	if full_pool.is_empty():
		return pseudo_run_state.player_hero_id
	return full_pool[randi() % full_pool.size()]

func _spawn_pseudo_fixture_from_plan(fixture_plan: Dictionary) -> void:
	if str(fixture_plan.get("category", "")) != "arena_fixture":
		return
	var item_id := str(fixture_plan.get("item_id", ""))
	var item_def := ItemCatalog.get_item(item_id)
	var item_name := str(item_def.get("name", "障碍物"))
	
	var body = StaticBody2D.new()
	body.position = Vector2.ZERO
	body.collision_layer = 4
	body.collision_mask = 0
	body.add_to_group("pseudo_fixture")
	body.set_meta("item_id", item_id)
	body.set_meta("team_id", int(fixture_plan.get("team_id", 0)))
	var tint := Color(0.42, 0.72, 0.92, 0.92) if int(fixture_plan.get("team_id", 0)) == 0 else Color(0.94, 0.46, 0.46, 0.92)
	var glow := tint.lightened(0.28)
	var cell_size := CombatDirector.GRID_CELL_SIZE * 0.78
	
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

	# Visuals and collision are both generated from the same local grid cells.
	_build_composite_visual_from_cells(body, local_cells, CombatDirector.GRID_CELL_SIZE.x, tint, glow)

	# Apply collision generation from the same local grid cells.
	_build_collision_shapes_from_cells(body, local_cells, CombatDirector.GRID_CELL_SIZE.x)
	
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
			offset_x *= -1.0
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

func _build_composite_visual_from_cells(body: Node2D, cells: Array, cell_size: float, tint: Color, glow: Color) -> void:
	var visual_root := Node2D.new()
	visual_root.modulate = Color(1.0, 1.0, 1.0, tint.a)
	body.add_child(visual_root)
	var fill_tint := Color(tint.r, tint.g, tint.b, 1.0)
	var outline_glow := Color(glow.r, glow.g, glow.b, 1.0)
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
		fill.color = fill_tint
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
		for _roll_index in range(pending_count):
			if randf() < 0.5:
				earned_gold += 1
	if earned_gold > 0:
		pseudo_run_state.add_gold(earned_gold)
		return "投币瓢虫在这场自测后产出 %d 金。" % earned_gold
	return ""

func _find_fighter_index_by_name(fighter_name: String) -> int:
	for index in range(FIGHTERS.size()):
		if str(FIGHTERS[index].get("name", "")) == fighter_name:
			return index
	return -1

func _return_from_pseudo_self_test() -> void:
	pseudo_in_self_test = false
	_cleanup_finished_match()
	var previous_status := pseudo_build_status_text
	var payout := pseudo_run_state.begin_shop_round()
	pseudo_shop_system.refill_shop(pseudo_run_state)
	var status_parts: PackedStringArray = []
	if previous_status != "":
		status_parts.append(previous_status)
	status_parts.append("新回合开始：获得 %d 金，商店已刷新。" % payout)
	pseudo_build_status_text = "\n".join(status_parts)
	_show_shop_build_phase()

func _ready() -> void:
	Engine.time_scale = 1.0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_build_arena()
	_style_hud()
	_build_fight_pause_ui()
	_bootstrap_pseudo_pvp_foundation()
	_show_menu()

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
	_tick_skill_cooldowns(delta)
	_update_emperor_grid(delta)
	_update_mud_zones(delta)
	if targeting_skill_id != "":
		queue_redraw()
	_update_stats()

func _input(event: InputEvent) -> void:
	if state == State.MENU and is_instance_valid(menu_node):
		if event is InputEventKey and event.echo:
			return
		if event.is_action_pressed("ui_left"):
			_shift_menu_fighter_selection(-1)
			return
		if event.is_action_pressed("ui_right"):
			_shift_menu_fighter_selection(1)
			return
		if event.is_action_pressed("ui_accept") and not FIGHTERS.is_empty():
			_on_fighter_picked(menu_fighter_index)
			return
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
	if event.is_action_pressed("ui_accept") and state == State.FIGHTING and not match_active:
		if pseudo_in_self_test:
			_return_from_pseudo_self_test()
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
	if targeting_skill_id != "":
		_handle_targeting_input(event)
		return
	_handle_skill_hotkeys(event)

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

	if targeting_skill_id == "":
		return
	var mouse_pos := get_global_mouse_position()
	if targeting_skill_id == "barrier":
		draw_circle(mouse_pos, 10.0, Color(0.8, 0.95, 1.0, 0.7))
		if barrier_has_anchor:
			draw_line(barrier_anchor_point, mouse_pos, Color(0.6, 0.9, 1.0, 0.85), 8.0)
			draw_circle(barrier_anchor_point, 12.0, Color(0.6, 0.9, 1.0, 0.65))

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
	_style_label(left_stats, 18, UI_TEXT_COLOR, 4)
	_style_label(right_stats, 18, UI_TEXT_COLOR, 4)
	left_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _style_label(control: Control, font_size: int, font_color: Color, outline_size: int) -> void:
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
	if targeting_skill_id == "":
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
	run_player_ball = null
	_clear_arena_effects()

func _clear_arena_effects() -> void:
	for child in arena_node.get_children():
		if child is Ball:
			continue
		if child is Node and child.is_in_group("arena_boundary"):
			continue
		child.queue_free()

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
	if preserve_ball != null and preserve_ball == run_player_ball:
		run_player_ball = preserve_ball
	else:
		run_player_ball = null
	_update_stats()

func _free_menu() -> void:
	menu_preview_ball = null
	pseudo_tooltip_panel = null
	pseudo_tooltip_body_label = null
	_pseudo_placement_preview_node = null
	if is_instance_valid(menu_node):
		menu_node.queue_free()
	menu_node = null

func _shift_menu_fighter_selection(step: int) -> void:
	if not is_instance_valid(menu_node) or FIGHTERS.is_empty():
		return
	menu_fighter_index = posmod(menu_fighter_index + step, FIGHTERS.size())
	_refresh_menu_fighter_card()

func _refresh_menu_fighter_card() -> void:
	if not is_instance_valid(menu_node) or FIGHTERS.is_empty():
		return
	menu_fighter_index = clampi(menu_fighter_index, 0, FIGHTERS.size() - 1)
	var fighter: Dictionary = FIGHTERS[menu_fighter_index]
	var fighter_name = menu_node.find_child("FighterNameLabel", true, false) as Label
	var fighter_desc = menu_node.find_child("FighterDescLabel", true, false) as Label
	var fighter_page = menu_node.find_child("FighterPageLabel", true, false) as Label
	var pick_button = menu_node.find_child("PickStarterButton", true, false) as Button
	if fighter_name != null:
		fighter_name.text = _get_localized_fighter_name(str(fighter.get("name", "Unknown")))
		fighter_name.add_theme_color_override("font_color", fighter.get("color", UI_TEXT_COLOR))
	if fighter_desc != null:
		fighter_desc.text = _get_localized_fighter_desc(fighter)
	if fighter_page != null:
		fighter_page.text = "%d / %d" % [menu_fighter_index + 1, FIGHTERS.size()]
	if pick_button != null:
		pick_button.text = _ui_text("start_as", [_get_localized_fighter_name(str(fighter.get("name", "STARTER")))])
		_style_button(pick_button, fighter.get("color", UI_PANEL_BORDER))
	_rebuild_menu_fighter_preview(fighter)

func _rebuild_menu_fighter_preview(fighter: Dictionary) -> void:
	if not is_instance_valid(menu_node):
		return
	var preview_root = menu_node.find_child("FighterPreviewRoot", true, false) as Node2D
	if preview_root == null:
		return
	for child in preview_root.get_children():
		child.queue_free()
	menu_preview_ball = null
	var preview_ball = ball_scene.instantiate() as Ball
	if preview_ball == null:
		return
	preview_ball.process_mode = Node.PROCESS_MODE_DISABLED
	preview_ball.set_meta("fighter_key", str(fighter.get("name", "Preview")))
	preview_ball.ball_name = _get_localized_fighter_name(str(fighter.get("name", "Preview")))
	preview_ball.ball_color = fighter.get("color", Color.WHITE)
	preview_ball.position = Vector2(160, 112)
	preview_ball.freeze = true
	preview_ball.sleeping = true
	preview_ball.weapon_angle = -PI * 0.38
	preview_root.add_child(preview_ball)
	_configure_fighter_ball(preview_ball, fighter, false)
	var hp_label = preview_ball.get_node_or_null("HPLabel") as Label
	if hp_label != null:
		hp_label.visible = false
	var name_label = preview_ball.get_node_or_null("NameLabel") as Label
	if name_label != null:
		name_label.visible = false
	if preview_ball.is_justice_type:
		preview_ball.set("_justice_shield_angle", -PI * 0.18)
	menu_preview_ball = preview_ball
	preview_ball.queue_redraw()

func _begin_match() -> void:
	_free_menu()
	_cancel_skill_targeting()
	mud_zones.clear()
	_close_fight_pause()
	Engine.time_scale = user_time_scale
	state = State.FIGHTING
	match_active = true
	match_time = 0.0
	current_gravity = initial_gravity
	emperor_cleansing_timer = EMPEROR_CLEANSE_INTERVAL
	emperor_warning_timer = 0.0
	emperor_cleansing_count = 1
	is_emperor_warning = false
	active_grid_cells.clear()
	result_label.text = ""
	restart_label.text = ""
	restart_label.visible = false
	left_stats.text = ""
	right_stats.text = ""
	_set_fight_pause_button_visible(true)

func _show_menu() -> void:
	_close_fight_pause()
	_set_fight_pause_button_visible(false)
	_cancel_skill_targeting()
	Engine.time_scale = 1.0
	user_time_scale = 1.0
	_refresh_speed_button_styles()
	state = State.MENU
	pseudo_run_active = false
	pseudo_in_self_test = false
	pseudo_pending_shop_entry_id = ""
	pseudo_pending_rotation = 0
	pseudo_build_status_text = ""
	pseudo_hover_item_id = ""
	pseudo_run_state = RunState.new()
	pick_left = -1
	pick_right = -1
	match_time = 0.0
	current_gravity = 0.0
	run_active = false
	run_stage = 0
	run_player_fighter_index = -1
	run_player_ball = null
	run_player_snapshot = {}
	run_player_skills.clear()
	run_skill_cooldowns.clear()
	run_skill_levels.clear()
	run_seen_arsenal_reward = false
	skill_draft_context = ""
	skill_status_text = ""
	current_skill_choices.clear()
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

func _on_fighter_picked(index: int) -> void:
	_start_pseudo_run(index)

func _start_run(index: int) -> void:
	run_active = true
	run_stage = 0
	run_player_fighter_index = index
	run_player_snapshot = {}
	run_player_skills.clear()
	run_skill_cooldowns.clear()
	run_skill_levels.clear()
	run_seen_arsenal_reward = false
	_show_skill_selection("starter")

func _advance_run_stage() -> void:
	run_stage += 1
	_begin_match()
	result_label.text = _ui_text("stage", [run_stage])
	restart_label.visible = false
	_clear_balls()
	var player_fighter = FIGHTERS[run_player_fighter_index]
	run_player_ball = _spawn_fighter(player_fighter, Vector2(-190, 0))
	run_player_ball.team_id = 0
	run_player_ball.freeze = false
	if run_player_snapshot.is_empty():
		run_player_snapshot = _capture_ball_snapshot(run_player_ball)
	else:
		_apply_ball_snapshot(run_player_ball, run_player_snapshot)
		var stage_recovery: float = _get_stage_recovery_amount(run_player_ball)
		run_player_ball.current_hp = minf(run_player_ball.max_hp, run_player_ball.current_hp + stage_recovery)
	_reset_skill_cooldowns()
	skill_status_text = ""
	run_player_ball.apply_central_impulse(Vector2(randf_range(-450, 450), randf_range(-450, 450)))
	_spawn_run_enemies()
	_update_stats()

func _spawn_run_enemies() -> void:
	var enemy_count := _get_run_enemy_count(run_stage)
	var enemy_positions = _get_run_enemy_positions(enemy_count)
	for i in range(enemy_count):
		var fighter_index = randi() % FIGHTERS.size()
		if fighter_index == run_player_fighter_index and FIGHTERS.size() > 1:
			fighter_index = (fighter_index + 1) % FIGHTERS.size()
		var enemy = _spawn_fighter(FIGHTERS[fighter_index], enemy_positions[i])
		enemy.team_id = 1
		_scale_enemy_for_stage(enemy, run_stage)
		enemy.apply_central_impulse(Vector2(randf_range(-550, 550), randf_range(-550, 550)))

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

func _get_skill_def(skill_id: String) -> Dictionary:
	for skill in ACTIVE_SKILLS:
		if skill["id"] == skill_id:
			return skill
	return {}

func _get_skill_max_level(skill_id: String) -> int:
	var skill_def := _get_skill_def(skill_id)
	var levels: Array = skill_def.get("levels", [])
	return levels.size()

func _get_skill_level(skill_id: String) -> int:
	return int(run_skill_levels.get(skill_id, 0))

func _get_skill_tier(skill_id: String, level: int = -1) -> Dictionary:
	var skill_def := _get_skill_def(skill_id)
	var levels: Array = skill_def.get("levels", [])
	if levels.is_empty():
		return {}
	var resolved_level := level
	if resolved_level < 0:
		resolved_level = _get_skill_level(skill_id)
	if resolved_level <= 0:
		return {}
	return levels[clampi(resolved_level - 1, 0, levels.size() - 1)]

func _get_skill_cooldown(skill_id: String) -> float:
	var tier := _get_skill_tier(skill_id)
	if not tier.is_empty():
		return float(tier.get("cooldown", 0.0))
	var skill_def := _get_skill_def(skill_id)
	return float(skill_def.get("cooldown", 0.0))

func _get_skill_summary(skill_id: String, level: int = -1) -> String:
	return _get_localized_skill_summary(skill_id, level)

func _build_skill_card_text(skill_id: String) -> String:
	var next_level := mini(2, _get_skill_max_level(skill_id))
	var upgrade_line := ""
	if next_level > 1:
		upgrade_line = "\n\nLv2  %s" % _get_skill_summary(skill_id, next_level)
	return "%s\n\nLv1  %s%s\n\n%s" % [
		_get_localized_skill_name(skill_id),
		_get_skill_summary(skill_id, 1),
		upgrade_line,
		_ui_text("skill_card_cd", [float(_get_skill_tier(skill_id, 1).get("cooldown", 0.0))])
	]

func _can_upgrade_active_skill() -> bool:
	if run_player_skills.is_empty():
		return false
	var skill_id: String = run_player_skills[0]
	return _get_skill_level(skill_id) < _get_skill_max_level(skill_id)

func _get_active_skill_upgrade_text() -> String:
	if run_player_skills.is_empty():
		return _ui_text("starter_skill_first")
	var skill_id: String = run_player_skills[0]
	var current_level := _get_skill_level(skill_id)
	var max_level := _get_skill_max_level(skill_id)
	if current_level >= max_level:
		return _ui_text("skill_fully_awakened", [_get_localized_skill_name(skill_id)])
	var next_level := current_level + 1
	return _ui_text("skill_next_level", [_get_localized_skill_name(skill_id), next_level, _get_skill_summary(skill_id, next_level)])

func _upgrade_active_skill() -> bool:
	if not _can_upgrade_active_skill():
		return false
	var skill_id: String = run_player_skills[0]
	var new_level := _get_skill_level(skill_id) + 1
	run_skill_levels[skill_id] = new_level
	run_skill_cooldowns[skill_id] = minf(float(run_skill_cooldowns.get(skill_id, 0.0)), _get_skill_cooldown(skill_id))
	skill_status_text = _ui_text("skill_awakened", [_get_localized_skill_name(skill_id), new_level])
	return true

func _tick_skill_cooldowns(delta: float) -> void:
	for skill_id in run_skill_cooldowns.keys():
		run_skill_cooldowns[skill_id] = maxf(0.0, float(run_skill_cooldowns[skill_id]) - delta)

func _reset_skill_cooldowns() -> void:
	for skill_id in run_player_skills:
		run_skill_cooldowns[skill_id] = 0.0

func _get_available_skill_choices() -> Array:
	var choices: Array = []
	for skill in ACTIVE_SKILLS:
		if not run_player_skills.has(skill["id"]):
			choices.append(skill)
	choices.shuffle()
	return choices.slice(0, mini(3, choices.size()))

func _show_skill_selection(context: String) -> void:
	var choices := _get_available_skill_choices()
	if choices.is_empty():
		if context == "starter":
			_advance_run_stage()
		else:
			_free_menu()
			_advance_run_stage()
		return
	_cancel_skill_targeting()
	state = State.SKILL_DRAFT
	skill_draft_context = context
	current_skill_choices = choices.duplicate(true)
	_build_skill_selection_ui(current_skill_choices)

func _on_skill_picked(skill_id: String) -> void:
	run_player_skills = [skill_id]
	run_skill_levels[skill_id] = 1
	run_skill_cooldowns[skill_id] = 0.0
	current_skill_choices.clear()
	var draft_context := skill_draft_context
	skill_draft_context = ""
	_free_menu()
	if draft_context == "starter":
		_advance_run_stage()
	else:
		if is_instance_valid(run_player_ball):
			run_player_snapshot = _capture_ball_snapshot(run_player_ball)
		_advance_run_stage()

func _handle_skill_hotkeys(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	for i in range(mini(SKILL_SLOT_KEYS.size(), run_player_skills.size())):
		if key_event.physical_keycode == SKILL_SLOT_KEYS[i]:
			_try_cast_skill(run_player_skills[i])
			return

func _try_cast_skill(skill_id: String) -> void:
	if not is_instance_valid(run_player_ball):
		return
	var remaining := float(run_skill_cooldowns.get(skill_id, 0.0))
	var skill_level: int = maxi(1, _get_skill_level(skill_id))
	if remaining > 0.0:
		skill_status_text = _ui_text("skill_cooldown_now", [_get_localized_skill_name(skill_id), skill_level, remaining])
		return
	match skill_id:
		"vortex":
			_cast_vortex(get_global_mouse_position())
		"barrier":
			_start_skill_targeting(skill_id)
		"stasis":
			_cast_stasis(get_global_mouse_position())
		"shockwave":
			_cast_shockwave()

func _start_skill_targeting(skill_id: String) -> void:
	targeting_skill_id = skill_id
	barrier_has_anchor = false
	skill_status_text = _ui_text("phase_wall_step_1")
	Engine.time_scale = 0.05
	queue_redraw()

func _handle_targeting_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
			_cancel_skill_targeting()
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if targeting_skill_id == "barrier":
				var world_pos := get_global_mouse_position()
				if not barrier_has_anchor:
					barrier_anchor_point = world_pos
					barrier_has_anchor = true
					skill_status_text = _ui_text("phase_wall_step_2")
				elif barrier_anchor_point.distance_to(world_pos) >= 45.0:
					_cast_barrier(barrier_anchor_point, world_pos)
					_put_skill_on_cooldown("barrier")
					_cancel_skill_targeting()
			return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_ESCAPE:
			_cancel_skill_targeting()

func _cancel_skill_targeting() -> void:
	targeting_skill_id = ""
	barrier_has_anchor = false
	Engine.time_scale = user_time_scale
	queue_redraw()

func _put_skill_on_cooldown(skill_id: String) -> void:
	var skill_def := _get_skill_def(skill_id)
	if not skill_def.is_empty():
		var cooldown := _get_skill_cooldown(skill_id)
		var skill_level: int = maxi(1, _get_skill_level(skill_id))
		run_skill_cooldowns[skill_id] = cooldown
		skill_status_text = _ui_text("skill_ready_in", [_get_localized_skill_name(skill_id), skill_level, cooldown])

func _cast_vortex(target_pos: Vector2) -> void:
	var vortex := ArenaSkillVortex.new()
	if vortex == null:
		skill_status_text = _ui_text("failed_singularity")
		return
	var skill_level: int = maxi(1, _get_skill_level("vortex"))
	match skill_level:
		2:
			vortex.radius = 196.0
			vortex.duration = 4.8
			vortex.pull_force = 10500.0
			vortex.projectile_pull = 7600.0
			vortex.inner_drag = 1.05
			vortex.dps = 4.6
		3:
			vortex.radius = 224.0
			vortex.duration = 5.6
			vortex.pull_force = 13200.0
			vortex.projectile_pull = 9800.0
			vortex.inner_drag = 1.18
			vortex.dps = 5.8
	vortex.position = target_pos
	vortex.source_ball = run_player_ball
	arena_node.add_child(vortex)
	_put_skill_on_cooldown("vortex")

func _cast_stasis(target_pos: Vector2) -> void:
	var field := ArenaSkillStasisField.new()
	if field == null:
		skill_status_text = _ui_text("failed_stasis")
		return
	var skill_level: int = maxi(1, _get_skill_level("stasis"))
	match skill_level:
		2:
			field.radius = 210.0
			field.duration = 5.9
			field.slow_strength = 1.48
			field.dps = 3.4
		3:
			field.radius = 236.0
			field.duration = 6.8
			field.slow_strength = 1.72
			field.dps = 4.2
	field.position = target_pos
	field.source_ball = run_player_ball
	arena_node.add_child(field)
	_put_skill_on_cooldown("stasis")

func _cast_shockwave() -> void:
	var wave := ArenaSkillShockwave.new()
	if wave == null:
		skill_status_text = _ui_text("failed_shockwave")
		return
	var skill_level: int = maxi(1, _get_skill_level("shockwave"))
	match skill_level:
		2:
			wave.radius = 260.0
			wave.impulse = 2700.0
			wave.projectile_impulse = 1900.0
			wave.damage = 11.5
			wave.duration = 0.48
		3:
			wave.radius = 305.0
			wave.impulse = 3300.0
			wave.projectile_impulse = 2350.0
			wave.damage = 15.0
			wave.duration = 0.56
	wave.position = run_player_ball.global_position
	wave.source_ball = run_player_ball
	arena_node.add_child(wave)
	_put_skill_on_cooldown("shockwave")

func _cast_barrier(start_pos: Vector2, end_pos: Vector2) -> void:
	var barrier := ArenaSkillBarrier.new()
	if barrier == null:
		skill_status_text = _ui_text("failed_barrier")
		return
	var skill_level: int = maxi(1, _get_skill_level("barrier"))
	match skill_level:
		2:
			barrier.duration = 6.0
			barrier.thickness = 21.0
		3:
			barrier.duration = 7.2
			barrier.thickness = 24.0
	barrier.start_point = start_pos
	barrier.end_point = end_pos
	arena_node.add_child(barrier)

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
	if run_active and _can_upgrade_active_skill():
		for reward in pool:
			if reward["id"] == "skill":
				choices.append(reward)
				break
		pool = pool.filter(func(reward: Dictionary): return reward["id"] != "skill")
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
		"skill":
			data.name = "Arcana Bloom" if current_language == "en" else "秘仪绽放"
			data.desc = _get_active_skill_upgrade_text()
		_:
			data.name = "Upgrade"
			data.desc = "Gain a game-changing combat upgrade" if current_language == "en" else "获得一次足以改变战斗节奏的强化"
	return data

func _show_reward_selection() -> void:
	_cancel_skill_targeting()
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
	if not is_instance_valid(run_player_ball):
		_show_menu()
		return
	if reward_id == "skill":
		_upgrade_active_skill()
		run_player_snapshot = _capture_ball_snapshot(run_player_ball)
		current_reward_choices.clear()
		_free_menu()
		_advance_run_stage()
		return
	_apply_reward(run_player_ball, reward_id)
	run_player_snapshot = _capture_ball_snapshot(run_player_ball)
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
		"skill":
			_upgrade_active_skill()
	
	ball._update_visuals()
	ball._update_hp_display()

func _spawn_fighter(fighter: Dictionary, pos: Vector2) -> Ball:
	var ball = _spawn_ball(fighter["name"], fighter["color"], pos, fighter.get("is_laser_type", false), fighter.get("is_vampire_type", false), fighter.get("is_stinger_type", false), fighter.get("is_chariot_type", false))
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
		status += "  HP:" + _format_stat_value(ball.current_hp)
	
	# Add equipment info
	if not ball.runtime_contact_mods.is_empty():
		var mod_names: Array[String] = []
		for mod_id in ball.runtime_contact_mods:
			var item_def := ItemCatalog.get_item(mod_id)
			if not item_def.is_empty():
				mod_names.append(str(item_def.get("name", "道具")))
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

func _build_player_stats(ball: Ball) -> String:
	if run_player_fighter_index < 0 or run_player_fighter_index >= FIGHTERS.size():
		return _get_ball_summary(ball)
	var fighter: Dictionary = FIGHTERS[run_player_fighter_index]
	var base_max_speed: float = float(fighter.get("max_speed", ball.max_speed))
	var base_min_speed: float = minf(base_max_speed * 0.6, 260.0)
	var lines: PackedStringArray = []
	lines.append(_ui_text("player_tag", [ball.ball_name]))
	
	# Add equipment info for player
	if not ball.runtime_contact_mods.is_empty():
		var mod_names: Array[String] = []
		for mod_id in ball.runtime_contact_mods:
			var item_def := ItemCatalog.get_item(mod_id)
			if not item_def.is_empty():
				mod_names.append(str(item_def.get("name", "道具")))
		if not mod_names.is_empty():
			lines.append("装备: [" + ", ".join(mod_names) + "]")

	if not run_player_skills.is_empty():
		lines.append(_ui_text("skill_tag"))
		for i in range(mini(run_player_skills.size(), SKILL_SLOT_LABELS.size())):
			var skill_id: String = run_player_skills[i]
			var skill_level: int = maxi(1, _get_skill_level(skill_id))
			var cooldown := float(run_skill_cooldowns.get(skill_id, 0.0))
			var cooldown_text := _ui_text("ready") if cooldown <= 0.0 else _ui_text("skill_card_cd", [cooldown])
			lines.append("%s %s Lv%d %s" % [SKILL_SLOT_LABELS[i], _get_localized_skill_name(skill_id), skill_level, cooldown_text])
	if skill_status_text != "":
		lines.append(skill_status_text)
	lines.append(
		"HP %s/%s | B %s" % [
			_format_stat_value(ball.current_hp),
			_format_stat_value(ball.max_hp),
			_format_stat_value(float(fighter.get("max_hp", ball.max_hp)))
		]
	)
	lines.append(
		"MV %s-%s | B %s-%s" % [
			_format_stat_value(ball.min_speed),
			_format_stat_value(ball.max_speed),
			_format_stat_value(base_min_speed),
			_format_stat_value(base_max_speed)
		]
	)
	if ball.is_justice_type:
		lines.append("ARC %s | B %s" % [
			_format_stat_value(rad_to_deg(ball.justice_shield_arc), 1.0),
			_format_stat_value(rad_to_deg(float(fighter.get("justice_shield_arc", ball.justice_shield_arc))), 1.0)
		])
		lines.append("TURN %s | B %s" % [
			_format_stat_value(ball.justice_shield_turn_speed, 0.1),
			_format_stat_value(float(fighter.get("justice_shield_turn_speed", ball.justice_shield_turn_speed)), 0.1)
		])
		lines.append("JDG %s | B %s" % [
			_format_stat_value(ball.justice_counter_base_damage, 0.1),
			_format_stat_value(float(fighter.get("justice_counter_base_damage", ball.justice_counter_base_damage)), 0.1)
		])
		lines.append("RNG %s | B %s" % [
			_format_stat_value(ball.justice_counter_range),
			_format_stat_value(float(fighter.get("justice_counter_range", ball.justice_counter_range)))
		])
		lines.append("CD %s | B %s" % [
			_format_stat_value(ball.justice_counter_cooldown_max, 0.01),
			_format_stat_value(float(fighter.get("justice_counter_cooldown_max", ball.justice_counter_cooldown_max)), 0.01)
		])
	elif ball.has_weapon:
		lines.append("WPN %d | B 1" % ball.weapon_count)
		lines.append("DMG %s | B %s" % [_format_stat_value(ball.weapon_damage), _format_stat_value(float(fighter.get("weapon_damage", ball.weapon_damage)))])
		lines.append("SPD %s | B %s" % [_format_stat_value(abs(ball.weapon_spin_speed)), _format_stat_value(abs(float(fighter.get("weapon_spin_speed", ball.weapon_spin_speed))))])
		lines.append(
			"RCH %s/%s | B %s/%s" % [
				_format_stat_value(ball.weapon_length),
				_format_stat_value(ball.weapon_orbit),
				_format_stat_value(float(fighter.get("weapon_length", ball.weapon_length))),
				_format_stat_value(float(fighter.get("weapon_orbit", ball.weapon_orbit)))
			]
		)
		lines.append("CD %s | B %s" % [_format_stat_value(ball.weapon_hit_cooldown, 0.01), _format_stat_value(float(fighter.get("weapon_hit_cooldown", ball.weapon_hit_cooldown)), 0.01)])
	elif ball.is_shotgun_type:
		lines.append("PEL %d | B 3" % ball.shotgun_pellet_count)
		lines.append("SHOT %s | B %s" % [_format_stat_value(ball.shotgun_bullet_damage), _format_stat_value(4.0)])
		lines.append("CD %s | B %s" % [_format_stat_value(ball.shotgun_cooldown, 0.01), _format_stat_value(2.0, 0.01)])
	elif ball.is_laser_type:
		lines.append("LAS %s | B %s" % [_format_stat_value(ball.laser_damage, 0.01), _format_stat_value(0.05, 0.01)])
	elif ball.is_vampire_type:
		lines.append("DRN %s | B %s" % [_format_stat_value(ball.drain_per_second), _format_stat_value(5.0)])
		lines.append("GRB %ss | B %ss" % [_format_stat_value(ball.grab_duration, 0.1), _format_stat_value(2.0, 0.1)])
		lines.append("CD %s | B %s" % [_format_stat_value(ball.grab_cooldown_max, 0.01), _format_stat_value(4.0, 0.01)])
	elif ball.is_stinger_type:
		lines.append("HIT %s | B %s" % [_format_stat_value(ball.sting_immediate_damage), _format_stat_value(1.0)])
		lines.append("RAD %s | B %s" % [_format_stat_value(ball.sting_radius), _format_stat_value(12.0)])
		lines.append(
			"PSN %s/%ss | B %s/%ss" % [
				_format_stat_value(ball.sting_poison_damage),
				_format_stat_value(ball.sting_poison_duration, 0.1),
				_format_stat_value(5.0),
				_format_stat_value(3.0, 0.1)
			]
		)
	elif ball.is_death_type:
		lines.append("REAP %s | B %s" % [_format_stat_value(ball.death_slash_damage, 0.1), _format_stat_value(float(fighter.get("death_slash_damage", ball.death_slash_damage)), 0.1)])
		lines.append("BLEED %s+%s | B %s+%s" % [
			_format_stat_value(ball.death_gutted_base_bleed_per_second, 0.01),
			_format_stat_value(ball.death_gutted_speed_bleed_per_second, 0.01),
			_format_stat_value(float(fighter.get("death_gutted_base_bleed_per_second", ball.death_gutted_base_bleed_per_second)), 0.01),
			_format_stat_value(float(fighter.get("death_gutted_speed_bleed_per_second", ball.death_gutted_speed_bleed_per_second)), 0.01)
		])
		lines.append("RNG %s | B %s" % [_format_stat_value(ball.death_detection_radius), _format_stat_value(float(fighter.get("death_detection_radius", ball.death_detection_radius)))])
		lines.append("W/R %s/%s | B %s/%s" % [
			_format_stat_value(ball.death_windup_time, 0.01),
			_format_stat_value(ball.death_recover_time, 0.01),
			_format_stat_value(float(fighter.get("death_windup_time", ball.death_windup_time)), 0.01),
			_format_stat_value(float(fighter.get("death_recover_time", ball.death_recover_time)), 0.01)
		])
	elif ball.is_priestess_type:
		lines.append("SIG %d | B %d" % [ball.sigil_count, int(fighter.get("sigil_count", ball.sigil_count))])
		lines.append("DMG %s | B %s" % [_format_stat_value(ball.sigil_damage), _format_stat_value(float(fighter.get("sigil_damage", ball.sigil_damage)))])
		lines.append(
			"ORB %s/%s | B %s/%s" % [
				_format_stat_value(ball.sigil_orbit),
				_format_stat_value(ball.sigil_spin_speed, 0.01),
				_format_stat_value(float(fighter.get("sigil_orbit", ball.sigil_orbit))),
				_format_stat_value(float(fighter.get("sigil_spin_speed", ball.sigil_spin_speed)), 0.01)
			]
		)
		lines.append("CD %s | B %s" % [_format_stat_value(ball.sigil_hit_cooldown, 0.01), _format_stat_value(float(fighter.get("sigil_hit_cooldown", ball.sigil_hit_cooldown)), 0.01)])
	elif ball.is_strength_type:
		var hp_ratio = clampf(ball.current_hp / ball.max_hp, 0.0, 1.0)
		var berserk_factor = 1.0 - hp_ratio
		var current_damage = lerpf(ball.strength_axe_damage_min, ball.strength_axe_damage_max, berserk_factor * berserk_factor)
		var current_cooldown = lerpf(ball.strength_axe_cooldown_min, ball.strength_axe_cooldown_max, berserk_factor)
		var current_range = lerpf(ball.strength_axe_range_min, ball.strength_axe_range_max, berserk_factor)
		
		lines.append("AXE DMG %s | B %s" % [_format_stat_value(current_damage), _format_stat_value(ball.strength_axe_damage_min)])
		lines.append("CD %s | B %s" % [_format_stat_value(current_cooldown, 0.01), _format_stat_value(ball.strength_axe_cooldown_min, 0.01)])
		lines.append("RCH %s | B %s" % [_format_stat_value(current_range), _format_stat_value(ball.strength_axe_range_min)])
		if berserk_factor > 0.5:
			lines.append("!!! BERSERK ACTIVE !!!" if current_language == "en" else "!!! 狂暴激活 !!!")
	elif ball.is_hermit_type:
		lines.append("TICK %s | B %s" % [_format_stat_value(ball.hermit_gaze_tick_damage, 0.1), _format_stat_value(float(fighter.get("hermit_gaze_tick_damage", ball.hermit_gaze_tick_damage)), 0.1)])
		lines.append("RNG %s | B %s" % [_format_stat_value(ball.hermit_gaze_range), _format_stat_value(float(fighter.get("hermit_gaze_range", ball.hermit_gaze_range)))])
		lines.append("ARC %s | B %s" % [_format_stat_value(rad_to_deg(ball.hermit_gaze_arc), 1.0), _format_stat_value(rad_to_deg(float(fighter.get("hermit_gaze_arc", ball.hermit_gaze_arc))), 1.0)])
		lines.append("FREEZE %ss | B %ss" % [_format_stat_value(ball.hermit_gaze_freeze_duration, 0.1), _format_stat_value(float(fighter.get("hermit_gaze_freeze_duration", ball.hermit_gaze_freeze_duration)), 0.1)])
		lines.append("ROT %ss | B %ss" % [_format_stat_value(ball.hermit_gaze_rotation_period, 0.1), _format_stat_value(float(fighter.get("hermit_gaze_rotation_period", ball.hermit_gaze_rotation_period)), 0.1)])
	elif ball.is_empress_type:
		lines.append("BROOD %d | B %d" % [ball.empress_spawn_max_count, int(fighter.get("empress_spawn_max_count", ball.empress_spawn_max_count))])
		lines.append("HP %s | B %s" % [_format_stat_value(ball.empress_spawnling_hp, 0.1), _format_stat_value(float(fighter.get("empress_spawnling_hp", ball.empress_spawnling_hp)), 0.1)])
		lines.append("LATCH %s | B %s" % [_format_stat_value(ball.empress_attach_damage_per_second, 0.1), _format_stat_value(float(fighter.get("empress_attach_damage_per_second", ball.empress_attach_damage_per_second)), 0.1)])
		lines.append("CD %s | B %s" % [_format_stat_value(ball.empress_spawn_cooldown_max, 0.01), _format_stat_value(float(fighter.get("empress_spawn_cooldown_max", ball.empress_spawn_cooldown_max)), 0.01)])
	elif ball.is_sun_type:
		lines.append("AUR %s | B %s" % [_format_stat_value(ball.sun_aura_damage_per_second, 0.1), _format_stat_value(float(fighter.get("sun_aura_damage_per_second", ball.sun_aura_damage_per_second)), 0.1)])
		lines.append("RAD %s | B %s" % [_format_stat_value(ball.sun_aura_radius), _format_stat_value(float(fighter.get("sun_aura_radius", ball.sun_aura_radius)))])
		lines.append("CORE %s | B %s" % [_format_stat_value(ball.sun_core_multiplier, 0.01), _format_stat_value(float(fighter.get("sun_core_multiplier", ball.sun_core_multiplier)), 0.01)])
	elif ball.is_hanged_man_type:
		lines.append("DMG %s | B %s" % [_format_stat_value(ball.hanged_thread_damage, 0.1), _format_stat_value(float(fighter.get("hanged_thread_damage", ball.hanged_thread_damage)), 0.1)])
		lines.append("CNT %d | B %d" % [ball.hanged_thread_max_count, int(fighter.get("hanged_thread_max_count", ball.hanged_thread_max_count))])
		lines.append("LIFE %s | B %s" % [_format_stat_value(ball.hanged_thread_duration, 0.1), _format_stat_value(float(fighter.get("hanged_thread_duration", ball.hanged_thread_duration)), 0.1)])
		lines.append("SLOW %s | B %s" % [_format_stat_value(ball.hanged_thread_slow, 0.01), _format_stat_value(float(fighter.get("hanged_thread_slow", ball.hanged_thread_slow)), 0.01)])
	elif ball.is_moon_type:
		lines.append("DMG %s | B %s" % [_format_stat_value(ball.moon_afterimage_damage, 0.1), _format_stat_value(float(fighter.get("moon_afterimage_damage", ball.moon_afterimage_damage)), 0.1)])
		lines.append("LIFE %s | B %s" % [_format_stat_value(ball.moon_afterimage_duration, 0.1), _format_stat_value(float(fighter.get("moon_afterimage_duration", ball.moon_afterimage_duration)), 0.1)])
		lines.append("SNR %s | B %s" % [_format_stat_value(ball.moon_afterimage_root_duration, 0.01), _format_stat_value(float(fighter.get("moon_afterimage_root_duration", ball.moon_afterimage_root_duration)), 0.01)])
		lines.append("SPC %s | B %s" % [_format_stat_value(ball.moon_afterimage_spacing), _format_stat_value(float(fighter.get("moon_afterimage_spacing", ball.moon_afterimage_spacing)))])
	elif ball.is_chariot_type:
		lines.append("DSH %s | B %s" % [_format_stat_value(ball.dash_damage), _format_stat_value(5.0)])
		lines.append("CD %s | B %s" % [_format_stat_value(ball.dash_cooldown, 0.01), _format_stat_value(5.0, 0.01)])
		lines.append("CHG %s | B %s" % [_format_stat_value(ball.dash_prepare_time, 0.01), _format_stat_value(0.5, 0.01)])
	return "\n".join(lines)

func _update_stats() -> void:
	if state == State.SHOP_BUILD and pseudo_run_active:
		var placed_count := pseudo_run_state.player_board.placed_items.size()
		var backpack_count := pseudo_run_state.backpack_items.size()
		var equipped_count := pseudo_run_state.equipped_hero_items.size()
		left_stats.text = "主将：%s\n金币：%d\n奖杯：%d / %d\n生命：%d" % [
			_get_localized_fighter_name(pseudo_run_state.player_hero_id),
			pseudo_run_state.gold,
			pseudo_run_state.trophies,
			RunState.TARGET_TROPHIES,
			pseudo_run_state.hearts,
		]
		right_stats.text = "已摆放：%d\n背包：%d\n已装备：%d\n环境件会在战斗里生成碰撞体。\n主将装备已改为背包/装备栏流转。" % [placed_count, backpack_count, equipped_count]
		return
	if run_active and is_instance_valid(run_player_ball):
		left_stats.text = _build_player_stats(run_player_ball)
		var enemy_lines: PackedStringArray = [_ui_text("stage", [run_stage])]
		for ball in balls:
			if not is_instance_valid(ball) or ball == run_player_ball:
				continue
			enemy_lines.append(_get_ball_summary(ball))
		right_stats.text = "\n".join(enemy_lines)
		return
	var left_lines: PackedStringArray = []
	var right_lines: PackedStringArray = []
	for i in range(balls.size()):
		var ball = balls[i]
		if not is_instance_valid(ball):
			continue
		var status = _get_ball_summary(ball)
		if i < int(ceil(float(balls.size()) / 2.0)):
			left_lines.append(status)
		else:
			right_lines.append(status)
	left_stats.text = "\n".join(left_lines)
	right_stats.text = "\n".join(right_lines)

func _on_ball_died(_dead_ball: Ball) -> void:
	if not match_active:
		return
	var alive: Array[Ball] = []
	for ball in balls:
		if is_instance_valid(ball) and not ball.is_dead:
			alive.append(ball)
	if pseudo_in_self_test:
		if alive.size() > 1:
			return
		match_active = false
		var pseudo_winner: Ball = alive[0] if alive.size() == 1 else null
		var reward_text := _collect_pseudo_fixture_rewards()
		if pseudo_winner == null:
			result_label.text = "自测结果：平局"
		elif pseudo_winner.team_id == 0:
			result_label.text = "自测结果：己方胜利"
		else:
			result_label.text = "自测结果：镜像对手胜利"
		pseudo_build_status_text = reward_text if reward_text != "" else "已返回准备阶段，可以继续调整半场布局。"
		restart_label.text = "按 Enter 返回准备阶段"
		restart_label.visible = true
		call_deferred("_cleanup_finished_match", pseudo_winner)
		return
	if run_active:
		var player_alive = is_instance_valid(run_player_ball) and not run_player_ball.is_dead
		var enemy_alive = false
		for ball in alive:
			if ball != run_player_ball:
				enemy_alive = true
				break
		if not player_alive:
			match_active = false
			run_active = false
			result_label.text = _ui_text("run_over", [run_stage])
			restart_label.text = _ui_text("press_space_menu")
			restart_label.visible = true
			call_deferred("_cleanup_finished_match")
			match_over.emit(null)
			return
		if not enemy_alive:
			match_active = false
			if run_stage >= RUN_FINAL_STAGE:
				run_active = false
				var run_winner: Ball = run_player_ball
				result_label.text = _ui_text("run_clear")
				restart_label.text = _ui_text("press_space_menu")
				restart_label.visible = true
				call_deferred("_cleanup_finished_match", run_winner)
				match_over.emit(run_winner)
			else:
				result_label.text = _ui_text("stage_clear", [run_stage])
				call_deferred("_cleanup_finished_match", run_player_ball)
				call_deferred("_show_reward_selection")
			return
	if alive.size() <= 1:
		match_active = false
		var winner: Ball = alive[0] if alive.size() == 1 else null
		if alive.size() == 1:
			result_label.text = _ui_text("wins", [alive[0].ball_name])
			match_over.emit(alive[0])
		else:
			result_label.text = _ui_text("draw")
			match_over.emit(null)
		restart_label.text = _ui_text("press_space_menu")
		restart_label.visible = true
		call_deferred("_cleanup_finished_match", winner)
