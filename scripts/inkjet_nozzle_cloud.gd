extends Node2D
class_name InkjetNozzleCloud

var owner_team_id: int = -1
var radius: float = 118.0
var duration: float = 3.2
var slow_multiplier: float = 0.72
var silence_duration: float = 0.7
var pulse_interval: float = 0.38
var _pulse_timer: float = 0.0
var _hit_cooldowns: Dictionary = {}

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	if not _hit_cooldowns.is_empty():
		var expired_ids: Array[int] = []
		for key_variant in _hit_cooldowns.keys():
			var key := int(key_variant)
			_hit_cooldowns[key] = maxf(0.0, float(_hit_cooldowns[key]) - delta)
			if float(_hit_cooldowns[key]) <= 0.0:
				expired_ids.append(key)
		for expired_id in expired_ids:
			_hit_cooldowns.erase(expired_id)
	_pulse_timer = maxf(0.0, _pulse_timer - delta)
	if _pulse_timer <= 0.0:
		_pulse_timer = pulse_interval
		_apply_ink_pulse()
	queue_redraw()

func _apply_ink_pulse() -> void:
	for other_node in get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other.is_dead:
			continue
		if owner_team_id >= 0 and other.team_id == owner_team_id:
			continue
		if global_position.distance_to(other.global_position) > radius + other.ball_radius:
			continue
		var target_id := other.get_instance_id()
		if _hit_cooldowns.has(target_id):
			continue
		_hit_cooldowns[target_id] = 0.42
		other.apply_slow(slow_multiplier, 0.65)
		other.apply_runtime_mod_silence(silence_duration)
		other._spawn_contact_effect_pulse(Color(0.20, 0.18, 0.28, 0.84), other.ball_radius * 1.2, 0.18)
		other._spawn_contact_effect_pulse(Color(0.74, 0.68, 0.92, 0.42), other.ball_radius * 0.9, 0.14)

func _draw() -> void:
	var life := clampf(duration / 3.2, 0.0, 1.0)
	var pulse := sin(Time.get_ticks_msec() * 0.009) * 0.5 + 0.5
	draw_circle(Vector2.ZERO, radius, Color(0.05, 0.04, 0.08, 0.15 + life * 0.08))
	draw_circle(Vector2.ZERO, radius * 0.72, Color(0.14, 0.12, 0.20, 0.20 + pulse * 0.05))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 34, Color(0.46, 0.40, 0.64, 0.34 + life * 0.16), 3.0, true)
	for i in range(5):
		var angle := Time.get_ticks_msec() * 0.0018 + TAU * float(i) / 5.0
		var swirl_pos := Vector2(cos(angle), sin(angle)) * radius * (0.22 + 0.10 * float(i % 2))
		draw_circle(swirl_pos, 10.0 - float(i), Color(0.58, 0.52, 0.78, 0.20 + pulse * 0.10))
