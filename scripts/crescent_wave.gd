extends Area2D
class_name CrescentWave

var velocity: Vector2 = Vector2.ZERO
var damage: float = 6.0
var source_ball: Ball = null
var wave_radius: float = 45.0 # Wider than JusticeWave
var _travelled_distance: float = 0.0
var max_distance: float = 1200.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 32 # 1 is Ball, 32 is often used for other entities/spawnlings
	
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = wave_radius * 0.4
	capsule.height = wave_radius * 2.2
	shape.shape = capsule
	# Rotate capsule to be perpendicular to movement
	shape.rotation = PI/2
	add_child.call_deferred(shape)

func setup_wave(dir: Vector2, team: int, dmg: float, speed: float, source: Ball) -> void:
	velocity = dir.normalized() * speed
	damage = dmg
	source_ball = source
	rotation = dir.angle()
	
	# Color depends on team
	modulate = Color(0.6, 0.9, 1.0) if team == 0 else Color(1.0, 0.6, 0.6)

func _physics_process(delta: float) -> void:
	# Homing logic from meta
	if has_meta("homing_target") and is_instance_valid(get_meta("homing_target")):
		var target = get_meta("homing_target")
		if not target.get("is_dead"):
			var strength = float(get_meta("homing_strength", 2.0))
			var current_speed = velocity.length()
			var desired_velocity = (target.global_position - global_position).normalized() * current_speed
			velocity = velocity.lerp(desired_velocity, delta * strength)
			rotation = velocity.angle()

	var movement: Vector2 = velocity * delta
	position += movement
	_travelled_distance += movement.length()
	if _travelled_distance >= max_distance:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	# Draw a wider crescent wave
	var color := Color(1.0, 1.0, 1.0, 0.8)
	var glow_color := modulate
	glow_color.a = 0.4
	
	# Main arc
	draw_arc(Vector2.ZERO, wave_radius, -1.2, 1.2, 32, color, 6.0, true)
	# Inner glow
	draw_arc(Vector2.ZERO, wave_radius - 4.0, -1.1, 1.1, 28, glow_color, 12.0, true)
	# Sharper tips
	draw_circle(Vector2.RIGHT.rotated(-1.2) * wave_radius, 3.0, color)
	draw_circle(Vector2.RIGHT.rotated(1.2) * wave_radius, 3.0, color)

func _on_body_entered(body: Node) -> void:
	if body == source_ball or is_queued_for_deletion():
		return
	_try_damage_target(body)

func _on_area_entered(area: Area2D) -> void:
	if area == source_ball or is_queued_for_deletion():
		return
	_try_damage_target(area)

func _try_damage_target(target: Node) -> bool:
	if not target.has_method("take_damage"):
		return false
	
	# Team check
	var attacker: Ball = source_ball if is_instance_valid(source_ball) else null
	if target is Ball:
		if attacker != null and not attacker.is_hostile_to_ball(target):
			return false
	elif target is EmpressSpawnling:
		if attacker != null and not attacker.is_hostile_to_spawnling(target):
			return false
	elif target.has_method("is_ally_with_ball") and attacker != null:
		if target.call("is_ally_with_ball", attacker):
			return false
	elif target.get("team_id") != null and attacker != null:
		if target.get("team_id") == attacker.team_id:
			return false

	# Apply damage
	if target.has_method("take_damage"):
		target.take_damage(damage, attacker)
		
		# Apply speed-scaled bleed if requested by meta.
		if has_meta("bleed_stacks") and target.has_method("apply_speed_bleed"):
			var bleed_stacks := int(get_meta("bleed_stacks"))
			target.apply_speed_bleed(bleed_stacks, 3.0, 5)
		
		# Visual feedback
		_spawn_hit_effect()
		
		# Disappear upon hitting any damageable target
		queue_free()
		return true
	
	return false

func _spawn_hit_effect() -> void:
	# Simple flash or pulse at hit location
	pass
