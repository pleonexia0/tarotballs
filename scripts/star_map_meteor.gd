extends Node2D
class_name StarMapMeteor

var source_ball: Ball = null
var target_ball: Ball = null
var target_position: Vector2 = Vector2.ZERO
var fall_speed: float = 980.0
var impact_radius: float = 118.0
var damage: float = 5.4
var splash_damage: float = 3.1
var _impact_timer: float = -1.0

func _ready() -> void:
	if is_instance_valid(target_ball):
		target_position = target_ball.global_position
	global_position = target_position + Vector2(0.0, -560.0)

func _physics_process(delta: float) -> void:
	if _impact_timer > 0.0:
		_impact_timer -= delta
		if _impact_timer <= 0.0:
			queue_free()
		queue_redraw()
		return
	if is_instance_valid(target_ball) and not target_ball.is_dead:
		target_position = target_ball.global_position
	var to_target := target_position - global_position
	var travel := Vector2.DOWN * fall_speed * delta
	if to_target.length() <= travel.length() + 24.0:
		global_position = target_position
		_impact()
		return
	global_position += travel
	queue_redraw()

func _draw() -> void:
	if _impact_timer > 0.0:
		var life := clampf(_impact_timer / 0.30, 0.0, 1.0)
		var radius := impact_radius * (0.4 + (1.0 - life) * 0.8)
		draw_circle(Vector2.ZERO, radius * 0.55, Color(1.0, 0.54, 0.22, 0.10 * life))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(1.0, 0.72, 0.42, 0.92 * life), 6.0, true)
		return
	draw_line(Vector2(0.0, -54.0), Vector2.ZERO, Color(1.0, 0.64, 0.26, 0.62), 9.0)
	draw_circle(Vector2.ZERO, 16.0, Color(0.38, 0.16, 0.12, 0.98))
	draw_circle(Vector2.ZERO, 10.0, Color(1.0, 0.70, 0.28, 0.92))

func _impact() -> void:
	if is_instance_valid(source_ball):
		for other_node in source_ball.get_tree().get_nodes_in_group("balls"):
			if not (other_node is Ball):
				continue
			var other: Ball = other_node
			if other.is_dead or not source_ball.is_hostile_to_ball(other):
				continue
			if global_position.distance_to(other.global_position) > impact_radius + other.ball_radius:
				continue
			var applied := splash_damage
			if other == target_ball:
				applied = damage
			other.take_damage(applied, source_ball)
			other._spawn_contact_effect_pulse(Color(1.0, 0.62, 0.30, 0.92), other.ball_radius * 1.4, 0.26)
	_impact_timer = 0.30
	queue_redraw()
