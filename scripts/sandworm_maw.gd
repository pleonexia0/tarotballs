extends Area2D

var team_id: int = 0
var trigger_delay: float = 0.8
var bind_duration: float = 1.0
var pull_force: float = 800.0
var bleed_stacks: int = 3
var cooldown: float = 10.0

var _avg_center: Vector2
var _gm: Node = null
var _cooldown_timer: float = 0.0
# Track how long each ball has been in the area
var _ball_stay_times: Dictionary = {} # Ball -> float

func setup_fixture(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	var stats: Dictionary = item_def.get("stats", {})
	team_id = team
	trigger_delay = float(stats.get("trigger_delay", 0.8))
	bind_duration = float(stats.get("bind_duration", 1.0))
	pull_force = float(stats.get("pull_force", 800.0))
	bleed_stacks = int(stats.get("bleed_stacks", 3))
	cooldown = float(stats.get("cooldown", 10.0))
	_avg_center = avg_center

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)
	collision_layer = 0
	collision_mask = 1 # Balls
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		return
		
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
		return
		
	# Check stay times for all balls currently in area
	for body in get_overlapping_bodies():
		if body is Ball and body.team_id != team_id and not body.is_dead:
			var time = _ball_stay_times.get(body, 0.0) + delta
			_ball_stay_times[body] = time
			
			if time >= trigger_delay:
				_trigger_sandworm(body)
				_cooldown_timer = cooldown
				# Reset all stay times on trigger
				_ball_stay_times.clear()
				break

func _on_body_entered(body: Node) -> void:
	if body is Ball:
		_ball_stay_times[body] = 0.0

func _on_body_exited(body: Node) -> void:
	if body is Ball:
		_ball_stay_times.erase(body)

func _trigger_sandworm(target: Ball) -> void:
	# 1. Pull towards center
	var dir_to_center = (_avg_center - target.global_position).normalized()
	if target is RigidBody2D:
		target.apply_central_impulse(dir_to_center * pull_force)
	
	# 2. Bind (Freeze)
	if target.has_method("apply_forced_freeze"):
		target.apply_forced_freeze(bind_duration)
		
	# 3. Apply Bleed
	if target.has_method("apply_gutted"):
		# 3 stacks, 3 seconds duration, damage based on stacks
		target.apply_gutted(bleed_stacks, 3.0, 4.0, 0.2, 5)
		
	# Visual Feedback
	_spawn_visual_effect()

func _spawn_visual_effect() -> void:
	# A quick dark brown pulse at the center to simulate the sandworm mouth
	if _gm and _gm.has_method("_spawn_world_effect_pulse"):
		_gm.call("_spawn_world_effect_pulse", _avg_center, Color(0.4, 0.25, 0.1, 0.9), 120.0, 0.5)
	
	# Camera shake for impact
	var camera = get_viewport().get_camera_2d()
	if camera and camera.has_method("apply_shake"):
		camera.apply_shake(0.3)
