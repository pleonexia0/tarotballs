extends Node2D

var team_id: int
var warning_duration: float
var active_duration: float
var radius: float
var pull_force: float

var _timer: float = 0.0
var _is_active: bool = false
var _gm: Node = null

func setup_vortex(team: int, warn: float, active: float, rad: float, force: float) -> void:
	team_id = team
	warning_duration = warn
	active_duration = active
	radius = rad
	pull_force = force
	_timer = warning_duration
	_is_active = false

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		# If match stops (transition), remove the vortex
		queue_free()
		return
		
	_timer -= delta
	
	if not _is_active:
		if _timer <= 0:
			_is_active = true
			_timer = active_duration
			# Active trigger effect
			if _gm and _gm.has_method("_spawn_world_effect_pulse"):
				_gm.call("_spawn_world_effect_pulse", global_position, Color(0.2, 0.1, 0.4, 0.8), radius * 0.5, 0.3)
	else:
		if _timer <= 0:
			queue_free()
			return
		_apply_pull(delta)
	
	queue_redraw()

func _apply_pull(_delta: float) -> void:
	for ball_node in get_tree().get_nodes_in_group("balls"):
		var ball := ball_node as Ball
		if not is_instance_valid(ball) or ball.is_dead:
			continue
		
		# Only pull enemy balls
		if ball.team_id == team_id:
			continue
			
		var to_center: Vector2 = global_position - ball.global_position
		var dist: float = to_center.length()
		
		if dist < radius:
			# Force decays with distance: stronger at center, weaker at edge
			# strength = 1.0 at center, 0.0 at edge
			var strength: float = 1.0 - (dist / radius)
			# Quadratic decay for "harder to escape at center" feel
			strength = strength * strength 
			
			var pull_dir: Vector2 = to_center.normalized()
			# Apply force (acceleration). Using a high multiplier because mass might vary.
			# apply_central_force expects Newtons. 
			ball.apply_central_force(pull_dir * pull_force * strength * ball.mass * 10.0)
			
			# Optional: slight drag to prevent extreme orbiting
			ball.linear_velocity *= (1.0 - 0.05 * strength)

func _draw() -> void:
	if not _is_active:
		# Warning phase: Pulsing shadow ring
		var warn_ratio: float = 1.0 - (_timer / warning_duration)
		var pulse: float = 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.01)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.1, 0.1, 0.1, 0.3 * warn_ratio * pulse), 4.0, true)
		# Shrinking inner ring to show timing
		draw_arc(Vector2.ZERO, radius * (1.0 - warn_ratio), 0.0, TAU, 48, Color(0.3, 0.2, 0.5, 0.4), 2.0, true)
	else:
		# Active phase: Swirling void
		var life_ratio: float = _timer / active_duration
		var alpha: float = 0.2 * life_ratio
		
		# Outer boundary
		draw_circle(Vector2.ZERO, radius, Color(0.05, 0.02, 0.1, alpha))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.4, 0.2, 0.7, alpha * 2.0), 3.0, true)
		
		# Swirling particles
		var time: float = Time.get_ticks_msec() * 0.001
		for i in range(5):
			var angle: float = time * 4.0 + (float(i) * TAU / 5.0)
			var dist_ratio: float = fmod(time * 0.5 + (float(i) * 0.2), 1.0)
			var p_pos: Vector2 = Vector2.RIGHT.rotated(angle) * radius * (1.0 - dist_ratio)
			draw_circle(p_pos, 4.0 * (1.0 - dist_ratio), Color(0.6, 0.4, 1.0, alpha * 3.0))
			
		# Center singularity
		draw_circle(Vector2.ZERO, 15.0 * life_ratio, Color(0, 0, 0, alpha * 4.0))
