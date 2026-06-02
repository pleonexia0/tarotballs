extends Area2D
class_name Bullet

var velocity: Vector2 = Vector2.ZERO
var damage: float = 4.0 # Nerfed from 5.0
var source_ball: Ball = null
var lifetime: float = 3.0
var can_split: bool = false

func _ready() -> void:
	# Bullets are on layer 8, mask 1 (balls), 4 (walls), and 32 (spawnlings)
	collision_layer = 8
	collision_mask = 37
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Add a collision shape so the Area2D actually works
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)

func _physics_process(delta: float) -> void:
	# Homing logic from meta
	if has_meta("homing_target") and is_instance_valid(get_meta("homing_target")):
		var target = get_meta("homing_target")
		if not target.get("is_dead", false):
			var strength = float(get_meta("homing_strength", 2.0))
			var current_speed = velocity.length()
			var desired_velocity = (target.global_position - global_position).normalized() * current_speed
			velocity = velocity.lerp(desired_velocity, delta * strength)

	position += velocity * delta
	lifetime -= delta
	if lifetime <= 0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 6.0, Color.YELLOW)
	draw_circle(Vector2.ZERO, 3.0, Color.WHITE)

func _on_body_entered(body: Node) -> void:
	if body == source_ball or is_queued_for_deletion():
		return
	if _try_damage_target(body):
		return
	if body is StaticBody2D or (body is RigidBody2D and body != source_ball):
		# Hit a wall or another physical object
		if can_split:
			_split_bullet()
		queue_free()

func _split_bullet() -> void:
	# Split into 3 smaller bullets
	var split_angles = [-0.4, 0.4]
	for angle in split_angles:
		var new_bullet = load("res://scripts/bullet.gd").new()
		new_bullet.global_position = global_position
		new_bullet.velocity = velocity.rotated(angle) * 0.8
		new_bullet.damage = damage * 0.5
		new_bullet.source_ball = source_ball
		new_bullet.can_split = false # Only split once
		new_bullet.scale = Vector2(0.6, 0.6)
		get_parent().add_child(new_bullet)

func _on_area_entered(area: Area2D) -> void:
	if area == source_ball or is_queued_for_deletion():
		return
	_try_damage_target(area)

func _try_damage_target(target: Node) -> bool:
	if not target.has_method("take_damage"):
		return false
	if bool(target.get("is_dead")):
		return false
	if target.get("is_chariot_type") and target.get("is_dashing"):
		return false
	var attacker = source_ball if is_instance_valid(source_ball) else null
	if target is Ball:
		var ball_target: Ball = target
		if attacker != null and not attacker.is_hostile_to_ball(ball_target):
			return false
		if ball_target.try_justice_block_from_point(global_position, damage, attacker, 150.0):
			queue_free()
			return true
		if not ball_target.take_damage(damage, attacker):
			queue_free()
			return true
	elif target is EmpressSpawnling:
		var spawnling_target: EmpressSpawnling = target
		if attacker != null and not attacker.is_hostile_to_spawnling(spawnling_target):
			return false
		target.take_damage(damage, attacker)
	else:
		target.take_damage(damage, attacker)
	if target is RigidBody2D:
		var push_dir = velocity.normalized()
		if target.has_method("apply_external_impulse"):
			target.apply_external_impulse(push_dir * 150.0)
		else:
			target.apply_central_impulse(push_dir * 150.0)
	
	if can_split:
		_split_bullet()
		
	queue_free()
	return true
