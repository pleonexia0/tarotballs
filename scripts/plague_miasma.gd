extends Node2D
class_name PlagueMiasma

var source_ball: Ball = null
var radius: float = 98.0
var duration: float = 3.0
var tick_interval: float = 0.45
var damage_per_tick: float = 0.9
var _tick_timer: float = 0.0

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		if is_instance_valid(source_ball):
			for other_node in source_ball.get_tree().get_nodes_in_group("balls"):
				if not (other_node is Ball):
					continue
				var other: Ball = other_node
				if other.is_dead:
					continue
				if is_instance_valid(source_ball):
					if not source_ball.is_hostile_to_ball(other):
						continue
				elif other == source_ball: # Fallback for freed source
					continue
				if global_position.distance_to(other.global_position) > radius + other.ball_radius:
					continue
				other.take_damage(damage_per_tick, source_ball)
				other.apply_slow(0.82, tick_interval + 0.15)
				other._spawn_contact_effect_pulse(Color(0.44, 0.72, 0.40, 0.72), other.ball_radius * 1.1, 0.18)
	queue_redraw()

func _draw() -> void:
	var life := clampf(duration / 3.0, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.26, 0.42, 0.18, 0.12 + life * 0.06))
	draw_circle(Vector2.ZERO, radius * 0.74, Color(0.38, 0.54, 0.28, 0.16 + life * 0.08))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 34, Color(0.52, 0.70, 0.40, 0.34 + life * 0.14), 3.0, true)
