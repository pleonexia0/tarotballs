extends Node2D
class_name DarkVortexField

var source_ball: Ball = null
var radius: float = 96.0
var duration: float = 1.0
var reflect_speed_multiplier: float = 1.5
var _projectile_cooldowns: Dictionary = {}

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	if not _projectile_cooldowns.is_empty():
		var expired_ids: Array[int] = []
		for key_variant in _projectile_cooldowns.keys():
			var key := int(key_variant)
			_projectile_cooldowns[key] = maxf(0.0, float(_projectile_cooldowns[key]) - delta)
			if float(_projectile_cooldowns[key]) <= 0.0:
				expired_ids.append(key)
		for expired_id in expired_ids:
			_projectile_cooldowns.erase(expired_id)
	if not is_instance_valid(source_ball):
		queue_free()
		return
	for projectile_node in source_ball.get_tree().get_nodes_in_group("projectiles"):
		if not (projectile_node is Node2D):
			continue
		var projectile: Node2D = projectile_node
		if projectile.is_queued_for_deletion():
			continue
		if global_position.distance_to(projectile.global_position) > radius:
			continue
		var raw_source = projectile.get("source_ball")
		if not is_instance_valid(raw_source):
			continue
		var projectile_source: Ball = raw_source as Ball
		if projectile_source == source_ball:
			continue
		if not source_ball.is_hostile_to_ball(projectile_source):
			continue
		var projectile_id := projectile.get_instance_id()
		if _projectile_cooldowns.has(projectile_id):
			continue
		_projectile_cooldowns[projectile_id] = 0.25
		_reflect_projectile(projectile, projectile_source)
	queue_redraw()

func _reflect_projectile(projectile: Node2D, previous_source: Ball) -> void:
	var current_velocity := Vector2.ZERO
	var velocity_variant = projectile.get("velocity")
	if typeof(velocity_variant) == TYPE_VECTOR2:
		current_velocity = velocity_variant
	if current_velocity.length_squared() <= 0.001:
		current_velocity = (projectile.global_position - global_position).normalized() * 420.0
	if current_velocity.length_squared() <= 0.001:
		current_velocity = Vector2.RIGHT.rotated(randf() * TAU) * 420.0
	var new_velocity := -current_velocity * reflect_speed_multiplier
	projectile.set("source_ball", source_ball)
	var target_variant = projectile.get("target_ball")
	if target_variant != null and is_instance_valid(previous_source):
		projectile.set("target_ball", previous_source)
	var speed_variant = projectile.get("speed")
	if typeof(speed_variant) == TYPE_FLOAT or typeof(speed_variant) == TYPE_INT:
		projectile.set("speed", maxf(float(speed_variant) * reflect_speed_multiplier, new_velocity.length()))
	if projectile.has_method("set_launch_direction"):
		projectile.callv("set_launch_direction", [new_velocity.normalized()])
	projectile.set("velocity", new_velocity)
	if projectile.has_method("queue_redraw"):
		projectile.queue_redraw()
	if is_instance_valid(source_ball):
		source_ball._spawn_contact_effect_pulse(Color(0.40, 0.26, 0.58, 0.82), radius, 0.20)

func _draw() -> void:
	var life := clampf(duration / 1.0, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.08, 0.04, 0.10, 0.14 + life * 0.06))
	draw_circle(Vector2.ZERO, radius * 0.58, Color(0.18, 0.10, 0.24, 0.18 + life * 0.08))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(0.52, 0.34, 0.74, 0.74), 3.0, true)
	draw_arc(Vector2.ZERO, radius * 0.72, 0.0, TAU, 32, Color(0.22, 0.18, 0.34, 0.90), 2.0, true)
	for i in range(4):
		var spin := Time.get_ticks_msec() * 0.005 + TAU * float(i) / 4.0
		var swirl_pos := Vector2(cos(spin), sin(spin)) * radius * 0.44
		draw_circle(swirl_pos, 7.0, Color(0.64, 0.52, 0.86, 0.54))
