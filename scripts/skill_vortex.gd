extends Node2D
class_name ArenaSkillVortex

var source_ball: Ball = null
var radius: float = 170.0
var duration: float = 4.0
var pull_force: float = 8200.0
var projectile_pull: float = 6200.0
var inner_drag: float = 0.90
var dps: float = 3.6

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other == source_ball or other.is_dead or (is_instance_valid(source_ball) and not source_ball.is_hostile_to_ball(other)):
			continue
		var to_center: Vector2 = global_position - other.global_position
		var distance: float = to_center.length()
		if distance <= 1.0 or distance > radius:
			continue
		var strength: float = 1.0 - (distance / radius)
		other.apply_central_force(to_center.normalized() * pull_force * strength)
		other.linear_velocity *= 1.0 - clampf(strength * inner_drag * delta * 2.3, 0.0, 0.86)
		other._take_silent_damage(dps * strength * delta)
		if strength > 0.82:
			other.apply_root(0.06)
	for projectile_node in get_tree().get_nodes_in_group("projectiles"):
		if not (projectile_node is Bullet):
			continue
		var projectile: Bullet = projectile_node
		if projectile.is_queued_for_deletion():
			continue
		var to_center: Vector2 = global_position - projectile.global_position
		var distance: float = to_center.length()
		if distance <= 1.0 or distance > radius:
			continue
		var strength: float = 1.0 - (distance / radius)
		projectile.velocity += to_center.normalized() * projectile_pull * strength * delta
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(0.18, 0.18, 0.24, 0.16))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.68, 0.74, 1.0, 0.8), 3.0, true)
	draw_arc(Vector2.ZERO, radius * 0.65, 0.0, TAU, 48, Color(0.42, 0.52, 1.0, 0.7), 2.0, true)
	for i in range(3):
		var t := Time.get_ticks_msec() * 0.0025 + float(i) * TAU / 3.0
		var swirl_pos := Vector2(cos(t), sin(t)) * radius * 0.45
		draw_circle(swirl_pos, 8.0, Color(0.86, 0.9, 1.0, 0.6))
