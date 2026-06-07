extends Area2D
class_name AmberSyrup

var team_id: int = -1
var radius: float = 80.0
var slow_multiplier: float = 0.7
var duration: float = 30.0
var shield_cooldown: float = 10.0
var source_ball: Ball = null

var _timer: float = 0.0

func setup_syrup(team: int, rad: float, slow: float, dur: float, s_cd: float, source: Ball) -> void:
	team_id = team
	radius = rad
	slow_multiplier = slow
	duration = dur
	shield_cooldown = s_cd
	source_ball = source
	_timer = duration
	
	collision_layer = 0
	collision_mask = 1
	
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0:
		for body in get_overlapping_bodies():
			_on_body_exited(body)
		queue_free()
	
	# Periodic shield check for allies inside
	for body in get_overlapping_bodies():
		if body is Ball and body.team_id == team_id and not body.is_dead:
			_try_give_shield(body)
			
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if body is Ball and body.team_id != team_id:
		body.add_speed_modifier("amber_syrup_" + str(get_instance_id()), slow_multiplier)
	elif body is Ball and body.team_id == team_id:
		_try_give_shield(body)

func _on_body_exited(body: Node) -> void:
	if body is Ball:
		body.remove_speed_modifier("amber_syrup_" + str(get_instance_id()))

func _try_give_shield(ball: Ball) -> void:
	# Check if the ball has the amber shield cooldown property
	if not ball.get("_amber_shield_cooldown_timer") or ball.get("_amber_shield_cooldown_timer") <= 0.0:
		# Mirror Shield logic (reusing _mirror_shield_layers)
		var current_layers = ball.get("_mirror_shield_layers")
		if current_layers != null and current_layers < 1:
			ball.set("_mirror_shield_layers", 1)
			ball.set("_amber_shield_cooldown_timer", shield_cooldown)
			
			# Visual effect
			if ball.has_method("_spawn_world_effect_pulse"):
				ball.call("_spawn_world_effect_pulse", ball.global_position, Color(1.0, 0.9, 0.4, 0.8), ball.ball_radius * 1.8, 0.4)
			ball.queue_redraw()

func _draw() -> void:
	var alpha: float = clampf(_timer / 2.0, 0.0, 1.0) * 0.5
	var color: Color = Color(1.0, 0.8, 0.2, alpha)
	draw_circle(Vector2.ZERO, radius, color)
	
	# Golden glow border
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.9, 0.5, alpha * 1.5), 4.0, true)
	
	# Some sparkling particles
	var time: float = Time.get_ticks_msec() * 0.001
	for i in range(6):
		var angle: float = float(i) * TAU / 6.0 + time * 0.8
		var dist: float = radius * (0.4 + 0.3 * sin(time + float(i)))
		var pos: Vector2 = Vector2.RIGHT.rotated(angle) * dist
		var size: float = 4.0 + 2.0 * cos(time * 3.0 + float(i))
		draw_circle(pos, size, Color(1.0, 1.0, 0.7, alpha * 2.0))
