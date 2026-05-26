extends Node2D

var color: Color = Color.WHITE
var radius: float = 50.0
var duration: float = 0.3
var _timer: float = 0.0

func _ready() -> void:
	_timer = duration

func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var progress := _timer / duration
	var current_radius := radius * (1.0 - progress)
	var alpha := progress * color.a
	draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 32, Color(color.r, color.g, color.b, alpha), 3.0, true)
