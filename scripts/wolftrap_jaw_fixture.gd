extends Area2D

var team_id: int = 0
var bleed_layers: int = 2
var root_duration: float = 1.0
var triggered_balls: Array[int] = [] # Array of instance IDs
var _avg_center: Vector2 = Vector2.ZERO

func setup_trap(p_team_id: int, stats: Dictionary, avg_center: Vector2 = Vector2.ZERO) -> void:
	team_id = p_team_id
	bleed_layers = int(stats.get("bleed_layers", 2))
	root_duration = float(stats.get("root_duration", 1.0))
	_avg_center = avg_center
	
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if not body is Ball:
		return
		
	var ball: Ball = body
	if ball.team_id == team_id or ball.is_dead:
		return
		
	var bid = ball.get_instance_id()
	if bid in triggered_balls:
		return
		
	# Trigger the trap
	triggered_balls.append(bid)
	_trigger_effect(ball)

func _trigger_effect(ball: Ball) -> void:
	# Root the ball
	if ball.has_method("apply_root"):
		ball.apply_root(root_duration)
	
	# Apply bleed (2 layers)
	if ball.has_method("apply_bleed"):
		ball.apply_bleed(bleed_layers)
	
	# Visual effect
	var gm = get_tree().get_first_node_in_group("game_manager")
	if gm and gm.has_method("_spawn_world_effect_pulse"):
		gm.call("_spawn_world_effect_pulse", ball.global_position, Color(0.6, 0.1, 0.1, 0.9), ball.ball_radius * 1.5, 0.3)
	elif ball.has_method("_spawn_contact_effect_pulse"):
		ball.call("_spawn_contact_effect_pulse", Color(0.6, 0.1, 0.1, 0.9), ball.ball_radius * 1.5, 0.3)
	
	# Play a "snap" animation (drawing logic)
	_play_snap_animation()

var _is_closed: bool = false
var _snap_timer: float = 0.0

func _play_snap_animation() -> void:
	_is_closed = true
	_snap_timer = 1.0 # Duration of visual closed state
	queue_redraw()

func _process(delta: float) -> void:
	if _is_closed:
		_snap_timer -= delta
		if _snap_timer <= 0:
			_is_closed = false
			queue_redraw()

func _draw() -> void:
	draw_set_transform(_avg_center, 0.0, Vector2.ONE)

	# Basic visual representation of the trap
	var color = Color(0.5, 0.5, 0.5, 0.4) # Normal state: Grayish
	if _is_closed:
		color = Color(0.9, 0.1, 0.1, 0.8) # Triggered state: Bright Red
		
	# Draw two "jaws"
	var size = 25.0
	var offset = 12.0
	
	if _is_closed:
		# Closed jaws: two parallel bars with teeth meeting in middle
		draw_rect(Rect2(Vector2(-size, -2), Vector2(size*2, 4)), color)
		# Teeth
		for i in range(6):
			var x = -size + (size * 2.0 * i / 5.0)
			draw_line(Vector2(x, -8), Vector2(x, 8), color, 2.0)
	else:
		# Open jaws: two semi-circles
		draw_arc(Vector2(0, -offset), size, PI * 0.1, PI * 0.9, 16, color, 4.0)
		draw_arc(Vector2(0, offset), size, -PI * 0.9, -PI * 0.1, 16, color, 4.0)
		# Teeth on open jaws
		for i in range(4):
			var angle = PI * 0.25 + (PI * 0.5 * i / 3.0)
			var p1 = Vector2(0, -offset) + Vector2.RIGHT.rotated(angle) * size
			var p2 = Vector2(0, -offset) + Vector2.RIGHT.rotated(angle) * (size - 8)
			draw_line(p1, p2, color, 2.0)
			
			var p3 = Vector2(0, offset) + Vector2.RIGHT.rotated(-angle) * size
			var p4 = Vector2(0, offset) + Vector2.RIGHT.rotated(-angle) * (size - 8)
			draw_line(p3, p4, color, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
