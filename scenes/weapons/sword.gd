extends Area2D
class_name Sword

@export var damage: float = 8.0
@export var spin_speed: float = 2.5
@export var orbit_distance: float = 50.0
@export var knockback_force: float = 400.0
@export var hit_cooldown: float = 0.4

var owner_ball: Ball
var angle: float = 0.0
var _hit_timers: Dictionary = {}
var _hit_spark_scene: PackedScene = preload("res://scenes/effects/hit_spark.tscn")

func _ready() -> void:
	owner_ball = get_parent().get_parent() as Ball
	angle = randf() * TAU

func _physics_process(delta: float) -> void:
	if not is_instance_valid(owner_ball) or owner_ball.is_dead:
		return
	angle += spin_speed * TAU * delta
	position = Vector2(cos(angle), sin(angle)) * orbit_distance
	rotation = angle + PI / 2.0
	# Tick cooldowns
	var expired: Array = []
	for target in _hit_timers:
		_hit_timers[target] -= delta
		if _hit_timers[target] <= 0.0:
			expired.append(target)
	for t in expired:
		_hit_timers.erase(t)
	# Deal damage to overlapping balls
	for body in get_overlapping_bodies():
		if body is Ball and body != owner_ball and not body.is_dead:
			if body in _hit_timers:
				continue
			_hit_timers[body] = hit_cooldown
			if body.try_justice_block_from_point(global_position, damage, owner_ball, knockback_force):
				continue
			body.take_damage(damage, owner_ball)
			var spark = _hit_spark_scene.instantiate()
			spark.global_position = (global_position + body.global_position) / 2.0
			get_tree().current_scene.add_child(spark)
			var direction = (body.global_position - owner_ball.global_position).normalized()
			body.apply_central_impulse(direction * knockback_force)
