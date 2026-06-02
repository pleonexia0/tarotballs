extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 290.0
var team_id: int = 0
var damage_per_tick: float = 1.2
var tick_interval: float = 0.35
var duration: float = 1.8
var push_force: float = 550.0
var max_hits_per_target: int = 3

var _timer: float = 0.0
var _tick_timer: float = 0.0
var _target_hits: Dictionary = {} # Ball -> int
var _source_ball: Node2D = null

func setup_cyclone(dir: Vector2, team: int, stats: Dictionary, source: Node2D) -> void:
	direction = dir.normalized()
	team_id = team
	_source_ball = source
	
	damage_per_tick = float(stats.get("damage_per_tick", 1.2))
	tick_interval = float(stats.get("tick_interval", 0.35))
	duration = float(stats.get("duration", 1.8))
	speed = float(stats.get("projectile_speed", 290.0))
	push_force = float(stats.get("push_force", 550.0))
	max_hits_per_target = int(stats.get("max_hits", 3))
	
	rotation = direction.angle()

func _ready() -> void:
	add_to_group("projectiles")
	collision_layer = 0
	collision_mask = 1 | 2 # Balls and Projectiles
	
	# Add visual representation (simple spinning arcs)
	var particles = CPUParticles2D.new()
	particles.amount = 30
	particles.lifetime = 0.6
	particles.explosiveness = 0.1
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 40.0
	particles.initial_velocity_max = 80.0
	particles.orbit_velocity_min = 2.0
	particles.orbit_velocity_max = 4.0
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 5.0
	particles.color = Color(0.8, 0.95, 1.0, 0.6)
	add_child(particles)
	particles.emitting = true
	
	# Add collision shape
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 90.0 # Doubled from 45.0
	shape.shape = circle
	add_child.call_deferred(shape)

func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= duration:
		queue_free()
		return
		
	position += direction * speed * delta
	
	_tick_timer -= delta
	if _tick_timer <= 0:
		_apply_aoe_damage()
		_tick_timer = tick_interval
		
	_deflect_projectiles()

func _apply_aoe_damage() -> void:
	for body in get_overlapping_bodies():
		if body is Ball and body.team_id != team_id and not body.is_dead:
			var hits = _target_hits.get(body, 0)
			if hits < max_hits_per_target:
				body.take_damage(damage_per_tick, _source_ball, false, true)
				_target_hits[body] = hits + 1
				
				# Push effect
				if body is RigidBody2D:
					body.apply_central_impulse(direction * push_force * 0.2)

func _deflect_projectiles() -> void:
	for area in get_overlapping_areas():
		if area.is_in_group("projectiles") and area != self:
			# Check if it's an enemy projectile (usually projectiles have a team_id or source)
			var proj_team = area.get("team_id")
			if proj_team != null and proj_team != team_id:
				# Deflect: change its direction slightly away from cyclone center or just kill it if it's "small"
				# For simplicity, if it's small (we'll assume based on some property or just all for now), we deflect
				if area.has_method("deflect"):
					area.call("deflect", direction)
				else:
					# Generic deflection: push it away
					var push_dir = (area.global_position - global_position).normalized()
					var current_dir = area.get("direction")
					if current_dir is Vector2:
						area.set("direction", (current_dir + push_dir * 0.5).normalized())
