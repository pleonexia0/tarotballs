extends Node2D
class_name BallAI

@export var chase_force: float = 800.0
@export var max_speed: float = 300.0
@export var dodge_strength: float = 300.0
@export var dodge_interval: float = 0.8
@export var behavior_mode: String = "chase" # "chase" or "wander"

var ball: Ball
var target: Ball
var _dodge_timer: float = 0.0
var _dodge_dir: Vector2 = Vector2.ZERO

func _ready() -> void:
	ball = get_parent() as Ball
	_randomize_dodge()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(ball) or ball.is_dead or ball.forced_freeze_timer > 0.0:
		return
		
	if behavior_mode == "wander":
		_process_wander(delta)
		return

	if not is_instance_valid(target) or target.is_dead:
		target = _find_nearest_enemy()
		if target == null:
			return

	# Chase target
	var direction = (target.global_position - ball.global_position).normalized()
	
	# Only apply force if below max speed or moving away from target
	var speed = ball.linear_velocity.length()
	var moving_towards = ball.linear_velocity.dot(direction) > 0
	
	if speed < max_speed or not moving_towards:
		ball.apply_central_force(direction * chase_force)
	
	# Periodic random dodge for unpredictability
	_dodge_timer -= delta
	if _dodge_timer <= 0.0:
		_randomize_dodge()
		ball.apply_central_impulse(_dodge_dir * dodge_strength)

func _randomize_dodge() -> void:
	_dodge_timer = dodge_interval + randf() * 0.5
	_dodge_dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()

func _find_nearest_enemy() -> Ball:
	var nearest: Ball = null
	var nearest_dist: float = INF
	for other_ball in get_tree().get_nodes_in_group("balls"):
		if other_ball is Ball and ball.is_hostile_to_ball(other_ball) and not other_ball.is_dead:
			var dist = ball.global_position.distance_to(other_ball.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				nearest = other_ball
	return nearest

func set_target(new_target: Ball) -> void:
	target = new_target

func _process_wander(delta: float) -> void:
	# Wander mode: keep moving in a direction, occasionally change
	_dodge_timer -= delta
	if _dodge_timer <= 0.0:
		_randomize_dodge()
		# For wanderers, the "dodge" is actually their main movement
		var force_dir = _dodge_dir
		ball.apply_central_impulse(force_dir * dodge_strength)
	
	# Keep speed within max_speed
	var speed = ball.linear_velocity.length()
	if speed < max_speed * 0.5: # If too slow, push a bit more
		ball.apply_central_force(ball.linear_velocity.normalized() * chase_force * 0.5)
	# Removed braking force to prevent energy loss
