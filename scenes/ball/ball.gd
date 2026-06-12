extends RigidBody2D
class_name Ball

signal died(ball: Ball)
signal hp_changed(ball: Ball, new_hp: float)
signal collision_event(payload: Dictionary)

const DEATH_STATE_IDLE: int = 0
const DEATH_STATE_WINDUP: int = 1
const DEATH_STATE_SLASH: int = 2
const DEATH_STATE_RECOVER: int = 3
const JUSTICE_WAVE_SCRIPT_PATH: String = "res://scripts/justice_wave.gd"
const RED_SAP_BLOODMARK_SCRIPT_PATH: String = "res://scripts/red_sap_bloodmark.gd"
const RED_SAP_TRIANGLE_SIGIL_SCRIPT_PATH: String = "res://scripts/red_sap_triangle_sigil.gd"
const CURSED_SLUDGE_POOL_SCRIPT_PATH: String = "res://scripts/cursed_sludge_pool.gd"
const DARK_VORTEX_FIELD_SCRIPT_PATH: String = "res://scripts/dark_vortex_field.gd"
const ECHO_SHELL_MISSILE_SCRIPT_PATH: String = "res://scripts/echo_shell_missile.gd"
const HOLLOW_PEARL_FIELD_SCRIPT_PATH: String = "res://scripts/hollow_pearl_field.gd"
const MARBLE_FIREWORK_PROJECTILE_SCRIPT_PATH: String = "res://scripts/marble_firework_projectile.gd"
const TOXIC_SPORE_SCRIPT_PATH: String = "res://scripts/toxic_spore.gd"
const INKJET_NOZZLE_CLOUD_SCRIPT_PATH: String = "res://scripts/inkjet_nozzle_cloud.gd"
const MERCURY_REMNANT_SCRIPT_PATH: String = "res://scripts/mercury_remnant.gd"
const PLAGUE_MIASMA_SCRIPT_PATH: String = "res://scripts/plague_miasma.gd"
const STAR_MAP_METEOR_SCRIPT_PATH: String = "res://scripts/star_map_meteor.gd"
const SUN_EXPOSURE_AREA_SCRIPT_PATH: String = "res://scripts/sun_exposure_area.gd"
const DELAYED_SUNBEAM_SCRIPT_PATH: String = "res://scripts/delayed_sunbeam.gd"
const LUCKY_COPPER_COIN_SCRIPT_PATH: String = "res://scripts/lucky_copper_coin.gd"
const GLASS_SHARD_SCRIPT_PATH: String = "res://scripts/glass_shard.gd"
const WIND_GUST_SCRIPT_PATH: String = "res://scripts/wind_gust.gd"
const DEATH_SCYTHE_TEXTURE_PATH: String = "res://assets/weapons/death/scythe.png"
const DEATH_SCYTHE_TEXTURE_ROTATION_OFFSET: float = 2.06
const DEATH_SCYTHE_REFERENCE_LENGTH: float = 644.0
const DEATH_SCYTHE_BLADE_TIP_POINT: Vector2 = Vector2(-644.0, -9.0)
const STRENGTH_AXE_TEXTURE_PATH: String = "res://assets/weapons/strength/axe.png"
var _death_scythe_texture: Texture2D = null
var _strength_axe_texture: Texture2D = null
var _death_scythe_blade_polygon_points: Array[Vector2] = [
	Vector2(-274.0, -518.0),
	Vector2(-338.0, -507.0),
	Vector2(-409.0, -480.0),
	Vector2(-491.0, -427.0),
	Vector2(-561.0, -348.0),
	Vector2(-610.0, -250.0),
	Vector2(-638.0, -143.0),
	Vector2(-644.0, -9.0),
	Vector2(-588.0, -89.0),
	Vector2(-548.0, -168.0),
	Vector2(-500.0, -258.0),
	Vector2(-444.0, -353.0),
	Vector2(-382.0, -432.0),
	Vector2(-325.0, -483.0),
	Vector2(-277.0, -500.0),
]
var _death_scythe_handle_polygon_points: Array[Vector2] = [
	Vector2(-228.0, -430.0),
	Vector2(-194.0, -408.0),
	Vector2(270.0, 458.0),
	Vector2(236.0, 476.0),
]

@export var max_hp: float = 100.0
@export var ball_color: Color = Color.CORNFLOWER_BLUE
@export var ball_radius: float = 30.0
@export var min_speed: float = 600.0
@export var max_speed: float = 600.0
@export var ball_name: String = "Ball"
@export var team_id: int = -1

# Weapon properties
var has_weapon: bool = false
var weapon_type: String = "sword" # sword, spear, hammer, dagger, greatsword, flail
var weapon_color: Color = Color.SILVER
var weapon_angle: float = 0.0
var weapon_spin_speed: float = 2.5
var weapon_orbit: float = 55.0
var weapon_length: float = 55.0
var weapon_width: float = 10.0
var weapon_damage: float = 1.0
var weapon_knockback: float = 400.0
var weapon_hit_cooldown: float = 0.4
var weapon_count: int = 1
var _weapon_hit_timers: Dictionary = {}
var _parry_cooldown: float = 0.0
var _hitstop_request_id: int = 0

# Scaling mode:
# "damage", "speed", "length", "width", "orbit", "knockback", "cooldown", "none"
var scaling_mode: String = "none"
var damage_per_hit_increase: float = 1.0
var speed_per_hit_increase: float = 0.15
var length_per_hit_increase: float = 0.0
var width_per_hit_increase: float = 0.0
var orbit_per_hit_increase: float = 0.0
var knockback_per_hit_increase: float = 0.0
var cooldown_per_hit_change: float = 0.0
var hit_count: int = 0

var current_hp: float
var time_since_last_damage: float = 0.0
var is_dead: bool = false
var last_damage_source: Ball = null
var root_timer: float = 0.0
var slow_timer: float = 0.0
var slow_multiplier: float = 1.0
var contact_damage_base: float = 0.0

# Durability and Respawn
var _is_hologram: bool = false
var _hologram_timer: float = 0.0
var contact_damage_bonus: float = 0.0
var contact_damage_debuff_amount: float = 0.0
var contact_damage_debuff_timer: float = 0.0
var _collision_event_cooldowns: Dictionary = {}
var _collision_event_last_frames: Dictionary = {}
var _collision_event_last_positions: Dictionary = {}
var runtime_contact_mods: Array[String] = []
var external_speed_modifiers: Dictionary = {} # source_id -> multiplier
var spring_horseshoe_cooldown: float = 15.0
var spring_horseshoe_repulsion_force: float = 600.0
var spring_horseshoe_trigger_radius: float = 80.0
var _spring_horseshoe_timer: float = 0.0
var leaden_heart_reflect_damage: float = 2.5
var _leaden_heart_reflect_cooldown: float = 0.0
var blue_salt_shell_silence_duration: float = 1.0
var magnet_button_damage: float = 1.5
var _magnet_button_cooldown: float = 0.0
var red_sap_ring_damage: float = 4.8
var red_sap_ring_marks: Array[Node2D] = []
var _red_sap_ring_cooldown: float = 0.0
var crescent_cutter_damage: float = 6.0
var crescent_cutter_speed: float = 350.0
var crescent_cutter_hit_count: int = 0
var crescent_cutter_trigger_hits: int = 5
var bee_needle_box_hit_counter: int = 0
var bee_needle_box_trigger_hits: int = 5
var bee_needle_box_needle_count: int = 3
var bee_needle_box_damage: float = 1.0
var bee_needle_box_poison_damage: float = 2.8
var bee_needle_box_poison_duration: float = 2.4
var buzzing_gyro_vortex_radius: float = 96.0
var _buzzing_gyro_cooldown: float = 0.0
var echo_shell_afterimages: Array[Vector2] = []
var echo_shell_max_afterimages: int = 3
var echo_shell_missile_damage: float = 1.8
var vine_hook_pin_duration: float = 1.5
var _vine_hook_bindings: Array[Dictionary] = []
var iron_chestnut_armor_gain: float = 10.0
var _iron_chestnut_cooldown: float = 0.0
var iron_chestnut_cooldown_max: float = 40.0
var mercury_caster_silence_duration: float = 1.5
var mercury_caster_zone_radius: float = 34.0
var _mercury_caster_cooldown: float = 0.0
var beetle_bulwark_armor_gain: float = 12.0
var beetle_bulwark_shockwave_radius: float = 60.0
var beetle_bulwark_shockwave_damage: float = 2.0
var beetle_bulwark_hit_count: int = 0
var _beetle_bulwark_hit_timer: float = 0.0
var _beetle_bulwark_cooldown: float = 0.0
var lionheart_rivet_base_damage: float = 1.8
var lionheart_rivet_cooldown: float = 0.5
var _lionheart_rivet_cooldown_timer: float = 0.0
var _lionheart_rivet_rays: Array[Dictionary] = []
var cedar_sachet_radius: float = 98.0
var _cedar_sachet_cooldown: float = 0.0
var bone_sparkplug_damage: float = 1.3
var _bone_sparkplug_cooldown: float = 0.0
var _bone_sparkplug_flash_timer: float = 0.0
var magnet_storm_crown_interval: float = 2.0
var magnet_storm_crown_radius: float = 220.0
var magnet_storm_crown_damage: float = 6.0
var _magnet_storm_crown_timer: float = 0.0
var _magnet_storm_crown_bolts: Array[Dictionary] = []
var snail_pendulum_idle_time: float = 0.0
var snail_pendulum_charge_time: float = 3.0
var snail_pendulum_ready: bool = false
var snail_pendulum_slam_radius: float = 150.0
var snail_pendulum_slam_damage: float = 3.9
var hollow_pearl_radius: float = 124.0
var _hollow_pearl_cooldown: float = 0.0
var _lucky_copper_bell_cooldown: float = 0.0
var _lucky_coins_collected: int = 0
var _lucky_coin_explosion_damage: float = 5.0
var star_map_core_star_count: int = 0
var star_map_core_trigger_count: int = 5
var star_map_core_meteor_damage: float = 5.4
var _star_map_core_cooldown: float = 0.0

# Molasses Bomb properties
var molasses_bomb_explosion_damage: float = 15.0
var molasses_bomb_explosion_radius: float = 60.0
var molasses_bomb_puddle_duration: float = 60.0
var molasses_bomb_puddle_radius: float = 60.0
var molasses_bomb_slow_multiplier: float = 0.7
var _molasses_bomb_triggered: bool = false

# Amber Cocoon properties
var amber_cocoon_spawn_interval: float = 12.0
var amber_cocoon_explosion_damage: float = 10.0
var amber_cocoon_puddle_duration: float = 30.0
var amber_cocoon_slow_multiplier: float = 0.7
var amber_cocoon_shield_cd: float = 10.0
var _amber_cocoon_spawn_timer: float = 0.0
var _amber_shield_cooldown_timer: float = 0.0

# Midnight Death-Feathers properties
var midnight_feathers_hit_count: int = 0
var midnight_feathers_trigger_hits: int = 3
var midnight_feathers_base_damage: float = 6.0
var midnight_feathers_execution_threshold: float = 0.25
var midnight_feathers_max_multiplier: float = 2.0

# Berserker's Armor properties
var has_berserkers_armor: bool = false
var berserkers_armor_triggered: bool = false
var berserkers_armor_amount: float = 30.0
var berserkers_armor_threshold: float = 0.2
var armor: float = 0.0

# Standard speed-scaled bleed model, aligned with Death's bleed behavior.
const STANDARD_GUTTED_DURATION: float = 4.2
const STANDARD_GUTTED_BASE_BLEED_PER_SECOND: float = 0.55
const STANDARD_GUTTED_SPEED_BLEED_PER_SECOND: float = 1.10
const STANDARD_GUTTED_MAX_STACKS: int = 5

# Broken Moon Tail properties
var broken_moon_tail_cooldown_max: float = 0.45
var broken_moon_tail_damage: float = 4.5
var broken_moon_tail_projectile_speed: float = 750.0
var broken_moon_tail_bleed_stacks: int = 3
var _broken_moon_tail_cooldown: float = 0.0

# Tesla Coil properties
var tesla_coil_damage_ps: float = 4.5
var tesla_coil_electrode_duration: float = 6.0
var tesla_coil_silence_duration: float = 0.8
var tesla_coil_zone_duration: float = 4.0
var _tesla_electrodes: Array[Dictionary] = [] # {"pos": Vector2, "wall": String, "timer": float}
var _tesla_zone_polygon: PackedVector2Array = []
var _tesla_zone_timer: float = 0.0

# Armor Break (破甲) properties
var armor_break_stacks: int = 0
var max_armor_break_stacks: int = 10
var armor_break_multiplier_per_stack: float = 0.05

var spark_patch_charge_count: int = 0
var spark_patch_trigger_charge: int = 5
var spark_patch_bolt_damage: float = 4.6
var _spark_patch_last_event_id: String = ""
var _spark_patch_bolts: Array[Dictionary] = []
var _contact_effect_pulses: Array[Dictionary] = []
var silence_timer: float = 0.0
var forced_freeze_timer: float = 0.0
var forced_freeze_release_impulse: Vector2 = Vector2.ZERO
var forced_freeze_lock_rotation: bool = false
var gutted_stacks: int = 0
var gutted_timer: float = 0.0
var gutted_base_bleed_per_second: float = 0.0
var gutted_speed_bleed_per_second: float = 0.0
var vulnerability_timer: float = 0.0
var vulnerability_multiplier: float = 1.25

# Burn properties
var _burn_stacks: int = 0
var _burn_timer: float = 0.0
var _burn_tick_timer: float = 0.0
var burn_tick_interval: float = 0.5
var burn_damage_per_tick: float = 0.6
var burn_max_stacks: int = 3

# Sunstone Clasp properties
# Sunstone Clasp properties
var _sunstone_clasp_active_timer: float = 0.0
var _sunstone_clasp_is_lit: bool = false
var _sunstone_clasp_no_damage_timers: Dictionary = {} # inst_id -> float
var _sunstone_clasp_check_timer: float = 0.0
var sunstone_burn_damage: float = 1.5
var sunstone_no_damage_threshold: float = 6.0
var sunstone_exposure_duration: float = 3.0

# Glass Comet Tail properties
var _glass_comet_tail_cooldown: float = 0.0
var glass_comet_tail_cooldown_max: float = 2.5
var glass_comet_tail_shard_damage: float = 2.0
var glass_comet_tail_speed_threshold: float = 400.0

# Polished Lens properties
var _mirror_shield_layers: int = 0
var mirror_shield_reflect_damage: float = 10.0

# Pocket Bellows properties
var _pocket_bellows_cooldown: float = 0.0
var pocket_bellows_cooldown_max: float = 4.0
var pocket_bellows_push_force: float = 1200.0
var pocket_bellows_wind_width: float = 100.0

# Buzzing Cyclone properties
var _buzzing_cyclone_cooldown: float = 0.0
var _buzzing_cyclone_stats: Dictionary = {}

# Biscuit Charm properties
var _biscuit_charm_wall_hits: int = 0
var kill_heal_amount: float = 24.0

# Raven Quill properties
var raven_quill_threshold: float = 0.35 # 35% HP
var raven_quill_bonus: float = 5.0

# Pocket Orbit properties
var _pocket_orbit_count: int = 0
var _pocket_orbit_timer: float = 0.0
var pocket_orbit_timeout: float = 2.5
var pocket_orbit_max_speed_bonus: float = 1.6

# Laser properties
var is_laser_type: bool = false
var laser_points: Array[Vector2] = []
var laser_damage: float = 0.06
var laser_color: Color = Color(1, 0, 0, 0.8)
var laser_prism_root_duration: float = 0.12
var laser_prism_root_cooldown: float = 0.55
var _laser_prism_root_timers: Dictionary = {}

# Shotgun properties
var is_shotgun_type: bool = false
var shotgun_cooldown: float = 2.0
var shotgun_bullet_damage: float = 4.0
var shotgun_pellet_count: int = 3
var shotgun_spread: float = 0.2
var _shotgun_timer: float = 0.0

# Vampire properties
var is_vampire_type: bool = false
var grabbed_victim: Ball = null
var grabbed_by_vampire: Ball = null
var grab_timer: float = 0.0
var grab_duration: float = 2.0
var grab_cooldown: float = 0.0
var grab_cooldown_max: float = 4.0
var drain_per_second: float = 5.0 # 10 total over 2 seconds

# Stinger/Poison properties
var is_stinger_type: bool = false
var poison_timer: float = 0.0
var poison_remaining_damage: float = 0.0
var sting_immediate_damage: float = 1.0
var sting_poison_damage: float = 5.0
var sting_poison_duration: float = 3.0
var sting_radius: float = 12.0

# Chariot properties
var is_chariot_type: bool = false
var dash_cooldown: float = 5.0
var _dash_timer: float = 0.0
var dash_prepare_time: float = 0.5 # Shorter charge time from 1.0
var _dash_prepare_timer: float = 0.0
var is_dashing: bool = false
var _dash_duration: float = 0.4
var _dash_duration_timer: float = 0.0
var dash_damage: float = 5.0 # Adjusted from 8.0
var _collision_cooldowns: Dictionary = {} # ball -> timer
var _dash_fire_trail: Array[Dictionary] = [] # [{pos, ttl}]

# Priestess properties
var is_priestess_type: bool = false
var sigil_count: int = 3
var sigil_damage: float = 3.1
var sigil_radius: float = 10.0
var sigil_orbit: float = 72.0
var sigil_spin_speed: float = 1.15
var sigil_hit_cooldown: float = 0.36
var _sigil_hit_timers: Dictionary = {}

# Strength properties (Berserker)
var is_strength_type: bool = false
var strength_axe_damage_min: float = 3.0
var strength_axe_damage_max: float = 45.0
var strength_axe_cooldown_min: float = 0.8
var strength_axe_cooldown_max: float = 0.2
var strength_axe_range_min: float = 85.0
var strength_axe_range_max: float = 240.0
var strength_axe_dash_force: float = 600.0
var _strength_axe_angle: float = 0.0
var _strength_axe_cooldown_timer: float = 0.0
var _strength_axe_swing_timer: float = 0.0
var _strength_axe_target: Ball = null
var _strength_axe_hit_targets: Dictionary = {}
var _titan_slam_rings: Array[Dictionary] = []

# Hermit properties
var is_hermit_type: bool = false
var hermit_gaze_range: float = 250.0
var hermit_gaze_arc: float = 0.96
var hermit_gaze_rotation_period: float = 14.0
var hermit_gaze_freeze_duration: float = 3.0
var hermit_gaze_tick_damage: float = 1.0
var hermit_gaze_tick_interval: float = 0.3
var hermit_gaze_release_impulse: float = 240.0
var hermit_gaze_retrigger_delay: float = 0.7
var _hermit_gaze_angle: float = 0.0
var _hermit_gaze_tick_timer: float = 0.0
var _hermit_gaze_freeze_timer: float = 0.0
var _hermit_gaze_retrigger_timer: float = 0.0
var _hermit_target: Node2D = null
var _hermit_captured_targets: Array = []

# Sun properties
var is_sun_type: bool = false
var sun_aura_radius: float = 168.0
var sun_aura_damage_per_second: float = 24.0
var sun_core_multiplier: float = 1.25
var _sun_aura_angle: float = 0.0
var _sun_gravity_pulse_timer: float = 0.0
var _sun_target_center_timers: Dictionary = {}

# Emperor properties
var is_emperor_type: bool = false
var emperor_mass_multiplier: float = 8.0

# Justice properties
var is_justice_type: bool = false
var justice_shield_arc: float = 1.1 # Reduced from 1.52
var justice_shield_turn_speed: float = 3.2 # Reduced from 4.8
var justice_shield_radius: float = 58.0
var justice_guard_energy_needed: float = 6.5
var justice_guard_energy_decay: float = 0.30
var justice_retribution_scale: float = 1.1
var justice_counter_base_damage: float = 6.0
var justice_counter_duration: float = 0.18
var justice_counter_cooldown_max: float = 0.34
var justice_counter_range: float = 148.0
var justice_counter_knockback: float = 660.0
var justice_shield_pushback: float = 480.0
var justice_heavy_block_threshold: float = 5.0

# Mutation properties (Build-defining upgrades)
var has_360_justice_counter: bool = false
var has_death_shadow_slash: bool = false
var has_thorns_armor: bool = false
var has_frost_core: bool = false
var has_gravity_vortex: bool = false
var has_berserker_blood: bool = false
var has_phase_shift: bool = false # Invincible after wall bounce
var has_chain_spark: bool = false # Chance to hit another enemy
var has_overcharge_shield: bool = false # Passive shield every X seconds
var has_vampire_leech_all: bool = false # Vampire drain heals from all hits
var has_chariot_fire_trail: bool = false # Dash leaves fire
var has_hermit_omni_gaze: bool = false # Hermit gaze is 360 but shorter range
var has_magician_prism_lattice: bool = false # Laser walls gain prism side-beams

# Toxic Spore Pod properties
var toxic_spore_spawn_count: int = 0
var toxic_spore_hp: float = 5.0
var toxic_spore_damage: float = 3.0
var toxic_spore_poison_damage: float = 2.0
var toxic_spore_poison_duration: float = 2.0
var _toxic_spore_pod_triggered: bool = false
var has_tower_collapse_salvo: bool = false # Tower shotgun pellets split once
var has_hanged_fate_noose: bool = false # Hanged man threads root on multiple hits
var has_empress_swarm_throne: bool = false # Spawnlings split on death
var has_moon_lunar_eclipse: bool = false # Moon afterimages radius doubles and stacks damage
var has_sun_gravity_collapse: bool = false # Sun aura pulls in and bursts in center
var has_emperor_scorched_earth: bool = false # Emperor blasts leave mud zones
var has_martyr_thorns: bool = false # Spawn a thorn pillar on death

var _phase_shift_timer: float = 0.0
var _overcharge_shield_active: bool = false
var _overcharge_timer: float = 0.0
const OVERCHARGE_COOLDOWN: float = 5.0
var _justice_shield_angle: float = 0.0
var _justice_guard_energy: float = 0.0
var _justice_counter_timer: float = 0.0
var _justice_counter_cooldown: float = 0.0
var _justice_counter_damage: float = 0.0
var _justice_counter_start_angle: float = 0.0
var _justice_counter_end_angle: float = 0.0
var _justice_counter_swing_angle: float = 0.0
var _justice_counter_fired: bool = false
var _justice_block_flash_timer: float = 0.0
var _justice_block_flash_pos: Vector2 = Vector2.ZERO

# Death properties
var is_death_type: bool = false
var death_detection_radius: float = 226.0
var death_windup_time: float = 0.42
var death_slash_duration: float = 0.22
var death_recover_time: float = 0.82
var death_slash_damage: float = 6.4
var death_slash_knockback: float = 520.0
var death_gutted_duration: float = 4.2
var death_gutted_base_bleed_per_second: float = 0.55
var death_gutted_speed_bleed_per_second: float = 1.10
var death_gutted_max_stacks: int = 3
var death_scythe_orbit: float = 54.0
var death_scythe_length: float = 88.0
var death_scythe_blade_radius: float = 34.0
var _death_state: int = DEATH_STATE_IDLE
var _death_state_timer: float = 0.0
var _death_target: Node2D = null
var _death_scythe_angle: float = 0.0
var _death_attack_angle: float = 0.0
var _death_slash_hit_targets: Dictionary = {}
var _death_shadow_hit_targets: Dictionary = {}

# Empress properties
var is_empress_type: bool = false
var empress_spawn_cooldown_max: float = 1.9
var empress_spawn_max_count: int = 5
var empress_spawnling_hp: float = 7.0
var empress_spawnling_speed: float = 210.0
var empress_spawnling_radius: float = 14.0
var empress_spawnling_impact_damage: float = 0.8
var empress_attach_damage_per_second: float = 5.0
var empress_attach_duration: float = 2.8
var _empress_spawn_timer: float = 0.0

# Hanged Man properties
var is_hanged_man_type: bool = false
var hanged_thread_duration: float = 6.0
var hanged_thread_max_count: int = 12
var hanged_thread_damage: float = 1.0
var hanged_thread_slow: float = 0.30
var hanged_thread_radius: float = 9.0
var hanged_thread_max_length: float = 300.0
var hanged_thread_target_cooldown: float = 0.55
var hanged_thread_spawn_cooldown_max: float = 0.08
var _hanged_thread_spawn_cooldown: float = 0.0
var _hanged_thread_segments: Array[Dictionary] = [] # Queue of {a: Vector2}; wall anchor never changes
var _hanged_thread_hit_timers: Dictionary = {}

# Moon properties
var is_moon_type: bool = false
var moon_afterimage_min_speed: float = 40.0
var moon_afterimage_spacing: float = 30.0
var moon_afterimage_duration: float = 10.0
var moon_afterimage_max_count: int = 30
var moon_afterimage_damage: float = 6.5
var moon_afterimage_root_duration: float = 0.45
var moon_afterimage_radius: float = 48.0
var moon_afterimage_target_cooldown: float = 0.9
var _moon_afterimage_anchor_initialized: bool = false
var _moon_afterimage_anchor: Vector2 = Vector2.ZERO
var _moon_afterimage_positions: Array[Vector2] = []
var _moon_afterimage_ttls: Array[float] = []
var _moon_afterimage_hit_timers: Dictionary = {}

var _parry_flash_timer: float = 0.0
var _parry_flash_pos: Vector2 = Vector2.ZERO

@onready var hp_label: Label = $HPLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var name_label: Label = $NameLabel

func apply_external_impulse(impulse: Vector2) -> void:
	if runtime_contact_mods.has("leaden_heart"):
		return
	apply_central_impulse(impulse)

func _ready() -> void:
	var ball_mat := PhysicsMaterial.new()
	ball_mat.bounce = 1.0
	ball_mat.friction = 0.0
	ball_mat.rough = false
	ball_mat.absorbent = false
	physics_material_override = ball_mat
	
	current_hp = max_hp
	time_since_last_damage = 0.0
	lock_rotation = true
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY # Correct enum for CCD
	if not is_in_group("balls"):
		add_to_group("balls")
	if is_emperor_type:
		mass *= emperor_mass_multiplier
	weapon_angle = randf() * TAU
	_death_scythe_angle = weapon_angle
	_strength_axe_angle = weapon_angle
	_hermit_gaze_angle = weapon_angle
	_justice_shield_angle = weapon_angle
	_justice_counter_swing_angle = weapon_angle
	_load_death_scythe_texture()
	_load_strength_axe_texture()
	z_index = 1
	_apply_label_style()
	_update_visuals()
	_update_hp_display()
	_refresh_contact_monitor()
	if not collision_event.is_connected(_on_builtin_collision_event):
		collision_event.connect(_on_builtin_collision_event)

func _trigger_molasses_bomb() -> void:
	var spawn_pos: Vector2 = _get_random_enemy_half_pos()
	var bomb_script: GDScript = load("res://scripts/molasses_bomb.gd")
	if not bomb_script: return
	var bomb: Area2D = Area2D.new()
	bomb.set_script(bomb_script)
	bomb.global_position = spawn_pos
	bomb.call("setup_bomb", team_id, molasses_bomb_explosion_damage, molasses_bomb_explosion_radius, molasses_bomb_puddle_radius, molasses_bomb_puddle_duration, molasses_bomb_slow_multiplier, self)
	get_parent().add_child.call_deferred(bomb)

func _trigger_amber_cocoon_spawn() -> void:
	var spawn_pos: Vector2 = _get_random_enemy_half_pos()
	var cocoon_script: GDScript = load("res://scripts/amber_cocoon.gd")
	if not cocoon_script: return
	var cocoon: Area2D = Area2D.new()
	cocoon.set_script(cocoon_script)
	cocoon.global_position = spawn_pos
	cocoon.call("setup_cocoon", team_id, amber_cocoon_explosion_damage, amber_cocoon_puddle_duration, amber_cocoon_slow_multiplier, amber_cocoon_shield_cd, self)
	get_parent().add_child.call_deferred(cocoon)

func _trigger_midnight_feathers() -> void:
	var target := _find_nearest_enemy()
	if not is_instance_valid(target):
		return
		
	var feather_script: GDScript = load("res://scripts/midnight_feather.gd")
	if not feather_script: return
	
	var base_dir := (target.global_position - global_position).normalized()
	if base_dir.length_squared() <= 0.001:
		base_dir = Vector2.RIGHT.rotated(randf() * TAU)
		
	var stats := {
		"base_damage": midnight_feathers_base_damage,
		"execution_threshold": midnight_feathers_execution_threshold,
		"max_multiplier": midnight_feathers_max_multiplier
	}
	
	# Fire 3 feathers with spread
	var angles := [-0.2, 0.0, 0.2] # Radians (~11 degrees spread)
	for angle_offset in angles:
		var dir := base_dir.rotated(angle_offset)
		var feather: Area2D = Area2D.new()
		feather.set_script(feather_script)
		feather.global_position = global_position + dir * (ball_radius * 1.2)
		feather.call("setup_feather", self, dir, stats)
		get_parent().add_child.call_deferred(feather)
	
	# Visual effect for firing
	_spawn_contact_effect_pulse(Color(0.2, 0.1, 0.4, 0.7), ball_radius * 1.5, 0.2)

func _get_random_enemy_half_pos() -> Vector2:
	var gm: Node = get_tree().root.find_child("GameManager", true, false)
	var arena_size_vec: Vector2 = Vector2(800.0, 600.0)
	if gm and "arena_size" in gm: arena_size_vec = gm.arena_size
	var padding: float = 60.0
	var x_min: float = 0.0
	var x_max: float = 0.0
	if team_id == 0:
		x_min = padding
		x_max = arena_size_vec.x / 2.0 - padding
	else:
		x_min = -arena_size_vec.x / 2.0 + padding
		x_max = -padding
	var y_min: float = -arena_size_vec.y / 2.0 + padding
	var y_max: float = arena_size_vec.y / 2.0 - padding
	return Vector2(randf_range(x_min, x_max), randf_range(y_min, y_max))

func _load_death_scythe_texture() -> void:
	if ResourceLoader.exists(DEATH_SCYTHE_TEXTURE_PATH):
		_death_scythe_texture = load(DEATH_SCYTHE_TEXTURE_PATH)

func _load_strength_axe_texture() -> void:
	if ResourceLoader.exists(STRENGTH_AXE_TEXTURE_PATH):
		_strength_axe_texture = load(STRENGTH_AXE_TEXTURE_PATH)

func _refresh_contact_monitor() -> void:
	contact_monitor = true
	max_contacts_reported = 8
	if not body_entered.is_connected(_on_ball_body_entered):
		body_entered.connect(_on_ball_body_entered)

func apply_forced_freeze(duration: float, release_impulse: Vector2 = Vector2.ZERO) -> bool:
	if duration <= 0.0:
		forced_freeze_timer = 0.0
		forced_freeze_lock_rotation = false
		return true
	if runtime_contact_mods.has("leaden_heart"):
		return false
	forced_freeze_timer = maxf(forced_freeze_timer, duration)
	forced_freeze_release_impulse = release_impulse
	if not forced_freeze_lock_rotation:
		forced_freeze_lock_rotation = true
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	sleeping = false
	return true

func _update_forced_freeze(delta: float) -> bool:
	if forced_freeze_timer <= 0.0:
		if forced_freeze_lock_rotation:
			forced_freeze_lock_rotation = false
		return false
	forced_freeze_timer = maxf(0.0, forced_freeze_timer - delta)
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	sleeping = false
	queue_redraw()
	if forced_freeze_timer <= 0.0 and forced_freeze_release_impulse.length_squared() > 0.001 and not is_dead:
		apply_central_impulse(forced_freeze_release_impulse)
		forced_freeze_release_impulse = Vector2.ZERO
	if forced_freeze_timer <= 0.0 and forced_freeze_lock_rotation:
		forced_freeze_lock_rotation = false
	return true

func apply_poison(damage: float, duration: float) -> void:
	poison_timer = duration
	poison_remaining_damage = damage # Reset damage instead of stacking
	# Visual hint for poison
	modulate = Color(0.7, 0.4, 1.0)
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.2).set_delay(duration)

func apply_armor_break(stacks: int) -> void:
	if is_dead:
		return
	armor_break_stacks = mini(armor_break_stacks + stacks, max_armor_break_stacks)
	# Visual feedback
	_spawn_contact_effect_pulse(Color(0.8, 0.4, 0.2, 0.6), ball_radius * 1.3, 0.2)
	queue_redraw()

func _apply_rose_thorn_collar_contact_effect() -> void:
	if take_damage(4.5):
		apply_speed_bleed(1, 3.4, 3)

func _on_ball_body_entered(body: Node) -> void:
	if is_dead:
		return
		
	if body is StaticBody2D and body.get_meta("fixture_item_id", "") == "martyr_thorns_pillar":
		var fixture_team: int = int(body.get_meta("team_id", -1))
		if fixture_team >= 0 and fixture_team != team_id:
			_apply_rose_thorn_collar_contact_effect()
		
	# Durability check for destructible fixtures
	if body is StaticBody2D and body.has_meta("is_destructible"):
		_handle_fixture_durability(body)
		
	_emit_collision_event(body)

func _handle_fixture_durability(fixture: StaticBody2D) -> void:
	if fixture.get_meta("is_hologram", false):
		return
		
	var max_dur = float(fixture.get_meta("max_durability", 0.0))
	if max_dur <= 0.0:
		return
		
	var cur_dur = float(fixture.get_meta("current_durability", max_dur))
	cur_dur -= 1.0
	fixture.set_meta("current_durability", cur_dur)
	
	# Visual feedback for damage
	_spawn_world_effect_pulse(global_position, Color(1, 1, 1, 0.4), ball_radius * 1.5, 0.15)
	
	if cur_dur <= 0.0:
		_break_fixture(fixture)

func _break_fixture(fixture: StaticBody2D) -> void:
	var respawn_time = float(fixture.get_meta("respawn_time", 0.0))
	
	# Disable collision
	fixture.collision_layer = 0
	fixture.set_meta("is_hologram", true)
	
	# Break effect
	_spawn_world_effect_pulse(fixture.global_position, Color(1, 1, 1, 0.8), 80.0, 0.4)
	
	# Visual feedback (Hologram look)
	fixture.modulate.a = 0.2
	
	if respawn_time > 0.0:
		var timer = get_tree().create_timer(respawn_time)
		timer.timeout.connect(_respawn_fixture.bind(fixture))
	else:
		# If no respawn, just hide it completely (but keep the object for potential logic)
		fixture.visible = false

func _respawn_fixture(fixture: StaticBody2D) -> void:
	if not is_instance_valid(fixture):
		return
		
	# Restore collision
	fixture.collision_layer = 4
	fixture.set_meta("is_hologram", false)
	fixture.set_meta("current_durability", float(fixture.get_meta("max_durability", 1.0)))
	
	# Restore visuals
	fixture.visible = true
	fixture.modulate.a = 0.92 # Match standard fixture alpha
	
	# Respawn effect
	_spawn_world_effect_pulse(fixture.global_position, Color(0.4, 0.8, 1.0, 0.6), 100.0, 0.5)

func _emit_collision_event(body: Node, manual_contact_pos: Vector2 = Vector2.ZERO, bypass_cooldown: bool = false) -> void:
	var collision_type := _get_collision_event_type(body)
	if collision_type == "":
		return
	var target_ball: Ball = body as Ball
	var actual_contact_pos := manual_contact_pos
	if actual_contact_pos == Vector2.ZERO:
		if body is Ball:
			# Use midpoint between balls for ball-to-ball collision
			actual_contact_pos = (global_position + body.global_position) * 0.5
		else:
			# For walls/fixtures, the ball's position is the best approximation of the contact
			actual_contact_pos = global_position

	var event_key := _make_collision_event_key(body, collision_type)
	var physics_frame := Engine.get_physics_frames()

	# Prevent double-firing when the same collision is reported by both body_entered
	# and direct contact sampling in the same physics frame.
	if event_key != "":
		var last_frame := int(_collision_event_last_frames.get(event_key, -1))
		if last_frame == physics_frame:
			return

	# Faster cooldown for environment to allow "sliding" triggers without turning
	# every sustained wall touch into a new "collision".
	var cooldown := 0.2
	var is_env_collision := (collision_type == "ball_wall" or collision_type == "ball_fixture")
	if is_env_collision:
		cooldown = 0.05

	if not bypass_cooldown and event_key != "" and _collision_event_cooldowns.has(event_key):
		if not is_env_collision:
			return
		var last_contact_variant = _collision_event_last_positions.get(event_key, null)
		if last_contact_variant is Vector2:
			var last_contact_pos: Vector2 = last_contact_variant
			var min_separation := maxf(ball_radius * 0.9, 22.0)
			if last_contact_pos.distance_to(actual_contact_pos) < min_separation:
				return
		else:
			return
	if event_key != "":
		_collision_event_cooldowns[event_key] = cooldown
		_collision_event_last_frames[event_key] = physics_frame
		_collision_event_last_positions[event_key] = actual_contact_pos
		
	var payload := {
		"source": self,
		"target": body,
		"collision_type": collision_type,
		"event_id": "%d:%d:%s:%d" % [Engine.get_physics_frames(), get_instance_id(), collision_type, body.get_instance_id()],
		"is_hostile": target_ball != null and is_hostile_to_ball(target_ball),
		"source_position": global_position,
		"target_position": actual_contact_pos,
		"source_velocity": linear_velocity,
		"target_velocity": target_ball.linear_velocity if target_ball != null else Vector2.ZERO,
		"relative_speed": (linear_velocity - (target_ball.linear_velocity if target_ball != null else Vector2.ZERO)).length(),
		"fixture_item_id": str(body.get_meta("item_id", "")) if body is StaticBody2D else "",
	}
	collision_event.emit(payload)
	_broadcast_global_collision_event(payload)

func _get_collision_event_type(body: Node) -> String:
	if body is Ball:
		return "ball_ball"
	if body is StaticBody2D:
		if body.has_meta("item_id"):
			return "ball_fixture"
		return "ball_wall"
	return ""

func _make_collision_event_key(body: Node, collision_type: String) -> String:
	if body == null or not is_instance_valid(body):
		return ""
	return "%s:%d" % [collision_type, body.get_instance_id()]

func _on_builtin_collision_event(payload: Dictionary) -> void:
	var collision_type := str(payload.get("collision_type", ""))
	var raw_target = payload.get("target")
	if not is_instance_valid(raw_target):
		return
	var target_node: Node = raw_target as Node
	var target_ball: Ball = target_node as Ball
	
	var is_env_collision := (collision_type == "ball_wall" or collision_type == "ball_fixture")
	var contact_pos: Vector2 = payload.get("target_position", global_position)
	if is_env_collision and target_node is StaticBody2D:
		contact_pos = _resolve_env_contact_point(target_node, contact_pos)
	
	if collision_type == "ball_fixture" and target_node is StaticBody2D:
		_handle_arena_fixture_collision(target_node, contact_pos)
	if is_laser_type and is_env_collision and target_node is StaticBody2D:
		# Magician logic: We need at least two points to form a laser segment.
		# The user wants "no laser on first hit", so we add the first point 
		# silently and only trigger visual redraws from the second point onwards.
		if laser_points.size() == 0:
			laser_points.append(contact_pos)
			# Do NOT queue_redraw() yet
		elif laser_points[-1].distance_to(contact_pos) > 35.0:
			laser_points.append(contact_pos)
			queue_redraw()
	if is_stinger_type and is_env_collision:
		_spawn_sting()
	
	# Environment collision modifiers
	if is_env_collision:
		if runtime_contact_mods.has("biscuit_charm"):
			_biscuit_charm_wall_hits += 1
			if _biscuit_charm_wall_hits >= 4:
				_biscuit_charm_wall_hits = 0
				current_hp = minf(max_hp, current_hp + 5.0)
				hp_changed.emit(self, current_hp)
				_spawn_contact_effect_pulse(Color(0.4, 1.0, 0.4, 0.6), ball_radius * 1.5, 0.3)
				
		if runtime_contact_mods.has("fishbone_fin"):
			var center := _get_arena_center()
			var to_center := (center - global_position).normalized()
			# Nudge velocity towards center slightly
			linear_velocity = linear_velocity.lerp(to_center * linear_velocity.length(), 0.15)

	if is_chariot_type and collision_type == "ball_ball" and target_ball != null and is_hostile_to_ball(target_ball):
		if not target_ball in _collision_cooldowns:
			var final_damage := get_contact_damage()
			if is_dashing:
				final_damage *= 2.0
			var force := 1200.0 if is_dashing else 300.0
			if target_ball.try_justice_block_from_point(global_position, final_damage, self, force):
				_collision_cooldowns[target_ball] = 0.5
				if is_dashing:
					is_dashing = false
				return
			target_ball.take_damage(final_damage, self)
			var dir := (target_ball.global_position - global_position).normalized()
			target_ball.apply_central_impulse(dir * force)
			_spawn_contact_effect_pulse(Color(1.0, 0.92, 0.44, 0.95), ball_radius * (1.65 if is_dashing else 1.3))
			target_ball._spawn_contact_effect_pulse(Color(1.0, 0.66, 0.28, 0.92), target_ball.ball_radius * 1.2)
			_collision_cooldowns[target_ball] = 0.5
			if is_dashing:
				is_dashing = false
	if is_vampire_type and grab_cooldown <= 0.0 and grabbed_victim == null and collision_type == "ball_ball" and target_ball != null and is_hostile_to_ball(target_ball):
		_start_grab(target_ball)
	if is_hanged_man_type and _hanged_thread_spawn_cooldown <= 0.0 and is_env_collision:
		_spawn_hanged_thread(contact_pos)
	if has_thorns_armor and is_env_collision:
		_trigger_thorns_burst()
	if has_phase_shift and is_env_collision:
		_phase_shift_timer = 0.5
		queue_redraw()
	_handle_runtime_contact_mods(payload)

func _broadcast_global_collision_event(payload: Dictionary) -> void:
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other_ball: Ball = other_node
		other_ball._handle_global_collision_event(payload)

func _handle_global_collision_event(payload: Dictionary) -> void:
	if is_dead or silence_timer > 0.0:
		return
	var raw_source = payload.get("source")
	var raw_target = payload.get("target")
	var source_ball: Ball = (raw_source as Ball) if is_instance_valid(raw_source) else null
	var target_ball: Ball = (raw_target as Ball) if is_instance_valid(raw_target) else null
	var is_hostile := bool(payload.get("is_hostile", false))
	var collision_type := str(payload.get("collision_type", ""))
	if runtime_contact_mods.has("blue_salt_shell") and target_ball == self and source_ball != null and is_hostile:
		source_ball.apply_runtime_mod_silence(blue_salt_shell_silence_duration)
		_spawn_contact_effect_pulse(Color(0.44, 0.76, 1.0, 0.92), ball_radius * 1.45, 0.28)
		source_ball._spawn_contact_effect_pulse(Color(0.24, 0.58, 1.0, 0.90), source_ball.ball_radius * 1.35, 0.28)
	if not runtime_contact_mods.has("spark_patch"):
		pass
	else:
		var event_id := str(payload.get("event_id", ""))
		if event_id != "" and event_id != _spark_patch_last_event_id:
			_spark_patch_last_event_id = event_id
			spark_patch_charge_count += 1
			queue_redraw()
			if spark_patch_charge_count >= spark_patch_trigger_charge:
				spark_patch_charge_count = 0
				_trigger_spark_patch_storm()
	if runtime_contact_mods.has("star_map_core") and _star_map_core_cooldown <= 0.0 and collision_type.begins_with("ball_"):
		star_map_core_star_count = mini(star_map_core_star_count + 1, star_map_core_trigger_count)
		queue_redraw()
		if star_map_core_star_count >= star_map_core_trigger_count:
			star_map_core_star_count = 0
			_star_map_core_cooldown = 1.2
			_trigger_star_map_meteor()

func _handle_arena_fixture_collision(body: StaticBody2D, contact_pos: Vector2 = Vector2.ZERO) -> void:
	var item_id := str(body.get_meta("item_id", ""))
	if item_id == "":
		return
	var fixture_team := int(body.get_meta("team_id", -1))
	var is_friendly := team_id >= 0 and fixture_team == team_id
	var resolved_contact_pos := contact_pos
	if resolved_contact_pos == Vector2.ZERO:
		resolved_contact_pos = _get_surface_anchor_point(body)
	match item_id:
		"oak_rebound_clamp":
			if is_friendly:
				linear_velocity *= 1.2
				_flash_hit()
		"spark_rail":
			if is_friendly and linear_velocity.length() >= 240.0:
				linear_velocity *= 1.28
				var target := _find_nearest_enemy()
				if is_instance_valid(target) and global_position.distance_to(target.global_position) <= 260.0:
					if target.take_damage(4.0, self):
						var push_dir := (target.global_position - global_position).normalized()
						if push_dir.length_squared() <= 0.001:
							push_dir = Vector2.RIGHT.rotated(randf() * TAU)
						target.apply_central_impulse(push_dir * 220.0)
		"mossy_coldwell":
			for other_node in get_tree().get_nodes_in_group("balls"):
				if not (other_node is Ball):
					continue
				var other: Ball = other_node
				if other.is_dead:
					continue
				if other.global_position.distance_to(body.global_position) > 140.0:
					continue
				other.apply_slow(0.74, 1.25)
		"rose_thorn_collar":
			if not is_friendly:
				_apply_rose_thorn_collar_contact_effect()
		"inkjet_nozzle":
			if not is_friendly:
				var cooldown_key := "inkjet_nozzle_last_trigger_ms"
				var now_ms := Time.get_ticks_msec()
				var last_trigger_ms := int(body.get_meta(cooldown_key, 0))
				if now_ms - last_trigger_ms >= 900:
					body.set_meta(cooldown_key, now_ms)
					var spray_origin := resolved_contact_pos.lerp(global_position, 0.18)
					_spawn_inkjet_nozzle_cloud(spray_origin, fixture_team)
		"coin_ladybug":
			if is_friendly and team_id >= 0:
				var hit_key := "coin_hits_%d" % team_id
				var pending_key := "coin_pending_%d" % team_id
				var hit_count := int(body.get_meta(hit_key, 0)) + 1
				var pending_count := int(body.get_meta(pending_key, 0))
				if hit_count >= 5 and pending_count < 3:
					hit_count = 0
					pending_count += 1
				body.set_meta(hit_key, hit_count)
				body.set_meta(pending_key, pending_count)
		"hungry_furnace":
			if not is_friendly:
				if _burn_stacks > 0:
					_trigger_furnace_explosion(self)
					_burn_stacks = 0
					_burn_timer = 0.0
				else:
					apply_burn(3.5, 1)
		"pocket_orbit_gate":
			if is_friendly:
				_pocket_orbit_count = mini(_pocket_orbit_count + 1, 5)
				_pocket_orbit_timer = pocket_orbit_timeout
				
				# Orbit correction
				var center := _get_arena_center()
				var to_center := (center - global_position).normalized()
				var orbit_dir := Vector2(-to_center.y, to_center.x) # Perpendicular
				
				# Decide which orbit direction is closer to current velocity
				if linear_velocity.dot(orbit_dir) < 0:
					orbit_dir = -orbit_dir
					
				# Lerp velocity direction towards orbit
				var current_speed := linear_velocity.length()
				var new_dir := linear_velocity.normalized().lerp(orbit_dir, 0.65).normalized()
				
				# Increase speed
				var speed_mult := 1.0 + (_pocket_orbit_count * 0.12)
				linear_velocity = new_dir * current_speed * speed_mult
				
				_spawn_contact_effect_pulse(Color(0.6, 0.8, 1.0, 0.6), ball_radius * 1.5, 0.2)
				_flash_hit()
		"marble_firework_box":
			var owner_ball: Ball = null
			if fixture_team >= 0:
				for b in get_tree().get_nodes_in_group("balls"):
					if b is Ball and b.team_id == fixture_team and not b.is_dead:
						owner_ball = b
						break
			_trigger_marble_firework_box(owner_ball)
		"particle_diffusion_tower":
			if body.has_method("on_hit_by_ball"):
				body.call("on_hit_by_ball", self)

func set_runtime_contact_mods(mod_ids: Array[String]) -> void:
	runtime_contact_mods = mod_ids.duplicate()
	if runtime_contact_mods.has("leaden_heart"):
		armor += 10.0
		_update_visuals()
	if runtime_contact_mods.has("spring_horseshoe"):
		_spring_horseshoe_timer = 0.0
	if runtime_contact_mods.has("red_sap_ring"):
		_red_sap_ring_cooldown = 0.0
		red_sap_ring_marks.clear()
	if runtime_contact_mods.has("broken_moon_tail"):
		_broken_moon_tail_cooldown = 0.0
	if runtime_contact_mods.has("bee_needle_box"):
		bee_needle_box_hit_counter = 0
	if runtime_contact_mods.has("buzzing_gyro"):
		_buzzing_gyro_cooldown = 0.0
	if runtime_contact_mods.has("echo_shell"):
		echo_shell_afterimages.clear()
	if runtime_contact_mods.has("vine_hook"):
		_vine_hook_bindings.clear()
	if runtime_contact_mods.has("iron_chestnut"):
		_iron_chestnut_cooldown = 0.0
	if runtime_contact_mods.has("beetle_bulwark"):
		beetle_bulwark_hit_count = 0
		_beetle_bulwark_hit_timer = 0.0
		_beetle_bulwark_cooldown = 0.0
	if runtime_contact_mods.has("lionheart_rivet"):
		_lionheart_rivet_rays.clear()
	if runtime_contact_mods.has("mercury_caster"):
		_mercury_caster_cooldown = 0.0
	if runtime_contact_mods.has("cedar_sachet"):
		_cedar_sachet_cooldown = 0.0
	if runtime_contact_mods.has("bone_sparkplug"):
		_bone_sparkplug_cooldown = 0.0
		_bone_sparkplug_flash_timer = 0.0
	if runtime_contact_mods.has("magnet_storm_crown"):
		_magnet_storm_crown_timer = magnet_storm_crown_interval * 0.5
		_magnet_storm_crown_bolts.clear()
	if runtime_contact_mods.has("snail_pendulum"):
		snail_pendulum_idle_time = 0.0
		snail_pendulum_ready = false
	if runtime_contact_mods.has("pocket_orbit_gate"):
		_pocket_orbit_count = 0
		_pocket_orbit_timer = 0.0
	if runtime_contact_mods.has("hollow_pearl"):
		_hollow_pearl_cooldown = 0.0
	if runtime_contact_mods.has("lucky_copper_bell"):
		_lucky_copper_bell_cooldown = 0.0
		_lucky_coins_collected = 0
	if runtime_contact_mods.has("star_map_core"):
		star_map_core_star_count = 0
		_star_map_core_cooldown = 0.0
	if runtime_contact_mods.has("spark_patch"):
		spark_patch_charge_count = 0
		_spark_patch_last_event_id = ""
		_spark_patch_bolts.clear()
	if runtime_contact_mods.has("blue_salt_shell"):
		silence_timer = 0.0
	if runtime_contact_mods.has("martyr_thorns"):
		has_martyr_thorns = true
	if runtime_contact_mods.has("berserkers_armor"):
		has_berserkers_armor = true
		berserkers_armor_triggered = false
		armor = 0.0
	if runtime_contact_mods.has("beetle_bulwark"):
		armor += beetle_bulwark_armor_gain
	
	if runtime_contact_mods.has("toxic_spore_pod") and not _toxic_spore_pod_triggered:
		_toxic_spore_pod_triggered = true
		call_deferred("_trigger_toxic_spore_pod")
	
	if runtime_contact_mods.has("molasses_bomb") and not _molasses_bomb_triggered:
		_molasses_bomb_triggered = true
		call_deferred("_trigger_molasses_bomb")
	
	if runtime_contact_mods.has("amber_cocoon"):
		_amber_cocoon_spawn_timer = amber_cocoon_spawn_interval
		_amber_shield_cooldown_timer = 0.0
	
	if runtime_contact_mods.has("polished_lens"):
		var item_def := ItemCatalog.get_item("polished_lens")
		if not item_def.is_empty() and item_def.has("stats"):
			_mirror_shield_layers = int(item_def["stats"].get("shield_layers", 1))
	if runtime_contact_mods.has("pocket_bellows"):
		_pocket_bellows_cooldown = 0.0
	if runtime_contact_mods.has("biscuit_charm"):
		_biscuit_charm_wall_hits = 0
	if runtime_contact_mods.has("sunstone_clasp"):
		_sunstone_clasp_active_timer = 0.0
		_sunstone_clasp_is_lit = false
		_sunstone_clasp_no_damage_timers.clear()
	
	_sync_item_stats()

func _sync_item_stats() -> void:
	for mod_id in runtime_contact_mods:
		var item_def := ItemCatalog.get_item(mod_id)
		if item_def.is_empty() or not item_def.has("stats"):
			continue
			
		var stats: Dictionary = item_def["stats"]
		match mod_id:
			"spring_horseshoe":
				spring_horseshoe_cooldown = float(stats.get("cooldown", 15.0))
				spring_horseshoe_repulsion_force = float(stats.get("repulsion_force", 600.0))
				spring_horseshoe_trigger_radius = float(stats.get("trigger_radius", 80.0))
			"leaden_heart":
				pass # Armor is applied once in set_runtime_contact_mods
			"buzzing_gyro":
				buzzing_gyro_vortex_radius = float(stats.get("vortex_radius", buzzing_gyro_vortex_radius))
			"red_sap_ring":
				red_sap_ring_damage = float(stats.get("damage", red_sap_ring_damage))
			"blue_salt_shell":
				blue_salt_shell_silence_duration = float(stats.get("silence_duration", blue_salt_shell_silence_duration))
			"polished_lens":
				mirror_shield_reflect_damage = float(stats.get("reflect_damage", 10.0))
			"iron_chestnut":
				iron_chestnut_armor_gain = float(stats.get("armor_gain", 10.0))
				iron_chestnut_cooldown_max = float(stats.get("cooldown", 40.0))
			"pocket_bellows":
				pocket_bellows_cooldown_max = float(stats.get("cooldown", 4.0))
				pocket_bellows_push_force = float(stats.get("push_force", 1200.0))
				pocket_bellows_wind_width = float(stats.get("wind_width", 100.0))
			"magnet_button":
				magnet_button_damage = float(stats.get("damage", magnet_button_damage))
			"crescent_cutter":
				crescent_cutter_damage = float(stats.get("damage", crescent_cutter_damage))
				crescent_cutter_speed = float(stats.get("speed", 350.0))
				crescent_cutter_trigger_hits = int(stats.get("trigger_hits", 5))
			"beetle_bulwark":
				beetle_bulwark_armor_gain = float(stats.get("armor_gain", 12.0))
				beetle_bulwark_shockwave_radius = float(stats.get("shockwave_radius", 60.0))
				beetle_bulwark_shockwave_damage = float(stats.get("shockwave_damage", 2.0))
			"vine_hook":
				vine_hook_pin_duration = float(stats.get("pin_duration", vine_hook_pin_duration))
			"mercury_caster":
				mercury_caster_silence_duration = float(stats.get("silence_duration", mercury_caster_silence_duration))
				mercury_caster_zone_radius = float(stats.get("zone_radius", mercury_caster_zone_radius))
			"sunstone_clasp":
				sunstone_burn_damage = float(stats.get("burn_damage", 1.5))
				sunstone_no_damage_threshold = float(stats.get("no_damage_threshold", 6.0))
				sunstone_exposure_duration = float(stats.get("exposure_duration", 3.0))
			"spark_patch":
				spark_patch_trigger_charge = int(stats.get("trigger_charge", spark_patch_trigger_charge))
				spark_patch_bolt_damage = float(stats.get("bolt_damage", spark_patch_bolt_damage))
			"raven_quill":
				raven_quill_threshold = float(stats.get("threshold", raven_quill_threshold))
				raven_quill_bonus = float(stats.get("bonus_damage", raven_quill_bonus))
			"snail_pendulum":
				snail_pendulum_charge_time = float(stats.get("charge_time", snail_pendulum_charge_time))
				snail_pendulum_slam_radius = float(stats.get("slam_radius", snail_pendulum_slam_radius))
				snail_pendulum_slam_damage = float(stats.get("slam_damage", snail_pendulum_slam_damage))
			"toxic_spore_pod":
				toxic_spore_spawn_count = int(stats.get("spawn_count", 3))
				toxic_spore_hp = float(stats.get("hp", 5.0))
				toxic_spore_damage = float(stats.get("damage", 3.0))
				toxic_spore_poison_damage = float(stats.get("poison_damage", 2.0))
				toxic_spore_poison_duration = float(stats.get("poison_duration", 2.0))
			"triumph_blood_goblet":
				kill_heal_amount = float(stats.get("heal_amount", kill_heal_amount))
			"lionheart_rivet":
				lionheart_rivet_base_damage = float(stats.get("base_damage", lionheart_rivet_base_damage))
				lionheart_rivet_cooldown = float(stats.get("cooldown", lionheart_rivet_cooldown))
			"molasses_bomb":
				molasses_bomb_explosion_damage = float(stats.get("explosion_damage", 15.0))
				molasses_bomb_explosion_radius = float(stats.get("explosion_radius", 60.0))
				molasses_bomb_puddle_duration = float(stats.get("puddle_duration", 60.0))
				molasses_bomb_puddle_radius = float(stats.get("puddle_radius", 60.0))
				molasses_bomb_slow_multiplier = float(stats.get("slow_multiplier", 0.7))
			"glass_comet_tail":
				glass_comet_tail_cooldown_max = float(stats.get("cooldown", 2.5))
				glass_comet_tail_shard_damage = float(stats.get("shard_damage", 2.0))
				glass_comet_tail_speed_threshold = float(stats.get("speed_threshold", 400.0))
			"bee_needle_box":
				bee_needle_box_trigger_hits = int(stats.get("trigger_hits", bee_needle_box_trigger_hits))
				bee_needle_box_needle_count = int(stats.get("needle_count", bee_needle_box_needle_count))
				bee_needle_box_damage = float(stats.get("damage", bee_needle_box_damage))
				bee_needle_box_poison_damage = float(stats.get("poison_damage", bee_needle_box_poison_damage))
				bee_needle_box_poison_duration = float(stats.get("poison_duration", bee_needle_box_poison_duration))
			"echo_shell":
				echo_shell_max_afterimages = int(stats.get("max_afterimages", echo_shell_max_afterimages))
				echo_shell_missile_damage = float(stats.get("missile_damage", echo_shell_missile_damage))
			"cedar_sachet":
				cedar_sachet_radius = float(stats.get("radius", cedar_sachet_radius))
			"bone_sparkplug":
				bone_sparkplug_damage = float(stats.get("damage", bone_sparkplug_damage))
			"magnet_storm_crown":
				magnet_storm_crown_interval = float(stats.get("cooldown", 2.0))
				magnet_storm_crown_radius = float(stats.get("radius", 220.0))
				magnet_storm_crown_damage = float(stats.get("bolt_damage", 6.0))
			"hollow_pearl":
				hollow_pearl_radius = float(stats.get("radius", hollow_pearl_radius))
			"lucky_copper_bell":
				_lucky_coin_explosion_damage = float(stats.get("coin_explosion_damage", 5.0))
			"star_map_core":
				star_map_core_trigger_count = int(stats.get("trigger_count", star_map_core_trigger_count))
				star_map_core_meteor_damage = float(stats.get("meteor_damage", star_map_core_meteor_damage))
			"buzzing_cyclone":
				_buzzing_cyclone_stats = stats
			"berserkers_armor":
				berserkers_armor_amount = float(stats.get("armor_amount", 30.0))
				berserkers_armor_threshold = float(stats.get("trigger_threshold", 0.2))
			"broken_moon_tail":
				broken_moon_tail_cooldown_max = float(stats.get("cooldown", 0.45))
				broken_moon_tail_damage = float(stats.get("damage", 4.5))
				broken_moon_tail_projectile_speed = float(stats.get("projectile_speed", 750.0))
				broken_moon_tail_bleed_stacks = int(stats.get("bleed_stacks", 3))
			"tesla_coil":
				tesla_coil_damage_ps = float(stats.get("damage_per_second", 4.5))
				tesla_coil_electrode_duration = float(stats.get("electrode_duration", 6.0))
				tesla_coil_silence_duration = float(stats.get("silence_duration", 0.8))
				tesla_coil_zone_duration = float(stats.get("zone_duration", 4.0))

func _handle_runtime_contact_mods(payload: Dictionary) -> void:
	if silence_timer > 0.0:
		return
	var collision_type := str(payload.get("collision_type", ""))
	var raw_target = payload.get("target")
	var target_ball: Ball = (raw_target as Ball) if is_instance_valid(raw_target) else null
	var is_hostile := bool(payload.get("is_hostile", false))
	var contact_pos := Vector2(payload.get("target_position", global_position))
	var is_env_collision := (collision_type == "ball_wall" or collision_type == "ball_fixture")
	
	if runtime_contact_mods.has("snail_pendulum"):
		if snail_pendulum_ready and is_env_collision:
			_trigger_snail_pendulum_slam()
		elif not snail_pendulum_ready:
			snail_pendulum_idle_time = 0.0
	if runtime_contact_mods.has("buzzing_gyro") and collision_type.begins_with("ball_") and _buzzing_gyro_cooldown <= 0.0:
		_spawn_dark_vortex_field()
		_buzzing_gyro_cooldown = 0.16
	if runtime_contact_mods.has("red_sap_ring") and is_env_collision and _red_sap_ring_cooldown <= 0.0:
		_store_red_sap_bloodmark(contact_pos - linear_velocity.normalized() * (ball_radius * 0.68))
		_red_sap_ring_cooldown = 0.18
	if runtime_contact_mods.has("echo_shell") and is_env_collision:
		_store_echo_shell_afterimage()
	if runtime_contact_mods.has("mercury_caster") and is_env_collision and _mercury_caster_cooldown <= 0.0:
		_spawn_mercury_remnant()
		_mercury_caster_cooldown = 0.8
	if runtime_contact_mods.has("crescent_cutter"):
		crescent_cutter_hit_count += 1
		if crescent_cutter_hit_count >= crescent_cutter_trigger_hits:
			crescent_cutter_hit_count = 0
			_trigger_crescent_cutter_wave()
	if runtime_contact_mods.has("midnight_feathers"):
		midnight_feathers_hit_count += 1
		if midnight_feathers_hit_count >= midnight_feathers_trigger_hits:
			midnight_feathers_hit_count = 0
			_trigger_midnight_feathers()
	if runtime_contact_mods.has("hollow_pearl") and is_env_collision and _hollow_pearl_cooldown <= 0.0:
		_spawn_hollow_pearl_field()
		_hollow_pearl_cooldown = 1.2
	
	if runtime_contact_mods.has("broken_moon_tail") and is_env_collision and _broken_moon_tail_cooldown <= 0.0:
		_trigger_broken_moon_tail_shards(linear_velocity.normalized())
		_broken_moon_tail_cooldown = broken_moon_tail_cooldown_max
	
	if runtime_contact_mods.has("glass_comet_tail") and is_env_collision and _glass_comet_tail_cooldown <= 0.0:
		var speed := linear_velocity.length()
		if speed >= glass_comet_tail_speed_threshold:
			_glass_comet_tail_cooldown = glass_comet_tail_cooldown_max
			_spawn_glass_shards(linear_velocity.normalized())
	
	if runtime_contact_mods.has("pocket_bellows") and is_env_collision and _pocket_bellows_cooldown <= 0.0:
		_pocket_bellows_cooldown = pocket_bellows_cooldown_max
		_spawn_wind_gust(linear_velocity.normalized())
			
	if runtime_contact_mods.has("cedar_sachet") and collision_type.begins_with("ball_") and _cedar_sachet_cooldown <= 0.0:
		_spawn_plague_miasma()
		_cedar_sachet_cooldown = 1.5
	if runtime_contact_mods.has("echo_shell") and collision_type == "ball_ball" and target_ball != null and is_hostile and not echo_shell_afterimages.is_empty():
		_fire_echo_shell_barrage(target_ball)
	if runtime_contact_mods.has("vine_hook") and collision_type == "ball_ball" and target_ball != null and is_hostile:
		_trigger_vine_hook(target_ball)
	if runtime_contact_mods.has("leaden_heart"):
		pass
		
	# New Hero Mod Logic
	if collision_type == "ball_ball" and target_ball != null and is_hostile:
		var relative_speed := float(payload.get("relative_speed", 0.0))
		
	if runtime_contact_mods.has("bone_sparkplug") and _bone_sparkplug_cooldown <= 0.0:
		_trigger_bone_sparkplug_pulse()
		_bone_sparkplug_cooldown = 0.65
	
	if runtime_contact_mods.has("tesla_coil") and collision_type == "ball_wall":
		_handle_tesla_coil_collision(contact_pos)
		
	if runtime_contact_mods.has("buzzing_cyclone") and is_env_collision and _buzzing_cyclone_cooldown <= 0.0:
		# Direction is inverse of collision direction (180 degrees from entry)
		var bounce_dir = -linear_velocity.normalized()
		_trigger_buzzing_cyclone(bounce_dir)
		_buzzing_cyclone_cooldown = float(_buzzing_cyclone_stats.get("cooldown", 5.0))

	if runtime_contact_mods.has("magnet_button") and _magnet_button_cooldown <= 0.0:
		_fire_magnet_button(target_ball)
		_magnet_button_cooldown = 0.9
	if runtime_contact_mods.has("bee_needle_box") and collision_type.begins_with("ball_"):
		bee_needle_box_hit_counter += 1
		if bee_needle_box_hit_counter >= bee_needle_box_trigger_hits:
			bee_needle_box_hit_counter = 0
			_fire_bee_needle_box_volley()

func _fire_magnet_button(primary_target: Ball = null) -> void:
	var target := primary_target
	if not is_instance_valid(target) or not is_hostile_to_ball(target):
		target = _find_nearest_enemy()
	if not is_instance_valid(target):
		return
	if target.take_damage(magnet_button_damage, self, false, true):
		var pull_dir := (global_position - target.global_position).normalized()
		if pull_dir.length_squared() <= 0.001:
			pull_dir = Vector2.RIGHT.rotated(randf() * TAU)
		target.apply_external_impulse(pull_dir * 120.0)
	_spawn_contact_effect_pulse(Color(0.82, 0.66, 1.0, 0.82), ball_radius * 1.18)
	target._spawn_contact_effect_pulse(Color(0.72, 0.62, 1.0, 0.86), target.ball_radius * 1.2)

func _trigger_crescent_cutter_wave() -> void:
	var target := _find_nearest_enemy()
	var launch_dir := Vector2.RIGHT.rotated(randf() * TAU)
	
	if is_instance_valid(target):
		launch_dir = (target.global_position - global_position).normalized()
	
	var wave_script := load("res://scripts/crescent_wave.gd")
	var wave := Area2D.new()
	wave.set_script(wave_script)
	wave.global_position = global_position
	
	wave.setup_wave(launch_dir, team_id, crescent_cutter_damage, crescent_cutter_speed, self)
	get_parent().add_child.call_deferred(wave)
	
	_flash_hit()
	_spawn_contact_effect_pulse(Color(0.6, 0.9, 1.0, 0.8) if team_id == 0 else Color(1.0, 0.6, 0.6, 0.8), ball_radius * 1.5)

func _fire_bee_needle_box_volley() -> void:
	var enemies := _get_living_enemy_balls()
	if enemies.is_empty():
		return
	var volley_targets: Array[Ball] = []
	if enemies.size() == 1:
		for _i in range(bee_needle_box_needle_count):
			volley_targets.append(enemies[0])
	else:
		enemies.shuffle()
		for i in range(bee_needle_box_needle_count):
			volley_targets.append(enemies[i % enemies.size()])
	var start_direction := linear_velocity.normalized()
	if start_direction.length_squared() <= 0.001:
		start_direction = Vector2.RIGHT.rotated(randf() * TAU)
	for i in range(volley_targets.size()):
		var target: Ball = volley_targets[i]
		if not is_instance_valid(target) or target.is_dead:
			continue
		_spawn_bee_needle_projectile(target, start_direction.rotated(lerpf(-0.22, 0.22, float(i) / float(maxi(1, volley_targets.size() - 1)))), lerpf(-0.18, 0.18, float(i) / float(maxi(1, volley_targets.size() - 1))))
	_spawn_contact_effect_pulse(Color(0.92, 0.96, 0.32, 0.90), ball_radius * 1.65)

func _spawn_bee_needle_projectile(target: Ball, launch_direction: Vector2, angle_offset: float) -> void:
	if not is_instance_valid(target):
		return
	var needle := Area2D.new()
	needle.set_script(load("res://scripts/bee_needle_projectile.gd"))
	needle.global_position = global_position + launch_direction.normalized() * (ball_radius + 8.0)
	needle.source_ball = self
	needle.target_ball = target
	needle.damage = bee_needle_box_damage
	needle.poison_damage = bee_needle_box_poison_damage
	needle.poison_duration = bee_needle_box_poison_duration
	needle.set_launch_direction(launch_direction, angle_offset)
	get_parent().add_child.call_deferred(needle)

func _spawn_dark_vortex_field() -> void:
	var vortex := Node2D.new()
	vortex.set_script(load(DARK_VORTEX_FIELD_SCRIPT_PATH))
	vortex.global_position = global_position
	vortex.source_ball = self
	vortex.radius = buzzing_gyro_vortex_radius
	get_parent().add_child.call_deferred(vortex)
	_spawn_contact_effect_pulse(Color(0.42, 0.28, 0.62, 0.84), buzzing_gyro_vortex_radius, 0.22)

func _spawn_hollow_pearl_field() -> void:
	var field := Node2D.new()
	field.set_script(load(HOLLOW_PEARL_FIELD_SCRIPT_PATH))
	field.global_position = global_position
	field.source_ball = self
	field.radius = hollow_pearl_radius
	get_parent().add_child.call_deferred(field)
	_spawn_contact_effect_pulse(Color(0.56, 0.48, 0.82, 0.82), hollow_pearl_radius, 0.26)

func _store_red_sap_bloodmark(mark_position: Vector2) -> void:
	var bloodmark := Node2D.new()
	bloodmark.set_script(load(RED_SAP_BLOODMARK_SCRIPT_PATH))
	bloodmark.global_position = mark_position
	get_parent().add_child.call_deferred(bloodmark)
	red_sap_ring_marks.append(bloodmark)
	while red_sap_ring_marks.size() > 3:
		var old_mark: Node2D = red_sap_ring_marks.pop_front()
		if is_instance_valid(old_mark):
			old_mark.queue_free()
	if red_sap_ring_marks.size() >= 3:
		var world_points: Array[Vector2] = []
		for mark in red_sap_ring_marks:
			if is_instance_valid(mark):
				world_points.append(mark.global_position)
		if world_points.size() >= 3:
			_trigger_red_sap_triangle_sigil(world_points)
		for mark in red_sap_ring_marks:
			if is_instance_valid(mark):
				mark.queue_free()
		red_sap_ring_marks.clear()
	_spawn_contact_effect_pulse(Color(0.66, 0.10, 0.14, 0.86), ball_radius * 1.2, 0.20)

func _trigger_red_sap_triangle_sigil(world_points: Array[Vector2]) -> void:
	if world_points.size() < 3:
		return
	var sigil := Node2D.new()
	sigil.set_script(load(RED_SAP_TRIANGLE_SIGIL_SCRIPT_PATH))
	sigil.source_ball = self
	sigil.world_points = world_points
	sigil.damage = red_sap_ring_damage
	get_parent().add_child.call_deferred(sigil)
	_flash_hit()
	_spawn_contact_effect_pulse(Color(0.90, 0.16, 0.22, 0.92), 120.0, 0.28)

func add_lucky_coin() -> void:
	_lucky_coins_collected += 1

func _spawn_wind_gust(direction: Vector2) -> void:
	if not is_instance_valid(get_parent()):
		return
	
	var gust = Area2D.new()
	gust.set_script(load(WIND_GUST_SCRIPT_PATH))
	gust.set("source_ball", self)
	gust.set("direction", direction)
	gust.set("push_force", pocket_bellows_push_force)
	gust.set("width", pocket_bellows_wind_width)
	gust.global_position = global_position + direction * ball_radius
	get_parent().add_child.call_deferred(gust)
	
	# Visual effect on the ball
	_spawn_contact_effect_pulse(Color(0.9, 0.9, 1.0, 0.6), ball_radius * 1.5, 0.25)

func _spawn_glass_shards(direction: Vector2) -> void:
	if not is_instance_valid(get_parent()):
		return
		
	# Spawn 3 shards in a spread
	var angles = [-0.2, 0.0, 0.2] # Small spread in radians
	for angle_offset in angles:
		var shard = Area2D.new()
		shard.set_script(load(GLASS_SHARD_SCRIPT_PATH))
		shard.set("source_ball", self)
		shard.set("direction", direction.rotated(angle_offset))
		shard.set("damage", glass_comet_tail_shard_damage)
		shard.global_position = global_position + direction * ball_radius
		get_parent().add_child.call_deferred(shard)
	
	# Visual effect
	_spawn_contact_effect_pulse(Color(0.8, 0.9, 1.0, 0.7), ball_radius * 1.5, 0.2)

func _spawn_lucky_copper_coin() -> void:
	var coin := Area2D.new()
	coin.set_script(load(LUCKY_COPPER_COIN_SCRIPT_PATH))
	coin.set("source_ball", self)
	coin.set("explosion_damage", _lucky_coin_explosion_damage)
	# Use dynamic arena center instead of hardcoded ZERO
	coin.global_position = _get_arena_center()
	get_parent().add_child.call_deferred(coin)
	_spawn_contact_effect_pulse(Color(1.0, 0.84, 0.0, 0.82), ball_radius * 1.5, 0.3)

func _trigger_snail_pendulum_slam() -> void:
	var target := _find_nearest_enemy()
	if not is_instance_valid(target):
		snail_pendulum_ready = false
		snail_pendulum_idle_time = 0.0
		return
	var slam_point := target.global_position + Vector2(0.0, -target.ball_radius - ball_radius - 8.0)
	global_position = _clamp_point_to_arena(slam_point, ball_radius)
	linear_velocity = Vector2(0.0, 900.0)
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other.is_dead or not is_hostile_to_ball(other):
			continue
		var dist := global_position.distance_to(other.global_position)
		if dist > snail_pendulum_slam_radius:
			continue
		var strength := 1.0 - clampf(dist / snail_pendulum_slam_radius, 0.0, 1.0)
		other._take_silent_damage(snail_pendulum_slam_damage * (0.65 + strength * 0.35))
		var dir := (other.global_position - global_position).normalized()
		if dir.length_squared() <= 0.001:
			dir = Vector2.RIGHT.rotated(randf() * TAU)
		other.apply_external_impulse(dir * (320.0 + 420.0 * strength))
	_spawn_contact_effect_pulse(Color(0.76, 0.80, 0.84, 0.92), snail_pendulum_slam_radius, 0.34)
	snail_pendulum_ready = false
	snail_pendulum_idle_time = 0.0
	_flash_hit()
	queue_redraw()

func _trigger_lionheart_rivet_ray(attacker: Ball = null) -> void:
	var target := attacker
	if not is_instance_valid(target) or not is_hostile_to_ball(target):
		target = _find_nearest_enemy()
	if not is_instance_valid(target):
		return
		
	var missing_ratio := 1.0 - clampf(current_hp / maxf(1.0, max_hp), 0.0, 1.0)
	var ray_damage := lionheart_rivet_base_damage + missing_ratio * 8.5
	var ray_width := 6.0 + missing_ratio * 24.0
	
	target._take_silent_damage(ray_damage)
	target._spawn_contact_effect_pulse(Color(0.95, 0.96, 1.0, 0.95), target.ball_radius * 1.4, 0.25)
	
	_lionheart_rivet_rays.append({
		"attacker": self,
		"target": target,
		"ttl": 0.45,
		"duration": 0.45,
		"width": ray_width,
	})
	_spawn_contact_effect_pulse(Color(0.92, 0.94, 1.0, 0.95), ball_radius * 1.5, 0.25)
	queue_redraw()

func _trigger_marble_firework_box(override_source: Ball = null) -> void:
	var launch_origin := global_position
	var start_direction := linear_velocity.normalized()
	if start_direction.length_squared() <= 0.001:
		start_direction = Vector2.RIGHT.rotated(randf() * TAU)
	
	var actual_source := override_source if override_source != null else self
	
	for i in range(5):
		var angle := TAU * float(i) / 5.0 + randf_range(-0.18, 0.18)
		_spawn_marble_firework_projectile(launch_origin, start_direction.rotated(angle), actual_source)
	_spawn_contact_effect_pulse(Color(1.0, 0.58, 0.18, 0.94), ball_radius * 1.7)
	_flash_hit()

func _spawn_marble_firework_projectile(origin: Vector2, launch_direction: Vector2, actual_source: Ball = null) -> void:
	var resolved_direction := launch_direction
	if resolved_direction.length_squared() <= 0.001:
		resolved_direction = Vector2.RIGHT.rotated(randf() * TAU)
	var marble := Area2D.new()
	marble.set_script(load(MARBLE_FIREWORK_PROJECTILE_SCRIPT_PATH))
	marble.global_position = origin + resolved_direction.normalized() * (ball_radius + 10.0)
	marble.source_ball = actual_source if actual_source != null else self
	marble.set_launch_direction(resolved_direction)
	get_parent().add_child.call_deferred(marble)

func _store_echo_shell_afterimage() -> void:
	echo_shell_afterimages.append(global_position)
	while echo_shell_afterimages.size() > echo_shell_max_afterimages:
		echo_shell_afterimages.remove_at(0)
	_spawn_contact_effect_pulse(Color(0.56, 0.86, 1.0, 0.82), ball_radius * 1.3)
	queue_redraw()

func _fire_echo_shell_barrage(target: Ball) -> void:
	if not is_instance_valid(target):
		return
	var barrage_points := echo_shell_afterimages.duplicate()
	echo_shell_afterimages.clear()
	for i in range(barrage_points.size()):
		var echo_origin: Vector2 = barrage_points[i]
		var launch_direction := (target.global_position - echo_origin).normalized()
		if launch_direction.length_squared() <= 0.001:
			launch_direction = Vector2.RIGHT.rotated(randf() * TAU)
		launch_direction = launch_direction.rotated(lerpf(-0.16, 0.16, float(i) / float(maxi(1, barrage_points.size() - 1))))
		_spawn_echo_shell_missile(echo_origin, target, launch_direction)
	_spawn_contact_effect_pulse(Color(0.54, 0.90, 1.0, 0.92), ball_radius * 1.75)
	_flash_hit()
	queue_redraw()

func _spawn_echo_shell_missile(origin: Vector2, target: Ball, launch_direction: Vector2) -> void:
	if not is_instance_valid(target):
		return
	var missile := Area2D.new()
	missile.set_script(load(ECHO_SHELL_MISSILE_SCRIPT_PATH))
	missile.global_position = origin
	missile.source_ball = self
	missile.target_ball = target
	missile.damage = echo_shell_missile_damage
	missile.set_launch_direction(launch_direction)
	get_parent().add_child.call_deferred(missile)

func _trigger_vine_hook(target: Ball) -> void:
	if not is_instance_valid(target) or target.is_dead:
		return
	var pin_data := _get_vine_hook_wall_anchor(target.global_position)
	var anchor: Vector2 = pin_data.get("anchor", target.global_position)
	var wall_normal: Vector2 = pin_data.get("normal", Vector2.RIGHT)
	target.global_position = anchor - wall_normal * (target.ball_radius + 10.0)
	target.apply_root(vine_hook_pin_duration)
	_vine_hook_bindings.append({
		"target": target,
		"anchor": anchor,
		"ttl": vine_hook_pin_duration,
		"duration": vine_hook_pin_duration,
	})
	_spawn_contact_effect_pulse(Color(0.42, 0.92, 0.54, 0.92), ball_radius * 1.55, 0.26)
	target._spawn_contact_effect_pulse(Color(0.56, 1.0, 0.62, 0.92), target.ball_radius * 1.35, 0.26)
	queue_redraw()

func _get_vine_hook_wall_anchor(from_position: Vector2) -> Dictionary:
	var cam := get_viewport().get_camera_2d()
	var visible_size := get_viewport_rect().size
	var cam_center := global_position
	if cam != null:
		cam_center = cam.global_position
		visible_size *= cam.zoom
	var half := visible_size * 0.5
	var left_x := cam_center.x - half.x + 24.0
	var right_x := cam_center.x + half.x - 24.0
	var top_y := cam_center.y - half.y + 24.0
	var bottom_y := cam_center.y + half.y - 24.0
	var candidates := [
		{"anchor": Vector2(left_x, clampf(from_position.y, top_y, bottom_y)), "normal": Vector2.RIGHT},
		{"anchor": Vector2(right_x, clampf(from_position.y, top_y, bottom_y)), "normal": Vector2.LEFT},
		{"anchor": Vector2(clampf(from_position.x, left_x, right_x), top_y), "normal": Vector2.DOWN},
		{"anchor": Vector2(clampf(from_position.x, left_x, right_x), bottom_y), "normal": Vector2.UP},
	]
	var best_candidate: Dictionary = candidates[0]
	var best_distance := from_position.distance_to(Vector2(best_candidate.get("anchor", from_position)))
	for i in range(1, candidates.size()):
		var candidate: Dictionary = candidates[i]
		var distance := from_position.distance_to(Vector2(candidate.get("anchor", from_position)))
		if distance < best_distance:
			best_distance = distance
			best_candidate = candidate
	return best_candidate

func _trigger_spark_patch_storm() -> void:
	_spark_patch_bolts.clear()
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other.is_dead or not is_hostile_to_ball(other):
			continue
		var bolt_start := other.global_position + Vector2(randf_range(-160.0, 160.0), -560.0 + randf_range(-90.0, 90.0))
		_spark_patch_bolts.append({
			"start": bolt_start,
			"end": other.global_position,
			"ttl": 0.30,
			"duration": 0.30,
		})
		other._take_silent_damage(spark_patch_bolt_damage)
		other._flash_hit()
		other._spawn_contact_effect_pulse(Color(0.86, 0.96, 1.0, 0.96), other.ball_radius * 1.5, 0.32)
	if not _spark_patch_bolts.is_empty():
		_spawn_contact_effect_pulse(Color(0.76, 0.88, 1.0, 0.96), ball_radius * 2.0, 0.36)
		_flash_hit()
		queue_redraw()

func _spawn_mercury_remnant() -> void:
	var remnant := Node2D.new()
	remnant.set_script(load(MERCURY_REMNANT_SCRIPT_PATH))
	remnant.source_ball = self
	remnant.radius = mercury_caster_zone_radius
	remnant.silence_duration = mercury_caster_silence_duration
	
	# Add to arena and set position
	get_parent().add_child.call_deferred(remnant)
	remnant.set_deferred("global_position", global_position)
	
	_spawn_contact_effect_pulse(Color(0.78, 0.80, 0.86, 0.86), ball_radius * 1.45, 0.24)

func _spawn_plague_miasma() -> void:
	var miasma := Node2D.new()
	miasma.set_script(load(PLAGUE_MIASMA_SCRIPT_PATH))
	miasma.global_position = global_position
	miasma.source_ball = self
	miasma.radius = cedar_sachet_radius
	get_parent().add_child.call_deferred(miasma)
	_spawn_contact_effect_pulse(Color(0.40, 0.62, 0.28, 0.80), cedar_sachet_radius, 0.26)

func _spawn_inkjet_nozzle_cloud(origin: Vector2, owner_team_id: int) -> void:
	var cloud := Node2D.new()
	cloud.set_script(load(INKJET_NOZZLE_CLOUD_SCRIPT_PATH))
	cloud.global_position = origin
	cloud.owner_team_id = owner_team_id
	get_parent().add_child.call_deferred(cloud)
	_spawn_world_effect_pulse(origin, Color(0.20, 0.18, 0.28, 0.92), 120.0, 0.26)
	_spawn_world_effect_pulse(origin, Color(0.72, 0.64, 0.92, 0.66), 72.0, 0.18)

func _trigger_broken_moon_tail_shards(normal: Vector2) -> void:
	var shard_count := 3
	var spread := 0.6
	var wave_script := load("res://scripts/crescent_wave.gd")
	
	for i in range(shard_count):
		var angle_offset = lerpf(-spread, spread, float(i) / float(maxi(1, shard_count - 1)))
		var launch_dir = (-normal).rotated(angle_offset)
		
		var wave := Area2D.new()
		wave.set_script(wave_script)
		wave.global_position = global_position + launch_dir * (ball_radius + 5.0)
		
		# Crescent glass blades deal damage and bleed
		wave.setup_wave(launch_dir, team_id, broken_moon_tail_damage, broken_moon_tail_projectile_speed, self)
		# Set metadata for bleed if the wave script supports it, or it will just deal impact damage
		wave.set_meta("bleed_stacks", broken_moon_tail_bleed_stacks)
		get_parent().add_child.call_deferred(wave)
		
	_flash_hit()
	_spawn_contact_effect_pulse(Color(1.0, 1.0, 1.0, 0.8), ball_radius * 1.4, 0.2)

func _trigger_buzzing_cyclone(dir: Vector2) -> void:
	var cyclone_script := load("res://scripts/projectiles/buzzing_cyclone.gd")
	var cyclone := Area2D.new()
	cyclone.set_script(cyclone_script)
	cyclone.global_position = global_position + dir * (ball_radius + 5.0)
	
	cyclone.call("setup_cyclone", dir, team_id, _buzzing_cyclone_stats, self)
	get_parent().add_child.call_deferred(cyclone)
	
	_flash_hit()
	_spawn_contact_effect_pulse(Color(0.8, 0.95, 1.0, 0.8), ball_radius * 1.6, 0.25)

func _trigger_bone_sparkplug_pulse() -> void:
	_bone_sparkplug_flash_timer = 0.22
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other.is_dead or not is_hostile_to_ball(other):
			continue
		if global_position.distance_to(other.global_position) > 220.0 + other.ball_radius:
			continue
		other._take_silent_damage(bone_sparkplug_damage)
		other._spawn_contact_effect_pulse(Color(0.86, 0.90, 1.0, 0.92), other.ball_radius * 1.28, 0.20)
	_spawn_contact_effect_pulse(Color(0.90, 0.94, 1.0, 0.95), 220.0, 0.22)
	_flash_hit()
	queue_redraw()

func _trigger_magnet_storm_crown_strike(target: Ball) -> void:
	if not is_instance_valid(target) or target.is_dead:
		return
		
	# Create bolt effect (start/end used by draw logic)
	_magnet_storm_crown_bolts.append({
		"start": global_position,
		"end": target.global_position,
		"ttl": 0.22,
		"duration": 0.22,
		"width": 6.0,
	})
	
	# Deal damage
	target.take_damage(magnet_storm_crown_damage, self, false, true)
	
	# Visual feedback
	target._spawn_world_effect_pulse(target.global_position, Color(0.86, 0.96, 1.0, 0.94), target.ball_radius * 1.45, 0.22)
	_spawn_world_effect_pulse(global_position, Color(0.72, 0.86, 1.0, 0.92), ball_radius * 1.45, 0.20)
	_flash_hit()
	queue_redraw()

func _trigger_magnet_storm_chain(primary_target: Ball) -> void:
	_trigger_magnet_storm_crown_strike(primary_target)

func _trigger_star_map_meteor() -> void:
	var target := _find_nearest_enemy()
	if not is_instance_valid(target):
		return
	var meteor := Node2D.new()
	meteor.set_script(load(STAR_MAP_METEOR_SCRIPT_PATH))
	meteor.source_ball = self
	meteor.target_ball = target
	meteor.damage = star_map_core_meteor_damage
	meteor.splash_damage = star_map_core_meteor_damage * 0.5
	get_parent().add_child.call_deferred(meteor)
	_spawn_contact_effect_pulse(Color(1.0, 0.66, 0.30, 0.96), ball_radius * 1.9, 0.28)
	_flash_hit()
	queue_redraw()

func _spawn_sting() -> void:
	var sting = Area2D.new()
	sting.set_script(load("res://scripts/poison_sting.gd"))
	sting.position = global_position
	sting.source_ball = self
	sting.poison_damage = sting_poison_damage
	sting.poison_duration = sting_poison_duration
	sting.immediate_damage = sting_immediate_damage
	sting.radius = sting_radius
	get_parent().add_child.call_deferred(sting)

func _start_grab(victim: Ball) -> void:
	if victim.try_justice_block_from_point(global_position, maxf(1.0, drain_per_second * 0.35), self, linear_velocity.length()):
		grab_cooldown = maxf(grab_cooldown, grab_cooldown_max * 0.6)
		return
	if victim.grabbed_by_vampire != null and is_instance_valid(victim.grabbed_by_vampire) and victim.grabbed_by_vampire != self:
		victim._clear_vampire_grab_state()
	grabbed_victim = victim
	grab_timer = grab_duration
	victim._apply_vampire_grab_state(self)
	
func _stop_grab() -> void:
	if grabbed_victim:
		grabbed_victim._clear_vampire_grab_state()
		# Launch victim in a random direction
		var launch_dir = Vector2.RIGHT.rotated(randf() * TAU)
		grabbed_victim.apply_external_impulse(launch_dir * 600.0)
		grabbed_victim = null
	grab_cooldown = grab_cooldown_max

func _apply_vampire_grab_state(source: Ball) -> void:
	grabbed_by_vampire = source
	_cancel_melee_attacks_for_vampire_grab()

func _clear_vampire_grab_state() -> void:
	grabbed_by_vampire = null

func _is_attack_suppressed_by_vampire_grab() -> bool:
	if grabbed_by_vampire == null:
		return false
	if not is_instance_valid(grabbed_by_vampire) or grabbed_by_vampire.is_dead or grabbed_by_vampire.grabbed_victim != self:
		grabbed_by_vampire = null
		return false
	return true

func _cancel_melee_attacks_for_vampire_grab() -> void:
	_weapon_hit_timers.clear()
	if is_strength_type:
		_strength_axe_swing_timer = 0.0
		_strength_axe_target = null
		_strength_axe_hit_targets.clear()
	if is_justice_type:
		_justice_counter_timer = 0.0
		_justice_counter_damage = 0.0
		_justice_counter_fired = false
	if is_death_type:
		_death_state = DEATH_STATE_IDLE
		_death_state_timer = 0.0
		_death_target = null
		_death_slash_hit_targets.clear()
		_death_shadow_hit_targets.clear()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	time_since_last_damage += delta
	_tick_collision_event_cooldowns(delta)
		
	# Mutation Timers
	if _phase_shift_timer > 0.0:
		_phase_shift_timer -= delta
		if _phase_shift_timer <= 0.0:
			queue_redraw()
	if not _titan_slam_rings.is_empty():
		var ring_index := 0
		while ring_index < _titan_slam_rings.size():
			_titan_slam_rings[ring_index]["ttl"] = maxf(0.0, float(_titan_slam_rings[ring_index]["ttl"]) - delta)
			if _titan_slam_rings[ring_index]["ttl"] <= 0.0:
				_titan_slam_rings.remove_at(ring_index)
			else:
				ring_index += 1
		queue_redraw()
	if not _laser_prism_root_timers.is_empty():
		_tick_laser_prism_root_timers(delta)
	if _lionheart_rivet_cooldown_timer > 0.0:
		_lionheart_rivet_cooldown_timer -= delta
		
	if not _lionheart_rivet_rays.is_empty():
		var rivet_ray_index := 0
		while rivet_ray_index < _lionheart_rivet_rays.size():
			_lionheart_rivet_rays[rivet_ray_index]["ttl"] = maxf(0.0, float(_lionheart_rivet_rays[rivet_ray_index].get("ttl", 0.0)) - delta)
			if float(_lionheart_rivet_rays[rivet_ray_index].get("ttl", 0.0)) <= 0.0:
				_lionheart_rivet_rays.remove_at(rivet_ray_index)
			else:
				rivet_ray_index += 1
		queue_redraw()
	if runtime_contact_mods.has("magnet_storm_crown"):
		_update_magnet_storm_crown(delta)
	
	if runtime_contact_mods.has("tesla_coil"):
		_update_tesla_coil(delta)
	if not _magnet_storm_crown_bolts.is_empty():
		var crown_bolt_index := 0
		while crown_bolt_index < _magnet_storm_crown_bolts.size():
			_magnet_storm_crown_bolts[crown_bolt_index]["ttl"] = maxf(0.0, float(_magnet_storm_crown_bolts[crown_bolt_index].get("ttl", 0.0)) - delta)
			if float(_magnet_storm_crown_bolts[crown_bolt_index].get("ttl", 0.0)) <= 0.0:
				_magnet_storm_crown_bolts.remove_at(crown_bolt_index)
			else:
				crown_bolt_index += 1
		queue_redraw()
			
	if has_overcharge_shield and not _overcharge_shield_active:
		_overcharge_timer += delta
		if _overcharge_timer >= OVERCHARGE_COOLDOWN:
			_overcharge_shield_active = true
			_overcharge_timer = 0.0
			queue_redraw()
		
	# Gravity Vortex mutation: Pull enemies while moving
	if has_gravity_vortex and linear_velocity.length() > 200.0:
		_apply_gravity_vortex(delta)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0:
			slow_multiplier = 1.0
	if runtime_contact_mods.has("snail_pendulum") and not snail_pendulum_ready:
		snail_pendulum_idle_time += delta
		if snail_pendulum_idle_time >= snail_pendulum_charge_time:
			snail_pendulum_ready = true
			_spawn_contact_effect_pulse(Color(0.44, 0.46, 0.50, 0.92), ball_radius * 1.6, 0.34)
			queue_redraw()
	if silence_timer > 0.0:
		silence_timer = maxf(0.0, silence_timer - delta)
		queue_redraw()
	if _iron_chestnut_cooldown > 0.0:
		_iron_chestnut_cooldown = maxf(0.0, _iron_chestnut_cooldown - delta)
	if _mercury_caster_cooldown > 0.0:
		_mercury_caster_cooldown = maxf(0.0, _mercury_caster_cooldown - delta)
	if _burn_timer > 0.0:
		_update_burn(delta)
	if _glass_comet_tail_cooldown > 0.0:
		_glass_comet_tail_cooldown = maxf(0.0, _glass_comet_tail_cooldown - delta)
	if _pocket_bellows_cooldown > 0.0:
		_pocket_bellows_cooldown = maxf(0.0, _pocket_bellows_cooldown - delta)
	if _pocket_orbit_timer > 0.0:
		_pocket_orbit_timer -= delta
		if _pocket_orbit_timer <= 0.0:
			_pocket_orbit_count = 0
	if _beetle_bulwark_hit_timer > 0.0:
		_beetle_bulwark_hit_timer = maxf(0.0, _beetle_bulwark_hit_timer - delta)
		if _beetle_bulwark_hit_timer <= 0.0:
			beetle_bulwark_hit_count = 0
	if _beetle_bulwark_cooldown > 0.0:
		_beetle_bulwark_cooldown = maxf(0.0, _beetle_bulwark_cooldown - delta)
	if _cedar_sachet_cooldown > 0.0:
		_cedar_sachet_cooldown = maxf(0.0, _cedar_sachet_cooldown - delta)
	if _red_sap_ring_cooldown > 0.0:
		_red_sap_ring_cooldown = maxf(0.0, _red_sap_ring_cooldown - delta)
	if _buzzing_gyro_cooldown > 0.0:
		_buzzing_gyro_cooldown = maxf(0.0, _buzzing_gyro_cooldown - delta)
	if _bone_sparkplug_cooldown > 0.0:
		_bone_sparkplug_cooldown = maxf(0.0, _bone_sparkplug_cooldown - delta)
	if _bone_sparkplug_flash_timer > 0.0:
		_bone_sparkplug_flash_timer = maxf(0.0, _bone_sparkplug_flash_timer - delta)
		queue_redraw()
	if _hollow_pearl_cooldown > 0.0:
		_hollow_pearl_cooldown = maxf(0.0, _hollow_pearl_cooldown - delta)
	if _lucky_copper_bell_cooldown > 0.0:
		_lucky_copper_bell_cooldown = maxf(0.0, _lucky_copper_bell_cooldown - delta)
	if _star_map_core_cooldown > 0.0:
		_star_map_core_cooldown = maxf(0.0, _star_map_core_cooldown - delta)
	if _broken_moon_tail_cooldown > 0.0:
		_broken_moon_tail_cooldown = maxf(0.0, _broken_moon_tail_cooldown - delta)
	if _buzzing_cyclone_cooldown > 0.0:
		_buzzing_cyclone_cooldown = maxf(0.0, _buzzing_cyclone_cooldown - delta)
	if contact_damage_debuff_timer > 0.0:
		contact_damage_debuff_timer = maxf(0.0, contact_damage_debuff_timer - delta)
		if contact_damage_debuff_timer <= 0.0:
			contact_damage_debuff_amount = 0.0
	if vulnerability_timer > 0.0:
		vulnerability_timer = maxf(0.0, vulnerability_timer - delta)
		if vulnerability_timer <= 0.0:
			queue_redraw()
	if _leaden_heart_reflect_cooldown > 0.0:
		_leaden_heart_reflect_cooldown = maxf(0.0, _leaden_heart_reflect_cooldown - delta)
	if _spring_horseshoe_timer > 0.0:
		_spring_horseshoe_timer = maxf(0.0, _spring_horseshoe_timer - delta)
	
	# Amber Cocoon timer
	if runtime_contact_mods.has("amber_cocoon") and not is_dead:
		_amber_cocoon_spawn_timer -= delta
		if _amber_cocoon_spawn_timer <= 0.0:
			_amber_cocoon_spawn_timer = amber_cocoon_spawn_interval
			_trigger_amber_cocoon_spawn()
	
	if _amber_shield_cooldown_timer > 0.0:
		_amber_shield_cooldown_timer = maxf(0.0, _amber_shield_cooldown_timer - delta)
	if _magnet_button_cooldown > 0.0:
		_magnet_button_cooldown = maxf(0.0, _magnet_button_cooldown - delta)
	if not _vine_hook_bindings.is_empty():
		var vine_index := 0
		while vine_index < _vine_hook_bindings.size():
			_vine_hook_bindings[vine_index]["ttl"] = maxf(0.0, float(_vine_hook_bindings[vine_index].get("ttl", 0.0)) - delta)
			var raw_target = _vine_hook_bindings[vine_index].get("target")
			var ttl_expired := float(_vine_hook_bindings[vine_index].get("ttl", 0.0)) <= 0.0
			if ttl_expired or not is_instance_valid(raw_target):
				_vine_hook_bindings.remove_at(vine_index)
				continue
			var bound_target: Ball = raw_target as Ball
			if bound_target.is_dead:
				_vine_hook_bindings.remove_at(vine_index)
			else:
				vine_index += 1
		queue_redraw()
	if not _spark_patch_bolts.is_empty():
		var bolt_index := 0
		while bolt_index < _spark_patch_bolts.size():
			_spark_patch_bolts[bolt_index]["ttl"] = maxf(0.0, float(_spark_patch_bolts[bolt_index].get("ttl", 0.0)) - delta)
			if float(_spark_patch_bolts[bolt_index].get("ttl", 0.0)) <= 0.0:
				_spark_patch_bolts.remove_at(bolt_index)
			else:
				bolt_index += 1
		queue_redraw()
	if not _contact_effect_pulses.is_empty():
		var pulse_index := 0
		while pulse_index < _contact_effect_pulses.size():
			_contact_effect_pulses[pulse_index]["ttl"] = maxf(0.0, float(_contact_effect_pulses[pulse_index].get("ttl", 0.0)) - delta)
			if float(_contact_effect_pulses[pulse_index].get("ttl", 0.0)) <= 0.0:
				_contact_effect_pulses.remove_at(pulse_index)
			else:
				pulse_index += 1
		queue_redraw()

	# Spring Horseshoe proximity check
	if runtime_contact_mods.has("spring_horseshoe") and _spring_horseshoe_timer <= 0.0 and not is_dead:
		_check_spring_horseshoe_proximity()

	# Sunstone Clasp logic
	if runtime_contact_mods.has("sunstone_clasp") and not is_dead:
		_sunstone_clasp_active_timer += delta
		if _sunstone_clasp_active_timer >= 10.0 and not _sunstone_clasp_is_lit:
			_sunstone_clasp_is_lit = true
			_spawn_contact_effect_pulse(Color(1.0, 0.9, 0.4, 1.0), ball_radius * 1.8, 0.5)
			
		if _sunstone_clasp_is_lit:
			_sunstone_clasp_check_timer -= delta
			if _sunstone_clasp_check_timer <= 0.0:
				_sunstone_clasp_check_timer = 0.1 # 每秒检测 10 次即可，无需每帧检测
				var enemies = _get_living_enemy_balls()
				for enemy in enemies:
					var eid = enemy.get_instance_id()
					if not _sunstone_clasp_no_damage_timers.has(eid):
						_sunstone_clasp_no_damage_timers[eid] = 0.0
					
					# 累加无伤时间（因为检测频率降低，这里需要加上检测间隔）
					if enemy.time_since_last_damage > 0.1:
						_sunstone_clasp_no_damage_timers[eid] += 0.1
					else:
						_sunstone_clasp_no_damage_timers[eid] = 0.0
						
					if _sunstone_clasp_no_damage_timers[eid] >= sunstone_no_damage_threshold:
						_sunstone_clasp_no_damage_timers[eid] = 0.0
						_trigger_sunstone_beam(enemy)

	var is_force_frozen := _update_forced_freeze(delta)
	if is_force_frozen and not (is_hermit_type and _hermit_gaze_freeze_timer > 0.0):
		return

	if root_timer > 0.0:
		root_timer = maxf(0.0, root_timer - delta)
		linear_velocity = Vector2.ZERO
		queue_redraw()

	_update_gutted(delta)
	
	if is_chariot_type and root_timer <= 0.0:
		_dash_timer -= delta
		
		# Update collision cooldowns
		for b in _collision_cooldowns.keys():
			_collision_cooldowns[b] -= delta
			if _collision_cooldowns[b] <= 0:
				_collision_cooldowns.erase(b)
		
		if not is_dashing and _dash_prepare_timer <= 0 and _dash_timer <= 0:
			# Start seeking target
			var target = _find_nearest_enemy()
			if target:
				_dash_prepare_timer = dash_prepare_time
				# Visual tell: stop briefly
				linear_velocity *= 0.1
		
		if _dash_prepare_timer > 0:
			_dash_prepare_timer -= delta
			linear_velocity = Vector2.ZERO # Stationary during charge
			if _dash_prepare_timer <= 0:
				# GO!
				var target = _find_nearest_enemy()
				if target:
					var dir = (target.global_position - global_position).normalized()
					linear_velocity = dir * 2500.0 # Greatly increased speed from 1500
					is_dashing = true
					_dash_duration_timer = _dash_duration
					_dash_timer = dash_cooldown
		
		if is_dashing:
			_dash_duration_timer -= delta
			if has_chariot_fire_trail:
				_update_fire_trail(delta)
			if _dash_duration_timer <= 0:
				is_dashing = false
		elif not _dash_fire_trail.is_empty():
			_update_fire_trail(delta)
		
		queue_redraw() # To update cooldown bar

	var attack_suppressed_by_vampire_grab := _is_attack_suppressed_by_vampire_grab()
	if attack_suppressed_by_vampire_grab:
		_cancel_melee_attacks_for_vampire_grab()

	if is_death_type and not attack_suppressed_by_vampire_grab:
		_update_death_state(delta)
	if is_strength_type and not attack_suppressed_by_vampire_grab:
		_update_strength_axe(delta)
	if is_justice_type and not attack_suppressed_by_vampire_grab:
		_update_justice_state(delta)
	if is_hermit_type and _hermit_gaze_freeze_timer > 0.0:
		_update_hermit_gaze(delta)
	if forced_freeze_timer > 0.0:
		return
	
	# Maintain speed within [min_speed, max_speed] range
	# Skip for Chariot during preparation (it needs to stay still)
	if is_chariot_type and root_timer <= 0.0 and (_dash_prepare_timer > 0 or is_dashing):
		return

	var current_speed: float = linear_velocity.length()
	var effective_max_speed: float = max_speed
	var effective_min_speed: float = min_speed
	
	# Apply external multipliers (Non-stacking: take the strongest slow)
	var external_mult := 1.0
	for m in external_speed_modifiers.values():
		external_mult = minf(external_mult, m)
	
	if slow_timer > 0.0:
		effective_max_speed = maxf(70.0, max_speed * slow_multiplier * external_mult)
		effective_min_speed = minf(min_speed * slow_multiplier * external_mult, effective_max_speed)
	elif external_mult < 1.0:
		effective_max_speed = maxf(70.0, max_speed * external_mult)
		effective_min_speed = minf(min_speed * external_mult, effective_max_speed)
	if root_timer > 0.0:
		linear_velocity = Vector2.ZERO
	elif is_death_type and _death_state != DEATH_STATE_IDLE:
		_apply_death_state_movement(delta)
	elif is_justice_type and _justice_counter_timer > 0.0:
		_apply_justice_counter_movement(delta)
	# Speed enforcement moved to _integrate_forces
	
	if is_vampire_type:
		grab_cooldown = max(0.0, grab_cooldown - delta)
		if grabbed_victim:
			if not is_instance_valid(grabbed_victim) or grabbed_victim.is_dead:
				grabbed_victim = null
			else:
				grab_timer -= delta
				# Drain HP
				var drain = drain_per_second * delta
				if grabbed_victim.is_justice_type:
					drain = grabbed_victim.apply_justice_guard_damage(global_position, drain, self, 90.0, 0.55, 0.90, 0.0, false)
				grabbed_victim.take_damage(drain, self)
				if is_dead: # Self died from counter-damage or match reset
					return
				if not is_instance_valid(grabbed_victim) or grabbed_victim.is_dead:
					grabbed_victim = null
					return
				current_hp = min(max_hp, current_hp + drain)
				_update_hp_display()
				
				# Force victim to follow
				var to_victim := (grabbed_victim.global_position - global_position).normalized()
				if to_victim.length_squared() <= 0.001: to_victim = Vector2.RIGHT
				var target_pos = global_position + to_victim * (ball_radius * 2.1)
				var clamped_target_pos := grabbed_victim._clamp_point_to_arena(target_pos, grabbed_victim.ball_radius)
				grabbed_victim.global_position = grabbed_victim.global_position.lerp(clamped_target_pos, 0.3)
				grabbed_victim.linear_velocity = linear_velocity
				
				if grab_timer <= 0.0:
					_stop_grab()
		else:
			# Fallback grab check if signal missed
			for body in get_colliding_bodies():
				if body is Ball and not body.is_dead and body != self and grab_cooldown <= 0.0:
					_start_grab(body)
					break
					
	if poison_timer > 0.0:
		var tick_damage = (poison_remaining_damage / poison_timer) * delta
		take_damage(tick_damage, null, true)
		poison_remaining_damage -= tick_damage
		poison_timer -= delta
		if poison_timer <= 0:
			modulate = Color.WHITE
			poison_remaining_damage = 0.0

	if _hanged_thread_spawn_cooldown > 0.0:
		_hanged_thread_spawn_cooldown = maxf(0.0, _hanged_thread_spawn_cooldown - delta)

	if is_priestess_type:
		weapon_angle += sigil_spin_speed * TAU * delta
		_tick_sigil_hit_timers(delta)
		_check_priestess_hits()
		queue_redraw()

	if is_hermit_type:
		_update_hermit_gaze(delta)

	if is_sun_type:
		_apply_sun_aura(delta)
		queue_redraw()

	if is_empress_type:
		_update_empress_brood(delta)

	if is_hanged_man_type:
		_update_hanged_threads(delta)

	if is_moon_type:
		_update_moon_afterimages(delta)
	
	# Always redraw if we are laser type to handle coordinate shifts
	if is_laser_type:
		if laser_points.size() >= 2:
			queue_redraw()
		
		# Continuous collision detection for Magician's laser "weaving"
		# This handles cases where body_entered only fires once but the ball slides along the wall
		for body in get_colliding_bodies():
			if body is StaticBody2D:
				var contact_pos := global_position
				if laser_points.is_empty() or laser_points[-1].distance_to(contact_pos) > 42.0:
					laser_points.append(contact_pos)
					queue_redraw()
	
	if is_vampire_type and grabbed_victim:
		queue_redraw()

	if is_hermit_type:
		queue_redraw()

	if is_moon_type and not _moon_afterimage_positions.is_empty():
		queue_redraw()

	if gutted_stacks > 0:
		queue_redraw()

	if is_hanged_man_type and not _hanged_thread_segments.is_empty():
		queue_redraw()

	if is_empress_type and _count_empress_spawnlings() > 0:
		queue_redraw()

	if is_death_type:
		queue_redraw()
	if is_justice_type:
		queue_redraw()
	
	if _parry_flash_timer > 0.0:
		_parry_flash_timer -= delta
		queue_redraw()
	if has_weapon:
		weapon_angle += weapon_spin_speed * TAU * delta
		queue_redraw()
		_parry_cooldown = max(0.0, _parry_cooldown - delta)
		if not attack_suppressed_by_vampire_grab:
			_check_weapon_hits(delta)
	
	if is_laser_type and laser_points.size() >= 2:
		_check_laser_damage()
		
	if is_shotgun_type and not is_dead:
		_shotgun_timer -= delta
		if _shotgun_timer <= 0:
			_fire_shotgun()
			_shotgun_timer = shotgun_cooldown

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if is_dead:
		return
		
	if forced_freeze_timer > 0.0:
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		return
		
	var current_velocity := state.linear_velocity
	var current_speed := current_velocity.length()
	
	# 1. Boundary Clamping & Safety Recovery
	# We use state.transform to move the body safely during physics integration
	var current_pos := state.transform.origin
	var previous_pos := current_pos - current_velocity * state.step
	var arena_rect := _get_arena_inner_rect()
	var clamped_pos := _clamp_point_to_arena(current_pos, ball_radius)
	
	if current_pos.distance_squared_to(clamped_pos) > 0.1:
		if arena_rect.size.x > 0.0 and arena_rect.size.y > 0.0:
			var margin := maxf(ball_radius, 0.0)
			var min_x := arena_rect.position.x + margin
			var max_x := arena_rect.end.x - margin
			var min_y := arena_rect.position.y + margin
			var max_y := arena_rect.end.y - margin
			var remaining_time := maxf(state.step, 0.0)
			var sim_pos := previous_pos
			var sim_velocity := current_velocity
			var collision_iterations := 0
			var boundary_push := 0.05
			while remaining_time > 0.00001 and collision_iterations < 3:
				var hit_time := INF
				var wall_normal := Vector2.ZERO
				var synthetic_contact_pos := Vector2.ZERO
				if sim_velocity.x < -0.001:
					var t_left := (min_x - sim_pos.x) / sim_velocity.x
					if t_left >= 0.0 and t_left <= remaining_time and t_left < hit_time:
						hit_time = t_left
						wall_normal = Vector2.RIGHT
						synthetic_contact_pos = Vector2(min_x, sim_pos.y + sim_velocity.y * t_left)
				elif sim_velocity.x > 0.001:
					var t_right := (max_x - sim_pos.x) / sim_velocity.x
					if t_right >= 0.0 and t_right <= remaining_time and t_right < hit_time:
						hit_time = t_right
						wall_normal = Vector2.LEFT
						synthetic_contact_pos = Vector2(max_x, sim_pos.y + sim_velocity.y * t_right)
				if sim_velocity.y < -0.001:
					var t_top := (min_y - sim_pos.y) / sim_velocity.y
					if t_top >= 0.0 and t_top <= remaining_time and t_top < hit_time:
						hit_time = t_top
						wall_normal = Vector2.DOWN
						synthetic_contact_pos = Vector2(sim_pos.x + sim_velocity.x * t_top, min_y)
				elif sim_velocity.y > 0.001:
					var t_bottom := (max_y - sim_pos.y) / sim_velocity.y
					if t_bottom >= 0.0 and t_bottom <= remaining_time and t_bottom < hit_time:
						hit_time = t_bottom
						wall_normal = Vector2.UP
						synthetic_contact_pos = Vector2(sim_pos.x + sim_velocity.x * t_bottom, max_y)
				
				if wall_normal == Vector2.ZERO or not is_finite(hit_time):
					break
				
				synthetic_contact_pos = _clamp_point_to_arena(synthetic_contact_pos, 0.0)
				var boundary_body := _get_arena_boundary_for_normal(wall_normal)
				if boundary_body != null:
					_emit_collision_event(boundary_body, synthetic_contact_pos, true)
				
				sim_pos = synthetic_contact_pos + wall_normal * boundary_push
				sim_velocity = sim_velocity.bounce(wall_normal) * 0.96
				remaining_time = maxf(0.0, remaining_time - hit_time)
				collision_iterations += 1
			
			var resolved_pos := sim_pos + sim_velocity * remaining_time
			state.transform.origin = _clamp_point_to_arena(resolved_pos, ball_radius)
			state.linear_velocity = sim_velocity
			current_velocity = state.linear_velocity
			current_speed = current_velocity.length()
		else:
			state.transform.origin = clamped_pos

	# 2. Special Steering (Vampire Homing)
	if is_vampire_type and not is_dead and root_timer <= 0.0 and grabbed_victim == null:
		var target = _find_nearest_enemy()
		if target:
			var to_target = (target.global_position - state.transform.origin).normalized()
			var current_dir = state.linear_velocity.normalized()
			# Subtle homing: lerp velocity direction towards nearest enemy
			# Weight is 0.022 to keep it weak but noticeable over time
			var new_dir = current_dir.lerp(to_target, 0.022).normalized()
			state.linear_velocity = new_dir * current_speed
			current_velocity = state.linear_velocity

	# 3. Speed Control
	if is_chariot_type and root_timer <= 0.0 and (_dash_prepare_timer > 0 or is_dashing):
		return
	if root_timer > 0.0:
		state.linear_velocity = Vector2.ZERO
		return

	var effective_max_speed: float = max_speed
	var effective_min_speed: float = min_speed
	
	# Apply external multipliers (multiplicative)
	var external_mult := 1.0
	for m in external_speed_modifiers.values():
		external_mult *= m
		
	if slow_timer > 0.0:
		effective_max_speed = maxf(70.0, max_speed * slow_multiplier * external_mult)
		effective_min_speed = minf(min_speed * slow_multiplier * external_mult, effective_max_speed)
	elif external_mult < 1.0:
		effective_max_speed = maxf(70.0, max_speed * external_mult)
		effective_min_speed = minf(min_speed * external_mult, effective_max_speed)
	
	# Skip speed enforcement if we are in a special movement state (Death/Justice)
	# as they set their own velocities in _physics_process which is still acceptable 
	# but we should be careful. 
	var in_special_move := (is_death_type and _death_state != DEATH_STATE_IDLE) or \
						  (is_justice_type and _justice_counter_timer > 0.0)
	
	if not in_special_move:
		if current_speed > 0.1:
			var target_speed := clampf(current_speed, effective_min_speed, effective_max_speed)
			if abs(current_speed - target_speed) > 1.0:
				state.linear_velocity = current_velocity.normalized() * target_speed
		elif current_speed < 0.1 and not is_dead:
			# Kickstart stopped balls
			state.linear_velocity = Vector2.RIGHT.rotated(randf() * TAU) * effective_min_speed
			
	# 3. Robust Collision Detection
	# This captures collisions every frame, even if sliding, which body_entered might miss
	for i in range(state.get_contact_count()):
		var body = state.get_contact_collider_object(i)
		if body:
			var contact_pos := state.get_contact_collider_position(i)
			_emit_collision_event(body, contact_pos)

func _fire_shotgun() -> void:
	var target = _find_nearest_enemy()
	if target:
		var dir = (target.global_position - global_position).normalized()
		var pellet_total: int = max(1, shotgun_pellet_count)
		for i in range(pellet_total):
			var angle: float = 0.0
			if pellet_total > 1:
				angle = lerpf(-shotgun_spread, shotgun_spread, float(i) / float(pellet_total - 1))
			var bullet_dir = dir.rotated(angle)
			_spawn_bullet(bullet_dir)

func _spawn_bullet(dir: Vector2) -> void:
	var bullet = Area2D.new()
	bullet.set_script(load("res://scripts/bullet.gd"))
	bullet.position = global_position + dir * (ball_radius + 15.0)
	bullet.velocity = dir * 300.0 # Nerfed speed from 450
	bullet.damage = shotgun_bullet_damage
	bullet.source_ball = self
	if "can_split" in bullet:
		bullet.can_split = has_tower_collapse_salvo
	get_parent().add_child.call_deferred(bullet)

func _find_nearest_enemy() -> Ball:
	var nearest: Ball = null
	var nearest_dist: float = INF
	for other in get_tree().get_nodes_in_group("balls"):
		if other is Ball and is_hostile_to_ball(other) and not other.is_dead:
			var dist = global_position.distance_to(other.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				nearest = other
	return nearest

func _get_living_enemy_balls() -> Array[Ball]:
	var living: Array[Ball] = []
	for other_node in get_tree().get_nodes_in_group("balls"):
		if other_node is Ball:
			var other: Ball = other_node
			if is_hostile_to_ball(other) and not other.is_dead:
				living.append(other)
	return living

func _get_enemy_empress_spawnlings() -> Array[EmpressSpawnling]:
	var living: Array[EmpressSpawnling] = []
	for spawnling_node in get_tree().get_nodes_in_group("empress_spawnlings"):
		if not (spawnling_node is EmpressSpawnling):
			continue
		var spawnling: EmpressSpawnling = spawnling_node
		if spawnling.is_dead or not is_hostile_to_spawnling(spawnling):
			continue
		living.append(spawnling)
	return living

func _get_priestess_sigil_positions_global() -> Array[Vector2]:
	var points: Array[Vector2] = []
	var total: int = maxi(1, sigil_count)
	for i in range(total):
		var angle: float = weapon_angle + TAU * float(i) / float(total)
		points.append(global_position + Vector2(cos(angle), sin(angle)) * sigil_orbit)
	return points

func _tick_sigil_hit_timers(delta: float) -> void:
	var expired: Array = []
	for target in _sigil_hit_timers.keys():
		if not is_instance_valid(target):
			expired.append(target)
			continue
		_sigil_hit_timers[target] -= delta
		if _sigil_hit_timers[target] <= 0.0:
			expired.append(target)
	for target in expired:
		_sigil_hit_timers.erase(target)

func _check_priestess_hits() -> void:
	var sigil_positions := _get_priestess_sigil_positions_global()
	for other in _get_living_enemy_balls():
		if other in _sigil_hit_timers:
			continue
		for sigil_pos in sigil_positions:
			var dist: float = sigil_pos.distance_to(other.global_position)
			if dist > other.ball_radius + sigil_radius:
				continue
			_sigil_hit_timers[other] = sigil_hit_cooldown
			if other.try_justice_block_from_point(sigil_pos, sigil_damage, self, 120.0):
				break
			if not other.take_damage(sigil_damage, self):
				break
			var push_dir: Vector2 = (other.global_position - sigil_pos).normalized()
			if push_dir.length_squared() <= 0.001:
				push_dir = Vector2.RIGHT.rotated(randf() * TAU)
			other.apply_central_impulse(push_dir * 120.0)
			break
	for spawnling in _get_enemy_empress_spawnlings():
		if spawnling in _sigil_hit_timers:
			continue
		for sigil_pos in sigil_positions:
			var dist: float = sigil_pos.distance_to(spawnling.global_position)
			if dist > spawnling.ball_radius + sigil_radius:
				continue
			_sigil_hit_timers[spawnling] = sigil_hit_cooldown
			spawnling.take_damage(sigil_damage, self)
			break

func _update_strength_axe(delta: float) -> void:
	if _is_attack_suppressed_by_vampire_grab():
		return
	var hp_ratio = clampf(current_hp / max_hp, 0.0, 1.0)
	var berserk_factor = 1.0 - hp_ratio
	
	var current_cooldown = lerpf(strength_axe_cooldown_min, strength_axe_cooldown_max, berserk_factor)
	var current_range = lerpf(strength_axe_range_min, strength_axe_range_max, berserk_factor)
	
	_strength_axe_cooldown_timer = maxf(0.0, _strength_axe_cooldown_timer - delta)
	
	if _strength_axe_swing_timer > 0.0:
		_strength_axe_swing_timer = maxf(0.0, _strength_axe_swing_timer - delta)
		# Swing animation: rotate axe rapidly
		var swing_progress = 1.0 - (_strength_axe_swing_timer / 0.15)
		_strength_axe_angle = lerp_angle(_strength_axe_angle, _strength_axe_angle + PI * 0.8, swing_progress)
		_check_axe_hits()
		queue_redraw()
		return

	# Idle state: rotate axe slowly or point towards movement
	if linear_velocity.length_squared() > 100.0:
		_strength_axe_angle = lerp_angle(_strength_axe_angle, linear_velocity.angle(), delta * 5.0)
	
	if _strength_axe_cooldown_timer <= 0.0:
		var target = _find_nearest_enemy()
		if target:
			var dist = global_position.distance_to(target.global_position)
			if dist <= current_range + target.ball_radius:
				# ATTACK!
				_strength_axe_target = target
				_strength_axe_angle = (target.global_position - global_position).angle() - PI * 0.4 # Start a bit back
				_strength_axe_swing_timer = 0.15
				_strength_axe_cooldown_timer = current_cooldown
				_strength_axe_hit_targets.clear()
				
				# Dash forward
				var dash_dir = (target.global_position - global_position).normalized()
				apply_central_impulse(dash_dir * strength_axe_dash_force)
				
				queue_redraw()

func _check_axe_hits() -> void:
	var hp_ratio = clampf(current_hp / max_hp, 0.0, 1.0)
	var berserk_factor = 1.0 - hp_ratio
	# Nerfed damage curve: use pow(4) so it only spikes at very low HP
	var damage_factor = pow(berserk_factor, 4.0)
	var current_damage = lerpf(strength_axe_damage_min, strength_axe_damage_max, damage_factor)
	var current_range = lerpf(strength_axe_range_min, strength_axe_range_max, berserk_factor)
	
	for other in _get_living_enemy_balls():
		if other in _strength_axe_hit_targets:
			continue
		var to_other = other.global_position - global_position
		var dist = to_other.length()
		if dist > current_range + other.ball_radius:
			continue
			
		# Check angle
		var angle_to_other = to_other.angle()
		var angle_diff = abs(wrapf(angle_to_other - _strength_axe_angle, -PI, PI))
		if angle_diff < PI * 0.4: # Wide sweep
			_strength_axe_hit_targets[other] = true
			if other.try_justice_block_from_point(global_position, current_damage, self, 400.0):
				continue
			other.take_damage(current_damage, self)
			other.apply_central_impulse(to_other.normalized() * 300.0)
			
			if has_berserker_blood:
				_trigger_titan_slam(other.global_position)
			_do_hitstop()

func _trigger_titan_slam(pos: Vector2) -> void:
	_flash_hit()
	var slam_radius := 180.0
	var slam_damage := 12.0
	_titan_slam_rings.append({
		"pos": pos,
		"ttl": 0.24,
		"duration": 0.24,
		"radius": slam_radius
	})
	for other in _get_living_enemy_balls():
		var dist = pos.distance_to(other.global_position)
		if dist < slam_radius:
			var ratio = 1.0 - (dist / slam_radius)
			var final_damage: float = slam_damage * (0.45 + ratio * 0.55)
			if not other.take_damage(final_damage, self):
				continue
			var push_dir = (other.global_position - pos).normalized()
			if push_dir.length_squared() <= 0.001:
				push_dir = Vector2.RIGHT.rotated(randf() * TAU)
			other.apply_central_impulse(push_dir * (360.0 + 1180.0 * ratio))
	queue_redraw()

func _update_hermit_gaze(delta: float) -> void:
	_hermit_gaze_retrigger_timer = maxf(0.0, _hermit_gaze_retrigger_timer - delta)
	if _hermit_gaze_freeze_timer > 0.0:
		_update_hermit_execution(delta)
		return
	var rotation_speed := TAU / maxf(0.1, hermit_gaze_rotation_period)
	_hermit_gaze_angle = wrapf(_hermit_gaze_angle + rotation_speed * delta, -PI, PI)
	if _hermit_gaze_retrigger_timer > 0.0:
		return
	var target := _find_hermit_gaze_target()
	if is_instance_valid(target):
		_start_hermit_execution(target)

func _find_hermit_gaze_target() -> Node2D:
	var best_target: Node2D = null
	var best_distance: float = INF
	for target in _get_hermit_gaze_candidates():
		var to_target: Vector2 = target.global_position - global_position
		var target_distance: float = to_target.length()
		if target_distance < best_distance:
			best_distance = target_distance
			best_target = target
	return best_target

func _get_hermit_gaze_candidates() -> Array[Node2D]:
	var candidates: Array[Node2D] = []
	# 检查敌方球体
	for other in _get_living_enemy_balls():
		if _is_target_inside_hermit_gaze(other, other.ball_radius):
			candidates.append(other)
	# 检查女皇的小球
	for spawnling in _get_enemy_empress_spawnlings():
		if _is_target_inside_hermit_gaze(spawnling, spawnling.ball_radius):
			candidates.append(spawnling)
	return candidates

func _is_target_inside_hermit_gaze(target: Node2D, radius: float = 0.0) -> bool:
	if not _is_hermit_target_valid(target):
		return false
	var to_target: Vector2 = target.global_position - global_position
	var distance: float = to_target.length()
	if distance > hermit_gaze_range + radius:
		return false
	if distance <= maxf(radius, 0.001):
		return true
	# 由于球体旋转已锁定且 _hermit_gaze_angle 现在被视为世界空间角度
	var angle_diff: float = absf(wrapf(to_target.angle() - _hermit_gaze_angle, -PI, PI))
	var angle_margin: float = asin(clampf(radius / distance, 0.0, 1.0))
	return angle_diff <= hermit_gaze_arc * 0.5 + angle_margin

func _start_hermit_execution(target: Node2D) -> void:
	_hermit_captured_targets.clear()
	_hermit_target = null
	_hermit_gaze_freeze_timer = hermit_gaze_freeze_duration
	_hermit_gaze_tick_timer = hermit_gaze_tick_interval
	var release_dir := (target.global_position - global_position).normalized()
	if release_dir.length_squared() <= 0.001:
		release_dir = Vector2.RIGHT.rotated(_hermit_gaze_angle)
	# 使用世界坐标系下的角度
	_hermit_gaze_angle = release_dir.angle()
	
	# 尝试捕捉目标
	if not _try_capture_hermit_target(target, hermit_gaze_freeze_duration):
		_hermit_gaze_freeze_timer = 0.0
		_hermit_gaze_retrigger_timer = hermit_gaze_retrigger_delay * 0.5
		return
		
	# 捕捉成功后，隐者自身才进入冻结状态（处决姿态）
	apply_forced_freeze(hermit_gaze_freeze_duration)
	_capture_additional_hermit_targets()
	queue_redraw()

func _update_hermit_execution(delta: float) -> void:
	_hermit_gaze_freeze_timer = maxf(0.0, _hermit_gaze_freeze_timer - delta)
	_capture_additional_hermit_targets()
	_prune_hermit_captured_targets()
	if _hermit_captured_targets.is_empty():
		_end_hermit_execution(true)
		return
	_hermit_gaze_tick_timer = maxf(0.0, _hermit_gaze_tick_timer - delta)
	if _hermit_gaze_tick_timer <= 0.0:
		_hermit_gaze_tick_timer = hermit_gaze_tick_interval
		_hermit_apply_execution_tick()
	if _hermit_gaze_freeze_timer <= 0.0:
		_end_hermit_execution(false)
	queue_redraw()

func _hermit_apply_execution_tick() -> void:
	_prune_hermit_captured_targets()
	for target in _hermit_captured_targets.duplicate():
		if not _is_hermit_target_valid(target):
			continue
		_hermit_apply_single_target_tick(target)

func _try_capture_hermit_target(target: Node2D, freeze_duration: float) -> bool:
	if not _is_hermit_target_valid(target):
		return false
	if _hermit_captured_targets.has(target):
		return true # Already captured
	if target is Ball:
		var ball_target: Ball = target
		if ball_target.try_justice_block_from_point(global_position, hermit_gaze_tick_damage, self, 0.0):
			return false
	
	# Only capture if freeze was successful (handles CC immunity)
	if _hermit_apply_single_target_freeze(target, freeze_duration):
		_hermit_captured_targets.append(target)
		if not _is_hermit_target_valid(_hermit_target):
			_hermit_target = target
		return true
	return false

func _capture_additional_hermit_targets() -> void:
	for target in _get_hermit_gaze_candidates():
		_try_capture_hermit_target(target, _hermit_gaze_freeze_timer)

func _hermit_apply_single_target_tick(target) -> void:
	if not _is_hermit_target_valid(target):
		return
		
	# New requirement: Damage only applies if target is within the gaze
	if not _is_target_inside_hermit_gaze(target, _get_hermit_target_radius(target)):
		return
		
	if target is Ball:
		var ball_target: Ball = target
		var tick_damage: float = hermit_gaze_tick_damage
		if ball_target.is_justice_type:
			var damage_ratio: float = maxf(0.45, ball_target.get_justice_damage_multiplier(global_position, ball_radius * 0.18))
			tick_damage = ball_target.apply_justice_guard_damage(global_position, tick_damage, self, 0.0, damage_ratio, 0.30, 0.0, false)
		elif ball_target.try_justice_block_from_point(global_position, tick_damage, self, 0.0):
			return
		if tick_damage <= 0.001:
			return
		ball_target.take_damage(tick_damage, self)
		return
	if target is EmpressSpawnling:
		var spawnling_target: EmpressSpawnling = target
		spawnling_target.take_damage(hermit_gaze_tick_damage, self)

func _hermit_apply_single_target_freeze(target, freeze_duration: float) -> bool:
	if freeze_duration <= 0.0 or not _is_hermit_target_valid(target):
		return false
	var release_dir: Vector2 = (target.global_position - global_position).normalized()
	if release_dir.length_squared() <= 0.001:
		# 使用当前凝视的世界坐标方向
		release_dir = Vector2.RIGHT.rotated(_hermit_gaze_angle)
	var release_impulse: Vector2 = release_dir * hermit_gaze_release_impulse
	if target is Ball:
		var ball_target: Ball = target
		return ball_target.apply_forced_freeze(freeze_duration, release_impulse)
	if target is EmpressSpawnling:
		var spawnling_target: EmpressSpawnling = target
		return spawnling_target.apply_forced_freeze(freeze_duration, release_impulse)
	return false

func _is_hermit_target_available(target) -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion()

func _is_hermit_target_valid(target) -> bool:
	if not _is_hermit_target_available(target):
		return false
	# 显式排除战场障碍物和墙壁
	if target is StaticBody2D:
		return false
	if target is Ball:
		return not target.is_dead
	if target is EmpressSpawnling:
		return not target.is_dead
	return false

func _prune_hermit_captured_targets() -> void:
	var valid_targets: Array = []
	for target in _hermit_captured_targets:
		if _is_hermit_target_valid(target):
			# If the target is no longer in the gaze, we release them from the captured list
			# This ensures damage stops and allows the Hermit to release early if the beam is empty
			if _is_target_inside_hermit_gaze(target, _get_hermit_target_radius(target)):
				valid_targets.append(target)
			else:
				# Optionally: explicitly release the target's freeze
				if target.has_method("apply_forced_freeze"):
					target.apply_forced_freeze(0.0)
	_hermit_captured_targets = valid_targets
	_hermit_target = _hermit_captured_targets[0] if not _hermit_captured_targets.is_empty() else null

func _get_hermit_target_radius(target) -> float:
	if target is Ball:
		return target.ball_radius
	if target is EmpressSpawnling:
		return target.ball_radius
	return ball_radius * 0.8

func _end_hermit_execution(early_release: bool) -> void:
	if early_release:
		forced_freeze_timer = 0.0
		forced_freeze_release_impulse = Vector2.ZERO
	_hermit_gaze_freeze_timer = 0.0
	_hermit_gaze_tick_timer = 0.0
	_hermit_gaze_retrigger_timer = hermit_gaze_retrigger_delay
	_hermit_captured_targets.clear()
	_hermit_target = null
	queue_redraw()

func _apply_sun_aura(delta: float) -> void:
	if has_sun_gravity_collapse:
		_sun_gravity_pulse_timer -= delta
		if _sun_gravity_pulse_timer <= 0:
			_sun_gravity_pulse_timer = 2.5
			_trigger_sun_gravity_pulse()

	for other in _get_living_enemy_balls():
		var distance: float = global_position.distance_to(other.global_position)
		if distance > sun_aura_radius:
			if _sun_target_center_timers.has(other):
				_sun_target_center_timers[other] = maxf(0.0, _sun_target_center_timers[other] - delta)
			continue
		
		var strength: float = 1.0 - (distance / sun_aura_radius)
		var center_bonus: float = 0.35 + strength * strength * 2.15
		var damage: float = sun_aura_damage_per_second * center_bonus * sun_core_multiplier * delta
		
		# Corona Burst logic
		if has_sun_gravity_collapse and distance < ball_radius + 45.0:
			if not _sun_target_center_timers.has(other):
				_sun_target_center_timers[other] = 0.0
			_sun_target_center_timers[other] += delta
			if _sun_target_center_timers[other] >= 1.5:
				_trigger_corona_burst(other, delta)
				_sun_target_center_timers[other] = -2.0 # Internal cooldown for burst
		
		if other.is_justice_type:
			var damage_ratio: float = other.get_justice_damage_multiplier(global_position, sun_aura_radius * 0.22)
			damage = other.apply_justice_guard_damage(global_position, damage, self, 0.0, damage_ratio, 0.42, 0.0, false)
		other.take_damage(damage, self)
		
		if distance > 0.1:
			var pull_dir: Vector2 = (global_position - other.global_position).normalized()
			var pull_force = 220.0 * strength
			if has_sun_gravity_collapse:
				pull_force *= 2.0 # Stronger constant pull if mutated
			other.apply_central_force(pull_dir * pull_force)
			var drag: float = 1.0 - clampf((0.14 + strength * 0.22) * delta * 4.0, 0.0, 0.4)
			other.linear_velocity *= drag

func _trigger_sun_gravity_pulse() -> void:
	_flash_hit()
	for other in _get_living_enemy_balls():
		var dist = global_position.distance_to(other.global_position)
		if dist < sun_aura_radius * 1.6:
			var dir = (global_position - other.global_position).normalized()
			var strength = 1.0 - (dist / (sun_aura_radius * 1.6))
			other.apply_central_impulse(dir * 1100.0 * strength)

func _trigger_corona_burst(target: Ball, delta: float) -> void:
	target.take_damage(35.0, self) # Huge burst damage
	_flash_hit()
	queue_redraw()
	for spawnling in _get_enemy_empress_spawnlings():
		var distance: float = global_position.distance_to(spawnling.global_position)
		var radius_with_body: float = sun_aura_radius + spawnling.ball_radius
		if distance > radius_with_body:
			continue
		var strength: float = 1.0 - (distance / radius_with_body)
		var damage: float = sun_aura_damage_per_second * (0.55 + strength * 1.1) * sun_core_multiplier * delta
		spawnling.take_damage(damage, self)

func _update_gutted(delta: float) -> void:
	if gutted_stacks <= 0 or gutted_timer <= 0.0 or is_dead:
		if gutted_timer <= 0.0:
			gutted_stacks = 0
			gutted_base_bleed_per_second = 0.0
			gutted_speed_bleed_per_second = 0.0
		return
	gutted_timer = maxf(0.0, gutted_timer - delta)
	var speed_ratio: float = 0.0
	if max_speed > 0.0:
		speed_ratio = clampf(linear_velocity.length() / max_speed, 0.0, 1.8)
	var bleed_damage: float = float(gutted_stacks) * (gutted_base_bleed_per_second + gutted_speed_bleed_per_second * speed_ratio) * delta
	if bleed_damage > 0.0:
		_take_silent_damage(bleed_damage)
	if gutted_timer <= 0.0:
		gutted_stacks = 0
		gutted_base_bleed_per_second = 0.0
		gutted_speed_bleed_per_second = 0.0

func _update_justice_state(delta: float) -> void:
	_justice_counter_cooldown = maxf(0.0, _justice_counter_cooldown - delta)
	_justice_block_flash_timer = maxf(0.0, _justice_block_flash_timer - delta)
	if _justice_counter_timer <= 0.0:
		_justice_guard_energy = maxf(0.0, _justice_guard_energy - justice_guard_energy_decay * delta)
	var target_angle: float = _get_justice_guard_target_angle()
	_justice_shield_angle = lerp_angle(_justice_shield_angle, target_angle, minf(1.0, justice_shield_turn_speed * delta))
	if _justice_counter_timer <= 0.0:
		_justice_counter_swing_angle = _justice_shield_angle
		return
	if not _justice_counter_fired:
		_fire_justice_counter_wave()
		_justice_counter_fired = true
	_justice_counter_timer = maxf(0.0, _justice_counter_timer - delta)
	var progress: float = 1.0
	if justice_counter_duration > 0.0:
		progress = 1.0 - (_justice_counter_timer / justice_counter_duration)
	_justice_counter_swing_angle = lerp_angle(_justice_counter_start_angle, _justice_counter_end_angle, progress)

func _apply_justice_counter_movement(delta: float) -> void:
	var slash_dir: Vector2 = Vector2(cos(_justice_counter_swing_angle), sin(_justice_counter_swing_angle))
	var desired_speed: float = clampf(linear_velocity.length(), maxf(120.0, min_speed * 0.68), maxf(220.0, max_speed * 0.78))
	var desired_velocity: Vector2 = slash_dir * desired_speed
	linear_velocity = linear_velocity.move_toward(desired_velocity, max_speed * 12.0 * delta)

func _get_justice_guard_target_angle() -> float:
	var best_angle: float = _justice_shield_angle
	var best_score: float = -INF
	for projectile_node in get_tree().get_nodes_in_group("projectiles"):
		if not is_instance_valid(projectile_node):
			continue
		var projectile_position: Vector2 = projectile_node.global_position
		var to_self: Vector2 = global_position - projectile_position
		var to_projectile: Vector2 = projectile_position - global_position
		var distance: float = to_self.length()
		if distance > justice_counter_range * 1.7 or distance <= 0.001:
			continue
		var raw_velocity = projectile_node.get("velocity")
		if raw_velocity == null:
			raw_velocity = projectile_node.get("linear_velocity")
		if raw_velocity == null:
			var p_dir = projectile_node.get("direction")
			var p_spd = projectile_node.get("speed")
			if p_dir is Vector2 and (p_spd is float or p_spd is int):
				raw_velocity = p_dir * p_spd
		
		if raw_velocity == null or not raw_velocity is Vector2:
			continue
			
		var projectile_velocity: Vector2 = raw_velocity
		if projectile_velocity.length_squared() <= 0.001:
			continue
		var incoming: float = projectile_velocity.normalized().dot(to_self.normalized())
		if incoming < 0.2:
			continue
		# Face the projectile's current position, not the inbound vector,
		# otherwise Justice can flip around and expose its back to shots.
		var score: float = 1180.0 - distance + projectile_velocity.length() * 0.22 + incoming * 220.0
		if score > best_score:
			best_score = score
			best_angle = to_projectile.angle()
	for other in _get_living_enemy_balls():
		var to_other: Vector2 = other.global_position - global_position
		var distance: float = to_other.length()
		if distance <= 0.001:
			continue
		var score: float = 480.0 - distance
		if other.is_chariot_type and other.is_dashing:
			score += 260.0
		if other.is_death_type and other._death_state != DEATH_STATE_IDLE:
			score += 180.0
		score += minf(other.linear_velocity.length(), 900.0) * 0.08
		if score > best_score:
			best_score = score
			best_angle = to_other.angle()
	if best_score <= -INF and linear_velocity.length_squared() > 0.001:
		return linear_velocity.angle()
	return best_angle

func try_justice_block_from_point(source_point: Vector2, amount: float, source_ball: Ball = null, impact_force: float = 0.0) -> bool:
	return apply_justice_guard_damage(source_point, amount, source_ball, impact_force, 0.0, 1.35, 1.0, true) <= 0.001

func _justice_is_source_in_guard_arc(source_point: Vector2) -> bool:
	if not is_justice_type or is_dead:
		return false
	var to_source: Vector2 = source_point - global_position
	if to_source.length_squared() <= 0.001:
		return false
	var source_angle: float = to_source.angle()
	return abs(wrapf(source_angle - _justice_shield_angle, -PI, PI)) <= justice_shield_arc * 0.5

func get_justice_damage_multiplier(source_point: Vector2, contact_radius: float = 0.0) -> float:
	if not _justice_is_source_in_guard_arc(source_point):
		return 1.0
	var guard_dir: Vector2 = Vector2(cos(_justice_shield_angle), sin(_justice_shield_angle))
	var shield_center: Vector2 = global_position + guard_dir * justice_shield_radius
	var shield_contact_radius: float = maxf(ball_radius * 0.72, contact_radius + ball_radius * 0.22)
	if shield_center.distance_to(source_point) <= shield_contact_radius:
		return 0.35
	return 0.58

func apply_justice_guard_damage(source_point: Vector2, incoming_damage: float, source_ball: Ball = null, impact_force: float = 0.0, damage_ratio: float = 0.0, energy_scale: float = 1.0, rebound_scale: float = 1.0, full_charge_on_heavy: bool = true) -> float:
	if not is_justice_type or is_dead or incoming_damage <= 0.0:
		return incoming_damage
	if not _justice_is_source_in_guard_arc(source_point):
		return incoming_damage
	var final_damage_ratio: float = clampf(damage_ratio, 0.0, 1.0)
	if final_damage_ratio >= 0.999:
		return incoming_damage
	var source_angle: float = (source_point - global_position).angle()
	_justice_block_flash_timer = maxf(_justice_block_flash_timer, 0.10)
	_justice_block_flash_pos = global_position + Vector2(cos(source_angle), sin(source_angle)) * justice_shield_radius
	var mitigated_damage: float = incoming_damage * (1.0 - final_damage_ratio)
	var heavy_block: bool = incoming_damage >= justice_heavy_block_threshold or impact_force >= 520.0
	var guard_gain: float = mitigated_damage * maxf(0.15, energy_scale) + impact_force / 220.0 * maxf(0.10, energy_scale)
	if full_charge_on_heavy and heavy_block:
		_justice_guard_energy = justice_guard_energy_needed
	else:
		_justice_guard_energy = minf(justice_guard_energy_needed, _justice_guard_energy + guard_gain)
	if is_instance_valid(source_ball) and rebound_scale > 0.0:
		var rebound_dir: Vector2 = (source_ball.global_position - global_position).normalized()
		if rebound_dir.length_squared() > 0.001:
			var rebound_force: float = maxf(justice_shield_pushback * rebound_scale, impact_force * 0.55 * rebound_scale)
			source_ball.apply_central_impulse(rebound_dir * rebound_force)
	_start_justice_counter(maxf(mitigated_damage, incoming_damage * 0.75) * maxf(0.35, energy_scale), source_angle)
	queue_redraw()
	return incoming_damage * final_damage_ratio

func _start_justice_counter(blocked_amount: float, source_angle: float) -> void:
	if _is_attack_suppressed_by_vampire_grab():
		return
	if _justice_counter_cooldown > 0.0:
		return
	if _justice_guard_energy < justice_guard_energy_needed:
		return
	_justice_counter_cooldown = justice_counter_cooldown_max
	_justice_counter_timer = justice_counter_duration
	_justice_counter_damage = justice_counter_base_damage + blocked_amount * justice_retribution_scale + _justice_guard_energy * 0.45
	_justice_counter_start_angle = source_angle - justice_shield_arc * 0.56
	_justice_counter_end_angle = source_angle + justice_shield_arc * 0.52
	_justice_counter_swing_angle = source_angle
	_justice_guard_energy = 0.0
	_justice_counter_fired = false

func _fire_justice_counter_wave() -> void:
	if _is_attack_suppressed_by_vampire_grab():
		return
	if not is_instance_valid(get_parent()):
		return
		
	if has_360_justice_counter:
		# Omni-directional wave
		for i in range(12):
			var ang = float(i) / 12.0 * TAU
			_spawn_justice_wave_at_angle(ang)
	else:
		_spawn_justice_wave_at_angle(_justice_counter_swing_angle)

func _spawn_justice_wave_at_angle(angle: float) -> void:
	var wave := Area2D.new()
	wave.set_script(load(JUSTICE_WAVE_SCRIPT_PATH))
	if wave == null:
		return
	var direction: Vector2 = Vector2(cos(angle), sin(angle))
	wave.global_position = global_position + direction * (justice_shield_radius + ball_radius * 0.2)
	wave.velocity = direction * 1380.0
	wave.damage = _justice_counter_damage
	wave.knockback = justice_counter_knockback
	wave.max_distance = -1.0
	wave.wave_radius = 22.0
	wave.source_ball = self
	get_parent().add_child.call_deferred(wave)

func apply_bleed(stacks: int) -> void:
	apply_speed_bleed(stacks)

func apply_speed_bleed(stacks: int, duration: float = STANDARD_GUTTED_DURATION, max_stacks: int = STANDARD_GUTTED_MAX_STACKS) -> void:
	apply_gutted(stacks, duration, STANDARD_GUTTED_BASE_BLEED_PER_SECOND, STANDARD_GUTTED_SPEED_BLEED_PER_SECOND, max_stacks)

func apply_gutted(stacks: int, duration: float, base_bleed: float, speed_bleed: float, max_stacks: int) -> void:
	if is_dead or stacks <= 0:
		return
	gutted_stacks = mini(gutted_stacks + stacks, maxi(1, max_stacks))
	gutted_timer = maxf(gutted_timer, duration)
	gutted_base_bleed_per_second = maxf(gutted_base_bleed_per_second, base_bleed)
	gutted_speed_bleed_per_second = maxf(gutted_speed_bleed_per_second, speed_bleed)
	queue_redraw()

func _update_death_state(delta: float) -> void:
	if _is_attack_suppressed_by_vampire_grab():
		return
	match _death_state:
		DEATH_STATE_IDLE:
			_update_death_idle(delta)
		DEATH_STATE_WINDUP:
			_update_death_windup(delta)
		DEATH_STATE_SLASH:
			_update_death_slash(delta)
		DEATH_STATE_RECOVER:
			_update_death_recover(delta)

func _get_death_state_speed_factor() -> float:
	match _death_state:
		DEATH_STATE_WINDUP:
			return 0.46
		DEATH_STATE_SLASH:
			return 0.62
		DEATH_STATE_RECOVER:
			return 0.78
		_:
			return 1.0

func _apply_death_state_movement(delta: float) -> void:
	var speed_factor: float = _get_death_state_speed_factor()
	var current_speed: float = linear_velocity.length()
	var min_death_speed: float = maxf(110.0, min_speed * speed_factor)
	var max_death_speed: float = maxf(min_death_speed, max_speed * speed_factor)
	if current_speed <= 0.1:
		var fallback_angle: float = _death_attack_angle
		if _death_state == DEATH_STATE_IDLE:
			fallback_angle = _death_scythe_angle
		linear_velocity = Vector2(cos(fallback_angle), sin(fallback_angle)) * min_death_speed
		return
	var desired_speed: float = clampf(current_speed, min_death_speed, max_death_speed)
	var desired_velocity: Vector2 = linear_velocity.normalized() * desired_speed
	linear_velocity = linear_velocity.move_toward(desired_velocity, max_speed * 10.0 * delta)

func _update_death_idle(delta: float) -> void:
	var drift_angle: float = _death_scythe_angle
	if linear_velocity.length_squared() > 0.001:
		drift_angle = linear_velocity.angle()
	_death_scythe_angle = lerp_angle(_death_scythe_angle, drift_angle, delta * 4.0)
	_death_target = _find_death_target()
	if not _is_death_target_alive(_death_target):
		return
	_death_attack_angle = (_death_target.global_position - global_position).angle()
	_death_state = DEATH_STATE_WINDUP
	_death_state_timer = death_windup_time
	_death_slash_hit_targets.clear()
	_death_shadow_hit_targets.clear()

func _update_death_windup(delta: float) -> void:
	if _is_death_target_alive(_death_target):
		_death_attack_angle = (_death_target.global_position - global_position).angle()
	_death_state_timer = maxf(0.0, _death_state_timer - delta)
	_death_scythe_angle = lerp_angle(_death_scythe_angle, _death_attack_angle + PI * 0.92, delta * 12.0)
	if _death_state_timer > 0.0:
		return
	_death_state = DEATH_STATE_SLASH
	_death_state_timer = death_slash_duration
	_death_slash_hit_targets.clear()
	_death_shadow_hit_targets.clear()

func _update_death_slash(delta: float) -> void:
	_death_state_timer = maxf(0.0, _death_state_timer - delta)
	var previous_angle: float = _death_scythe_angle
	var progress: float = 1.0
	if death_slash_duration > 0.0:
		progress = 1.0 - (_death_state_timer / death_slash_duration)
	var start_angle: float = _death_attack_angle + PI * 0.92
	var end_angle: float = _death_attack_angle - PI * 0.34
	_death_scythe_angle = lerp_angle(start_angle, end_angle, progress)
	_check_death_slash_hits(previous_angle, _death_scythe_angle)
	
	# Shadow Slash mutation: second hit following the main scythe
	if has_death_shadow_slash:
		var shadow_progress = clampf(progress - 0.15, 0.0, 1.0)
		if shadow_progress > 0.0:
			var shadow_angle = lerp_angle(start_angle, end_angle, shadow_progress)
			var shadow_prev = lerp_angle(start_angle, end_angle, clampf(progress - 0.15 - 0.02, 0.0, 1.0))
			_check_death_slash_hits(shadow_prev, shadow_angle, true) # Third param for half damage?
	if _death_state_timer > 0.0:
		return
	_death_state = DEATH_STATE_RECOVER
	_death_state_timer = death_recover_time

func _update_death_recover(delta: float) -> void:
	_death_state_timer = maxf(0.0, _death_state_timer - delta)
	_death_scythe_angle = lerp_angle(_death_scythe_angle, _death_attack_angle - PI * 0.10, delta * 8.0)
	if _death_state_timer > 0.0:
		return
	_death_state = DEATH_STATE_IDLE
	_death_target = null

func _is_death_target_alive(target) -> bool:
	if not is_instance_valid(target):
		return false
	if target is Ball:
		return not target.is_dead
	if target is EmpressSpawnling:
		return not target.is_dead
	return false

func _find_death_target() -> Node2D:
	var nearest: Node2D = null
	var nearest_dist: float = death_detection_radius
	for other in _get_living_enemy_balls():
		var distance: float = global_position.distance_to(other.global_position)
		if distance > death_detection_radius:
			continue
		if distance < nearest_dist:
			nearest_dist = distance
			nearest = other
	for spawnling in _get_enemy_empress_spawnlings():
		var distance: float = global_position.distance_to(spawnling.global_position)
		if distance > death_detection_radius:
			continue
		if distance < nearest_dist:
			nearest_dist = distance
			nearest = spawnling
	return nearest

func _get_death_scythe_scale() -> float:
	return maxf(0.08, death_scythe_length / DEATH_SCYTHE_REFERENCE_LENGTH)

func _get_death_scythe_origin_local(angle: float = _death_scythe_angle) -> Vector2:
	return Vector2(cos(angle), sin(angle)) * death_scythe_orbit

func _get_death_scythe_rotation(angle: float = _death_scythe_angle) -> float:
	return angle + DEATH_SCYTHE_TEXTURE_ROTATION_OFFSET

func _get_death_scythe_local_point(point: Vector2, angle: float = _death_scythe_angle) -> Vector2:
	var scale_value: float = _get_death_scythe_scale()
	return _get_death_scythe_origin_local(angle) + point.rotated(_get_death_scythe_rotation(angle)) * scale_value

func _get_death_blade_polygon_global(angle: float = _death_scythe_angle) -> PackedVector2Array:
	var polygon: PackedVector2Array = PackedVector2Array()
	for point in _death_scythe_blade_polygon_points:
		polygon.append(global_position + _get_death_scythe_local_point(point, angle))
	return polygon

func _get_death_handle_polygon_global(angle: float = _death_scythe_angle) -> PackedVector2Array:
	var polygon: PackedVector2Array = PackedVector2Array()
	for point in _death_scythe_handle_polygon_points:
		polygon.append(global_position + _get_death_scythe_local_point(point, angle))
	return polygon

func _circle_intersects_polygon(center: Vector2, radius: float, polygon: PackedVector2Array) -> bool:
	if polygon.size() < 3:
		return false
	if Geometry2D.is_point_in_polygon(center, polygon):
		return true
	for point in polygon:
		if point.distance_to(center) <= radius:
			return true
	for i in range(polygon.size()):
		var seg_start: Vector2 = polygon[i]
		var seg_end: Vector2 = polygon[(i + 1) % polygon.size()]
		if _dist_to_segment(center, seg_start, seg_end) <= radius:
			return true
	return false

func _circle_intersects_death_slash_band(center: Vector2, radius: float, sample_angle: float) -> bool:
	var local_center: Vector2 = center - global_position
	var distance: float = local_center.length()
	if distance <= 0.001:
		return true
	var inner_sample: Vector2 = _get_death_scythe_local_point(Vector2(-300.0, -506.0), sample_angle)
	var mid_sample: Vector2 = _get_death_scythe_local_point(Vector2(-520.0, -260.0), sample_angle)
	var tip_sample: Vector2 = _get_death_scythe_local_point(DEATH_SCYTHE_BLADE_TIP_POINT, sample_angle)
	var inner_radius: float = minf(inner_sample.length(), mid_sample.length()) - death_scythe_blade_radius * 1.25
	var outer_radius: float = maxf(tip_sample.length(), mid_sample.length()) + death_scythe_blade_radius * 1.7
	if distance < maxf(ball_radius * 0.35, inner_radius - radius):
		return false
	if distance > outer_radius + radius:
		return false
	var sweep_center_angle: float = mid_sample.angle()
	var angle_padding: float = 0.34
	angle_padding += asin(clampf((radius + death_scythe_blade_radius * 1.05) / maxf(distance, 1.0), 0.0, 1.0))
	return abs(wrapf(local_center.angle() - sweep_center_angle, -PI, PI)) <= angle_padding

func _circle_intersects_death_slash_sweep(center: Vector2, radius: float, previous_angle: float, current_angle: float) -> bool:
	var local_center: Vector2 = center - global_position
	var distance: float = local_center.length()
	if distance <= 0.001:
		return true
	var inner_radius: float = maxf(ball_radius * 0.15, death_scythe_orbit + death_scythe_length * 0.10 - death_scythe_blade_radius * 2.2)
	var outer_radius: float = death_scythe_orbit + death_scythe_length * 1.22 + death_scythe_blade_radius * 2.6
	if distance < inner_radius - radius:
		return false
	if distance > outer_radius + radius:
		return false
	var target_angle: float = local_center.angle()
	var angle_padding: float = 0.58
	angle_padding += asin(clampf((radius + death_scythe_blade_radius * 1.35) / maxf(distance, 1.0), 0.0, 1.0))
	var raw_sweep: float = wrapf(current_angle - previous_angle, -PI, PI)
	var sample_count: int = maxi(2, int(ceil(abs(raw_sweep) / 0.10)))
	for i in range(sample_count + 1):
		var t: float = float(i) / float(sample_count)
		var sample_angle: float = lerp_angle(previous_angle, current_angle, t)
		if abs(wrapf(target_angle - sample_angle, -PI, PI)) <= angle_padding:
			return true
	return false

func _circle_intersects_death_handle_sweep(center: Vector2, radius: float, previous_angle: float, current_angle: float) -> bool:
	var raw_sweep: float = wrapf(current_angle - previous_angle, -PI, PI)
	var sample_count: int = maxi(2, int(ceil(abs(raw_sweep) / 0.10)))
	for i in range(sample_count + 1):
		var t: float = float(i) / float(sample_count)
		var sample_angle: float = lerp_angle(previous_angle, current_angle, t)
		var handle_start: Vector2 = global_position + _get_death_scythe_local_point(Vector2(-214.0, -420.0), sample_angle)
		var handle_end: Vector2 = global_position + _get_death_scythe_local_point(Vector2(252.0, 468.0), sample_angle)
		if _dist_to_segment(center, handle_start, handle_end) <= radius + death_scythe_blade_radius * 0.72:
			return true
	return false

func _check_death_slash_hits(previous_angle: float, current_angle: float, is_shadow: bool = false) -> void:
	var raw_sweep: float = wrapf(current_angle - previous_angle, -PI, PI)
	var sweep_angle: float = abs(raw_sweep)
	var sample_count: int = maxi(1, int(ceil(sweep_angle / 0.12)))
	var blade_polygons: Array = []
	var handle_polygons: Array = []
	var sample_angles: Array[float] = []
	for i in range(sample_count + 1):
		var t: float = float(i) / float(sample_count)
		var sample_angle: float = lerp_angle(previous_angle, current_angle, t)
		sample_angles.append(sample_angle)
		blade_polygons.append(_get_death_blade_polygon_global(sample_angle))
		handle_polygons.append(_get_death_handle_polygon_global(sample_angle))
	for other in _get_living_enemy_balls():
		if not is_shadow and other in _death_slash_hit_targets:
			continue
		if is_shadow and other in _death_shadow_hit_targets:
			continue
		var hit_ball: bool = false
		for i in range(blade_polygons.size()):
			var blade_polygon: PackedVector2Array = blade_polygons[i]
			var handle_polygon: PackedVector2Array = handle_polygons[i]
			var sample_angle: float = sample_angles[i]
			if _circle_intersects_polygon(other.global_position, other.ball_radius, blade_polygon) or _circle_intersects_polygon(other.global_position, other.ball_radius, handle_polygon) or _circle_intersects_death_slash_band(other.global_position, other.ball_radius, sample_angle):
				hit_ball = true
				break
		if not hit_ball and _circle_intersects_death_slash_sweep(other.global_position, other.ball_radius, previous_angle, current_angle):
			hit_ball = true
		if not hit_ball and _circle_intersects_death_handle_sweep(other.global_position, other.ball_radius, previous_angle, current_angle):
			hit_ball = true
		if not hit_ball:
			continue
		
		if is_shadow:
			_death_shadow_hit_targets[other] = true
		else:
			_death_slash_hit_targets[other] = true
			
		var slash_contact_point: Vector2 = global_position + _get_death_scythe_local_point(DEATH_SCYTHE_BLADE_TIP_POINT, current_angle)
		var final_damage: float = death_slash_damage * (0.6 if is_shadow else 1.0)
		var knockback_scale: float = 1.0
		if other.is_justice_type:
			final_damage = other.apply_justice_guard_damage(slash_contact_point, death_slash_damage, self, death_slash_knockback, 0.22, 1.85, 0.45, true)
			knockback_scale = 0.42 if final_damage < death_slash_damage else 1.0
		if not other.take_damage(final_damage, self):
			continue
		other.apply_gutted(1, death_gutted_duration, death_gutted_base_bleed_per_second, death_gutted_speed_bleed_per_second, death_gutted_max_stacks)
		var push_dir: Vector2 = (other.global_position - global_position).normalized()
		if push_dir.length_squared() <= 0.001:
			push_dir = Vector2.RIGHT.rotated(randf() * TAU)
		other.apply_central_impulse(push_dir * death_slash_knockback * knockback_scale)
		_do_hitstop()
	for spawnling in _get_enemy_empress_spawnlings():
		if spawnling in _death_slash_hit_targets:
			continue
		var hit_spawnling: bool = false
		for i in range(blade_polygons.size()):
			var blade_polygon: PackedVector2Array = blade_polygons[i]
			var handle_polygon: PackedVector2Array = handle_polygons[i]
			var sample_angle: float = sample_angles[i]
			if _circle_intersects_polygon(spawnling.global_position, spawnling.ball_radius, blade_polygon) or _circle_intersects_polygon(spawnling.global_position, spawnling.ball_radius, handle_polygon) or _circle_intersects_death_slash_band(spawnling.global_position, spawnling.ball_radius, sample_angle):
				hit_spawnling = true
				break
		if not hit_spawnling and _circle_intersects_death_slash_sweep(spawnling.global_position, spawnling.ball_radius, previous_angle, current_angle):
			hit_spawnling = true
		if not hit_spawnling and _circle_intersects_death_handle_sweep(spawnling.global_position, spawnling.ball_radius, previous_angle, current_angle):
			hit_spawnling = true
		if not hit_spawnling:
			continue
		_death_slash_hit_targets[spawnling] = true
		spawnling.take_damage(death_slash_damage, self)
		_do_hitstop()

func _update_empress_brood(delta: float) -> void:
	_empress_spawn_timer = maxf(0.0, _empress_spawn_timer - delta)
	if _count_empress_spawnlings() >= empress_spawn_max_count:
		return
	if _empress_spawn_timer > 0.0:
		return
	if not is_instance_valid(_find_nearest_enemy()):
		return
	_spawn_empress_spawnling()
	_empress_spawn_timer = empress_spawn_cooldown_max

func _spawn_empress_spawnling() -> void:
	if not is_instance_valid(get_parent()):
		return
	var spawnling: EmpressSpawnling = EmpressSpawnling.new()
	var launch_dir: Vector2 = Vector2.RIGHT.rotated(randf() * TAU)
	spawnling.global_position = global_position + launch_dir * (ball_radius + empress_spawnling_radius + 8.0)
	spawnling.source_ball = self
	spawnling.target_ball = _find_nearest_enemy()
	spawnling.max_hp = empress_spawnling_hp
	spawnling.current_hp = empress_spawnling_hp
	spawnling.move_speed = empress_spawnling_speed
	spawnling.ball_radius = empress_spawnling_radius
	spawnling.impact_damage = empress_spawnling_impact_damage
	spawnling.attach_damage_per_second = empress_attach_damage_per_second
	spawnling.attach_duration = empress_attach_duration
	get_parent().add_child.call_deferred(spawnling)

func _count_empress_spawnlings() -> int:
	var count: int = 0
	for spawnling_node in get_tree().get_nodes_in_group("empress_spawnlings"):
		if not (spawnling_node is EmpressSpawnling):
			continue
		var spawnling: EmpressSpawnling = spawnling_node
		if spawnling.is_dead or spawnling.source_ball != self:
			continue
		count += 1
	return count

func _clear_empress_spawnlings() -> void:
	for spawnling_node in get_tree().get_nodes_in_group("empress_spawnlings"):
		if not (spawnling_node is EmpressSpawnling):
			continue
		var spawnling: EmpressSpawnling = spawnling_node
		if spawnling.source_ball == self:
			spawnling.queue_free()

func _spawn_hanged_thread(anchor_pos: Vector2) -> void:
	_hanged_thread_spawn_cooldown = hanged_thread_spawn_cooldown_max
	var segment := {
		"a": anchor_pos
	}
	_hanged_thread_segments.append(segment)
	while _hanged_thread_segments.size() > hanged_thread_max_count:
		_hanged_thread_segments.remove_at(0)
	queue_redraw()

func _update_hanged_threads(delta: float) -> void:
	_tick_hanged_thread_hit_timers(delta)
	_check_hanged_thread_hits(delta)

func _tick_hanged_thread_hit_timers(delta: float) -> void:
	var expired: Array[Ball] = []
	for target in _hanged_thread_hit_timers.keys():
		if not is_instance_valid(target):
			expired.append(target)
			continue
		_hanged_thread_hit_timers[target] -= delta
		if _hanged_thread_hit_timers[target] <= 0.0:
			expired.append(target)
	for target in expired:
		_hanged_thread_hit_timers.erase(target)

func _check_hanged_thread_hits(delta: float) -> void:
	if _hanged_thread_segments.is_empty():
		return
	var current_segments := _hanged_thread_segments.duplicate()
	for other in _get_living_enemy_balls():
		var touched_count: int = 0
		var first_hit_result = null
		for seg in current_segments:
			var ball_attach: Vector2 = _get_hanged_thread_ball_attach_point(seg["a"])
			var result: Array = _dist_to_segment_with_closest(other.global_position, seg["a"], ball_attach)
			var dist: float = result[0]
			if dist > other.ball_radius + hanged_thread_radius:
				continue
			touched_count += 1
			if first_hit_result == null:
				first_hit_result = result
		
		if touched_count == 0:
			continue
			
		if not (other in _hanged_thread_hit_timers):
			_hanged_thread_hit_timers[other] = hanged_thread_target_cooldown
			var damage: float = hanged_thread_damage
			if has_hanged_fate_noose and touched_count >= 2:
				damage *= 2.5 # Heavy damage for fate noose
				other.apply_root(0.8) # 0.8s root
				
			if other.is_justice_type:
				var damage_ratio: float = other.get_justice_damage_multiplier(first_hit_result[1], hanged_thread_radius)
				damage = other.apply_justice_guard_damage(first_hit_result[1], damage, self, 0.0, damage_ratio, 0.55, 0.0, false)
			
			if other.take_damage(damage, self):
				if _hanged_thread_segments.is_empty():
					return
			
		# drag effect removed as per user request (push force to 0)
		# var drag: float = 1.0 - clampf(hanged_thread_slow * delta * 4.0, 0.0, 0.4)
		# if has_hanged_fate_noose and touched_count >= 2:
		# 	drag = 0.8 # Stronger drag if multiple threads hit
		# other.linear_velocity *= drag

func _update_moon_afterimages(delta: float) -> void:
	_tick_moon_afterimage_timers(delta)
	_tick_moon_afterimage_hit_timers(delta)
	if not _moon_afterimage_anchor_initialized:
		_moon_afterimage_anchor_initialized = true
		_moon_afterimage_anchor = global_position
	var speed: float = linear_velocity.length()
	if root_timer > 0.0 or speed < moon_afterimage_min_speed:
		_moon_afterimage_anchor = global_position
		_check_moon_afterimage_hits()
		return
	var offset: Vector2 = global_position - _moon_afterimage_anchor
	var distance: float = offset.length()
	if distance >= moon_afterimage_spacing:
		var dir: Vector2 = offset / distance
		while distance >= moon_afterimage_spacing:
			_moon_afterimage_anchor += dir * moon_afterimage_spacing
			_spawn_moon_afterimage(_moon_afterimage_anchor)
			offset = global_position - _moon_afterimage_anchor
			distance = offset.length()
	_check_moon_afterimage_hits()

func _spawn_moon_afterimage(pos: Vector2) -> void:
	_moon_afterimage_positions.append(pos)
	_moon_afterimage_ttls.append(moon_afterimage_duration)
	while _moon_afterimage_positions.size() > moon_afterimage_max_count:
		_moon_afterimage_positions.remove_at(0)
		_moon_afterimage_ttls.remove_at(0)

func _tick_moon_afterimage_timers(delta: float) -> void:
	for i in range(_moon_afterimage_ttls.size() - 1, -1, -1):
		_moon_afterimage_ttls[i] = maxf(0.0, _moon_afterimage_ttls[i] - delta)
		if _moon_afterimage_ttls[i] <= 0.0:
			_moon_afterimage_positions.remove_at(i)
			_moon_afterimage_ttls.remove_at(i)

func _tick_moon_afterimage_hit_timers(delta: float) -> void:
	var expired: Array = []
	for target in _moon_afterimage_hit_timers.keys():
		if not is_instance_valid(target):
			expired.append(target)
			continue
		_moon_afterimage_hit_timers[target] -= delta
		if _moon_afterimage_hit_timers[target] <= 0.0:
			expired.append(target)
	for target in expired:
		_moon_afterimage_hit_timers.erase(target)

func _check_moon_afterimage_hits() -> void:
	if _moon_afterimage_positions.is_empty():
		return
	var current_positions := _moon_afterimage_positions.duplicate()
	for other in _get_living_enemy_balls():
		if other in _moon_afterimage_hit_timers:
			continue
		
		var overlap_indices: Array[int] = []
		var current_radius = moon_afterimage_radius * (2.2 if has_moon_lunar_eclipse else 1.0)
		
		for i in range(current_positions.size() - 1, -1, -1):
			var afterimage_pos: Vector2 = current_positions[i]
			var distance: float = afterimage_pos.distance_to(other.global_position)
			if distance > other.ball_radius + current_radius:
				continue
			overlap_indices.append(i)
			if not has_moon_lunar_eclipse:
				break
				
		if overlap_indices.is_empty():
			continue
			
		_moon_afterimage_hit_timers[other] = moon_afterimage_target_cooldown
		var damage: float = moon_afterimage_damage
		var root_dur: float = moon_afterimage_root_duration
		
		if has_moon_lunar_eclipse:
			# Stacking damage and root: every extra overlap adds 75% power
			var mult = 1.0 + (overlap_indices.size() - 1) * 0.75
			damage *= mult
			root_dur *= mult
			
		if other.is_justice_type:
			var first_hit_pos = current_positions[overlap_indices[0]]
			var damage_ratio: float = other.get_justice_damage_multiplier(first_hit_pos, current_radius)
			damage = other.apply_justice_guard_damage(first_hit_pos, damage, self, 0.0, damage_ratio, 0.72, 0.0, false)
		
		other.take_damage(damage, self)
		if _moon_afterimage_positions.is_empty():
			return
		other.apply_root(root_dur)
		
		# Consume used afterimages
		for idx in overlap_indices:
			if idx < _moon_afterimage_positions.size():
				_moon_afterimage_positions.remove_at(idx)
				_moon_afterimage_ttls.remove_at(idx)
		queue_redraw()
		break # One enemy hit per frame to be safe

	# Spawnlings
	if _moon_afterimage_positions.is_empty(): return
	current_positions = _moon_afterimage_positions.duplicate()
	for spawnling in _get_enemy_empress_spawnlings():
		if spawnling in _moon_afterimage_hit_timers:
			continue
		var current_radius = moon_afterimage_radius * (2.2 if has_moon_lunar_eclipse else 1.0)
		for i in range(current_positions.size() - 1, -1, -1):
			var afterimage_pos: Vector2 = current_positions[i]
			var distance: float = afterimage_pos.distance_to(spawnling.global_position)
			if distance > spawnling.ball_radius + current_radius:
				continue
			_moon_afterimage_hit_timers[spawnling] = moon_afterimage_target_cooldown
			spawnling.take_damage(moon_afterimage_damage, self)
			if _moon_afterimage_positions.is_empty():
				return
			if i < _moon_afterimage_positions.size():
				_moon_afterimage_positions.remove_at(i)
				_moon_afterimage_ttls.remove_at(i)
			queue_redraw()
			break

func _check_laser_damage() -> void:
	if laser_points.size() < 2:
		return
	var current_points := laser_points.duplicate()
	var other_balls = get_tree().get_nodes_in_group("balls")
	for other in other_balls:
		if not (other is Ball) or not is_hostile_to_ball(other) or other.is_dead:
			continue
		
		# Check each laser segment
		for i in range(current_points.size() - 1):
			var p1: Vector2 = current_points[i]
			var p2: Vector2 = current_points[i + 1]
			var lane_points: Array[Array] = [[p1, p2]]
			var prism_multiplier: float = 1.0
			var hit_radius_bonus: float = 0.0
			var impact_force: float = 60.0
			if has_magician_prism_lattice:
				var segment: Vector2 = p2 - p1
				if segment.length_squared() > 0.001:
					var normal: Vector2 = Vector2(-segment.y, segment.x).normalized()
					var prism_offset: float = 22.0
					lane_points.append([p1 + normal * prism_offset, p2 + normal * prism_offset])
					lane_points.append([p1 - normal * prism_offset, p2 - normal * prism_offset])
				prism_multiplier = 1.8
				hit_radius_bonus = 16.0
				impact_force = 180.0
			for lane in lane_points:
				var result: Array = _dist_to_segment_with_closest(other.global_position, lane[0], lane[1])
				var dist: float = result[0]
				var closest_point: Vector2 = result[1]
				if dist < other.ball_radius + hit_radius_bonus:
					var damage_amount: float = laser_damage * prism_multiplier
					if other.try_justice_block_from_point(closest_point, damage_amount, self, impact_force):
						break
					if not other.take_damage(damage_amount, self):
						break
					if laser_points.is_empty():
						return
					var push_dir = (other.global_position - closest_point).normalized()
					if push_dir.length_squared() <= 0.001:
						push_dir = Vector2.RIGHT.rotated(randf() * TAU)
					# push force removed as per user request
					# other.apply_central_impulse(push_dir * (12.0 if not has_magician_prism_lattice else 45.0))
					if has_magician_prism_lattice and not _laser_prism_root_timers.has(other):
						other.apply_root(laser_prism_root_duration)
						_laser_prism_root_timers[other] = laser_prism_root_cooldown
					break
			if has_magician_prism_lattice and _laser_prism_root_timers.has(other):
				break
	for spawnling in _get_enemy_empress_spawnlings():
		if laser_points.is_empty(): return
		for i in range(current_points.size() - 1):
			var p1: Vector2 = current_points[i]
			var p2: Vector2 = current_points[i + 1]
			var result: Array = _dist_to_segment_with_closest(spawnling.global_position, p1, p2)
			var dist: float = result[0]
			var prism_bonus: float = 16.0 if has_magician_prism_lattice else 0.0
			if dist < spawnling.ball_radius + prism_bonus:
				spawnling.take_damage(laser_damage * (16.0 if not has_magician_prism_lattice else 30.0), self)
				if laser_points.is_empty():
					return
				break

func _dist_to_segment_with_closest(p: Vector2, a: Vector2, b: Vector2) -> Array:
	var ab = b - a
	var ap = p - a
	var t = ap.dot(ab) / ab.length_squared()
	t = clamp(t, 0, 1)
	var closest_point = a + ab * t
	return [p.distance_to(closest_point), closest_point]

func _tick_laser_prism_root_timers(delta: float) -> void:
	var expired: Array = []
	for target in _laser_prism_root_timers.keys():
		if not is_instance_valid(target):
			expired.append(target)
			continue
		_laser_prism_root_timers[target] = float(_laser_prism_root_timers[target]) - delta
		if float(_laser_prism_root_timers[target]) <= 0.0:
			expired.append(target)
	for target in expired:
		_laser_prism_root_timers.erase(target)

func _resolve_env_contact_point(body: Node, hinted_pos: Vector2 = Vector2.ZERO) -> Vector2:
	if hinted_pos != Vector2.ZERO:
		var anchored_hint := _get_surface_anchor_point_from_position(body, hinted_pos)
		if anchored_hint != Vector2.ZERO:
			return anchored_hint
	return _get_surface_anchor_point(body)

func _get_surface_anchor_point(body: Node) -> Vector2:
	return _get_surface_anchor_point_from_position(body, global_position)

func _get_surface_anchor_point_from_position(body: Node, from_position: Vector2) -> Vector2:
	if body is StaticBody2D:
		var static_body: StaticBody2D = body
		var best_point := Vector2.ZERO
		var best_distance_sq := INF
		for child in static_body.get_children():
			if not (child is CollisionShape2D):
				continue
			var collision_shape: CollisionShape2D = child
			if collision_shape.disabled or collision_shape.shape == null:
				continue
			var candidate := _get_collision_shape_surface_point(static_body, collision_shape, from_position)
			var candidate_distance_sq := candidate.distance_squared_to(from_position)
			if candidate_distance_sq < best_distance_sq:
				best_distance_sq = candidate_distance_sq
				best_point = candidate
		if best_distance_sq < INF:
			return best_point
	var arena_rect := _get_arena_inner_rect()
	if arena_rect.size.x > 0.0 and arena_rect.size.y > 0.0:
		return _get_rect_boundary_closest_point(arena_rect, global_position)
	if body != null and body.has_method("get_closest_point"):
		return body.call("get_closest_point", global_position)
	var wall_dir: Vector2 = Vector2.ZERO
	if linear_velocity.length_squared() > 0.001:
		wall_dir = -linear_velocity.normalized()
	return global_position + wall_dir * (ball_radius + 8.0)

func _get_collision_shape_surface_point(body: StaticBody2D, collision_shape: CollisionShape2D, from_position: Vector2) -> Vector2:
	var shape_transform: Transform2D = body.global_transform * collision_shape.transform
	var local_point: Vector2 = shape_transform.affine_inverse() * from_position
	if collision_shape.shape is RectangleShape2D:
		var rect_shape: RectangleShape2D = collision_shape.shape
		var half_size := rect_shape.size * 0.5
		return shape_transform * _get_rect_boundary_local_point(local_point, half_size)
	if collision_shape.shape is CircleShape2D:
		var circle_shape: CircleShape2D = collision_shape.shape
		var dir := from_position - shape_transform.origin
		if dir.length_squared() <= 0.001:
			dir = Vector2.RIGHT
		return shape_transform.origin + dir.normalized() * circle_shape.radius
	return shape_transform.origin

func _get_rect_boundary_local_point(local_point: Vector2, half_size: Vector2) -> Vector2:
	var clamped := Vector2(
		clampf(local_point.x, -half_size.x, half_size.x),
		clampf(local_point.y, -half_size.y, half_size.y)
	)
	var inside := absf(local_point.x) <= half_size.x and absf(local_point.y) <= half_size.y
	if not inside:
		return clamped
	var dist_x := half_size.x - absf(local_point.x)
	var dist_y := half_size.y - absf(local_point.y)
	if dist_x < dist_y:
		clamped.x = half_size.x if local_point.x >= 0.0 else -half_size.x
	else:
		clamped.y = half_size.y if local_point.y >= 0.0 else -half_size.y
	return clamped

func _get_rect_boundary_closest_point(rect: Rect2, point: Vector2) -> Vector2:
	var candidates := [
		Vector2(rect.position.x, clampf(point.y, rect.position.y, rect.end.y)),
		Vector2(rect.end.x, clampf(point.y, rect.position.y, rect.end.y)),
		Vector2(clampf(point.x, rect.position.x, rect.end.x), rect.position.y),
		Vector2(clampf(point.x, rect.position.x, rect.end.x), rect.end.y),
	]
	var best_point: Vector2 = candidates[0]
	var best_distance_sq := best_point.distance_squared_to(point)
	for i in range(1, candidates.size()):
		var candidate: Vector2 = candidates[i]
		var candidate_distance_sq := candidate.distance_squared_to(point)
		if candidate_distance_sq < best_distance_sq:
			best_distance_sq = candidate_distance_sq
			best_point = candidate
	return best_point

func _get_hanged_thread_ball_attach_point(anchor_pos: Vector2) -> Vector2:
	var dir := global_position - anchor_pos
	if dir.length_squared() <= 0.001:
		return global_position
	return global_position - dir.normalized() * ball_radius

func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	return _dist_to_segment_with_closest(p, a, b)[0]

func _get_arena_center() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		return cam.global_position
	return Vector2.ZERO

func _get_arena_boundary_for_normal(normal: Vector2) -> StaticBody2D:
	if normal.length_squared() <= 0.001:
		return null
	var arena_center := _get_arena_center()
	for boundary_node in get_tree().get_nodes_in_group("arena_boundary"):
		if not (boundary_node is StaticBody2D):
			continue
		var boundary: StaticBody2D = boundary_node
		for child in boundary.get_children():
			if not (child is CollisionShape2D):
				continue
			var collision_shape: CollisionShape2D = child
			if not (collision_shape.shape is RectangleShape2D):
				continue
			var rect_shape: RectangleShape2D = collision_shape.shape
			var half_size := rect_shape.size * 0.5
			var shape_center := boundary.global_position + collision_shape.position.rotated(boundary.global_rotation)
			var candidate_normal := Vector2.ZERO
			if rect_shape.size.x >= rect_shape.size.y:
				candidate_normal = Vector2.DOWN if shape_center.y <= arena_center.y else Vector2.UP
			else:
				candidate_normal = Vector2.RIGHT if shape_center.x <= arena_center.x else Vector2.LEFT
			if candidate_normal.dot(normal) >= 0.99:
				return boundary
	return null

func _get_arena_inner_rect() -> Rect2:
	var arena_center := _get_arena_center()
	var left := -INF
	var right := INF
	var top := -INF
	var bottom := INF
	for boundary_node in get_tree().get_nodes_in_group("arena_boundary"):
		if not (boundary_node is StaticBody2D):
			continue
		var boundary: StaticBody2D = boundary_node
		for child in boundary.get_children():
			if not (child is CollisionShape2D):
				continue
			var collision_shape: CollisionShape2D = child
			if not (collision_shape.shape is RectangleShape2D):
				continue
			var rect_shape: RectangleShape2D = collision_shape.shape
			var half_size := rect_shape.size * 0.5
			var shape_center := boundary.global_position + collision_shape.position.rotated(boundary.global_rotation)
			if rect_shape.size.x >= rect_shape.size.y:
				if shape_center.y <= arena_center.y:
					top = maxf(top, shape_center.y + half_size.y)
				else:
					bottom = minf(bottom, shape_center.y - half_size.y)
			else:
				if shape_center.x <= arena_center.x:
					left = maxf(left, shape_center.x + half_size.x)
				else:
					right = minf(right, shape_center.x - half_size.x)
	if not is_finite(left) or not is_finite(right) or not is_finite(top) or not is_finite(bottom):
		return Rect2()
	if right <= left or bottom <= top:
		return Rect2()
	return Rect2(Vector2(left, top), Vector2(right - left, bottom - top))

func _clamp_point_to_arena(point: Vector2, radius: float) -> Vector2:
	var arena_rect := _get_arena_inner_rect()
	if arena_rect.size.x <= 0.0 or arena_rect.size.y <= 0.0:
		return point
	var margin := maxf(radius, 0.0)
	var min_x := arena_rect.position.x + margin
	var max_x := arena_rect.end.x - margin
	var min_y := arena_rect.position.y + margin
	var max_y := arena_rect.end.y - margin
	if max_x < min_x:
		var center_x: float = (arena_rect.position.x + arena_rect.end.x) * 0.5
		min_x = center_x
		max_x = center_x
	if max_y < min_y:
		var center_y: float = (arena_rect.position.y + arena_rect.end.y) * 0.5
		min_y = center_y
		max_y = center_y
	return Vector2(
		clampf(point.x, min_x, max_x),
		clampf(point.y, min_y, max_y)
	)

func _update_magnet_storm_crown(delta: float) -> void:
	_magnet_storm_crown_timer = maxf(0.0, _magnet_storm_crown_timer - delta)
	if _magnet_storm_crown_timer > 0.0:
		return
		
	# Find enemies in range
	var enemies := _get_living_enemy_balls()
	var in_range_enemies: Array[Ball] = []
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) <= magnet_storm_crown_radius:
			in_range_enemies.append(enemy)
			
	if in_range_enemies.is_empty():
		return
		
	# Strike a random enemy in range
	var target = in_range_enemies[randi() % in_range_enemies.size()]
	_trigger_magnet_storm_crown_strike(target)
	_magnet_storm_crown_timer = magnet_storm_crown_interval
	queue_redraw()

func _update_tesla_coil(delta: float) -> void:
	var redraw_needed := false
	
	# 1. Update electrode timers
	var i = _tesla_electrodes.size() - 1
	while i >= 0:
		_tesla_electrodes[i]["timer"] -= delta
		if _tesla_electrodes[i]["timer"] <= 0:
			_tesla_electrodes.remove_at(i)
			_tesla_zone_timer = 0.0
			_tesla_zone_polygon.clear()
			redraw_needed = true
		i -= 1
	
	# 2. Update zone timer
	if _tesla_zone_timer > 0.0:
		_tesla_zone_timer -= delta
		redraw_needed = true
		if _tesla_zone_timer <= 0.0:
			_tesla_zone_polygon.clear()
		else:
			# Apply damage and silence to enemies inside
			var enemies := _get_living_enemy_balls()
			for enemy in enemies:
				if Geometry2D.is_point_in_polygon(enemy.global_position, _tesla_zone_polygon):
					enemy.take_damage(tesla_coil_damage_ps * delta, self, false, true)
					if enemy.has_method("apply_silence"):
						enemy.apply_silence(tesla_coil_silence_duration)
						
	if redraw_needed or not _tesla_electrodes.is_empty():
		queue_redraw()

func _handle_tesla_coil_collision(pos: Vector2) -> void:
	var wall = _get_tesla_wall_id(pos)
	if wall == "": return
	
	# Clear if 3rd electrode
	if _tesla_electrodes.size() >= 2:
		_tesla_electrodes.clear()
		_tesla_zone_timer = 0.0
		_tesla_zone_polygon.clear()
		
	# Add new electrode
	_tesla_electrodes.append({
		"pos": pos,
		"wall": wall,
		"timer": tesla_coil_electrode_duration
	})
	
	# Check if we have 2 on different walls
	if _tesla_electrodes.size() == 2:
		if _tesla_electrodes[0]["wall"] != _tesla_electrodes[1]["wall"]:
			_tesla_zone_polygon = _calculate_tesla_zone(_tesla_electrodes[0]["pos"], _tesla_electrodes[1]["pos"])
			_tesla_zone_timer = tesla_coil_zone_duration
			
	_flash_hit()
	_spawn_contact_effect_pulse(Color(0.6, 0.9, 1.0, 0.8), ball_radius * 1.5, 0.2)

func _get_tesla_wall_id(pos: Vector2) -> String:
	var gm = get_tree().root.find_child("GameManager", true, false)
	var arena_size_vec: Vector2 = gm.arena_size if gm else Vector2(700, 700)
	
	var dx_left = abs(pos.x - (-arena_size_vec.x / 2.0))
	var dx_right = abs(pos.x - (arena_size_vec.x / 2.0))
	var dy_top = abs(pos.y - (-arena_size_vec.y / 2.0))
	var dy_bottom = abs(pos.y - (arena_size_vec.y / 2.0))
	
	var min_d = minf(minf(dx_left, dx_right), minf(dy_top, dy_bottom))
	if min_d > 50.0: return "" # Too far from wall
	
	if min_d == dx_left: return "Left"
	if min_d == dx_right: return "Right"
	if min_d == dy_top: return "Top"
	return "Bottom"

func _calculate_tesla_zone(p1: Vector2, p2: Vector2) -> PackedVector2Array:
	var gm = get_tree().root.find_child("GameManager", true, false)
	var size = gm.arena_size if gm else Vector2(700, 700)
	var half = size / 2.0
	
	# Corners in clockwise order
	var corners = [
		Vector2(-half.x, -half.y), # TL
		Vector2(half.x, -half.y),  # TR
		Vector2(half.x, half.y),   # BR
		Vector2(-half.x, half.y)   # BL
	]
	
	# Find corners between p1 and p2
	# This is a bit complex. Let's simplify: 
	# A line splits a rectangle into two. One has corners {c | c is between p1 and p2 CW}
	# The other has corners {c | c is between p1 and p2 CCW}
	
	# Helper to check which segment p is on
	var get_wall_index = func(p: Vector2):
		if abs(p.y - corners[0].y) < 2.0: return 0 # Top
		if abs(p.x - corners[1].x) < 2.0: return 1 # Right
		if abs(p.y - corners[2].y) < 2.0: return 2 # Bottom
		if abs(p.x - corners[3].x) < 2.0: return 3 # Left
		return -1
		
	var w1 = get_wall_index.call(p1)
	var w2 = get_wall_index.call(p2)
	
	if w1 == -1 or w2 == -1: return PackedVector2Array([p1, p2])
	
	# Path 1: Clockwise from w1 to w2
	var poly1 = PackedVector2Array([p1])
	var curr = w1
	while curr != w2:
		# Add corner at end of current wall
		poly1.append(corners[(curr + 1) % 4])
		curr = (curr + 1) % 4
	poly1.append(p2)
	
	# Path 2: Counter-clockwise from w1 to w2
	var poly2 = PackedVector2Array([p1])
	curr = w1
	while curr != (w2 + 1) % 4:
		# Add corner at start of current wall
		poly2.append(corners[curr])
		curr = (curr + 3) % 4
	poly2.append(p2)
	
	# Shoelace area
	var area1 = 0.0
	for j in range(poly1.size()):
		var k = (j + 1) % poly1.size()
		area1 += poly1[j].x * poly1[k].y - poly1[k].x * poly1[j].y
	area1 = abs(area1)
	
	var area2 = 0.0
	for j in range(poly2.size()):
		var k = (j + 1) % poly2.size()
		area2 += poly2[j].x * poly2[k].y - poly2[k].x * poly2[j].y
	area2 = abs(area2)
	
	return poly1 if area1 < area2 else poly2

func _draw() -> void:
	if is_dead:
		return
	if not _lionheart_rivet_rays.is_empty():
		for ray in _lionheart_rivet_rays:
			var duration := maxf(0.001, float(ray.get("duration", 0.45)))
			var life_ratio := clampf(float(ray.get("ttl", 0.0)) / duration, 0.0, 1.0)
			
			var target_node = ray.get("target")
			if not is_instance_valid(target_node):
				continue
				
			var ray_start := Vector2.ZERO # Local to self
			var ray_end := to_local(target_node.global_position)
			var ray_width := float(ray.get("width", 8.0))
			
			# Visual spectacle: Electric arc effect
			var segment_count := 4
			var prev_p := ray_start
			for i in range(1, segment_count + 1):
				var t := float(i) / float(segment_count)
				var next_p := ray_start.lerp(ray_end, t)
				if i < segment_count:
					var side_offset := Vector2(- (ray_end - ray_start).y, (ray_end - ray_start).x).normalized()
					next_p += side_offset * randf_range(-12.0, 12.0)
				
				# Outer glow (White-Blue)
				draw_line(prev_p, next_p, Color(0.8, 0.9, 1.0, 0.6 * life_ratio), ray_width + 15.0)
				# Inner core (Pure White)
				draw_line(prev_p, next_p, Color(1.0, 1.0, 1.0, 0.95 * life_ratio), ray_width)
				prev_p = next_p
	
	if runtime_contact_mods.has("spring_horseshoe") and _spring_horseshoe_timer > 0.0:
		var wait_ratio := _spring_horseshoe_timer / spring_horseshoe_cooldown
		# Draw a green/yellow cooldown arc outside the ball
		draw_arc(Vector2.ZERO, ball_radius + 14.0, -PI * 0.5, -PI * 0.5 + TAU * wait_ratio, 24, Color(0.6, 0.9, 0.4, 0.5), 2.0, true)

	if runtime_contact_mods.has("beetle_bulwark"):
		# Draw a protective brown ring
		draw_arc(Vector2.ZERO, ball_radius + 4.0, 0.0, TAU, 32, Color(0.36, 0.28, 0.18, 0.4), 2.0, true)
	if runtime_contact_mods.has("lionheart_rivet"):
		var missing_ratio := 1.0 - clampf(current_hp / maxf(1.0, max_hp), 0.0, 1.0)
		if missing_ratio > 0.0:
			draw_arc(Vector2.ZERO, ball_radius + 12.0, -PI * 0.5, -PI * 0.5 + TAU * missing_ratio, 30, Color(0.90, 0.92, 0.96, 0.82), 4.0, true)
	
	if _mirror_shield_layers > 0:
		_draw_mirror_shield()

	if armor > 0.0:
		var armor_ratio := clampf(armor / maxi(1.0, berserkers_armor_amount), 0.0, 1.0)
		# Draw a protective blue ring
		draw_arc(Vector2.ZERO, ball_radius + 6.0, -PI * 0.5, -PI * 0.5 + TAU * armor_ratio, 32, Color(0.4, 0.7, 1.0, 0.85), 5.0, true)

	if armor_break_stacks > 0:
		var ab_ratio := float(armor_break_stacks) / float(max_armor_break_stacks)
		# Draw a cracked orange/red ring outside the armor/ball
		draw_arc(Vector2.ZERO, ball_radius + 10.0, -PI * 0.5, -PI * 0.5 + TAU * ab_ratio, 24, Color(0.9, 0.4, 0.1, 0.7), 3.0, true)
		# Add some "cracked" lines
		for i in range(armor_break_stacks):
			var angle := -PI * 0.5 + TAU * (float(i) / float(max_armor_break_stacks))
			var start_p := Vector2.RIGHT.rotated(angle) * (ball_radius + 8.0)
			var end_p := Vector2.RIGHT.rotated(angle) * (ball_radius + 14.0)
			draw_line(start_p, end_p, Color(0.9, 0.3, 0.1, 0.8), 2.0)

	if runtime_contact_mods.has("magnet_storm_crown"):
		# Show a faint range indicator when close to triggering
		var wait_ratio := 1.0 - clampf(_magnet_storm_crown_timer / magnet_storm_crown_interval, 0.0, 1.0)
		draw_arc(Vector2.ZERO, ball_radius + 12.0, -PI * 0.5, -PI * 0.5 + TAU * wait_ratio, 24, Color(0.42, 0.72, 1.0, 0.6), 3.0, true)
		
		# Electric aura effect
		var pulse := sin(Time.get_ticks_msec() * 0.015) * 0.5 + 0.5
		draw_arc(Vector2.ZERO, ball_radius * 1.15, 0.0, TAU, 32, Color(0.6, 0.9, 1.0, 0.2 + pulse * 0.2), 2.0, true)
	if not _magnet_storm_crown_bolts.is_empty():
		for bolt in _magnet_storm_crown_bolts:
			var duration := maxf(0.001, float(bolt.get("duration", 0.26)))
			var life_ratio := clampf(float(bolt.get("ttl", 0.0)) / duration, 0.0, 1.0)
			var bolt_start := to_local(Vector2(bolt.get("start", global_position)))
			var bolt_end := to_local(Vector2(bolt.get("end", global_position)))
			var bolt_mid := bolt_start.lerp(bolt_end, 0.5) + Vector2(randf_range(-26.0, 26.0), randf_range(-18.0, 18.0))
			var bolt_width := float(bolt.get("width", 4.0))
			draw_line(bolt_start, bolt_mid, Color(0.70, 0.86, 1.0, 0.36 * life_ratio), bolt_width + 5.0)
			draw_line(bolt_mid, bolt_end, Color(0.70, 0.86, 1.0, 0.36 * life_ratio), bolt_width + 5.0)
			draw_line(bolt_start, bolt_mid, Color(1.0, 1.0, 1.0, 0.92 * life_ratio), bolt_width)
			draw_line(bolt_mid, bolt_end, Color(1.0, 1.0, 1.0, 0.92 * life_ratio), bolt_width)
	if runtime_contact_mods.has("snail_pendulum"):
		if snail_pendulum_ready:
			draw_circle(Vector2.ZERO, ball_radius * 1.22, Color(0.10, 0.10, 0.12, 0.16))
			draw_arc(Vector2.ZERO, ball_radius * 1.42, 0.0, TAU, 34, Color(0.72, 0.76, 0.82, 0.86), 4.0, true)
		elif snail_pendulum_idle_time > 0.0:
			var idle_ratio := clampf(snail_pendulum_idle_time / snail_pendulum_charge_time, 0.0, 1.0)
			draw_arc(Vector2.ZERO, ball_radius + 18.0, -PI * 0.5, -PI * 0.5 + TAU * idle_ratio, 30, Color(0.54, 0.58, 0.64, 0.82), 3.0, true)
	if not _spark_patch_bolts.is_empty():
		for bolt in _spark_patch_bolts:
			var duration := maxf(0.001, float(bolt.get("duration", 0.30)))
			var life_ratio := clampf(float(bolt.get("ttl", 0.0)) / duration, 0.0, 1.0)
			var bolt_start := to_local(Vector2(bolt.get("start", global_position)))
			var bolt_end := to_local(Vector2(bolt.get("end", global_position)))
			var mid := bolt_start.lerp(bolt_end, 0.5) + Vector2(randf_range(-32.0, 32.0), randf_range(-22.0, 22.0))
			draw_line(bolt_start, mid, Color(0.72, 0.86, 1.0, 0.42 * life_ratio), 8.0)
			draw_line(mid, bolt_end, Color(0.72, 0.86, 1.0, 0.42 * life_ratio), 8.0)
			draw_line(bolt_start, mid, Color(1.0, 1.0, 1.0, 0.92 * life_ratio), 3.0)
			draw_line(mid, bolt_end, Color(1.0, 1.0, 1.0, 0.92 * life_ratio), 3.0)
	if runtime_contact_mods.has("spark_patch") and spark_patch_charge_count > 0:
		var charge_ratio := float(spark_patch_charge_count) / float(maxi(1, spark_patch_trigger_charge))
		draw_arc(Vector2.ZERO, ball_radius + 10.0, 0.0, TAU * charge_ratio, 28, Color(0.64, 0.84, 1.0, 0.88), 4.0, true)
		for i in range(spark_patch_charge_count):
			var angle := -PI * 0.5 + TAU * float(i) / float(maxi(1, spark_patch_trigger_charge))
			var pip_pos := Vector2.RIGHT.rotated(angle) * (ball_radius + 16.0)
			draw_circle(pip_pos, 4.5, Color(0.82, 0.94, 1.0, 0.96))
			draw_circle(pip_pos, 9.0, Color(0.56, 0.82, 1.0, 0.20))
	if runtime_contact_mods.has("star_map_core") and star_map_core_star_count > 0:
		for i in range(star_map_core_star_count):
			var angle := -PI * 0.5 + TAU * float(i) / float(maxi(1, star_map_core_trigger_count))
			var star_pos := Vector2.RIGHT.rotated(angle) * (ball_radius + 24.0)
			draw_circle(star_pos, 5.0, Color(1.0, 0.74, 0.44, 0.92))
			draw_circle(star_pos, 10.0, Color(1.0, 0.62, 0.32, 0.18))
		draw_arc(Vector2.ZERO, ball_radius + 24.0, 0.0, TAU, 40, Color(1.0, 0.58, 0.26, 0.30), 2.0, true)
	if runtime_contact_mods.has("blue_salt_shell"):
		var shield_alpha := 0.30 + 0.22 * sin(Time.get_ticks_msec() * 0.008)
		draw_circle(Vector2.ZERO, ball_radius * 1.18, Color(0.36, 0.66, 1.0, 0.07))
		draw_arc(Vector2.ZERO, ball_radius * 1.18, 0.0, TAU, 34, Color(0.54, 0.82, 1.0, shield_alpha), 4.0, true)
		draw_arc(Vector2.ZERO, ball_radius * 1.34, 0.0, TAU, 34, Color(0.82, 0.94, 1.0, shield_alpha * 0.55), 2.0, true)
	if _bone_sparkplug_flash_timer > 0.0:
		var flash_ratio := clampf(_bone_sparkplug_flash_timer / 0.22, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 520.0, Color(0.04, 0.04, 0.08, 0.26 * flash_ratio))
		draw_arc(Vector2.ZERO, 220.0, 0.0, TAU, 48, Color(0.92, 0.94, 1.0, 0.90 * flash_ratio), 8.0, true)
	if silence_timer > 0.0:
		var silence_alpha := 0.45 + 0.25 * sin(Time.get_ticks_msec() * 0.02)
		draw_arc(Vector2.ZERO, ball_radius * 1.42, -PI * 0.75, PI * 0.25, 28, Color(0.18, 0.34, 0.68, silence_alpha), 4.0, true)
		draw_line(Vector2(-ball_radius * 0.92, -ball_radius * 0.92), Vector2(ball_radius * 0.92, ball_radius * 0.92), Color(0.20, 0.40, 0.86, silence_alpha), 5.0)
	if _pocket_orbit_count > 0:
		var orbit_pulse := sin(Time.get_ticks_msec() * 0.012) * 0.5 + 0.5
		var orbit_color := Color(0.6, 0.8, 1.0, 0.4 + orbit_pulse * 0.2)
		draw_arc(Vector2.ZERO, ball_radius + 15.0, 0.0, TAU, 32, orbit_color, 2.0, true)
		for i in range(_pocket_orbit_count):
			var orbit_angle := Time.get_ticks_msec() * 0.004 + TAU * i / 5.0
			var orb_pos := Vector2(cos(orbit_angle), sin(orbit_angle)) * (ball_radius + 15.0)
			draw_circle(orb_pos, 4.0, Color(0.8, 0.9, 1.0, 0.9))
	if _burn_stacks > 0:
		var burn_pulse := sin(Time.get_ticks_msec() * 0.015) * 0.5 + 0.5
		var burn_color := Color(1.0, 0.45, 0.1, 0.4 + burn_pulse * 0.3)
		for i in range(_burn_stacks):
			var burn_radius := ball_radius * (1.1 + 0.15 * i)
			draw_arc(Vector2.ZERO, burn_radius, 0.0, TAU, 32, burn_color, 3.0 + i, true)
		# Embers
		for i in range(4):
			var angle := Time.get_ticks_msec() * 0.005 + TAU * i / 4.0
			var ember_pos := Vector2(cos(angle), sin(angle)) * (ball_radius + 5.0 + burn_pulse * 10.0)
			draw_circle(ember_pos, 3.0, Color(1.0, 0.8, 0.2, 0.8))
	if not _vine_hook_bindings.is_empty():
		for vine in _vine_hook_bindings:
			var raw_vine_target = vine.get("target")
			if not is_instance_valid(raw_vine_target):
				continue
			var vine_target: Ball = raw_vine_target as Ball
			if vine_target.is_dead:
				continue
			var duration := maxf(0.001, float(vine.get("duration", vine_hook_pin_duration)))
			var life_ratio := clampf(float(vine.get("ttl", 0.0)) / duration, 0.0, 1.0)
			var anchor_local := to_local(Vector2(vine.get("anchor", vine_target.global_position)))
			var target_local := to_local(vine_target.global_position)
			draw_line(anchor_local, target_local, Color(0.34, 0.86, 0.42, 0.82 * life_ratio), 5.0)
			draw_line(anchor_local, target_local, Color(0.86, 1.0, 0.88, 0.28 * life_ratio), 9.0)
			draw_circle(anchor_local, 8.0, Color(0.62, 0.98, 0.60, 0.86 * life_ratio))
	if not echo_shell_afterimages.is_empty():
		for i in range(echo_shell_afterimages.size()):
			var local_pos: Vector2 = echo_shell_afterimages[i] - global_position
			var age_ratio := float(i + 1) / float(maxi(1, echo_shell_afterimages.size()))
			var alpha := 0.18 + age_ratio * 0.16
			var draw_radius := ball_radius * (0.48 + age_ratio * 0.12)
			draw_circle(local_pos, draw_radius, Color(0.42, 0.80, 1.0, alpha))
			draw_circle(local_pos, draw_radius * 0.58, Color(0.84, 0.94, 1.0, alpha * 0.9))
			draw_arc(local_pos, draw_radius + 3.0, 0.0, TAU, 22, Color(0.68, 0.92, 1.0, alpha * 1.25), 2.0, true)
	if not _contact_effect_pulses.is_empty():
		for pulse in _contact_effect_pulses:
			var duration := maxf(0.001, float(pulse.get("duration", 0.22)))
			var life_ratio := clampf(float(pulse.get("ttl", 0.0)) / duration, 0.0, 1.0)
			var progress := 1.0 - life_ratio
			var local_pos: Vector2 = Vector2(pulse.get("pos", global_position)) - global_position
			var base_radius := float(pulse.get("radius", ball_radius * 1.2))
			var draw_radius := base_radius * (0.35 + progress * 0.9)
			var base_color: Color = pulse.get("color", Color(1.0, 1.0, 1.0, 0.8))
			var alpha_color := Color(base_color.r, base_color.g, base_color.b, base_color.a * life_ratio)
			draw_circle(local_pos, draw_radius * 0.28, Color(base_color.r, base_color.g, base_color.b, 0.08 * life_ratio))
			draw_arc(local_pos, draw_radius, 0.0, TAU, 28, alpha_color, maxf(2.0, 6.0 - progress * 2.4), true)
		
	if not _titan_slam_rings.is_empty():
		for ring in _titan_slam_rings:
			var life_ratio := 1.0
			var duration := maxf(0.001, float(ring.get("duration", 0.24)))
			life_ratio = clampf(float(ring.get("ttl", 0.0)) / duration, 0.0, 1.0)
			var progress := 1.0 - life_ratio
			var ring_pos: Vector2 = Vector2(ring.get("pos", global_position)) - global_position
			var ring_radius := float(ring.get("radius", 180.0)) * (0.35 + progress * 0.65)
			var alpha := life_ratio * 0.78
			draw_circle(ring_pos, ring_radius * 0.44, Color(1.0, 0.84, 0.34, alpha * 0.14))
			draw_arc(ring_pos, ring_radius, 0.0, TAU, 42, Color(1.0, 0.88, 0.56, alpha), 6.0 - progress * 2.5, true)
			draw_arc(ring_pos, maxf(ring_radius - 18.0, 10.0), 0.0, TAU, 36, Color(1.0, 1.0, 0.92, alpha * 0.55), 3.0, true)

	# Mutation visuals
	if _phase_shift_timer > 0.0:
		# Draw ghost effect
		draw_circle(Vector2.ZERO, ball_radius * 1.2, Color(0.6, 0.8, 1.0, 0.3))
		
	if _overcharge_shield_active:
		# Draw bubble shield
		draw_arc(Vector2.ZERO, ball_radius * 1.3, 0, TAU, 32, Color(0.4, 1.0, 1.0, 0.6), 4.0, true)

	if not _dash_fire_trail.is_empty():
		_draw_fire_trail()
		
	if is_sun_type:
		draw_circle(Vector2.ZERO, sun_aura_radius, Color(1.0, 0.76, 0.18, 0.07))
		draw_arc(Vector2.ZERO, sun_aura_radius, 0.0, TAU, 64, Color(1.0, 0.86, 0.38, 0.48), 3.0, true)
		draw_arc(Vector2.ZERO, sun_aura_radius * 0.68, 0.0, TAU, 48, Color(1.0, 0.9, 0.5, 0.30), 2.0, true)
		draw_circle(Vector2.ZERO, sun_aura_radius * 0.34, Color(1.0, 0.92, 0.58, 0.10))

	if is_hanged_man_type:
		for seg in _hanged_thread_segments:
			var local_a: Vector2 = to_local(seg["a"])
			var local_b: Vector2 = to_local(_get_hanged_thread_ball_attach_point(seg["a"]))
			var alpha: float = 0.58
			draw_line(local_a, local_b, Color(0.70, 0.62, 0.86, alpha), hanged_thread_radius * 0.9)
			draw_line(local_a, local_b, Color(0.94, 0.9, 1.0, alpha * 0.28), hanged_thread_radius * 1.8)
			draw_circle(local_a, hanged_thread_radius * 0.55, Color(0.84, 0.78, 0.96, alpha * 0.9))
			draw_circle(local_b, hanged_thread_radius * 0.55, Color(0.84, 0.78, 0.96, alpha * 0.9))

	if is_moon_type:
		for i in range(_moon_afterimage_positions.size()):
			var ttl_ratio: float = 0.0
			if i < _moon_afterimage_ttls.size() and moon_afterimage_duration > 0.0:
				ttl_ratio = clampf(_moon_afterimage_ttls[i] / moon_afterimage_duration, 0.0, 1.0)
			var age_factor: float = float(i + 1) / float(maxi(1, _moon_afterimage_positions.size()))
			var alpha: float = (0.10 + ttl_ratio * 0.22) * age_factor
			var local_pos: Vector2 = to_local(_moon_afterimage_positions[i])
			var current_radius = moon_afterimage_radius * (2.2 if has_moon_lunar_eclipse else 1.0)
			draw_circle(local_pos, current_radius, Color(0.74, 0.76, 1.0, alpha))
			draw_circle(local_pos, current_radius * 0.62, Color(0.92, 0.94, 1.0, alpha * 0.65))
			draw_arc(local_pos, current_radius, 0.0, TAU, 32, Color(0.88, 0.9, 1.0, alpha * 1.35), 2.0, true)

	if is_empress_type:
		var brood_count: int = _count_empress_spawnlings()
		var pips: int = mini(brood_count, 6)
		for i in range(pips):
			var angle: float = weapon_angle + TAU * float(i) / float(maxi(1, pips))
			var pip_pos: Vector2 = Vector2(cos(angle), sin(angle)) * (ball_radius + 12.0)
			draw_circle(pip_pos, 5.0, Color(0.92, 0.82, 0.42, 0.9))
			draw_circle(pip_pos, 2.2, Color(1.0, 0.94, 0.72, 0.95))

	if is_death_type:
		_draw_death_scythe()
	if is_strength_type:
		_draw_axe()
	if is_hermit_type:
		_draw_hermit_gaze()
	if is_justice_type:
		_draw_justice_guard()

	if is_priestess_type:
		for sigil_pos in _get_priestess_sigil_positions_global():
			var local_pos: Vector2 = sigil_pos - global_position
			draw_circle(local_pos, sigil_radius, Color(0.86, 0.92, 1.0, 0.9))
			draw_arc(local_pos, sigil_radius + 2.0, 0.0, TAU, 18, Color(0.62, 0.76, 1.0, 0.75), 2.0, true)

	if is_laser_type and laser_points.size() >= 2:
		for i in range(laser_points.size() - 1):
			var p1: Vector2 = to_local(laser_points[i])
			var p2: Vector2 = to_local(laser_points[i + 1])
			draw_line(p1, p2, laser_color, 4.0)
			# Outer glow
			draw_line(p1, p2, Color(laser_color.r, laser_color.g, laser_color.b, 0.3), 10.0)
			if has_magician_prism_lattice:
				var segment: Vector2 = p2 - p1
				if segment.length_squared() > 0.001:
					var normal: Vector2 = Vector2(-segment.y, segment.x).normalized()
					var prism_offset: float = 22.0
					draw_line(p1 + normal * prism_offset, p2 + normal * prism_offset, Color(1.0, 0.58, 0.96, 0.72), 3.0)
					draw_line(p1 - normal * prism_offset, p2 - normal * prism_offset, Color(0.55, 0.95, 1.0, 0.72), 3.0)
					draw_line(p1, p2, Color(1.0, 0.92, 1.0, 0.4), 14.0)
	
	if is_vampire_type and grabbed_victim:
		# Draw a blood-red pulse aura when grabbing
		var pulse = (sin(Time.get_ticks_msec() * 0.01) * 0.5 + 0.5)
		draw_circle(Vector2.ZERO, ball_radius * (1.2 + pulse * 0.2), Color(0.8, 0, 0, 0.3))
	
	if is_chariot_type:
		# Cooldown bar
		var bar_width = 60.0
		var bar_height = 6.0
		var bar_pos = Vector2(-bar_width/2.0, -ball_radius - 20.0)
		
		# Background
		draw_rect(Rect2(bar_pos, Vector2(bar_width, bar_height)), Color(0.2, 0.2, 0.2, 0.8))
		
		# Progress
		var progress = 1.0 - clamp(_dash_timer / dash_cooldown, 0, 1)
		if _dash_prepare_timer > 0:
			# Charging color
			draw_rect(Rect2(bar_pos, Vector2(bar_width * (1.0 - _dash_prepare_timer/dash_prepare_time), bar_height)), Color.YELLOW)
		elif progress < 1.0:
			# Cooldown color
			draw_rect(Rect2(bar_pos, Vector2(bar_width * progress, bar_height)), Color.GRAY)
		else:
			# Ready color
			draw_rect(Rect2(bar_pos, Vector2(bar_width, bar_height)), Color.GREEN)
			
		if is_dashing:
			# Dash trail/effect
			draw_circle(Vector2.ZERO, ball_radius * 1.3, Color(1, 1, 1, 0.4))

	if has_weapon:
		for angle in _get_weapon_angles():
			_draw_weapon(angle)
	draw_circle(Vector2.ZERO, ball_radius, ball_color)
	draw_arc(Vector2.ZERO, ball_radius, 0, TAU, 64, Color.WHITE, 3.0, true)
	if gutted_stacks > 0:
		var bleed_alpha: float = 0.28 + 0.14 * float(gutted_stacks)
		draw_arc(Vector2.ZERO, ball_radius + 7.0, -PI * 0.65, PI * 0.55, 28, Color(0.96, 0.18, 0.22, minf(0.82, bleed_alpha)), 3.0, true)
		for i in range(gutted_stacks):
			var slash_angle: float = -0.7 + float(i) * 0.45
			var slash_dir: Vector2 = Vector2(cos(slash_angle), sin(slash_angle))
			var slash_center: Vector2 = slash_dir * (ball_radius * 0.45)
			var slash_normal: Vector2 = Vector2(-slash_dir.y, slash_dir.x)
			draw_line(slash_center - slash_normal * 7.0, slash_center + slash_normal * 7.0, Color(1.0, 0.36, 0.32, 0.9), 2.0)
	if vulnerability_timer > 0.0:
		# Purple pulsing outline for vulnerability
		var pulse = (sin(Time.get_ticks_msec() * 0.012) * 0.5 + 0.5)
		var v_color = Color(0.6, 0.2, 0.8, 0.6 + pulse * 0.4)
		draw_arc(Vector2.ZERO, ball_radius + 6.0, 0, TAU, 64, v_color, 4.0, true)
	if _parry_flash_timer > 0.0:
		var alpha = _parry_flash_timer / 0.15
		var flash_local = _parry_flash_pos - global_position
		draw_circle(flash_local, 12.0 * alpha, Color(1, 1, 0.5, alpha))
		draw_circle(flash_local, 6.0 * alpha, Color(1, 1, 1, alpha))
		
	if runtime_contact_mods.has("tesla_coil"):
		_draw_tesla_coil()

func _draw_weapon(angle: float) -> void:
	match weapon_type:
		"sword":
			_draw_sword(angle)
		"spear":
			_draw_spear(angle)
		"hammer":
			_draw_hammer(angle)
		"dagger":
			_draw_dagger(angle)
		"greatsword":
			_draw_greatsword(angle)
		"flail":
			_draw_flail(angle)

func _draw_mirror_shield() -> void:
	var shield_color := Color(0.8, 1.0, 1.0, 0.25)
	var ring_color := Color(1.0, 1.0, 1.0, 0.6)
	var pulse := sin(Time.get_ticks_msec() * 0.006) * 0.5 + 0.5
	
	# Semi-transparent glass circle
	draw_circle(Vector2.ZERO, ball_radius * 1.3, shield_color)
	# Pulsing outer ring
	draw_arc(Vector2.ZERO, ball_radius * 1.3, 0.0, TAU, 48, ring_color, 1.5 + pulse * 1.5, true)
	
	# Shine effects
	for i in range(2):
		var shine_alpha := (0.3 + pulse * 0.2)
		var angle := PI * 0.25
		var length := ball_radius * 1.8
		var offset := -10.0 + i * 20.0
		var start_p := Vector2.RIGHT.rotated(angle + PI) * length * 0.5 + Vector2.UP.rotated(angle + PI) * offset
		var end_p := Vector2.RIGHT.rotated(angle) * length * 0.5 + Vector2.UP.rotated(angle) * offset
		# Draw shine
		draw_line(start_p * 0.6, end_p * 0.6, Color(1.0, 1.0, 1.0, shine_alpha), 3.0)

func _draw_sword(angle: float) -> void:
	var tip_pos = _get_weapon_direction(angle)
	var sc = tip_pos * weapon_orbit
	var sd = tip_pos
	var sp = Vector2(-sd.y, sd.x)
	var hw = weapon_width / 2.0
	# Blade
	var pts = PackedVector2Array([
		sc - sp * hw, sc + sp * hw,
		sc + sd * weapon_length + sp * hw,
		sc + sd * (weapon_length + 8),
		sc + sd * weapon_length - sp * hw,
	])
	draw_polygon(pts, _mono_colors(weapon_color, 5))
	_draw_outline(pts)
	# Guard
	var gw = weapon_width
	var gp = PackedVector2Array([
		sc - sp * gw - sd * 3, sc + sp * gw - sd * 3,
		sc + sp * gw + sd * 3, sc - sp * gw + sd * 3,
	])
	draw_polygon(gp, _mono_colors(Color.DARK_GOLDENROD, 4))
	# Handle
	draw_line(sc - sd * 4, sc - sd * 20, Color.SADDLE_BROWN, weapon_width * 0.5)

func _draw_spear(angle: float) -> void:
	var tip_pos = _get_weapon_direction(angle)
	var sc = tip_pos * weapon_orbit
	var sd = tip_pos
	var sp = Vector2(-sd.y, sd.x)
	# Long thin shaft
	draw_line(sc - sd * 10, sc + sd * weapon_length, Color.SADDLE_BROWN, 4.0)
	# Spearhead (triangle)
	var hw = weapon_width * 0.6
	var head_base = sc + sd * (weapon_length - 12)
	var head_tip = sc + sd * (weapon_length + 10)
	var head_pts = PackedVector2Array([
		head_base - sp * hw, head_base + sp * hw, head_tip,
	])
	draw_polygon(head_pts, _mono_colors(weapon_color, 3))
	_draw_outline(head_pts)

func _draw_hammer(angle: float) -> void:
	var tip_pos = _get_weapon_direction(angle)
	var sc = tip_pos * weapon_orbit
	var sd = tip_pos
	var sp = Vector2(-sd.y, sd.x)
	# Handle
	draw_line(sc - sd * 5, sc + sd * (weapon_length - 15), Color.SADDLE_BROWN, 5.0)
	# Hammer head (wide rectangle at the end)
	var hw = weapon_width * 1.2
	var hstart = sc + sd * (weapon_length - 18)
	var hend = sc + sd * weapon_length
	var hp2 = PackedVector2Array([
		hstart - sp * hw, hstart + sp * hw,
		hend + sp * hw, hend - sp * hw,
	])
	draw_polygon(hp2, _mono_colors(weapon_color, 4))
	_draw_outline(hp2)

func _draw_dagger(angle: float) -> void:
	var tip_pos = _get_weapon_direction(angle)
	var sc = tip_pos * weapon_orbit
	var sd = tip_pos
	var sp = Vector2(-sd.y, sd.x)
	var hw = weapon_width / 2.0
	# Short blade
	var pts = PackedVector2Array([
		sc - sp * hw, sc + sp * hw,
		sc + sd * weapon_length + sp * (hw * 0.3),
		sc + sd * (weapon_length + 5),
		sc + sd * weapon_length - sp * (hw * 0.3),
	])
	draw_polygon(pts, _mono_colors(weapon_color, 5))
	_draw_outline(pts)
	# Small guard
	draw_line(sc - sp * weapon_width * 0.7, sc + sp * weapon_width * 0.7, Color.DARK_GOLDENROD, 3.0)
	# Handle
	draw_line(sc - sd * 2, sc - sd * 12, Color.SADDLE_BROWN, weapon_width * 0.4)

func _draw_greatsword(angle: float) -> void:
	var tip_pos = _get_weapon_direction(angle)
	var sc = tip_pos * weapon_orbit
	var sd = tip_pos
	var sp = Vector2(-sd.y, sd.x)
	var hw = weapon_width / 2.0
	# Wide blade that tapers
	var pts = PackedVector2Array([
		sc - sp * hw * 1.3, sc + sp * hw * 1.3,
		sc + sd * weapon_length * 0.7 + sp * hw * 1.1,
		sc + sd * weapon_length + sp * hw * 0.4,
		sc + sd * (weapon_length + 10),
		sc + sd * weapon_length - sp * hw * 0.4,
		sc + sd * weapon_length * 0.7 - sp * hw * 1.1,
	])
	draw_polygon(pts, _mono_colors(weapon_color, 7))
	_draw_outline(pts)
	# Big guard
	var gw = weapon_width * 1.4
	draw_line(sc - sp * gw, sc + sp * gw, Color.DARK_GOLDENROD, 5.0)
	# Long handle
	draw_line(sc - sd * 4, sc - sd * 25, Color.SADDLE_BROWN, weapon_width * 0.5)

func _draw_flail(angle: float) -> void:
	var tip_pos = _get_weapon_direction(angle)
	var sc = tip_pos * weapon_orbit
	var sd = tip_pos
	# Handle
	draw_line(sc - sd * 5, sc + sd * (weapon_length * 0.5), Color.SADDLE_BROWN, 4.0)
	# Chain (dashed)
	var chain_start = sc + sd * (weapon_length * 0.5)
	var chain_end = sc + sd * weapon_length
	for i in range(4):
		var t0 = float(i) / 4.0
		var t1 = (float(i) + 0.5) / 4.0
		var p0 = chain_start.lerp(chain_end, t0)
		var p1 = chain_start.lerp(chain_end, t1)
		draw_line(p0, p1, Color.GRAY, 2.0)
	# Spiked ball at the end
	var ball_pos = chain_end
	draw_circle(ball_pos, weapon_width * 0.8, weapon_color)
	draw_arc(ball_pos, weapon_width * 0.8, 0, TAU, 16, Color.WHITE, 2.0, true)
	# Spikes
	for i in range(6):
		var spike_angle = float(i) / 6.0 * TAU + angle * 2
		var spike_dir = Vector2(cos(spike_angle), sin(spike_angle))
		draw_line(ball_pos + spike_dir * weapon_width * 0.6, ball_pos + spike_dir * weapon_width * 1.4, Color.WHITE, 2.0)

func _draw_death_scythe() -> void:
	if _death_scythe_texture == null:
		return
	var scythe_origin: Vector2 = _get_death_scythe_origin_local()
	if _death_state == DEATH_STATE_SLASH:
		var trail_radius: float = _get_death_scythe_local_point(DEATH_SCYTHE_BLADE_TIP_POINT).length()
		draw_arc(Vector2.ZERO, trail_radius, _death_attack_angle - PI * 0.42, _death_scythe_angle, 28, Color(1.0, 0.62, 0.62, 0.34), death_scythe_blade_radius * 0.62, true)
	draw_set_transform(scythe_origin, _get_death_scythe_rotation(), Vector2.ONE * _get_death_scythe_scale())
	draw_texture(_death_scythe_texture, Vector2(-676.0, -688.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _death_state == DEATH_STATE_WINDUP:
		var direction: Vector2 = Vector2(cos(_death_attack_angle), sin(_death_attack_angle))
		draw_circle(direction * (ball_radius * 1.08), ball_radius * 0.34, Color(1.0, 0.84, 0.84, 0.20))

func _draw_axe() -> void:
	var hp_ratio = clampf(current_hp / max_hp, 0.0, 1.0)
	var berserk_factor = 1.0 - hp_ratio
	
	if _strength_axe_texture == null:
		var tip_pos = Vector2(cos(_strength_axe_angle), sin(_strength_axe_angle))
		var sc = tip_pos * (ball_radius + 6.0)
		draw_line(Vector2.ZERO, sc + tip_pos * 28.0, Color.SADDLE_BROWN, 5.0)
		draw_circle(sc + tip_pos * 28.0, 14.0, Color.GRAY)
		return

	# Keep the axe around death-scythe size instead of oversized full-screen sweeps.
	var base_scale = 0.1
	var axe_scale = base_scale * (1.0 + berserk_factor * 0.9)
	
	var tex_size = _strength_axe_texture.get_size()
	var draw_size = tex_size * axe_scale
	
	# Rotation and position
	# Axe texture typically points "up" (-Y) in assets. 
	# We want it to point at _strength_axe_angle.
	# Godot 0 angle is Right (+X).
	draw_set_transform(Vector2.ZERO, _strength_axe_angle + PI/2.0, Vector2.ONE)
	
	var rect = Rect2(-draw_size.x / 2.0, -draw_size.y * 0.85, draw_size.x, draw_size.y)
	
	# Berserk effects: Red glow and darkening
	if berserk_factor > 0.1:
		# Inner glow
		draw_texture_rect(_strength_axe_texture, rect, false, Color(1.5, 0.3, 0.3, 1.0))
		# Outer pulse
		if fmod(Time.get_ticks_msec() * 0.001, 0.5) < 0.25:
			draw_texture_rect(_strength_axe_texture, rect.grow(5.0 * berserk_factor), false, Color(1.0, 0.0, 0.0, 0.2 * berserk_factor))
	else:
		draw_texture_rect(_strength_axe_texture, rect, false)
	
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_hermit_gaze() -> void:
	var gaze_color := Color(0.48, 0.92, 0.70, 0.22)
	var edge_color := Color(0.68, 1.0, 0.84, 0.38)
	if _hermit_gaze_freeze_timer > 0.0:
		gaze_color = Color(0.92, 0.16, 0.16, 0.28)
		edge_color = Color(1.0, 0.40, 0.40, 0.54)
	var sector_points := PackedVector2Array([Vector2.ZERO])
	# 锁定旋转后，直接在本地坐标系绘制即可（global_rotation 为 0）
	var start_angle := _hermit_gaze_angle - hermit_gaze_arc * 0.5
	var end_angle := _hermit_gaze_angle + hermit_gaze_arc * 0.5
	var steps := 20
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle := lerpf(start_angle, end_angle, t)
		sector_points.append(Vector2(cos(angle), sin(angle)) * hermit_gaze_range)
	draw_polygon(sector_points, _mono_colors(gaze_color, sector_points.size()))
	draw_arc(Vector2.ZERO, hermit_gaze_range, start_angle, end_angle, steps, edge_color, 3.0, true)
	draw_line(Vector2.ZERO, Vector2(cos(start_angle), sin(start_angle)) * hermit_gaze_range, edge_color, 2.0)
	draw_line(Vector2.ZERO, Vector2(cos(end_angle), sin(end_angle)) * hermit_gaze_range, edge_color, 2.0)
	if _hermit_gaze_freeze_timer > 0.0:
		for target in _hermit_captured_targets:
			if not _is_hermit_target_valid(target):
				continue
			var target_local: Vector2 = target.global_position - global_position
			for i in range(6):
				var ash_angle := float(i) * TAU / 6.0 + Time.get_ticks_msec() * 0.002
				var ash_offset := Vector2(cos(ash_angle), sin(ash_angle)) * (18.0 + float(i % 2) * 7.0)
				draw_circle(target_local + ash_offset, 5.0 + float(i % 3), Color(0.08, 0.08, 0.08, 0.55))
			draw_circle(target_local, _get_hermit_target_radius(target) * 0.9, Color(0.16, 0.0, 0.0, 0.12))

func _draw_justice_guard() -> void:
	var charge_ratio: float = 0.0
	if justice_guard_energy_needed > 0.0:
		charge_ratio = clampf(_justice_guard_energy / justice_guard_energy_needed, 0.0, 1.0)
	var shield_color: Color = Color(0.66, 0.78, 1.0, 0.34 + charge_ratio * 0.34)
	if _justice_counter_timer > 0.0:
		shield_color = Color(1.0, 0.94, 0.70, 0.65)
	var shield_start: float = _justice_shield_angle - justice_shield_arc * 0.5
	var shield_end: float = _justice_shield_angle + justice_shield_arc * 0.5
	draw_arc(Vector2.ZERO, justice_shield_radius, shield_start, shield_end, 22, shield_color, 10.0, true)
	draw_arc(Vector2.ZERO, justice_shield_radius + 4.0, shield_start, shield_end, 22, Color(1.0, 1.0, 1.0, 0.22 + charge_ratio * 0.20), 2.0, true)
	var shield_center_angle: float = _justice_shield_angle
	var shield_tip: Vector2 = Vector2(cos(shield_center_angle), sin(shield_center_angle)) * justice_shield_radius
	draw_line(shield_tip * 0.72, shield_tip * 1.08, Color(0.92, 0.96, 1.0, 0.6), 5.0)
	if _justice_block_flash_timer > 0.0:
		var flash_alpha: float = _justice_block_flash_timer / 0.16
		var flash_local: Vector2 = _justice_block_flash_pos - global_position
		draw_circle(flash_local, 12.0 * flash_alpha, Color(1.0, 0.96, 0.72, flash_alpha))
		draw_circle(flash_local, 20.0 * flash_alpha, Color(0.82, 0.92, 1.0, flash_alpha * 0.28))
	if _justice_counter_timer > 0.0:
		var slash_dir: Vector2 = Vector2(cos(_justice_counter_swing_angle), sin(_justice_counter_swing_angle))
		var slash_base: Vector2 = slash_dir * (justice_shield_radius - 6.0)
		var slash_tip: Vector2 = slash_dir * justice_counter_range
		draw_line(slash_base, slash_tip, Color(1.0, 0.94, 0.76, 0.92), 8.0)
		draw_line(slash_base, slash_tip, Color(1.0, 1.0, 1.0, 0.46), 3.0)
		var sweep_alpha: float = _justice_counter_timer / justice_counter_duration
		draw_arc(Vector2.ZERO, justice_counter_range * 0.84, _justice_counter_start_angle, _justice_counter_swing_angle, 16, Color(1.0, 0.9, 0.62, sweep_alpha * 0.40), 5.0, true)

func _mono_colors(c: Color, count: int) -> PackedColorArray:
	var arr = PackedColorArray()
	for i in range(count):
		arr.append(c)
	return arr

func _draw_outline(pts: PackedVector2Array) -> void:
	for i in range(pts.size()):
		draw_line(pts[i], pts[(i + 1) % pts.size()], Color.WHITE, 2.0)

func _get_weapon_angles() -> Array[float]:
	var angles: Array[float] = []
	var total: int = max(1, weapon_count)
	for i in range(total):
		angles.append(weapon_angle + TAU * float(i) / float(total))
	return angles

func _get_weapon_direction(angle: float) -> Vector2:
	return Vector2(cos(angle), sin(angle))

func _get_weapon_hit_position(angle: float) -> Vector2:
	var direction = _get_weapon_direction(angle)
	var base = global_position + direction * weapon_orbit
	match weapon_type:
		"spear":
			return base + direction * max(weapon_length - 6.0, 0.0)
		"hammer":
			return base + direction * max(weapon_length - 9.0, 0.0)
		"flail":
			return base + direction * weapon_length
		_:
			return base + direction * (weapon_length * 0.5)

func _get_weapon_hit_radius() -> float:
	match weapon_type:
		"spear":
			return max(weapon_width * 0.8, 6.0)
		"hammer":
			return weapon_width * 1.25
		"flail":
			return weapon_width * 0.9
		_:
			return weapon_width

func _get_weapon_parry_points_global(angle: float) -> Array[Vector2]:
	var direction = _get_weapon_direction(angle)
	var base = global_position + direction * weapon_orbit
	var tip = base + direction * weapon_length
	match weapon_type:
		"hammer":
			var head_start = base + direction * max(weapon_length - 18.0, 0.0)
			var head_mid = base + direction * max(weapon_length - 9.0, 0.0)
			return [head_start, head_mid, tip]
		"spear":
			var head_base = base + direction * max(weapon_length - 12.0, 0.0)
			return [head_base, head_base.lerp(tip, 0.5), tip]
		"flail":
			var chain_start = base + direction * (weapon_length * 0.5)
			return [chain_start, chain_start.lerp(tip, 0.5), tip]
		_:
			return [base, base.lerp(tip, 0.5), tip]

func _tick_weapon_hit_timers(delta: float) -> void:
	var expired: Array = []
	for target in _weapon_hit_timers.keys():
		if not is_instance_valid(target):
			expired.append(target)
			continue
		_weapon_hit_timers[target] -= delta
		if _weapon_hit_timers[target] <= 0.0:
			expired.append(target)
	for target in expired:
		_weapon_hit_timers.erase(target)

func _apply_scaling_on_hit() -> void:
	match scaling_mode:
		"damage":
			weapon_damage += damage_per_hit_increase
		"speed":
			weapon_spin_speed = sign(weapon_spin_speed) * (abs(weapon_spin_speed) + speed_per_hit_increase)
		"length":
			weapon_length = min(weapon_length + length_per_hit_increase, 140.0)
		"width":
			weapon_width = min(weapon_width + width_per_hit_increase, 26.0)
		"orbit":
			weapon_orbit = min(weapon_orbit + orbit_per_hit_increase, 90.0)
		"knockback":
			weapon_knockback = min(weapon_knockback + knockback_per_hit_increase, 1000.0)
		"cooldown":
			weapon_hit_cooldown = max(0.15, weapon_hit_cooldown + cooldown_per_hit_change)

func _check_weapon_hits(delta: float) -> void:
	var weapon_hit_radius = _get_weapon_hit_radius()
	var weapon_angles = _get_weapon_angles()
	_tick_weapon_hit_timers(delta)

	for other in get_tree().get_nodes_in_group("balls"):
		if other is Ball and is_hostile_to_ball(other) and not other.is_dead:
			if other.has_weapon and _parry_cooldown <= 0.0 and other._parry_cooldown <= 0.0:
				if _check_parry(other):
					continue
			for angle in weapon_angles:
				var weapon_hit_position = _get_weapon_hit_position(angle)
				var dist = weapon_hit_position.distance_to(other.global_position)
				if dist >= other.ball_radius + weapon_hit_radius:
					continue
				if other in _weapon_hit_timers:
					break
				_weapon_hit_timers[other] = weapon_hit_cooldown
				if other.try_justice_block_from_point(weapon_hit_position, weapon_damage, self, weapon_knockback):
					break
				if not other.take_damage(weapon_damage, self, false, true):
					break
				hit_count += 1
				_apply_scaling_on_hit()
				if weapon_knockback > 0.0 and not (other.get("is_chariot_type") and other.get("is_dashing")):
					var direction = (other.global_position - global_position).normalized()
					other.apply_external_impulse(direction * weapon_knockback)
				_do_hitstop()
				break
	for spawnling in _get_enemy_empress_spawnlings():
		if spawnling in _weapon_hit_timers:
			continue
		for angle in weapon_angles:
			var weapon_hit_position: Vector2 = _get_weapon_hit_position(angle)
			var dist: float = weapon_hit_position.distance_to(spawnling.global_position)
			if dist >= spawnling.ball_radius + weapon_hit_radius:
				continue
			_weapon_hit_timers[spawnling] = weapon_hit_cooldown
			spawnling.take_damage(weapon_damage, self)
			hit_count += 1
			_apply_scaling_on_hit()
			_do_hitstop()
			break

func _check_parry(other: Ball) -> bool:
	for my_angle in _get_weapon_angles():
		var my_points = _get_weapon_parry_points_global(my_angle)
		for their_angle in other._get_weapon_angles():
			var their_points = other._get_weapon_parry_points_global(their_angle)
			for mp in my_points:
				for tp in their_points:
					if mp.distance_to(tp) < weapon_width + other.weapon_width:
						_do_parry(other, (mp + tp) / 2.0)
						return true
	return false

func _do_parry(other: Ball, contact_point: Vector2) -> void:
	_parry_cooldown = 0.3
	other._parry_cooldown = 0.3
	weapon_spin_speed = -weapon_spin_speed
	other.weapon_spin_speed = -other.weapon_spin_speed
	var push_dir = (global_position - other.global_position).normalized()
	apply_central_impulse(push_dir * 250.0)
	other.apply_central_impulse(-push_dir * 250.0)
	_parry_flash_timer = 0.15
	_parry_flash_pos = contact_point
	other._parry_flash_timer = 0.15
	other._parry_flash_pos = contact_point
	var cam = get_viewport().get_camera_2d()
	if cam:
		var shake = cam.create_tween()
		shake.tween_property(cam, "offset", Vector2(5, -5), 0.02)
		shake.tween_property(cam, "offset", Vector2(-4, 3), 0.02)
		shake.tween_property(cam, "offset", Vector2.ZERO, 0.02)

func _do_hitstop() -> void:
	_hitstop_request_id += 1
	get_tree().paused = true
	get_tree().create_timer(0.06, true, false, true).timeout.connect(_end_hitstop.bind(_hitstop_request_id))

func _end_hitstop(request_id: int) -> void:
	if request_id != _hitstop_request_id:
		return
	get_tree().paused = false

func reset_combat_state() -> void:
	_weapon_hit_timers.clear()
	_sigil_hit_timers.clear()
	_laser_prism_root_timers.clear()
	_collision_cooldowns.clear()
	_parry_cooldown = 0.0
	_parry_flash_timer = 0.0
	_hitstop_request_id += 1
	poison_timer = 0.0
	poison_remaining_damage = 0.0
	armor_break_stacks = 0
	crescent_cutter_hit_count = 0
	midnight_feathers_hit_count = 0
	_molasses_bomb_triggered = false
	modulate = Color.WHITE
	if is_laser_type:
		laser_points.clear()
	if is_vampire_type:
		if is_instance_valid(grabbed_victim):
			grabbed_victim._clear_vampire_grab_state()
		grabbed_victim = null
		grab_timer = 0.0
	grabbed_by_vampire = null
	if is_chariot_type:
		_dash_timer = 0.0
		_dash_prepare_timer = 0.0
		_dash_duration_timer = 0.0
		is_dashing = false
	forced_freeze_timer = 0.0
	forced_freeze_release_impulse = Vector2.ZERO
	if forced_freeze_lock_rotation:
		forced_freeze_lock_rotation = false
	_hermit_gaze_tick_timer = 0.0
	_hermit_gaze_freeze_timer = 0.0
	_hermit_gaze_retrigger_timer = 0.0
	_hermit_captured_targets.clear()
	_hermit_target = null
	_hanged_thread_spawn_cooldown = 0.0
	_hanged_thread_segments.clear()
	_hanged_thread_hit_timers.clear()
	_empress_spawn_timer = 0.0
	if is_empress_type:
		_clear_empress_spawnlings()
	gutted_stacks = 0
	gutted_timer = 0.0
	gutted_base_bleed_per_second = 0.0
	gutted_speed_bleed_per_second = 0.0
	_justice_guard_energy = 0.0
	_justice_counter_timer = 0.0
	_justice_counter_cooldown = 0.0
	_justice_counter_damage = 0.0
	_justice_counter_fired = false
	_justice_block_flash_timer = 0.0
	_justice_block_flash_pos = Vector2.ZERO
	_justice_counter_swing_angle = weapon_angle
	_justice_shield_angle = weapon_angle
	_death_state = DEATH_STATE_IDLE
	_death_state_timer = 0.0
	_death_target = null
	_death_attack_angle = 0.0
	_death_slash_hit_targets.clear()
	_death_scythe_angle = weapon_angle
	root_timer = 0.0
	slow_timer = 0.0
	slow_multiplier = 1.0
	_moon_afterimage_anchor_initialized = false
	_moon_afterimage_anchor = Vector2.ZERO
	_moon_afterimage_positions.clear()
	_moon_afterimage_ttls.clear()
	_moon_afterimage_hit_timers.clear()
	_magnet_storm_crown_timer = 0.0
	_magnet_storm_crown_bolts.clear()
	_titan_slam_rings.clear()
	queue_redraw()

func is_ally_with_ball(other: Ball) -> bool:
	if other == null:
		return false
	if other == self:
		return true
	if team_id < 0 or other.team_id < 0:
		return false
	return team_id == other.team_id

func is_hostile_to_ball(other: Ball) -> bool:
	if other == null or other == self:
		return false
	if not is_instance_valid(other) or other.is_dead:
		return false
	return not is_ally_with_ball(other)

func is_hostile_to_spawnling(spawnling: EmpressSpawnling) -> bool:
	if spawnling == null or not is_instance_valid(spawnling) or spawnling.is_dead:
		return false
	if is_instance_valid(spawnling.source_ball):
		return is_hostile_to_ball(spawnling.source_ball)
	return true

func _update_visuals() -> void:
	var circle = CircleShape2D.new()
	circle.radius = ball_radius
	collision_shape.shape = circle
	name_label.text = ball_name
	queue_redraw()

func _apply_label_style() -> void:
	hp_label.add_theme_font_size_override("font_size", 22)
	hp_label.add_theme_constant_override("outline_size", 4)
	hp_label.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
	hp_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07))
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_constant_override("outline_size", 4)
	name_label.add_theme_color_override("font_color", Color(0.94, 0.95, 0.97))
	name_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07))

func _update_hp_display() -> void:
	hp_label.text = str(int(current_hp))
	var hp_ratio = current_hp / max_hp
	hp_label.add_theme_color_override(
		"font_color",
		Color(0.96, 0.97, 0.99).lerp(Color(1.0, 0.42, 0.42), 1.0 - hp_ratio)
	)

func take_damage(amount: float, _from_ball: Ball = null, bypass_armor: bool = false, is_item_damage: bool = false) -> bool:
	if is_dead or (is_chariot_type and is_dashing):
		return false
	if amount <= 0.0:
		return false
	if _from_ball != null and is_ally_with_ball(_from_ball):
		return false
		
	# Mirror Shield logic: Immunize direct skill damage
	if _mirror_shield_layers > 0 and not bypass_armor and not is_item_damage and is_instance_valid(_from_ball) and amount >= 1.0:
		_mirror_shield_layers -= 1
		# Reflect damage back to the attacker
		_from_ball.take_damage(mirror_shield_reflect_damage, self, false, true)
		# Visual effect: shield pop
		_spawn_world_effect_pulse(global_position, Color(0.8, 1.0, 1.0, 0.9), ball_radius * 1.6, 0.35)
		queue_redraw()
		return false # Damage immunized
		
	# Phase Shift mutation: Invincible after wall bounce
	if _phase_shift_timer > 0.0:
		return false
		
	# Overcharge Shield mutation: Block one full hit
	if _overcharge_shield_active:
		_overcharge_shield_active = false
		_overcharge_timer = 0.0
		# Visual effect: shield pop
		_flash_hit()
		queue_redraw()
		return false
		
	# Frost Core mutation: Slow attacker
	if has_frost_core and _from_ball != null:
		_from_ball.apply_forced_freeze(0.6, Vector2.ZERO)
		
	# Vampire Leech All mutation: Heal attacker on any hit
	if _from_ball != null and _from_ball.has_vampire_leech_all:
		_from_ball.current_hp = minf(_from_ball.max_hp, _from_ball.current_hp + amount * 0.45)
		_from_ball._update_hp_display()
		
	var final_amount = amount
	
	# Apply Armor Break multiplier for item damage
	if is_item_damage and armor_break_stacks > 0:
		final_amount *= (1.0 + float(armor_break_stacks) * armor_break_multiplier_per_stack)
		
	if vulnerability_timer > 0.0:
		final_amount *= vulnerability_multiplier
		
	# Armor reduction
	if not bypass_armor and armor > 0.0:
		var absorbed := minf(armor, final_amount)
		armor -= absorbed
		final_amount -= absorbed
		# Visual feedback for armor hit
		_spawn_contact_effect_pulse(Color(0.8, 0.8, 0.9, 0.7), ball_radius * 1.1, 0.1)
		queue_redraw()
		if final_amount <= 0.0:
			# Damage fully absorbed
			_flash_hit()
			return true

	if is_instance_valid(_from_ball) and _from_ball != self and not is_ally_with_ball(_from_ball):
		last_damage_source = _from_ball
		
	# Raven Quill redo: extra damage on low HP
	if not bypass_armor and current_hp / max_hp <= 0.35:
		var enemies = _get_living_enemy_balls()
		for enemy in enemies:
			if enemy.runtime_contact_mods.has("raven_quill"):
				final_amount += enemy.raven_quill_bonus
				# Visual effect
				_spawn_contact_effect_pulse(Color(0.2, 0.1, 0.3, 0.9), ball_radius * 1.2, 0.2)
				break
		
	current_hp = max(0.0, current_hp - final_amount)
	time_since_last_damage = 0.0
	
	# Beetle Bulwark shockwave on damage
	if runtime_contact_mods.has("beetle_bulwark") and final_amount > 0.0:
		_trigger_beetle_bulwark_shockwave()
		
	# Iron Chestnut redo: gain armor on damage
	if runtime_contact_mods.has("iron_chestnut") and final_amount > 0.0 and _iron_chestnut_cooldown <= 0.0:
		armor += iron_chestnut_armor_gain
		_iron_chestnut_cooldown = iron_chestnut_cooldown_max
		# Visual effect for armor gain
		_spawn_world_effect_pulse(global_position, Color(0.6, 0.6, 0.6, 0.9), ball_radius * 1.8, 0.4)
		queue_redraw()
		
	# Check for Berserker's Armor trigger
	if has_berserkers_armor and not berserkers_armor_triggered and current_hp > 0.0:
		if current_hp / max_hp < berserkers_armor_threshold:
			berserkers_armor_triggered = true
			armor += berserkers_armor_amount
			# Visual effect for armor gain
			_spawn_world_effect_pulse(global_position, Color(1.0, 0.9, 0.4, 0.9), ball_radius * 2.0, 0.5)
			queue_redraw()
			# You might want a sound or floating text here too
			
	if runtime_contact_mods.has("lionheart_rivet") and _lionheart_rivet_cooldown_timer <= 0.0:
		_trigger_lionheart_rivet_ray(_from_ball)
		_lionheart_rivet_cooldown_timer = lionheart_rivet_cooldown
	_update_hp_display()
	hp_changed.emit(self, current_hp)
	_flash_hit()
	if current_hp <= 0.0:
		die()
	return true

func _take_silent_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_hp = maxf(0.0, current_hp - amount)
	time_since_last_damage = 0.0
	
	# Check for Berserker's Armor trigger
	if has_berserkers_armor and not berserkers_armor_triggered and current_hp > 0.0:
		if current_hp / max_hp < berserkers_armor_threshold:
			berserkers_armor_triggered = true
			armor += berserkers_armor_amount
			# Visual effect for armor gain
			_spawn_world_effect_pulse(global_position, Color(1.0, 0.9, 0.4, 0.9), ball_radius * 2.0, 0.5)
			queue_redraw()
			
	_update_hp_display()
	hp_changed.emit(self, current_hp)
	if current_hp <= 0.0:
		die()

func apply_slow(multiplier: float, duration: float) -> void:
	if duration <= 0.0 or runtime_contact_mods.has("leaden_heart"):
		return
	var resolved_multiplier := clampf(multiplier, 0.15, 1.0)
	if resolved_multiplier >= 1.0:
		return
	slow_multiplier = minf(slow_multiplier, resolved_multiplier)
	slow_timer = maxf(slow_timer, duration)
	linear_velocity *= resolved_multiplier

func add_speed_modifier(source_id: String, multiplier: float) -> void:
	external_speed_modifiers[source_id] = multiplier

func remove_speed_modifier(source_id: String) -> void:
	external_speed_modifiers.erase(source_id)

func _get_total_speed_multiplier() -> float:
	var total := slow_multiplier if slow_timer > 0.0 else 1.0
	for m in external_speed_modifiers.values():
		total *= float(m)
	return total

func apply_burn(duration: float, stacks: int = 1) -> void:
	if duration <= 0.0:
		return
	_burn_stacks = mini(_burn_stacks + stacks, burn_max_stacks)
	_burn_timer = maxf(_burn_timer, duration)
	_flash_hit()
	queue_redraw()

func _update_burn(delta: float) -> void:
	if _burn_timer <= 0.0:
		_burn_stacks = 0
		return
		
	_burn_timer -= delta
	_burn_tick_timer -= delta
	
	if _burn_tick_timer <= 0.0:
		_burn_tick_timer = burn_tick_interval
		var total_damage = burn_damage_per_tick * _burn_stacks
		take_damage(total_damage, null, true)
	
	if _burn_timer <= 0.0:
		_burn_stacks = 0
	queue_redraw()

func _trigger_furnace_explosion(target: Ball) -> void:
	# AOE Damage and Knockback
	var explosion_radius = 160.0
	var explosion_damage = 12.0
	
	# Visual
	_spawn_world_effect_pulse(target.global_position, Color(1.0, 0.45, 0.1, 0.9), explosion_radius, 0.4)
	_spawn_world_effect_pulse(target.global_position, Color(1.0, 0.8, 0.2, 0.6), explosion_radius * 0.6, 0.3)
	
	# Hit targets
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other.is_dead:
			continue
			
		var dist = target.global_position.distance_to(other.global_position)
		if dist < explosion_radius:
			var ratio = 1.0 - (dist / explosion_radius)
			other.take_damage(explosion_damage * ratio, self)
			var push_dir = (other.global_position - target.global_position).normalized()
			if push_dir.length_squared() <= 0.001:
				push_dir = Vector2.RIGHT.rotated(randf() * TAU)
			other.apply_external_impulse(push_dir * 1200.0 * ratio)

func apply_runtime_mod_silence(duration: float) -> void:
	if duration <= 0.0:
		return
	silence_timer = maxf(silence_timer, duration)
	queue_redraw()

func apply_contact_damage_debuff(amount: float, duration: float) -> void:
	if amount <= 0.0 or duration <= 0.0:
		return
	contact_damage_debuff_amount = maxf(contact_damage_debuff_amount, amount)
	contact_damage_debuff_timer = maxf(contact_damage_debuff_timer, duration)

func add_external_speed_modifier(source_id: String, multiplier: float) -> void:
	external_speed_modifiers[source_id] = multiplier

func remove_external_speed_modifier(source_id: String) -> void:
	external_speed_modifiers.erase(source_id)

func apply_vulnerability(duration: float, multiplier: float = 1.25) -> void:
	if duration <= 0.0:
		return
	vulnerability_timer = maxf(vulnerability_timer, duration)
	vulnerability_multiplier = multiplier
	queue_redraw()

func _check_spring_horseshoe_proximity() -> void:
	for other_node in get_tree().get_nodes_in_group("balls"):
		var other := other_node as Ball
		if not is_instance_valid(other) or other.is_dead or other == self:
			continue
		if not is_hostile_to_ball(other):
			continue
			
		var dist := global_position.distance_to(other.global_position)
		if dist < spring_horseshoe_trigger_radius + other.ball_radius:
			_trigger_spring_horseshoe_repulsion(other)
			break # Trigger once per cooldown

func _trigger_spring_horseshoe_repulsion(target: Ball) -> void:
	_spring_horseshoe_timer = spring_horseshoe_cooldown
	
	var dir := (target.global_position - global_position).normalized()
	if dir.length_squared() <= 0.001:
		dir = Vector2.RIGHT.rotated(randf() * TAU)
		
	# Apply strong impulses to both balls
	var force := spring_horseshoe_repulsion_force
	apply_external_impulse(-dir * force)
	target.apply_external_impulse(dir * force)
	
	# Visual effect
	_spawn_contact_effect_pulse(Color(0.6, 0.9, 0.4, 0.8), spring_horseshoe_trigger_radius * 1.5, 0.3)
	_flash_hit()
	
	# Small damage to show it's a defensive blast
	target.take_damage(1.0, self, false, true)

func _trigger_toxic_spore_pod() -> void:
	var spore_script = load(TOXIC_SPORE_SCRIPT_PATH)
	if not spore_script:
		return
		
	for i in range(toxic_spore_spawn_count):
		var spore = RigidBody2D.new()
		spore.set_script(spore_script)
		spore.source_ball = self
		spore.team_id = team_id
		spore.max_hp = toxic_spore_hp
		spore.current_hp = toxic_spore_hp
		spore.impact_damage = toxic_spore_damage
		spore.poison_damage = toxic_spore_poison_damage
		spore.poison_duration = toxic_spore_poison_duration
		
		var spawn_pos = _get_random_deployable_pos()
		spore.position = spawn_pos
		
		# Add to arena node
		get_parent().add_child.call_deferred(spore)

func _get_random_deployable_pos() -> Vector2:
	# Default fallback to arena center area
	var arena_size = 700.0
	var padding = 120.0
	var random_pos = Vector2(
		randf_range(-arena_size/2 + padding, arena_size/2 - padding),
		randf_range(-arena_size/2 + padding, arena_size/2 - padding)
	)
	
	# Try to find a more precise "deployable" position from GameManager
	var main_scene = get_tree().root.get_node_or_null("Main")
	if main_scene and main_scene.has_method("_get_random_unlocked_cell_pos"):
		var grid_pos = main_scene._get_random_unlocked_cell_pos(team_id)
		if grid_pos != Vector2.ZERO:
			return grid_pos
			
	return random_pos

func get_contact_damage() -> float:
	return maxf(0.0, contact_damage_base + contact_damage_bonus - contact_damage_debuff_amount)

func _tick_collision_event_cooldowns(delta: float) -> void:
	if _collision_event_cooldowns.is_empty():
		return
	var expired_keys: Array[String] = []
	for cooldown_key_variant in _collision_event_cooldowns.keys():
		_collision_event_cooldowns[cooldown_key_variant] = maxf(0.0, float(_collision_event_cooldowns[cooldown_key_variant]) - delta)
		if float(_collision_event_cooldowns[cooldown_key_variant]) <= 0.0:
			expired_keys.append(str(cooldown_key_variant))
	for cooldown_key in expired_keys:
		_collision_event_cooldowns.erase(cooldown_key)
		_collision_event_last_frames.erase(cooldown_key)
		_collision_event_last_positions.erase(cooldown_key)

func apply_root(duration: float) -> void:
	if duration <= 0.0 or runtime_contact_mods.has("leaden_heart"):
		return
	root_timer = maxf(root_timer, duration)
	if is_chariot_type:
		is_dashing = false
		_dash_prepare_timer = 0.0
		_dash_duration_timer = 0.0
	linear_velocity = Vector2.ZERO
	queue_redraw()

func _flash_hit() -> void:
	var tween = create_tween()
	modulate = Color(3, 3, 3, 1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	var cam = get_viewport().get_camera_2d()
	if cam:
		var shake = cam.create_tween()
		shake.tween_property(cam, "offset", Vector2(3, -3), 0.03)
		shake.tween_property(cam, "offset", Vector2.ZERO, 0.03)

func _spawn_contact_effect_pulse(color: Color, radius: float, duration: float = 0.24) -> void:
	_spawn_world_effect_pulse(global_position, color, radius, duration)

func _trigger_beetle_bulwark_shockwave() -> void:
	# Visual effect
	_spawn_contact_effect_pulse(Color(0.8, 0.6, 0.4, 0.7), beetle_bulwark_shockwave_radius, 0.2)
	
	# Damage enemies in range
	for other_node in get_tree().get_nodes_in_group("balls"):
		var other := other_node as Ball
		if not is_instance_valid(other) or other.is_dead or other == self:
			continue
		if not is_hostile_to_ball(other):
			continue
		if global_position.distance_to(other.global_position) < beetle_bulwark_shockwave_radius + other.ball_radius:
			other.take_damage(beetle_bulwark_shockwave_damage, self, false, true)

	# Clear enemy projectiles in range
	for proj in get_tree().get_nodes_in_group("projectiles"):
		if not is_instance_valid(proj) or proj.is_queued_for_deletion():
			continue
		
		# Proj check - assuming they have a team_id or source_ball
		var proj_team: int = -1
		if proj.has_method("get_team_id"):
			proj_team = proj.call("get_team_id")
		elif "team_id" in proj:
			proj_team = proj.team_id
		elif "source_ball" in proj and is_instance_valid(proj.source_ball):
			proj_team = proj.source_ball.team_id
			
		if proj_team != -1 and proj_team == team_id:
			continue # Don't clear own team's projectiles
			
		if global_position.distance_to(proj.global_position) < beetle_bulwark_shockwave_radius + 15.0:
			# Visual pop
			_spawn_world_effect_pulse(proj.global_position, Color(1, 1, 1, 0.5), 20.0, 0.1)
			proj.queue_free()

func refresh_mirror_shield() -> void:
	if runtime_contact_mods.has("polished_lens"):
		var item_def := ItemCatalog.get_item("polished_lens")
		if not item_def.is_empty() and item_def.has("stats"):
			_mirror_shield_layers = int(item_def["stats"].get("shield_layers", 1))
			queue_redraw()

func _trigger_sunstone_beam(target: Ball) -> void:
	if not is_instance_valid(target):
		return
	var beam = Node2D.new()
	beam.set_script(load(DELAYED_SUNBEAM_SCRIPT_PATH))
	beam.set("source_ball", self)
	beam.set("target_ball", target)
	beam.set("burn_damage", sunstone_burn_damage)
	beam.set("exposure_duration", sunstone_exposure_duration)
	get_parent().add_child.call_deferred(beam)

func _spawn_world_effect_pulse(world_pos: Vector2, color: Color, radius: float, duration: float = 0.3) -> void:
	_contact_effect_pulses.append({
		"pos": world_pos,
		"radius": radius,
		"color": color,
		"ttl": duration,
		"duration": duration,
	})
	queue_redraw()

func die() -> void:
	if is_dead:
		return
	is_dead = true
	if is_instance_valid(grabbed_by_vampire) and grabbed_by_vampire.grabbed_victim == self:
		grabbed_by_vampire.grabbed_victim = null
	grabbed_by_vampire = null
	if is_vampire_type and is_instance_valid(grabbed_victim):
		grabbed_victim._clear_vampire_grab_state()
		grabbed_victim = null
	if is_empress_type:
		_clear_empress_spawnlings()
	died.emit(self)
	var cam = get_viewport().get_camera_2d()
	if cam:
		var shake_tween = cam.create_tween()
		shake_tween.tween_property(cam, "offset", Vector2(8, -8), 0.05)
		shake_tween.tween_property(cam, "offset", Vector2(-6, 6), 0.05)
		shake_tween.tween_property(cam, "offset", Vector2(4, -4), 0.05)
		shake_tween.tween_property(cam, "offset", Vector2.ZERO, 0.05)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)

func _apply_gravity_vortex(delta: float) -> void:
	var pull_radius = 280.0
	var pull_force = 1200.0
	var enemies = _get_living_enemy_balls()
	for enemy in enemies:
		var dist_vec = global_position - enemy.global_position
		var dist = dist_vec.length()
		if dist < pull_radius:
			var pull = dist_vec.normalized() * pull_force * (1.0 - dist / pull_radius) * delta
			enemy.apply_central_impulse(pull)

func _trigger_thorns_burst() -> void:
	# Visual effect
	queue_redraw()
	# Damage nearby
	var thorn_radius = 120.0
	var thorn_damage = 8.0
	for other in _get_living_enemy_balls():
		if global_position.distance_to(other.global_position) < thorn_radius:
			other.take_damage(thorn_damage, self)
			var push_dir = (other.global_position - global_position).normalized()
			other.apply_central_impulse(push_dir * 800.0)

func _update_fire_trail(delta: float) -> void:
	if is_dashing:
		if _dash_fire_trail.is_empty() or _dash_fire_trail[-1]["pos"].distance_to(global_position) > 35.0:
			_dash_fire_trail.append({"pos": global_position, "ttl": 2.2})
	
	var i = 0
	while i < _dash_fire_trail.size():
		_dash_fire_trail[i]["ttl"] -= delta
		if _dash_fire_trail[i]["ttl"] <= 0:
			_dash_fire_trail.remove_at(i)
		else:
			# Damage enemies in fire
			var fire_pos = _dash_fire_trail[i]["pos"]
			for other in _get_living_enemy_balls():
				if other.global_position.distance_to(fire_pos) < ball_radius * 1.2:
					other.take_damage(0.12, self) # High frequency low damage
			i += 1
	queue_redraw()

func _draw_fire_trail() -> void:
	for fire in _dash_fire_trail:
		var local_pos = fire["pos"] - global_position
		var life = fire["ttl"] / 2.2
		var col = Color(1.0, 0.4, 0.1, life * 0.6)
		draw_circle(local_pos, ball_radius * 0.8 * life, col)
		draw_circle(local_pos, ball_radius * 0.4 * life, Color(1.0, 1.0, 0.0, life * 0.8))

func _draw_tesla_coil() -> void:
	# 1. Draw electrodes
	for electrode in _tesla_electrodes:
		var local_pos = to_local(electrode["pos"])
		var life_ratio = clampf(electrode["timer"] / tesla_coil_electrode_duration, 0.0, 1.0)
		draw_circle(local_pos, 10.0, Color(0.4, 0.7, 1.0, 0.6 * life_ratio))
		draw_arc(local_pos, 14.0, 0, TAU, 16, Color(0.8, 0.9, 1.0, 0.8 * life_ratio), 3.0)
		draw_circle(local_pos, 4.0, Color(1, 1, 1, 0.9 * life_ratio))
	
	# 2. Draw Tesla Boundary Line
	if _tesla_electrodes.size() == 2:
		var p1 = to_local(_tesla_electrodes[0]["pos"])
		var p2 = to_local(_tesla_electrodes[1]["pos"])
		var life_ratio = minf(
			clampf(_tesla_electrodes[0]["timer"] / tesla_coil_electrode_duration, 0.0, 1.0),
			clampf(_tesla_electrodes[1]["timer"] / tesla_coil_electrode_duration, 0.0, 1.0)
		)
		
		draw_line(p1, p2, Color(0.5, 0.8, 1.0, 0.7 * life_ratio), 6.0)
		draw_line(p1, p2, Color(1.0, 1.0, 1.0, 0.9 * life_ratio), 2.0)
		
		var segments = 3
		var prev = p1
		for i in range(1, segments + 1):
			var t = float(i) / float(segments)
			var next = p1.lerp(p2, t)
			if i < segments:
				var perp = (p2 - p1).orthogonal().normalized()
				next += perp * randf_range(-15, 15)
			draw_line(prev, next, Color(0.8, 0.95, 1.0, 0.5 * life_ratio), 2.0)
			prev = next
	
	# 3. Draw Electric Zone
	if _tesla_zone_timer > 0.0 and _tesla_zone_polygon.size() >= 3:
		var local_poly = PackedVector2Array()
		for pt in _tesla_zone_polygon:
			local_poly.append(to_local(pt))
			
		var zone_ratio = clampf(_tesla_zone_timer / tesla_coil_zone_duration, 0.0, 1.0)
		var pulse = (sin(Time.get_ticks_msec() * 0.012) * 0.5 + 0.5) * 0.1
		draw_colored_polygon(local_poly, Color(0.3, 0.6, 1.0, (0.15 + pulse) * zone_ratio))
		draw_polyline(local_poly, Color(0.6, 0.85, 1.0, 0.4 * zone_ratio), 3.0, true)
