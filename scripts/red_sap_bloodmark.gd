extends Node2D
class_name RedSapBloodmark

var duration: float = 8.0
var radius: float = 22.0

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var life := clampf(duration / 8.0, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(0.22, 0.05, 0.06, 0.22 + life * 0.08))
	draw_circle(Vector2(-6.0, 3.0), radius * 0.56, Color(0.38, 0.08, 0.10, 0.38 + life * 0.10))
	draw_circle(Vector2(7.0, -2.0), radius * 0.46, Color(0.48, 0.10, 0.12, 0.42 + life * 0.12))
	draw_circle(Vector2(1.0, 8.0), radius * 0.34, Color(0.30, 0.06, 0.08, 0.44))
