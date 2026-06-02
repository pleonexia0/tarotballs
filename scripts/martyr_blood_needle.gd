extends Area2D
class_name MartyrBloodNeedle

var source_team_id: int = -1
var velocity: Vector2 = Vector2.ZERO
var speed: float = 420.0
var turn_speed: float = 1.55
var damage: float = 2.2
var bleed_duration: float = 4.0
var bleed_base: float = 0.45
var bleed_speed: float = 0.2
var bleed_max_stacks: int = 3
var radius: float = 5.0
var lifetime: float = 2.1
var target_ball: Ball = null

func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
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

	if is_instance_valid(final_target) and not final_target.is_dead and final_target.team_id != source_team_id:
		var desired_velocity: Vector2 = (final_target.global_position - global_position).normalized() * speed
		if velocity.length_squared() <= 0.001:
			velocity = desired_velocity
		else:
			velocity = velocity.lerp(desired_velocity, clampf(final_turn_speed * delta, 0.0, 1.0))
	position += velocity * delta
	queue_redraw()

func _draw() -> void:
	var dir := velocity.normalized()
	if dir.length_squared() <= 0.001:
		dir = Vector2.RIGHT
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
	draw_line(Vector2(-9.0, 0.0), Vector2(8.0, 0.0), Color(0.78, 0.06, 0.12, 0.95), 2.4)
	draw_line(Vector2(-2.0, -2.4), Vector2(5.0, 0.0), Color(0.95, 0.68, 0.72, 0.95), 1.4)
	draw_line(Vector2(-2.0, 2.4), Vector2(5.0, 0.0), Color(0.95, 0.68, 0.72, 0.95), 1.4)
	draw_circle(Vector2(8.0, 0.0), 2.2, Color(0.95, 0.88, 0.90, 0.98))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func set_launch_direction(direction: Vector2) -> void:
	var resolved := direction
	if resolved.length_squared() <= 0.001:
		resolved = Vector2.RIGHT
	velocity = resolved.normalized() * speed

func _on_body_entered(body: Node) -> void:
	if not (body is Ball):
		return
	var ball: Ball = body
	if ball.is_dead or ball.team_id == source_team_id:
		return
	if not ball.take_damage(damage):
		queue_free()
		return
	ball.apply_gutted(1, bleed_duration, bleed_base, bleed_speed, bleed_max_stacks)
	if ball.has_method("_spawn_contact_effect_pulse"):
		ball.call("_spawn_contact_effect_pulse", Color(0.82, 0.12, 0.18, 0.88), ball.ball_radius * 1.1)
	queue_free()
