extends Area2D
class_name AbyssalAnchorBolt

var source_fixture: Node2D = null
var team_id: int = -1
var impact_damage: float = 20.0
var drag_speed: float = 450.0
var flight_speed: float = 700.0

var _velocity: Vector2 = Vector2.ZERO
var _origin_pos: Vector2 = Vector2.ZERO
var _target_ball: Ball = null
var _is_dragging: bool = false
var _lifetime: float = 5.0

func setup_bolt(source: Node2D, origin: Vector2, direction: Vector2, stats: Dictionary) -> void:
	source_fixture = source
	_origin_pos = origin
	team_id = int(source.get("team_id")) if source.get("team_id") != null else -1
	_velocity = direction.normalized() * flight_speed
	impact_damage = stats.get("impact_damage", 20.0)
	drag_speed = stats.get("drag_speed", 450.0)
	rotation = _velocity.angle()
	
	# Collision: Detect balls and walls
	collision_layer = 8
	collision_mask = 1 | 4 # Layer 1 (Balls), Layer 4 (Walls/Obstacles)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("projectiles")
	
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 12)
	shape.shape = rect
	add_child.call_deferred(shape)

func _physics_process(delta: float) -> void:
	if _is_dragging:
		_process_dragging(delta)
	else:
		_process_flight(delta)
	
	queue_redraw()

func _process_flight(delta: float) -> void:
	position += _velocity * delta
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()

func _process_dragging(delta: float) -> void:
	if not is_instance_valid(_target_ball) or _target_ball.is_dead:
		queue_free()
		return
		
	var to_origin: Vector2 = _origin_pos - _target_ball.global_position
	var dist: float = to_origin.length()
	
	if dist < 40.0: # Reached the gun
		_stop_dragging()
		return
		
	var drag_dir: Vector2 = to_origin.normalized()
	var move_vec: Vector2 = drag_dir * drag_speed * delta
	
	# Test if the ball would hit something while being dragged
	# We use a small look-ahead to check for obstacles
	var collision = _target_ball.move_and_collide(move_vec, true)
	if collision:
		# Hit something! Stop dragging and apply a small stun if possible
		_stop_dragging()
		return
	
	# Actually move the ball (RigidBody2D, but we force its position/velocity for the drag)
	_target_ball.global_position += move_vec
	_target_ball.linear_velocity = drag_dir * drag_speed # Keep velocity consistent
	
	# Keep the bolt attached to the ball
	global_position = _target_ball.global_position
	rotation = (-drag_dir).angle()

func _on_body_entered(body: Node) -> void:
	if _is_dragging: return
	if body == source_fixture:
		return
	
	if body is Ball:
		if body.team_id == team_id or body.is_dead:
			return
		_target_ball = body
		_target_ball.take_damage(impact_damage, null, false, true)
		
		# Check if ball is already being dragged by another anchor
		if not _target_ball.get_meta("is_abyssal_hooked", false):
			_start_dragging()
		else:
			# Just deal damage and vanish if already hooked
			queue_free()
	elif body is StaticBody2D:
		# Hit a wall/obstacle before hitting a ball
		queue_free()

func _start_dragging() -> void:
	_is_dragging = true
	_velocity = Vector2.ZERO
	if is_instance_valid(_target_ball):
		_target_ball.set_meta("is_abyssal_hooked", true)

func _stop_dragging() -> void:
	_is_dragging = false
	if is_instance_valid(_target_ball):
		_target_ball.set_meta("is_abyssal_hooked", false)
		_target_ball.apply_central_impulse(Vector2.ZERO) 
	queue_free()

func _exit_tree() -> void:
	# Safety cleanup in case the projectile is destroyed unexpectedly
	if _is_dragging and is_instance_valid(_target_ball):
		_target_ball.set_meta("is_abyssal_hooked", false)

func _draw() -> void:
	# Draw the chain from origin to current position
	var start_local: Vector2 = to_local(_origin_pos)
	var end_local: Vector2 = Vector2.ZERO
	
	# Chain visual: black with silver highlights
	var chain_color: Color = Color(0.15, 0.15, 0.15, 0.9)
	var link_color: Color = Color(0.6, 0.6, 0.6, 0.8)
	var glow_color: Color = Color(0.62, 0.30, 0.95, 0.55)
	
	var segment_len: float = 15.0
	var vec: Vector2 = end_local - start_local
	var total_dist: float = vec.length()
	if total_dist > 2.0:
		draw_line(start_local, end_local, Color(chain_color.r, chain_color.g, chain_color.b, 0.35), 4.0)
	var segments: int = int(total_dist / segment_len)
	var dir: Vector2 = vec.normalized() if total_dist > 0.001 else Vector2.RIGHT
	
	for i in range(segments):
		var p: Vector2 = start_local + dir * i * segment_len
		# Alternating links for a chain effect
		if i % 2 == 0:
			draw_arc(p, 6.0, dir.angle() - 1.0, dir.angle() + 1.0, 8, link_color, 2.0)
			draw_arc(p, 6.0, dir.angle() + PI - 1.0, dir.angle() + PI + 1.0, 8, link_color, 2.0)
		else:
			draw_line(p - dir * 5.0, p + dir * 5.0, chain_color, 3.0)
			
	# Draw the bolt head (Anchor style)
	var head_color: Color = Color(0.2, 0.2, 0.25, 1.0)
	var points := PackedVector2Array([
		Vector2(25, 0),    # Tip
		Vector2(5, 12),    # Barb top
		Vector2(10, 5),    # Inner top
		Vector2(-15, 5),   # Back top
		Vector2(-15, -5),  # Back bottom
		Vector2(10, -5),   # Inner bottom
		Vector2(5, -12),   # Barb bottom
	])
	draw_polygon(points, PackedColorArray([head_color]))
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.75, 0.75, 0.82, 0.95), 2.0)
	draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 18, glow_color, 2.0)
	draw_circle(Vector2(-10.0, 0.0), 4.0, Color(0.45, 0.45, 0.5, 1.0))
	
	# Golden glow for Legendary status
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 16, Color(1.0, 0.8, 0.2, 0.4), 2.0)
