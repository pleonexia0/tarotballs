extends RigidBody2D
class_name ToxicSpore

var source_ball: Ball = null
var team_id: int = -1
var max_hp: float = 5.0
var current_hp: float = 5.0
var impact_damage: float = 3.0
var poison_damage: float = 2.0
var poison_duration: float = 2.0
var ball_radius: float = 12.0
var is_dead: bool = false

func _ready() -> void:
	# Layer 32 for summons, Mask 1 (Balls) + 4 (Walls)
	collision_layer = 32
	collision_mask = 5
	
	# Physics setup
	mass = 0.4
	gravity_scale = 0.0
	lock_rotation = false
	contact_monitor = true
	max_contacts_reported = 4
	
	var physics_mat := PhysicsMaterial.new()
	physics_mat.bounce = 0.8
	physics_mat.friction = 0.1
	physics_material_override = physics_mat
	
	# Shape
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = ball_radius
	shape.shape = circle
	add_child(shape)
	
	add_to_group("toxic_spores")
	add_to_group("summons")
	
	body_entered.connect(_on_body_entered)
	
	# Initial random movement
	apply_central_impulse(Vector2.RIGHT.rotated(randf() * TAU) * 200.0)

func _physics_process(_delta: float) -> void:
	if is_dead:
		return
	queue_redraw()

func _draw() -> void:
	# Glow
	draw_circle(Vector2.ZERO, ball_radius + 4.0, Color(0.4, 0.8, 0.2, 0.2))
	# Body
	draw_circle(Vector2.ZERO, ball_radius, Color(0.3, 0.6, 0.1, 0.9))
	# Core
	draw_circle(Vector2.ZERO, ball_radius * 0.6, Color(0.5, 1.0, 0.3, 1.0))
	
	# HP Bar simple
	var bar_width = ball_radius * 2.0
	var hp_ratio = current_hp / max_hp
	draw_rect(Rect2(-bar_width/2, -ball_radius - 8, bar_width, 3), Color(0.2, 0.2, 0.2, 0.8))
	draw_rect(Rect2(-bar_width/2, -ball_radius - 8, bar_width * hp_ratio, 3), Color(0.4, 1.0, 0.2, 0.9))

func take_damage(amount: float, _attacker: Node = null) -> void:
	if is_dead:
		return
	current_hp -= amount
	if current_hp <= 0:
		die()

func die() -> void:
	if is_dead:
		return
	is_dead = true
	# Visual effect could go here
	queue_free()

func _on_body_entered(body: Node) -> void:
	if is_dead:
		return
		
	if body is Ball:
		var target_ball: Ball = body
		if target_ball.team_id != team_id and not target_ball.is_dead:
			# Deal damage
			var attacker = source_ball if is_instance_valid(source_ball) else self
			target_ball.take_damage(impact_damage, attacker, false, true)
			# Apply poison
			target_ball.apply_poison(poison_damage, poison_duration)
			
			# Take damage on impact (spores are fragile)
			take_damage(1.5)
	elif body is StaticBody2D:
		# Bounce effect or wall damage? Spores take minor damage from walls to limit lifetime
		take_damage(0.2)

func is_hostile_to_ball(other: Ball) -> bool:
	return other.team_id != team_id
