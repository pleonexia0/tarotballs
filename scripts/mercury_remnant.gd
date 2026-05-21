extends Node2D
class_name MercuryRemnant

var source_ball: Ball = null
var radius: float = 34.0
var duration: float = 2.4
var silence_duration: float = 1.5
var slow_multiplier: float = 0.76
var _hit_cooldowns: Dictionary = {}

func _ready() -> void:
	top_level = true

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
	if is_instance_valid(source_ball):
		for other_node in source_ball.get_tree().get_nodes_in_group("balls"):
			if not (other_node is Ball):
				continue
			var other: Ball = other_node
			if other.is_dead or not source_ball.is_hostile_to_ball(other):
				continue
			if global_position.distance_to(other.global_position) > radius + other.ball_radius:
				continue
			var target_id := other.get_instance_id()
			if _hit_cooldowns.has(target_id):
				continue
			_hit_cooldowns[target_id] = 0.45
			other.apply_runtime_mod_silence(silence_duration)
			other.apply_slow(slow_multiplier, 0.6)
			other._spawn_contact_effect_pulse(Color(0.78, 0.80, 0.86, 0.86), other.ball_radius * 1.2, 0.22)
	queue_redraw()

func _draw() -> void:
	var life := clampf(duration / 2.4, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.62, 0.64, 0.70, 0.10 + life * 0.06))
	draw_circle(Vector2.ZERO, radius * 0.72, Color(0.78, 0.80, 0.84, 0.16 + life * 0.08))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.88, 0.90, 0.96, 0.38 + life * 0.18), 3.0, true)
