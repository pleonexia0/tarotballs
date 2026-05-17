extends Node2D
class_name ArenaSkillStasisField

var source_ball: Ball = null
var radius: float = 180.0
var duration: float = 5.2
var slow_strength: float = 1.3
var dps: float = 2.6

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
		var distance: float = other.global_position.distance_to(global_position)
		if distance > radius:
			continue
		var strength: float = 1.0 - (distance / radius)
		var drag: float = 1.0 - clampf(strength * slow_strength * delta * 5.8, 0.0, 0.92)
		other.linear_velocity *= drag
		other._take_silent_damage(dps * strength * delta)
		if strength > 0.70:
			other.apply_root(0.05 + strength * 0.06)
	for projectile_node in get_tree().get_nodes_in_group("projectiles"):
		if not (projectile_node is Bullet):
			continue
		var projectile: Bullet = projectile_node
		if projectile.is_queued_for_deletion():
			continue
		var distance: float = projectile.global_position.distance_to(global_position)
		if distance > radius:
			continue
		var strength: float = 1.0 - (distance / radius)
		var drag: float = 1.0 - clampf(strength * slow_strength * delta * 7.2, 0.0, 0.94)
		projectile.velocity *= drag
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(0.32, 0.62, 1.0, 0.14))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.62, 0.84, 1.0, 0.85), 3.0, true)
	draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, 48, Color(0.72, 0.92, 1.0, 0.45), 2.0, true)
