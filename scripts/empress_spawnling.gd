extends Area2D
class_name EmpressSpawnling

var source_ball: Ball = null
var target_ball: Ball = null
var attached_ball: Ball = null

var max_hp: float = 7.0
var current_hp: float = 7.0
var move_speed: float = 210.0
var acceleration: float = 820.0
var ball_radius: float = 14.0
var impact_damage: float = 0.5
var attach_damage_per_second: float = 4.0
var attach_duration: float = 2.2

var is_dead: bool = false
var can_split: bool = true

var _velocity: Vector2 = Vector2.ZERO
var _attach_timer: float = 0.0
var _attach_offset: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _forced_freeze_timer: float = 0.0
var _forced_freeze_release_impulse: Vector2 = Vector2.ZERO

func _ready() -> void:
	collision_layer = 32
	collision_mask = 0
	add_to_group("empress_spawnlings")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = ball_radius
	shape.shape = circle
	add_child(shape)
	_attach_timer = attach_duration

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _forced_freeze_timer > 0.0:
		_forced_freeze_timer = maxf(0.0, _forced_freeze_timer - delta)
		_velocity = Vector2.ZERO
		if _forced_freeze_timer <= 0.0 and _forced_freeze_release_impulse.length_squared() > 0.001:
			_velocity += _forced_freeze_release_impulse
			_forced_freeze_release_impulse = Vector2.ZERO
		queue_redraw()
		return
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if is_instance_valid(attached_ball):
		if attached_ball.is_dead:
			queue_free()
			return
		_attach_timer -= delta
		if _attach_timer <= 0.0:
			_check_swarm_throne_split()
			queue_free()
			return
		global_position = attached_ball.global_position + _attach_offset
		var attacker: Ball = source_ball if is_instance_valid(source_ball) else null
		if attacker != null and not attacker.is_hostile_to_ball(attached_ball):
			queue_free()
			return
		attached_ball.take_damage(attach_damage_per_second * delta, attacker, false, true)
		queue_redraw()
		return

	if not is_instance_valid(target_ball) or target_ball.is_dead or target_ball == source_ball or (is_instance_valid(source_ball) and not source_ball.is_hostile_to_ball(target_ball)):
		target_ball = _find_nearest_enemy_ball()
	if not is_instance_valid(target_ball):
		global_position += _velocity * delta
		_velocity *= 0.92
		queue_redraw()
		return

	var to_target: Vector2 = target_ball.global_position - global_position
	if to_target.length_squared() > 0.001:
		var desired_velocity: Vector2 = to_target.normalized() * move_speed
		_velocity = _velocity.move_toward(desired_velocity, acceleration * delta)
	global_position += _velocity * delta
	_clamp_to_arena()
	_try_attach_to_enemy()
	queue_redraw()

func _clamp_to_arena() -> void:
	var left := -350.0
	var right := 350.0
	var top := -350.0
	var bottom := 350.0
	# Try to find actual boundaries if they exist
	var boundaries = get_tree().get_nodes_in_group("arena_boundary")
	if not boundaries.is_empty():
		# This is a bit expensive for every spawnling, so we use a simplified version
		# based on the standard 700x700 arena if we can't easily find GameManager
		pass
	
	var margin := ball_radius
	global_position.x = clampf(global_position.x, left + margin, right - margin)
	global_position.y = clampf(global_position.y, top + margin, bottom - margin)

func apply_forced_freeze(duration: float, release_impulse: Vector2 = Vector2.ZERO) -> bool:
	if duration <= 0.0:
		_forced_freeze_timer = 0.0
		return true
	if is_dead:
		return false
	_forced_freeze_timer = maxf(_forced_freeze_timer, duration)
	_forced_freeze_release_impulse = release_impulse
	_velocity = Vector2.ZERO
	return true

func _try_attach_to_enemy() -> void:
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other == source_ball or other.is_dead or (is_instance_valid(source_ball) and not source_ball.is_hostile_to_ball(other)):
			continue
		var distance: float = global_position.distance_to(other.global_position)
		if distance > other.ball_radius + ball_radius:
			continue
		_attach_to(other)
		return

func _attach_to(target: Ball) -> void:
	var attacker: Ball = source_ball if is_instance_valid(source_ball) else null
	if target.try_justice_block_from_point(global_position, impact_damage, attacker, move_speed * 0.95):
		queue_free()
		return
	attached_ball = target
	target_ball = target
	_attach_timer = attach_duration
	var offset_dir: Vector2 = global_position - target.global_position
	if offset_dir.length_squared() <= 0.001:
		offset_dir = Vector2.RIGHT.rotated(randf() * TAU)
	else:
		offset_dir = offset_dir.normalized()
	_attach_offset = offset_dir * maxf(target.ball_radius - ball_radius * 0.2, target.ball_radius * 0.55)
	target.take_damage(impact_damage, attacker)
	_velocity = Vector2.ZERO
	queue_redraw()

func _find_nearest_enemy_ball() -> Ball:
	var nearest: Ball = null
	var nearest_dist: float = INF
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other == source_ball or other.is_dead or (is_instance_valid(source_ball) and not source_ball.is_hostile_to_ball(other)):
			continue
		var distance: float = global_position.distance_to(other.global_position)
		if distance < nearest_dist:
			nearest_dist = distance
			nearest = other
	return nearest

func take_damage(amount: float, _from_ball: Ball = null) -> void:
	if is_dead:
		return
	current_hp = maxf(0.0, current_hp - amount)
	_flash_timer = 0.08
	queue_redraw()
	if current_hp <= 0.0:
		is_dead = true
		_check_swarm_throne_split()
		queue_free()

func _check_swarm_throne_split() -> void:
	if is_instance_valid(source_ball) and source_ball.get("has_empress_swarm_throne") and can_split:
		_trigger_swarm_explosion()

func _trigger_swarm_explosion() -> void:
	if is_instance_valid(attached_ball):
		attached_ball.take_damage(5.0, source_ball)
	
	for i in range(2):
		var new_spawnling = load("res://scripts/empress_spawnling.gd").new()
		new_spawnling.source_ball = source_ball
		new_spawnling.global_position = global_position
		new_spawnling.move_speed = move_speed * 1.5
		new_spawnling.ball_radius = ball_radius * 0.7
		new_spawnling.can_split = false
		new_spawnling.attach_duration = attach_duration * 0.6
		get_parent().add_child(new_spawnling)
		var dir = Vector2.from_angle(randf() * TAU)
		new_spawnling._velocity = dir * 300.0

func _draw() -> void:
	var body_color: Color = Color(0.86, 0.74, 0.34, 0.92)
	var core_color: Color = Color(1.0, 0.94, 0.74, 0.95)
	if is_instance_valid(attached_ball):
		body_color = Color(0.95, 0.58, 0.34, 0.96)
		core_color = Color(1.0, 0.86, 0.62, 1.0)
	elif is_instance_valid(target_ball):
		body_color = Color(0.82, 0.66, 0.30, 0.92)
	if _flash_timer > 0.0:
		body_color = Color(1.0, 1.0, 1.0, 0.98)
	draw_circle(Vector2.ZERO, ball_radius, body_color)
	draw_arc(Vector2.ZERO, ball_radius, 0.0, TAU, 28, Color(1.0, 0.98, 0.86, 0.9), 2.0, true)
	draw_circle(Vector2.ZERO, ball_radius * 0.46, core_color)
	var hp_ratio: float = 1.0
	if max_hp > 0.0:
		hp_ratio = clampf(current_hp / max_hp, 0.0, 1.0)
	draw_arc(Vector2.ZERO, ball_radius + 3.0, -PI * 0.5, -PI * 0.5 + TAU * hp_ratio, 24, Color(0.98, 0.48, 0.32, 0.9), 2.0, true)
