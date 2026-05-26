extends Node2D
class_name StarMapMeteor

var source_ball: Ball = null
var target_ball: Ball = null
var target_position: Vector2 = Vector2.ZERO
var fall_speed: float = 980.0
var impact_radius: float = 360.0
var direct_hit_radius: float = 56.0
var damage: float = 5.4
var splash_damage: float = 3.1
var _impact_timer: float = -1.0
var _fall_direction: Vector2 = Vector2.DOWN

func _ready() -> void:
	if is_instance_valid(target_ball):
		target_position = target_ball.global_position
	# 陨石从目标的左上方落下
	var start_offset := Vector2(-700.0, -900.0)
	global_position = target_position + start_offset
	_fall_direction = -start_offset.normalized()

func _physics_process(delta: float) -> void:
	if _impact_timer > 0.0:
		_impact_timer -= delta
		if _impact_timer <= 0.0:
			queue_free()
		queue_redraw()
		return
		
	# 沿着下落方向移动
	var movement := _fall_direction * fall_speed * delta
	var to_target := target_position - global_position
	
	# 如果这一步移动会越过目标点，则直接到达目标点并爆炸
	if movement.length() >= to_target.length():
		global_position = target_position
		_impact()
		return
		
	global_position += movement
	queue_redraw()

func _draw() -> void:
	if _impact_timer > 0.0:
		var life := clampf(_impact_timer / 0.30, 0.0, 1.0)
		var radius := impact_radius * (0.4 + (1.0 - life) * 0.8)
		draw_circle(Vector2.ZERO, radius * 0.58, Color(1.0, 0.54, 0.22, 0.14 * life))
		draw_circle(Vector2.ZERO, radius * 0.28, Color(1.0, 0.80, 0.42, 0.22 * life))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(1.0, 0.72, 0.42, 0.92 * life), 10.0, true)
		draw_arc(Vector2.ZERO, direct_hit_radius * (1.0 + (1.0 - life) * 0.35), 0.0, TAU, 24, Color(1.0, 0.88, 0.62, 0.78 * life), 6.0, true)
		return
	
	# 根据下落方向旋转绘制内容
	draw_set_transform(Vector2.ZERO, _fall_direction.angle() - PI/2.0, Vector2.ONE)
	draw_line(Vector2(0.0, -168.0), Vector2.ZERO, Color(1.0, 0.64, 0.26, 0.62), 28.0)
	draw_circle(Vector2.ZERO, 48.0, Color(0.38, 0.16, 0.12, 0.98))
	draw_circle(Vector2.ZERO, 30.0, Color(1.0, 0.70, 0.28, 0.92))
	draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.88, 0.60, 0.82))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _impact() -> void:
	if is_instance_valid(source_ball):
		for other_node in source_ball.get_tree().get_nodes_in_group("balls"):
			if not (other_node is Ball):
				continue
			var other: Ball = other_node
			if other.is_dead or not source_ball.is_hostile_to_ball(other):
				continue
				
			var dist := global_position.distance_to(other.global_position)
			var applied := 0.0
			
			# 判定逻辑优化：距离中心近的受全额伤害，稍远的受溅射伤害
			if dist <= direct_hit_radius + other.ball_radius:
				applied = damage
			elif dist <= impact_radius + other.ball_radius:
				applied = splash_damage
				
			if applied <= 0.0:
				continue
				
			other.take_damage(applied, source_ball)
			var pulse_radius := other.ball_radius * 1.7 if applied >= damage else other.ball_radius * 1.35
			other._spawn_contact_effect_pulse(Color(1.0, 0.62, 0.30, 0.92), pulse_radius, 0.26)
			
			# 给受害者一个向外的冲力
			var push_dir := (other.global_position - global_position).normalized()
			if push_dir.length_squared() > 0.001:
				other.apply_external_impulse(push_dir * (800.0 if applied >= damage else 400.0))
				
	_impact_timer = 0.30
	queue_redraw()
