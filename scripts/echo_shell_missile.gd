extends Area2D
class_name EchoShellMissile

var source_ball: Ball = null
var target_ball: Ball = null
var velocity: Vector2 = Vector2.ZERO
var speed: float = 620.0
var turn_speed: float = 7.2
var damage: float = 1.8
var splash_damage: float = 1.1
var splash_radius: float = 82.0
var radius: float = 7.0
var lifetime: float = 2.5
var _trail_points: Array[Vector2] = []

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
	_trail_points.push_front(global_position)
	while _trail_points.size() > 7:
		_trail_points.pop_back()
	queue_redraw()

func _draw() -> void:
	for i in range(_trail_points.size()):
		var local_pos := _trail_points[i] - global_position
		var life := 1.0 - float(i) / float(maxi(1, _trail_points.size()))
		draw_circle(local_pos, radius * 0.7 * life, Color(0.54, 0.92, 1.0, 0.20 + life * 0.16))
	draw_circle(Vector2.ZERO, radius + 3.0, Color(0.56, 0.82, 1.0, 0.16))
	draw_circle(Vector2.ZERO, radius, Color(0.58, 0.82, 1.0, 0.92))
	draw_circle(Vector2.ZERO, radius * 0.48, Color(0.94, 0.98, 1.0, 0.96))

func set_launch_direction(direction: Vector2) -> void:
	var resolved_direction := direction
	if resolved_direction.length_squared() <= 0.001:
		resolved_direction = Vector2.RIGHT.rotated(randf() * TAU)
	velocity = resolved_direction.normalized() * speed

func _on_body_entered(body: Node) -> void:
	if body == source_ball or is_queued_for_deletion():
		return
	if body is Ball:
		_explode(body as Ball)
		return
	if body is StaticBody2D or body is RigidBody2D:
		_explode()

func _on_area_entered(area: Area2D) -> void:
	if area == source_ball or is_queued_for_deletion():
		return
	if area is EmpressSpawnling:
		_explode()

func _explode(primary_target: Ball = null) -> void:
	if is_queued_for_deletion():
		return
	var attacker: Ball = source_ball if is_instance_valid(source_ball) else null
	if attacker != null:
		for other_node in attacker.get_tree().get_nodes_in_group("balls"):
			if not (other_node is Ball):
				continue
			var other: Ball = other_node
			if other.is_dead or not attacker.is_hostile_to_ball(other):
				continue
			var dist := global_position.distance_to(other.global_position)
			if dist > splash_radius:
				continue
			var applied_damage := splash_damage
			if other == primary_target:
				applied_damage = damage
				if other.try_justice_block_from_point(global_position, applied_damage, attacker, 140.0):
					continue
			other.take_damage(applied_damage, attacker)
			other._spawn_contact_effect_pulse(Color(0.58, 0.88, 1.0, 0.86), other.ball_radius * 1.18)
		attacker._spawn_contact_effect_pulse(Color(0.60, 0.90, 1.0, 0.70), attacker.ball_radius * 1.25)
	queue_free()
