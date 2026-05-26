extends Area2D
class_name WindGust

var source_ball: Ball = null
var direction: Vector2 = Vector2.ZERO
var push_force: float = 1200.0
var lifetime: float = 0.5
var width: float = 100.0
var length: float = 250.0
var _timer: float = 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 # Balls
	_timer = lifetime
	
	# Setup the collision shape based on width and length
	var shape = RectangleShape2D.new()
	shape.size = Vector2(length, width)
	var collision_shape = CollisionShape2D.new()
	collision_shape.shape = shape
	collision_shape.position = Vector2(length * 0.5, 0)
	add_child(collision_shape)
	
	rotation = direction.angle()
	
	body_entered.connect(_on_body_entered)
	
	# Scale animation
	scale.y = 0.1
	var tween = create_tween()
	tween.tween_property(self, "scale:y", 1.0, 0.1)

func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0:
		_fade_out()
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if not (body is Ball):
		return
	
	var ball: Ball = body
	if ball.is_dead or not is_instance_valid(source_ball) or ball == source_ball:
		return
	
	# Only push enemies
	if source_ball.is_hostile_to_ball(ball):
		var push_dir = direction
		if ball.has_method("apply_external_impulse"):
			ball.apply_external_impulse(push_dir * push_force)
		else:
			ball.apply_central_impulse(push_dir * push_force)
		
		# Visual feedback on hit
		if ball.has_method("_spawn_contact_effect_pulse"):
			ball.call("_spawn_contact_effect_pulse", Color(0.9, 0.9, 1.0, 0.5), ball.ball_radius * 1.2, 0.2)

func _fade_out() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var progress := 1.0 - (_timer / lifetime)
	var alpha := (1.0 - progress) * 0.6
	var color := Color(0.9, 0.9, 1.0, alpha)
	
	# Draw wind lines/particles
	for i in range(5):
		var y_offset := -width * 0.5 + (width * i / 4.0)
		var line_start := Vector2(progress * length * 0.5, y_offset)
		var line_end := Vector2(progress * length + 50, y_offset)
		draw_line(line_start, line_end, color, 2.0)
		
	# Draw a light gradient area
	var rect := Rect2(Vector2(0, -width * 0.5), Vector2(length * (1.0 - progress), width))
	draw_rect(rect, Color(color.r, color.g, color.b, alpha * 0.2), true)
