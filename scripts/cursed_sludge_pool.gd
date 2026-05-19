extends Node2D
class_name CursedSludgePool

var source_ball: Ball = null
var radius: float = 92.0
var duration: float = 3.2
var damage_per_second: float = 1.35
var slow_multiplier: float = 0.45

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	if is_instance_valid(source_ball):
		for other_node in source_ball.get_tree().get_nodes_in_group("balls"):
			if not (other_node is Ball):
				continue
			var other: Ball = other_node
			if other.is_dead or not source_ball.is_hostile_to_ball(other):
				continue
			if global_position.distance_to(other.global_position) > radius:
				continue
			other.apply_slow(slow_multiplier, 0.18)
			other._take_silent_damage(damage_per_second * delta)
	queue_redraw()

func _draw() -> void:
	var life := clampf(duration / 3.2, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.08, 0.12, 0.06, 0.18 + life * 0.04))
	draw_circle(Vector2(-16.0, 4.0), radius * 0.56, Color(0.16, 0.22, 0.10, 0.20 + life * 0.04))
	draw_circle(Vector2(18.0, -8.0), radius * 0.44, Color(0.14, 0.18, 0.08, 0.18 + life * 0.03))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.32, 0.44, 0.18, 0.62 * life), 3.0, true)
