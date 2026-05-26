extends Node2D
class_name SunExposureArea

var source_ball: Ball = null
var radius: float = 120.0
var duration: float = 3.0
var tick_interval: float = 0.5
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
				if other.is_dead or not source_ball.is_hostile_to_ball(other):
					continue
				if global_position.distance_to(other.global_position) > radius + other.ball_radius:
					continue
				# Apply Burn
				other.apply_burn(2.5, 1)
				other._spawn_contact_effect_pulse(Color(1.0, 0.6, 0.2, 0.6), other.ball_radius * 1.2, 0.2)
	queue_redraw()

func _draw() -> void:
	var life := clampf(duration / 3.0, 0.0, 1.0)
	# Bright yellow/orange core
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.8, 0.2, 0.1 * life))
	draw_circle(Vector2.ZERO, radius * 0.7, Color(1.0, 0.5, 0.0, 0.15 * life))
	# Sun rays/outline
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(1.0, 0.9, 0.4, 0.4 * life), 4.0, true)
	# Heat waves (simple circles)
	var pulse := sin(Time.get_ticks_msec() * 0.01) * 0.5 + 0.5
	draw_arc(Vector2.ZERO, radius * (0.8 + 0.2 * pulse), 0.0, TAU, 32, Color(1.0, 0.4, 0.0, 0.2 * life), 2.0, true)
