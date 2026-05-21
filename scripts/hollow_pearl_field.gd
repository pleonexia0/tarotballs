extends Node2D
class_name HollowPearlField

var source_ball: Ball = null
var radius: float = 124.0
var duration: float = 1.5
var capture_phase_duration: float = 0.8
var eject_speed_multiplier: float = 1.25
var _capture_timer: float = 0.8
var _captured_projectiles: Dictionary = {}
var _released: bool = false

func _ready() -> void:
	_capture_timer = capture_phase_duration

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	if not is_instance_valid(source_ball):
		queue_free()
		return
	if not _released:
		_capture_timer -= delta
		_bend_projectiles(delta)
		if _capture_timer <= 0.0:
			_release_projectiles()
	queue_redraw()

func _bend_projectiles(delta: float) -> void:
	if not is_instance_valid(source_ball):
		return
	for projectile_node in source_ball.get_tree().get_nodes_in_group("projectiles"):
		if not is_instance_valid(projectile_node) or not (projectile_node is Node2D):
			continue
		var projectile: Node2D = projectile_node
		if projectile.is_queued_for_deletion():
			continue
		var raw_source = projectile.get("source_ball")
		if not is_instance_valid(raw_source):
			continue
		var projectile_source: Ball = raw_source as Ball
		if projectile_source == source_ball:
			continue
		if not source_ball.is_hostile_to_ball(projectile_source):
			continue
		if global_position.distance_to(projectile.global_position) > radius:
			continue
		_captured_projectiles[projectile.get_instance_id()] = projectile
		var current_velocity := Vector2.ZERO
		var velocity_variant = projectile.get("velocity")
		if typeof(velocity_variant) == TYPE_VECTOR2:
			current_velocity = velocity_variant
		var to_center := (global_position - projectile.global_position).normalized()
		if to_center.length_squared() <= 0.001:
			to_center = Vector2.RIGHT.rotated(randf() * TAU)
		var speed := maxf(current_velocity.length(), 360.0)
		var bent_direction := current_velocity.normalized().lerp(to_center, clampf(3.2 * delta, 0.0, 1.0))
		if bent_direction.length_squared() <= 0.001:
			bent_direction = to_center
		projectile.set("velocity", bent_direction.normalized() * speed)

func _release_projectiles() -> void:
	_released = true
	var retarget: Ball = source_ball._find_nearest_enemy() if is_instance_valid(source_ball) else null
	for projectile_id_variant in _captured_projectiles.keys():
		var obj = _captured_projectiles[projectile_id_variant]
		if not is_instance_valid(obj):
			continue
		var projectile: Node2D = obj as Node2D
		if projectile == null or projectile.is_queued_for_deletion():
			continue
		var current_velocity := Vector2.ZERO
		var velocity_variant = projectile.get("velocity")
		if typeof(velocity_variant) == TYPE_VECTOR2:
			current_velocity = velocity_variant
		var eject_direction := Vector2.RIGHT.rotated(randf() * TAU)
		if current_velocity.length_squared() > 0.001:
			eject_direction = current_velocity.normalized().rotated(randf_range(-1.3, 1.3))
		var eject_velocity := eject_direction * maxf(current_velocity.length() * eject_speed_multiplier, 440.0)
		projectile.set("source_ball", source_ball)
		if projectile.get("target_ball") != null and is_instance_valid(retarget):
			projectile.set("target_ball", retarget)
		var speed_variant = projectile.get("speed")
		if typeof(speed_variant) == TYPE_FLOAT or typeof(speed_variant) == TYPE_INT:
			projectile.set("speed", maxf(float(speed_variant), eject_velocity.length()))
		if projectile.has_method("set_launch_direction"):
			projectile.callv("set_launch_direction", [eject_velocity.normalized()])
		projectile.set("velocity", eject_velocity)
	_captured_projectiles.clear()

func _draw() -> void:
	var life := clampf(duration / 1.5, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.04, 0.04, 0.06, 0.14 + life * 0.08))
	draw_circle(Vector2.ZERO, radius * 0.38, Color(0.18, 0.14, 0.24, 0.24))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 42, Color(0.54, 0.44, 0.78, 0.62), 3.0, true)
	for i in range(5):
		var spin := Time.get_ticks_msec() * 0.0038 + TAU * float(i) / 5.0
		var ring_pos := Vector2(cos(spin), sin(spin)) * radius * 0.52
		draw_circle(ring_pos, 5.5, Color(0.68, 0.62, 0.92, 0.44))
