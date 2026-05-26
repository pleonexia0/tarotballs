extends Node2D
class_name DelayedSunbeam

var source_ball: Ball = null
var target_ball: Ball = null
var target_position: Vector2 = Vector2.ZERO
var delay: float = 1.0
var _timer: float = 0.0
var radius: float = 120.0
var burn_damage: float = 1.5
var exposure_duration: float = 3.0

func _ready() -> void:
	if is_instance_valid(target_ball):
		target_position = target_ball.global_position
	global_position = target_position

func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= delay:
		_explode()
		queue_free()
	queue_redraw()

func _draw() -> void:
	var progress := _timer / delay
	# Warning circle
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(1.0, 0.3, 0.0, 0.3), 2.0, true)
	# Filling circle
	draw_circle(Vector2.ZERO, radius * progress, Color(1.0, 0.8, 0.2, 0.2))
	# Beam from sky
	var beam_width := 10.0 + progress * 20.0
	draw_line(Vector2(0, -1000), Vector2.ZERO, Color(1.0, 0.9, 0.5, 0.1 + progress * 0.4), beam_width)

func _explode() -> void:
	if is_instance_valid(source_ball):
		var area = Node2D.new()
		area.set_script(load("res://scripts/sun_exposure_area.gd"))
		area.global_position = global_position
		area.set("source_ball", source_ball)
		area.set("duration", exposure_duration)
		# We'll pass the burn damage indirectly if needed, or just use it in the area script
		source_ball.get_parent().add_child(area)
		
		# Visual flash
		source_ball._spawn_world_effect_pulse(global_position, Color(1.0, 0.9, 0.4, 0.8), radius * 1.2, 0.3)
