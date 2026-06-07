extends Area2D
class_name MolassesBomb

var team_id: int = -1
var explosion_damage: float = 15.0
var explosion_radius: float = 60.0
var puddle_radius: float = 60.0
var puddle_duration: float = 60.0
var slow_multiplier: float = 0.7
var source_ball: Ball = null

var bomb_radius: float = 30.0 # Slightly larger than halved ball radius (20.0)

func setup_bomb(team: int, damage: float, exp_rad: float, p_rad: float, p_dur: float, slow: float, source: Ball) -> void:
	team_id = team
	explosion_damage = damage
	explosion_radius = exp_rad
	puddle_radius = p_rad
	puddle_duration = p_dur
	slow_multiplier = slow
	source_ball = source
	
	# Set up collision - detection only
	collision_layer = 0
	collision_mask = 1 # Balls are on layer 1
	
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = bomb_radius
	shape.shape = circle
	add_child(shape)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Initial check in case a ball is already there
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body: Node) -> void:
	if body is Ball and body.team_id != team_id and not body.is_dead:
		call_deferred("explode")

func explode() -> void:
	# 1. Visual effect
	if is_instance_valid(source_ball):
		source_ball.call("_spawn_world_effect_pulse", global_position, Color(0.3, 0.15, 0.0, 0.9), explosion_radius, 0.4)
	
	# 2. Damage nearby enemies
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
	
	# 3. Spawn puddle
	var puddle_script: GDScript = load("res://scripts/molasses_puddle.gd")
	var puddle: Area2D = Area2D.new()
	puddle.set_script(puddle_script)
	puddle.global_position = global_position
	puddle.call("setup_puddle",
		team_id, 
		puddle_radius, 
		slow_multiplier, 
		puddle_duration, 
		source_ball
	)
	get_parent().add_child(puddle)
	
	queue_free()

func _draw() -> void:
	# Draw the bomb - a dark brown, viscous-looking sphere with some "wick" or "fizz"
	var base_color: Color = Color(0.15, 0.08, 0.0, 1.0)
	var highlight_color: Color = Color(0.3, 0.15, 0.05, 1.0)
	
	# Main body
	draw_circle(Vector2.ZERO, bomb_radius, base_color)
	draw_circle(Vector2.ZERO, bomb_radius * 0.8, highlight_color)
	
	# Outer rim
	draw_arc(Vector2.ZERO, bomb_radius, 0.0, TAU, 32, Color(0.1, 0.05, 0.0, 1.0), 2.0, true)
	
	# Fizzing effect
	var time: float = Time.get_ticks_msec() * 0.001
	var fizz_count: int = 3
	for i in range(fizz_count):
		var angle: float = float(i) * TAU / float(fizz_count) + time * 3.0
		var fizz_pos: Vector2 = Vector2.RIGHT.rotated(angle) * (bomb_radius + 5.0 + 3.0 * sin(time * 10.0 + float(i)))
		draw_circle(fizz_pos, 3.0, Color(1.0, 0.5, 0.0, 0.8))
