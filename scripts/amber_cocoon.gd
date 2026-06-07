extends Area2D
class_name AmberCocoon

var team_id: int = -1
var explosion_damage: float = 10.0
var explosion_radius: float = 80.0
var puddle_duration: float = 30.0
var slow_multiplier: float = 0.7
var shield_cooldown: float = 10.0
var source_ball: Ball = null

var cocoon_radius: float = 35.0

func setup_cocoon(team: int, damage: float, p_dur: float, slow: float, s_cd: float, source: Ball) -> void:
	team_id = team
	explosion_damage = damage
	puddle_duration = p_dur
	slow_multiplier = slow
	shield_cooldown = s_cd
	source_ball = source
	
	collision_layer = 0
	collision_mask = 1
	
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = cocoon_radius
	shape.shape = circle
	add_child(shape)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body: Node) -> void:
	if body is Ball and body.team_id != team_id and not body.is_dead:
		explode()

func explode() -> void:
	# 1. Visual effect - Golden shockwave
	if is_instance_valid(source_ball):
		source_ball.call("_spawn_world_effect_pulse", global_position, Color(1.0, 0.85, 0.4, 0.9), explosion_radius, 0.5)
	
	# 2. Damage and shockwave (clear projectiles)
	_trigger_golden_shockwave()
	
	# 3. Spawn golden syrup
	var syrup_script: GDScript = load("res://scripts/amber_syrup.gd")
	var syrup: Area2D = Area2D.new()
	syrup.set_script(syrup_script)
	syrup.global_position = global_position
	syrup.call("setup_syrup",
		team_id,
		explosion_radius,
		slow_multiplier,
		puddle_duration,
		shield_cooldown,
		source_ball
	)
	get_parent().add_child(syrup)
	
	queue_free()

func _trigger_golden_shockwave() -> void:
	# Damage enemies
	for other_node in get_tree().get_nodes_in_group("balls"):
		var other := other_node as Ball
		if not is_instance_valid(other) or other.is_dead:
			continue
		if is_instance_valid(source_ball) and not source_ball.is_hostile_to_ball(other):
			continue
		elif other.team_id == team_id:
			continue
			
		if global_position.distance_to(other.global_position) < explosion_radius + other.ball_radius:
			other.take_damage(explosion_damage, source_ball, false, true)
	
	# Clear enemy projectiles
	var projectiles = get_tree().get_nodes_in_group("projectiles")
	for p in projectiles:
		if not is_instance_valid(p): continue
		
		# Skip friendly projectiles
		var p_team = -1
		if p.has_method("get_team_id"):
			p_team = p.get_team_id()
		elif "source_ball" in p and is_instance_valid(p.source_ball):
			p_team = p.source_ball.team_id
			
		if p_team == team_id: continue
		
		if global_position.distance_to(p.global_position) < explosion_radius:
			if p.has_method("queue_free"):
				p.queue_free()

func _draw() -> void:
	# Draw the cocoon - a golden, translucent amber orb with a faint "embryo" inside
	var outer_color: Color = Color(1.0, 0.8, 0.2, 0.6)
	var inner_color: Color = Color(0.8, 0.5, 0.1, 0.9)
	
	# Main body
	draw_circle(Vector2.ZERO, cocoon_radius, outer_color)
	draw_circle(Vector2.ZERO, cocoon_radius * 0.7, inner_color)
	
	# Shine
	draw_circle(Vector2(-cocoon_radius * 0.3, -cocoon_radius * 0.3), cocoon_radius * 0.2, Color(1.0, 1.0, 0.8, 0.8))
	
	# Pulsing outline
	var time: float = Time.get_ticks_msec() * 0.001
	var pulse: float = 1.0 + 0.1 * sin(time * 4.0)
	draw_arc(Vector2.ZERO, cocoon_radius * pulse, 0.0, TAU, 32, Color(1.0, 0.9, 0.5, 0.8), 3.0, true)
