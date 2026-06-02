extends Area2D

var direction: Vector2
var team_id: int
var damage: float
var armor_break: int
var broken_arrow_damage: float
var broken_arrow_duration: float
var speed: float = 600.0

func setup_bolt(dir: Vector2, team: int, dmg: float, ab: int, bad: float, badur: float) -> void:
	direction = dir
	team_id = team
	damage = dmg
	armor_break = ab
	broken_arrow_damage = bad
	broken_arrow_duration = badur
	rotation = direction.angle()
	
	# 设置碰撞掩码：1是球，4是墙壁和障碍物
	collision_layer = 0
	collision_mask = 1 | 4
	
	# 动态添加碰撞形状，确保有判定范围
	var shape_node := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	# 加粗判定范围：长度 40，宽度 12 (原先只有线绘制，判定范围是 0)
	rect_shape.size = Vector2(40, 12)
	shape_node.shape = rect_shape
	add_child(shape_node)

func _ready() -> void:
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	# Homing logic from meta
	if has_meta("homing_target") and is_instance_valid(get_meta("homing_target")):
		var target = get_meta("homing_target")
		if not target.get("is_dead", false):
			var strength = float(get_meta("homing_strength", 2.0))
			var desired_direction = (target.global_position - global_position).normalized()
			direction = direction.lerp(desired_direction, delta * strength).normalized()
			rotation = direction.angle()

	position += direction * speed * delta

func _on_body_entered(body: Node) -> void:
	if body is Ball:
		if not body.is_dead and body.team_id != team_id:
			_on_hit_ball(body)
	elif body.is_in_group("arena_boundary"):
		# 弩箭穿过障碍物，仅在命中竞技场边界墙壁时钉入断箭
		_on_hit_wall(body)

func _on_hit_ball(ball: Ball) -> void:
	# 造成伤害并施加破甲
	if ball.has_method("take_damage"):
		ball.take_damage(damage, null, false, true) # is_item_damage = true
	if ball.has_method("apply_armor_break"):
		ball.apply_armor_break(armor_break)
	
	# 给球一个冲击力
	if ball.has_method("apply_external_impulse"):
		ball.apply_external_impulse(direction * 400.0)
	
	# 命中特效
	_spawn_hit_effect()
	queue_free()

func _on_hit_wall(_wall: Node) -> void:
	# 在命中位置生成断箭
	_spawn_broken_arrow()
	queue_free()

func _spawn_broken_arrow() -> void:
	var arrow_script := load("res://scripts/projectiles/broken_arrow.gd")
	var arrow := Area2D.new()
	arrow.set_script(arrow_script)
	arrow.global_position = global_position
	arrow.rotation = rotation
	arrow.setup_arrow(team_id, broken_arrow_damage, broken_arrow_duration)
	get_parent().add_child(arrow)

func _spawn_hit_effect() -> void:
	# 可以在此处添加粒子或简单的圆圈脉冲
	pass

func _draw() -> void:
	# 绘制一支简单的重弩箭
	var color := Color(0.9, 0.8, 0.4)
	if team_id != 0:
		color = Color(1.0, 0.4, 0.4)
		
	# 箭杆
	draw_line(Vector2(-15, 0), Vector2(15, 0), color, 3.0)
	# 箭头
	draw_polyline(PackedVector2Array([
		Vector2(5, -6),
		Vector2(15, 0),
		Vector2(5, 6)
	]), color, 3.0)
	# 箭羽
	draw_line(Vector2(-15, -4), Vector2(-10, 0), color, 2.0)
	draw_line(Vector2(-15, 4), Vector2(-10, 0), color, 2.0)
