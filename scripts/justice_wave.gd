extends Area2D
class_name JusticeWave

var velocity: Vector2 = Vector2.ZERO
var damage: float = 8.0
var knockback: float = 660.0
var source_ball: Ball = null
var max_distance: float = -1.0
var wave_radius: float = 22.0
var _travelled_distance: float = 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 37
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = wave_radius
	shape.shape = circle
	add_child(shape)

func _physics_process(delta: float) -> void:
	var movement: Vector2 = velocity * delta
	position += movement
	_travelled_distance += movement.length()
	if max_distance >= 0.0 and _travelled_distance >= max_distance:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var direction: Vector2 = velocity.normalized()
	if direction.length_squared() <= 0.001:
		direction = Vector2.RIGHT
	draw_set_transform(Vector2.ZERO, direction.angle(), Vector2.ONE)
	draw_arc(Vector2.ZERO, wave_radius * 1.55, -0.98, 0.98, 20, Color(1.0, 0.94, 0.76, 0.92), wave_radius * 0.72, true)
	draw_arc(Vector2.ZERO, wave_radius * 1.18, -0.88, 0.88, 18, Color(1.0, 1.0, 1.0, 0.42), wave_radius * 0.20, true)
	draw_circle(Vector2.RIGHT * wave_radius * 1.35, wave_radius * 0.16, Color(1.0, 1.0, 1.0, 0.96))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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
	if bool(target.get("is_dead")):
		return false
	var attacker: Ball = source_ball if is_instance_valid(source_ball) else null
	if target is Ball:
		var ball_target: Ball = target
		if attacker != null and not attacker.is_hostile_to_ball(ball_target):
			return false
		if ball_target.try_justice_block_from_point(global_position, damage, attacker, knockback):
			queue_free()
			return true
		if not ball_target.take_damage(damage, attacker):
			queue_free()
			return true
		var push_dir: Vector2 = velocity.normalized()
		if push_dir.length_squared() > 0.001:
			var final_knockback: float = knockback
			if ball_target.is_sun_type or ball_target.is_moon_type or ball_target.is_hanged_man_type:
				final_knockback *= 1.35
				ball_target.apply_root(0.18)
			if ball_target.has_method("apply_external_impulse"):
				ball_target.apply_external_impulse(push_dir * final_knockback)
			else:
				ball_target.apply_central_impulse(push_dir * final_knockback)
		queue_free()
		return true
	if target is EmpressSpawnling and attacker != null and not attacker.is_hostile_to_spawnling(target):
		return false
	target.take_damage(damage, attacker)
	queue_free()
	return true
