extends Area2D
class_name MidnightFeather

var source_ball: Ball = null
var team_id: int = -1
var base_damage: float = 6.0
var execution_threshold: float = 0.25
var max_multiplier: float = 2.0
var speed: float = 850.0

var _velocity: Vector2 = Vector2.ZERO
var _lifetime: float = 2.5
var _trail_points: Array[Vector2] = []

func setup_feather(source: Ball, direction: Vector2, stats: Dictionary) -> void:
	source_ball = source
	team_id = source.team_id
	_velocity = direction.normalized() * speed
	base_damage = stats.get("base_damage", 6.0)
	execution_threshold = stats.get("execution_threshold", 0.25)
	max_multiplier = stats.get("max_multiplier", 2.0)
	
	rotation = _velocity.angle()
	
	# Collision: only detect balls
	collision_layer = 32 # Projectile layer
	collision_mask = 1 # Ball layer
	
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 8)
	shape.shape = rect
	add_child(shape)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("projectiles")

func _physics_process(delta: float) -> void:
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()
		return
		
	position += _velocity * delta
	
	# Update trail
	_trail_points.push_front(global_position)
	if _trail_points.size() > 8:
		_trail_points.pop_back()
	
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if body is Ball and body.team_id != team_id and not body.is_dead:
		var target: Ball = body
		
		# Calculate execution multiplier
		var hp_ratio := target.current_hp / target.max_hp
		var multiplier := 1.0
		
		if hp_ratio <= execution_threshold:
			multiplier = max_multiplier
		else:
			# Smooth interpolation from 1.0 at 100% HP to max_multiplier at threshold
			# Simplified: linearly increase from threshold to 0
			# Let's use a simpler logic: if < threshold, max; else if < 1.0, scale
			var range_val := 1.0 - execution_threshold
			var weight := clampf((1.0 - hp_ratio) / range_val, 0.0, 1.0)
			multiplier = 1.0 + (max_multiplier - 1.0) * weight
			
		var final_damage := base_damage * multiplier
		
		if target.take_damage(final_damage, source_ball, false, true):
			# Visual impact
			if source_ball and source_ball.has_method("_spawn_world_effect_pulse"):
				source_ball.call("_spawn_world_effect_pulse", global_position, Color(0.1, 0.0, 0.2, 0.8), 40.0, 0.2)
			queue_free()

func _draw() -> void:
	# Draw trail
	if _trail_points.size() > 1:
		for i in range(_trail_points.size() - 1):
			var p1 := to_local(_trail_points[i])
			var p2 := to_local(_trail_points[i+1])
			var alpha := 1.0 - (float(i) / _trail_points.size())
			draw_line(p1, p2, Color(0.4, 0.1, 0.6, alpha * 0.4), 4.0)

	# Draw the feather - a tapered black blade shape
	var points := PackedVector2Array([
		Vector2(15, 0),   # Tip
		Vector2(0, 4),    # Mid top
		Vector2(-15, 2),  # Back top
		Vector2(-12, 0),  # Back notch
		Vector2(-15, -2), # Back bottom
		Vector2(0, -4),   # Mid bottom
	])
	draw_polygon(points, PackedColorArray([Color(0.05, 0.05, 0.1, 1.0)]))
	
	# Purple highlight spine
	draw_line(Vector2(-12, 0), Vector2(10, 0), Color(0.6, 0.2, 0.8, 0.8), 1.5)
