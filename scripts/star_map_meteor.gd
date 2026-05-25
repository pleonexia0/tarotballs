extends Node2D
class_name StarMapMeteor

var source_ball: Ball = null
var target_ball: Ball = null
var target_position: Vector2 = Vector2.ZERO
var fall_speed: float = 980.0
var impact_radius: float = 360.0
var direct_hit_radius: float = 56.0
var damage: float = 5.4
var splash_damage: float = 3.1
var _impact_timer: float = -1.0

func _ready() -> void:
	if is_instance_valid(target_ball):
		target_position = target_ball.global_position
	global_position = target_position + Vector2(0.0, -860.0)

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
	if to_target.length() <= travel.length() + direct_hit_radius:
		global_position = target_position
		_impact()
		return
	global_position += travel
	queue_redraw()

func _draw() -> void:
	if _impact_timer > 0.0:
		var life := clampf(_impact_timer / 0.30, 0.0, 1.0)
		var radius := impact_radius * (0.4 + (1.0 - life) * 0.8)
		draw_circle(Vector2.ZERO, radius * 0.58, Color(1.0, 0.54, 0.22, 0.14 * life))
		draw_circle(Vector2.ZERO, radius * 0.28, Color(1.0, 0.80, 0.42, 0.22 * life))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(1.0, 0.72, 0.42, 0.92 * life), 10.0, true)
		draw_arc(Vector2.ZERO, direct_hit_radius * (1.0 + (1.0 - life) * 0.35), 0.0, TAU, 24, Color(1.0, 0.88, 0.62, 0.78 * life), 6.0, true)
		return
	draw_line(Vector2(0.0, -168.0), Vector2.ZERO, Color(1.0, 0.64, 0.26, 0.62), 28.0)
	draw_circle(Vector2.ZERO, 48.0, Color(0.38, 0.16, 0.12, 0.98))
	draw_circle(Vector2.ZERO, 30.0, Color(1.0, 0.70, 0.28, 0.92))
	draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.88, 0.60, 0.82))

func _impact() -> void:
	if is_instance_valid(source_ball):
		var direct_hit_target := false
		if is_instance_valid(target_ball) and not target_ball.is_dead and source_ball.is_hostile_to_ball(target_ball):
			direct_hit_target = global_position.distance_to(target_ball.global_position) <= direct_hit_radius + target_ball.ball_radius
		for other_node in source_ball.get_tree().get_nodes_in_group("balls"):
			if not (other_node is Ball):
				continue
			var other: Ball = other_node
			if other.is_dead or not source_ball.is_hostile_to_ball(other):
				continue
			var dist := global_position.distance_to(other.global_position)
			var applied := 0.0
			if direct_hit_target and other == target_ball and dist <= direct_hit_radius + other.ball_radius:
				applied = damage
			elif dist <= impact_radius + other.ball_radius:
				applied = splash_damage
			if applied <= 0.0:
				continue
			other.take_damage(applied, source_ball)
			var pulse_radius := other.ball_radius * 1.7 if applied >= damage else other.ball_radius * 1.35
			other._spawn_contact_effect_pulse(Color(1.0, 0.62, 0.30, 0.92), pulse_radius, 0.26)
	_impact_timer = 0.30
	queue_redraw()
