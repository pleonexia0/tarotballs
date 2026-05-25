extends Area2D

var team_id: int
var damage: float
var duration: float
var _timer: float = 0.0

func setup_arrow(team: int, dmg: float, dur: float) -> void:
	team_id = team
	damage = dmg
	duration = dur
	_timer = duration
	
	collision_layer = 0
	collision_mask = 1 # 仅针对球
	
	# 设置碰撞形状
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	add_child(shape)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0:
		queue_free()
	
	# 闪烁效果，提醒即将消失
	if _timer < 1.5:
		modulate.a = 0.3 + 0.7 * abs(sin(Time.get_ticks_msec() * 0.01))
	
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if body is Ball and body.team_id != team_id:
		if body.has_method("take_damage"):
			body.take_damage(damage, self, false, true) # is_item_damage = true
		
		# 命中后消失
		queue_free()

func _draw() -> void:
	# 绘制断箭残骸
	var color := Color(0.7, 0.7, 0.7, 0.8)
	if team_id != 0:
		color = Color(0.8, 0.5, 0.5, 0.8)
		
	# 断掉的箭杆
	draw_line(Vector2(-8, 0), Vector2(4, 0), color, 2.0)
	# 箭羽部分
	draw_line(Vector2(-8, -3), Vector2(-5, 0), color, 1.5)
	draw_line(Vector2(-8, 3), Vector2(-5, 0), color, 1.5)
	
	# 小范围碎屑感
	for i in range(3):
		var offset := Vector2(randf_range(-5, 5), randf_range(-5, 5))
		draw_circle(offset, 1.5, color)
