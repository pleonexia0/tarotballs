extends Area2D

var team_id: int = 0
var radius: float = 160.0
var lifetime: float = 5.0
var v_mult: float = 1.4
var slow: float = 0.5
var silence: float = 1.2

var _balls_in_cloud: Array[Ball] = []

func setup_cloud(team: int, rad: float, life: float, v: float, s: float, sil: float) -> void:
	team_id = team
	radius = rad
	lifetime = life
	v_mult = v
	slow = s
	silence = sil

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 # Balls
	
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# Visuals: Dark purple cloud
	var particles = CPUParticles2D.new()
	particles.amount = 50
	particles.lifetime = 2.0
	particles.texture = null # Could use a smoke texture if available
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 20.0
	particles.initial_velocity_max = 50.0
	particles.scale_amount_min = 5.0
	particles.scale_amount_max = 15.0
	particles.color = Color(0.1, 0.05, 0.2, 0.4)
	add_child(particles)
	particles.emitting = true

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		for ball in _balls_in_cloud:
			_remove_effects(ball)
		queue_free()
		return
		
	for ball in _balls_in_cloud:
		if is_instance_valid(ball) and not ball.is_dead:
			# Continuous silence/slow/vulnerability is handled by entered/exited,
			# but we can re-apply silence if it wears off while inside
			if ball.has_method("apply_silence"):
				ball.apply_silence(0.5)

func _on_body_entered(body: Node) -> void:
	if body is Ball and body.team_id != team_id and not body.is_dead:
		_balls_in_cloud.append(body)
		_apply_effects(body)

func _on_body_exited(body: Node) -> void:
	if body is Ball:
		_balls_in_cloud.erase(body)
		_remove_effects(body)

func _apply_effects(ball: Ball) -> void:
	var trap_id = "dark_altar_%d" % get_instance_id()
	if ball.has_method("add_external_speed_modifier"):
		ball.add_external_speed_modifier(trap_id, slow)
	if ball.has_method("apply_vulnerability"):
		ball.apply_vulnerability(lifetime, v_mult)
	if ball.has_method("apply_silence"):
		ball.apply_silence(silence)

func _remove_effects(ball: Ball) -> void:
	var trap_id = "dark_altar_%d" % get_instance_id()
	if is_instance_valid(ball) and ball.has_method("remove_external_speed_modifier"):
		ball.remove_external_speed_modifier(trap_id)
