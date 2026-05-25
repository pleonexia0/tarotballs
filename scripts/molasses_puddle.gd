extends Area2D
class_name MolassesPuddle

var team_id: int = -1
var radius: float = 60.0
var slow_multiplier: float = 0.7
var duration: float = 60.0
var source_ball: Ball = null

var _timer: float = 0.0

func setup_puddle(team: int, rad: float, slow: float, dur: float, source: Ball) -> void:
	team_id = team
	radius = rad
	slow_multiplier = slow
	duration = dur
	source_ball = source
	_timer = duration
	
	# Set up collision
	collision_layer = 0
	collision_mask = 1 # Only affect balls
	
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# Initial check for balls already in the area
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0:
		# Clean up: remove slowdown from all overlapping balls before deleting
		for body in get_overlapping_bodies():
			_on_body_exited(body)
		queue_free()
	
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if body is Ball and body.team_id != team_id:
		body.add_speed_modifier("molasses_puddle_" + str(get_instance_id()), slow_multiplier)

func _on_body_exited(body: Node) -> void:
	if body is Ball:
		body.remove_speed_modifier("molasses_puddle_" + str(get_instance_id()))

func _draw() -> void:
	# Draw a thick, sticky-looking brown puddle
	var alpha: float = clampf(_timer / 2.0, 0.0, 1.0) * 0.6 # Fade out in last 2 seconds
	var color: Color = Color(0.2, 0.1, 0.0, alpha)
	draw_circle(Vector2.ZERO, radius, color)
	
	# Outer border
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.3, 0.15, 0.0, alpha * 1.5), 3.0, true)
	
	# Some sticky bubbles/blobs
	var time: float = Time.get_ticks_msec() * 0.001
	for i in range(4):
		var angle: float = float(i) * TAU / 4.0 + time * 0.5
		var offset: Vector2 = Vector2.RIGHT.rotated(angle) * radius * 0.5
		var b_rad: float = 8.0 + 4.0 * sin(time * 2.0 + float(i))
		draw_circle(offset, b_rad, Color(0.25, 0.12, 0.0, alpha * 1.2))
