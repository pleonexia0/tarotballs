extends Area2D
class_name IronChestnutSpike

var source_ball: Ball = null
var velocity: Vector2 = Vector2.ZERO
var speed: float = 720.0
var damage: float = 1.2
var radius: float = 4.0
var lifetime: float = 0.9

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
	add_child(shape)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	position += velocity * delta
	
	# Homing logic from meta
	if has_meta("homing_target") and is_instance_valid(get_meta("homing_target")):
		var target = get_meta("homing_target")
		if not target.get("is_dead", false):
			var strength = float(get_meta("homing_strength", 2.0))
			var current_speed = velocity.length()
			var desired_velocity = (target.global_position - global_position).normalized() * current_speed
			velocity = velocity.lerp(desired_velocity, delta * strength)
	queue_redraw()

func _draw() -> void:
	var dir := velocity.normalized()
	if dir.length_squared() <= 0.001:
		dir = Vector2.RIGHT
	var right := Vector2(-dir.y, dir.x)
	var tip := dir * 10.0
	var back := -dir * 6.0
	draw_polygon(
		PackedVector2Array([tip, back + right * 3.0, back - right * 3.0]),
		PackedColorArray([Color(0.50, 0.38, 0.30, 0.96), Color(0.34, 0.24, 0.18, 0.96), Color(0.34, 0.24, 0.18, 0.96)])
	)

func set_launch_direction(direction: Vector2) -> void:
	var resolved := direction
	if resolved.length_squared() <= 0.001:
		resolved = Vector2.RIGHT.rotated(randf() * TAU)
	velocity = resolved.normalized() * speed

func _on_body_entered(body: Node) -> void:
	if body == source_ball or is_queued_for_deletion():
		return
	if _try_damage_target(body):
		return
	if body is StaticBody2D or body is RigidBody2D:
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
		if ball_target.try_justice_block_from_point(global_position, damage, attacker, 90.0):
			queue_free()
			return true
		ball_target.take_damage(damage, attacker)
		if ball_target.has_method("_spawn_contact_effect_pulse"):
			ball_target._spawn_contact_effect_pulse(Color(0.52, 0.42, 0.32, 0.88), ball_target.ball_radius * 1.06, 0.20)
		queue_free()
		return true
	if target is EmpressSpawnling:
		var spawnling_target: EmpressSpawnling = target
		if spawnling_target.is_dead:
			return false
		if attacker != null and not attacker.is_hostile_to_spawnling(spawnling_target):
			return false
		spawnling_target.take_damage(damage, attacker)
		queue_free()
		return true
	target.take_damage(damage, attacker)
	queue_free()
	return true
