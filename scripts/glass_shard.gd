extends Area2D
class_name GlassShard

var source_ball: Ball = null
var direction: Vector2 = Vector2.ZERO
var speed: float = 700.0
var damage: float = 2.0
var lifetime: float = 1.5
var _velocity: Vector2 = Vector2.ZERO

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 # Balls
	_velocity = direction * speed
	rotation = direction.angle()
	
	body_entered.connect(_on_body_entered)
	
	# Small scale up
	scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.2, 0.6), 0.1)

func _physics_process(delta: float) -> void:
	global_position += _velocity * delta
	lifetime -= delta
	if lifetime <= 0:
		_fade_out()
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if not (body is Ball):
		return
	
	var ball: Ball = body
	if ball.is_dead or not is_instance_valid(source_ball) or not source_ball.is_hostile_to_ball(ball):
		return
		
	# Apply damage and Bleed
	ball.take_damage(damage, source_ball, false, true)
	if ball.has_method("apply_bleed"):
		ball.call("apply_bleed", 1) # 1 layer of bleed
	
	# Visual impact
	if ball.has_method("_spawn_contact_effect_pulse"):
		ball.call("_spawn_contact_effect_pulse", Color(0.8, 0.9, 1.0, 0.8), 20.0, 0.15)
	
	queue_free()

func _fade_out() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var color := Color(0.7, 0.9, 1.0, 0.6)
	# Draw a sharp shard shape
	var points := PackedVector2Array([
		Vector2(15, 0),
		Vector2(-5, 5),
		Vector2(-10, 0),
		Vector2(-5, -5)
	])
	draw_colored_polygon(points, color)
	draw_polyline(points + PackedVector2Array([points[0]]), Color(1, 1, 1, 0.4), 1.0, true)
