extends Area2D
class_name BeeNeedleProjectile

var source_ball: Ball = null
var target_ball: Ball = null
var velocity: Vector2 = Vector2.ZERO
var speed: float = 780.0
var turn_speed: float = 8.5
var damage: float = 1.0
var poison_damage: float = 2.8
var poison_duration: float = 2.4
var radius: float = 5.0
var lifetime: float = 2.2
var _travel_angle_offset: float = 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 37
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child.call_deferred(shape)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	
	var final_target = target_ball
	var final_turn_speed = turn_speed
	if has_meta("homing_target") and is_instance_valid(get_meta("homing_target")):
		final_target = get_meta("homing_target")
		final_turn_speed = float(get_meta("homing_strength", turn_speed))
	
	if is_instance_valid(final_target) and not final_target.is_dead:
		var desired_velocity: Vector2 = (final_target.global_position - global_position).normalized() * speed
		if velocity.length_squared() <= 0.001:
			velocity = desired_velocity
		else:
			velocity = velocity.lerp(desired_velocity, clampf(final_turn_speed * delta, 0.0, 1.0))
	position += velocity * delta
	queue_redraw()

func _draw() -> void:
	var draw_direction := velocity.normalized()
	if draw_direction.length_squared() <= 0.001:
		draw_direction = Vector2.RIGHT
	draw_set_transform(Vector2.ZERO, draw_direction.angle() + _travel_angle_offset, Vector2.ONE)
	draw_line(Vector2(-8.0, 0.0), Vector2(7.0, 0.0), Color(0.92, 0.92, 0.34, 0.95), 2.0)
	draw_line(Vector2(-4.0, -2.5), Vector2(2.5, 0.0), Color(0.46, 0.26, 0.06, 0.95), 1.4)
	draw_line(Vector2(-4.0, 2.5), Vector2(2.5, 0.0), Color(0.46, 0.26, 0.06, 0.95), 1.4)
	draw_circle(Vector2(7.0, 0.0), 2.6, Color(0.24, 0.18, 0.08, 1.0))
	draw_circle(Vector2(7.0, 0.0), 1.2, Color(0.98, 0.82, 0.22, 0.96))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func set_launch_direction(direction: Vector2, angle_offset: float = 0.0) -> void:
	var resolved_direction := direction
	if resolved_direction.length_squared() <= 0.001:
		resolved_direction = Vector2.RIGHT
	velocity = resolved_direction.normalized() * speed
	_travel_angle_offset = angle_offset

func _on_body_entered(body: Node) -> void:
	if body == source_ball or is_queued_for_deletion():
		return
	if _try_damage_target(body):
		return
	if body is StaticBody2D or (body is RigidBody2D and body != source_ball):
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area == source_ball or is_queued_for_deletion():
		return
	_try_damage_target(area)

func _try_damage_target(target: Node) -> bool:
	if not target.has_method("take_damage"):
		return false
	var attacker: Ball = source_ball if is_instance_valid(source_ball) else null
	if target is Ball:
		var ball_target: Ball = target
		if ball_target.is_dead:
			return false
		if attacker != null and not attacker.is_hostile_to_ball(ball_target):
			return false
		if ball_target.try_justice_block_from_point(global_position, damage, attacker, 120.0):
			queue_free()
			return true
		if not ball_target.take_damage(damage, attacker):
			queue_free()
			return true
		ball_target.apply_poison(poison_damage, poison_duration)
		if ball_target.has_method("_spawn_contact_effect_pulse"):
			ball_target._spawn_contact_effect_pulse(Color(0.56, 1.0, 0.46, 0.88), ball_target.ball_radius * 1.15)
	elif target is EmpressSpawnling:
		var spawnling_target: EmpressSpawnling = target
		if spawnling_target.is_dead:
			return false
		if attacker != null and not attacker.is_hostile_to_spawnling(spawnling_target):
			return false
		spawnling_target.take_damage(damage + poison_damage * 0.45, attacker)
	else:
		target.take_damage(damage, attacker)
	queue_free()
	return true
