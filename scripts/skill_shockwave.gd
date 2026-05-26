extends Node2D
class_name ArenaSkillShockwave

var source_ball: Ball = null
var radius: float = 215.0
var impulse: float = 2200.0
var projectile_impulse: float = 1500.0
var damage: float = 8.5
var duration: float = 0.42
var _did_fire: bool = false

func _ready() -> void:
	_fire()

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	queue_redraw()

func _fire() -> void:
	if _did_fire:
		return
	_did_fire = true
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other == source_ball or other.is_dead or (is_instance_valid(source_ball) and not source_ball.is_hostile_to_ball(other)):
			continue
		var offset: Vector2 = other.global_position - global_position
		var distance: float = offset.length()
		if distance <= 0.1 or distance > radius:
			continue
		var strength: float = 1.0 - (distance / radius)
		var final_strength: float = 0.32 + strength * 0.68
		other.take_damage(damage * final_strength, source_ball)
		if other.has_method("apply_external_impulse"):
			other.apply_external_impulse(offset.normalized() * impulse * final_strength)
		else:
			other.apply_central_impulse(offset.normalized() * impulse * final_strength)
	for spawnling_node in get_tree().get_nodes_in_group("empress_spawnlings"):
		if not (spawnling_node is EmpressSpawnling):
			continue
		var spawnling: EmpressSpawnling = spawnling_node
		if spawnling.is_dead or (is_instance_valid(source_ball) and not source_ball.is_hostile_to_spawnling(spawnling)):
			continue
		var spawnling_offset: Vector2 = spawnling.global_position - global_position
		var spawnling_distance: float = spawnling_offset.length()
		if spawnling_distance <= 0.1 or spawnling_distance > radius + spawnling.ball_radius:
			continue
		var spawnling_strength: float = 1.0 - (spawnling_distance / (radius + spawnling.ball_radius))
		var spawnling_final_strength: float = 0.38 + spawnling_strength * 0.62
		spawnling.take_damage(damage * spawnling_final_strength, source_ball)
	for projectile_node in get_tree().get_nodes_in_group("projectiles"):
		if not (projectile_node is Bullet):
			continue
		var projectile: Bullet = projectile_node
		if projectile.is_queued_for_deletion():
			continue
		var offset: Vector2 = projectile.global_position - global_position
		var distance: float = offset.length()
		if distance <= 0.1 or distance > radius:
			continue
		var strength: float = 1.0 - (distance / radius)
		var final_strength: float = 0.28 + strength * 0.72
		projectile.velocity += offset.normalized() * projectile_impulse * final_strength

func _draw() -> void:
	var progress := 1.0 - clampf(duration / 0.35, 0.0, 1.0)
	var draw_radius := lerpf(radius * 0.25, radius, progress)
	draw_circle(Vector2.ZERO, draw_radius * 0.72, Color(1.0, 0.92, 0.72, 0.10 * (1.0 - progress)))
	draw_arc(Vector2.ZERO, draw_radius, 0.0, TAU, 64, Color(1.0, 0.92, 0.65, 0.85), 5.0, true)
	draw_arc(Vector2.ZERO, maxf(draw_radius - 18.0, 8.0), 0.0, TAU, 64, Color(1.0, 0.72, 0.32, 0.55), 3.0, true)
