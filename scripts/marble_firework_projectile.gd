extends Area2D
class_name MarbleFireworkProjectile

var source_ball: Ball = null
var velocity: Vector2 = Vector2.ZERO
var speed: float = 560.0
var damage: float = 1.35
var radius: float = 6.0
var lifetime: float = 2.8
var max_ricochets: int = 7
var _remaining_ricochets: int = 0
var _spin: float = 0.0
var _hit_cooldowns: Dictionary = {}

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
	_remaining_ricochets = max_ricochets

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	_spin += delta * 10.0
	position += velocity * delta
	
	# Homing logic from meta
	if has_meta("homing_target") and is_instance_valid(get_meta("homing_target")):
		var target = get_meta("homing_target")
		if not target.get("is_dead", false):
			var strength = float(get_meta("homing_strength", 2.0))
			var current_speed = velocity.length()
			var desired_velocity = (target.global_position - global_position).normalized() * current_speed
			velocity = velocity.lerp(desired_velocity, delta * strength)
			
	if not _hit_cooldowns.is_empty():
		var expired_ids: Array[int] = []
		for key_variant in _hit_cooldowns.keys():
			var key := int(key_variant)
			_hit_cooldowns[key] = maxf(0.0, float(_hit_cooldowns[key]) - delta)
			if float(_hit_cooldowns[key]) <= 0.0:
				expired_ids.append(key)
		for expired_id in expired_ids:
			_hit_cooldowns.erase(expired_id)
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 2.4, Color(1.0, 0.74, 0.22, 0.18))
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.48, 0.18, 0.94))
	draw_circle(Vector2.ZERO, radius * 0.55, Color(1.0, 0.92, 0.46, 0.96))
	for i in range(4):
		var angle := _spin + TAU * float(i) / 4.0
		var tip := Vector2.RIGHT.rotated(angle) * (radius + 6.0)
		draw_line(Vector2.ZERO, tip, Color(1.0, 0.86, 0.40, 0.66), 1.6)

func set_launch_direction(direction: Vector2) -> void:
	var resolved_direction := direction
	if resolved_direction.length_squared() <= 0.001:
		resolved_direction = Vector2.RIGHT.rotated(randf() * TAU)
	velocity = resolved_direction.normalized() * speed

func _on_body_entered(body: Node) -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(source_ball) and body == source_ball:
		return
	if _try_damage_target(body):
		return
	if body is StaticBody2D or body is RigidBody2D:
		_ricochet_from_node(body)

func _on_area_entered(area: Area2D) -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(source_ball) and area == source_ball:
		return
	_try_damage_target(area)

func _try_damage_target(target: Node) -> bool:
	if not target.has_method("take_damage"):
		return false
	
	var attacker: Ball = source_ball if is_instance_valid(source_ball) else null
	
	# Hostility check helper
	var is_hostile := true
	if attacker != null:
		if target is Ball:
			is_hostile = attacker.is_hostile_to_ball(target)
		elif target.has_method("is_hostile_to_ball"):
			is_hostile = target.is_hostile_to_ball(attacker)
		elif target.get("team_id") != null:
			is_hostile = int(target.get("team_id")) != attacker.team_id
	elif target.get("team_id") != null:
		# Without attacker, everything is hostile to everything? 
		# Or maybe we assume it belongs to the team that spawned it.
		pass

	if not is_hostile:
		return false
		
	# Death check
	if target.get("is_dead") == true:
		return false
			
	var target_id := target.get_instance_id()
	if _hit_cooldowns.has(target_id):
		return true # Still count as hit to prevent passing through
		
	_hit_cooldowns[target_id] = 0.22
	
	# Block check (only for Balls)
	if target is Ball:
		if target.has_method("try_justice_block_from_point") and target.try_justice_block_from_point(global_position, damage, attacker, 110.0):
			_ricochet_from_point(target.global_position)
			return true
			
	# Apply damage
	target.take_damage(damage, attacker)
	
	# Visual feedback
	if target.has_method("_spawn_contact_effect_pulse"):
		target.call("_spawn_contact_effect_pulse", Color(1.0, 0.62, 0.18, 0.88), 15.0)
	
	# Ricochet
	var target_pos := global_position
	if target is Node2D:
		target_pos = target.global_position
	_ricochet_from_point(target_pos)
	return true

func _ricochet_from_node(node: Node) -> void:
	var current_dir := velocity.normalized()
	var away_direction := -current_dir # Default to 180-degree bounce
	if node is Node2D:
		var node_2d: Node2D = node as Node2D
		var diff: Vector2 = global_position - node_2d.global_position
		if diff.length_squared() > 0.001:
			away_direction = diff.normalized()
	
	_ricochet_from_point(global_position - away_direction * 12.0)

func _ricochet_from_point(point: Vector2) -> void:
	var away_direction := (global_position - point).normalized()
	if away_direction.length_squared() <= 0.001:
		away_direction = velocity.normalized().rotated(randf_range(-1.7, 1.7))
	if away_direction.length_squared() <= 0.001:
		away_direction = Vector2.RIGHT.rotated(randf() * TAU)
	var chaos := randf_range(-0.72, 0.72)
	velocity = away_direction.rotated(chaos) * speed
	_remaining_ricochets -= 1
	if _remaining_ricochets <= 0:
		queue_free()
