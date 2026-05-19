extends Node2D
class_name RedSapTriangleSigil

var source_ball: Ball = null
var world_points: Array[Vector2] = []
var damage: float = 4.8
var duration: float = 0.75
var _triggered: bool = false

func _ready() -> void:
	if world_points.size() < 3:
		queue_free()

func _physics_process(delta: float) -> void:
	duration -= delta
	if not _triggered:
		_triggered = true
		_burst_damage()
	if duration <= 0.0:
		queue_free()
		return
	queue_redraw()

func _burst_damage() -> void:
	if not is_instance_valid(source_ball) or world_points.size() < 3:
		return
	var polygon := PackedVector2Array(world_points)
	for other_node in source_ball.get_tree().get_nodes_in_group("balls"):
		if not (other_node is Ball):
			continue
		var other: Ball = other_node
		if other.is_dead or not source_ball.is_hostile_to_ball(other):
			continue
		if Geometry2D.is_point_in_polygon(other.global_position, polygon):
			other._take_silent_damage(damage)
			other._spawn_contact_effect_pulse(Color(0.82, 0.14, 0.22, 0.92), other.ball_radius * 1.35, 0.32)

func _draw() -> void:
	if world_points.size() < 3:
		return
	var life := clampf(duration / 0.75, 0.0, 1.0)
	var points := PackedVector2Array([
		to_local(world_points[0]),
		to_local(world_points[1]),
		to_local(world_points[2]),
	])
	draw_colored_polygon(points, Color(0.42, 0.06, 0.08, 0.16 * life))
	for i in range(3):
		var a := points[i]
		var b := points[(i + 1) % 3]
		draw_line(a, b, Color(0.88, 0.18, 0.26, 0.88 * life), 4.0)
		draw_line(a, b, Color(0.26, 0.04, 0.06, 0.78 * life), 8.0)
		draw_circle(a, 8.0, Color(0.96, 0.32, 0.28, 0.86 * life))
