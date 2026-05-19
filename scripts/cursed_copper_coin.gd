extends Area2D
class_name CursedCopperCoin

var source_ball: Ball = null
var radius: float = 13.0
var lifetime: float = 5.5
var sludge_radius: float = 92.0
var _armed: bool = true

func _ready() -> void:
	collision_layer = 16
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if not _armed or not (body is Ball) or not is_instance_valid(source_ball):
		return
	var target: Ball = body
	if target.is_dead or not source_ball.is_hostile_to_ball(target):
		return
	_armed = false
	_spawn_sludge_pool()
	queue_free()

func _spawn_sludge_pool() -> void:
	var sludge := Node2D.new()
	sludge.set_script(load("res://scripts/cursed_sludge_pool.gd"))
	sludge.global_position = global_position
	sludge.source_ball = source_ball
	sludge.radius = sludge_radius
	get_parent().add_child(sludge)

func _draw() -> void:
	var life := clampf(lifetime / 5.5, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius + 4.0, Color(0.16, 0.12, 0.08, 0.16))
	draw_circle(Vector2.ZERO, radius, Color(0.42, 0.30, 0.16, 0.92))
	draw_circle(Vector2.ZERO, radius * 0.72, Color(0.60, 0.46, 0.22, 0.92))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0.18, 0.14, 0.10, 0.92 * life), 2.0, true)
