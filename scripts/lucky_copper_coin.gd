extends Area2D
class_name LuckyCopperCoin

var source_ball: Ball = null
var source_team: int = -1
var explosion_damage: float = 5.0
var _collected: bool = false
var _radius: float = 30.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 # Balls
	add_to_group("projectiles")
	
	# Add collision shape
	var shape_node := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = _radius
	shape_node.shape = circle
	add_child.call_deferred(shape_node)
	
	if is_instance_valid(source_ball):
		source_team = source_ball.team_id
	
	body_entered.connect(_on_body_entered)
	
	# Initial scale animation
	scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_body_entered(body: Node) -> void:
	if _collected or not (body is Ball):
		return
	
	var ball: Ball = body
	if ball.is_dead:
		return
		
	# If the specific owner ball touches it, collect
	if ball == source_ball:
		_collect(ball)
	# If an enemy touches it, explode (even if owner is dead, we know the team)
	elif source_team != -1 and ball.team_id != source_team:
		_explode(ball)

func _collect(ball: Ball) -> void:
	_collected = true
	if ball.has_method("add_lucky_coin"):
		ball.call("add_lucky_coin")
	
	if ball.has_method("_spawn_contact_effect_pulse"):
		ball.call("_spawn_contact_effect_pulse", Color(1.0, 0.84, 0.0, 0.9), ball.ball_radius * 1.5, 0.3)
	
	# Floating text feedback
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("_spawn_floating_text"):
		gm.call("_spawn_floating_text", global_position, "+1 幸运币", Color(1.0, 0.9, 0.2))
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)

func _explode(target: Ball) -> void:
	_collected = true
	target.take_damage(explosion_damage, source_ball, false, true)
	
	# Visual effect
	var effect = Node2D.new()
	effect.set_script(load("res://scripts/world_effect_pulse.gd"))
	effect.set("color", Color(1.0, 0.4, 0.1, 0.8))
	effect.set("radius", 80.0)
	effect.set("duration", 0.3)
	effect.global_position = global_position
	get_parent().add_child(effect)
	
	queue_free()

func _draw() -> void:
	var pulse := sin(Time.get_ticks_msec() * 0.01) * 0.5 + 0.5
	var color := Color(1.0, 0.84, 0.0, 0.8 + pulse * 0.2)
	
	draw_circle(Vector2.ZERO, _radius, color)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, Color.BLACK, 2.0, true)
	draw_arc(Vector2.ZERO, _radius * 0.6, 0.0, TAU, 24, Color(0.8, 0.6, 0.0, 0.5), 1.5, true)
	var s := _radius * 0.3
	draw_rect(Rect2(Vector2(-s, -s), Vector2(s*2, s*2)), Color.BLACK, false, 2.0)

func _physics_process(_delta: float) -> void:
	queue_redraw()
