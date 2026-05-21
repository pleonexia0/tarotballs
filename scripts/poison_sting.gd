extends Area2D
class_name PoisonSting

var poison_damage: float = 5.0
var poison_duration: float = 3.0
var immediate_damage: float = 1.0
var radius: float = 12.0
var source_ball: Ball = null
var _hit_cooldowns: Dictionary = {} # ball -> timer

func _ready() -> void:
	# Layer 16 for stings, mask 1 for balls and 32 for spawnlings
	collision_layer = 16
	collision_mask = 33
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Visual shape
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	call_deferred("add_child", shape)
	
	# Scale up effect
	scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	var expired: Array = []
	for target in _hit_cooldowns.keys():
		if not is_instance_valid(target):
			expired.append(target)
			continue
		_hit_cooldowns[target] -= delta
		if _hit_cooldowns[target] <= 0:
			expired.append(target)
	for target in expired:
		_hit_cooldowns.erase(target)
	
	# Check for balls already overlapping since body_entered only fires once
	for body in get_overlapping_bodies():
		if body is Ball and body != source_ball and (not is_instance_valid(source_ball) or source_ball.is_hostile_to_ball(body)):
			_try_poison(body)
	for area in get_overlapping_areas():
		if area is EmpressSpawnling and (not is_instance_valid(source_ball) or source_ball.is_hostile_to_spawnling(area)):
			_try_sting_spawnling(area)

func _draw() -> void:
	# Draw a purple spikey shape
	var points = 8
	var outer_r = radius
	var inner_r = radius * 0.5
	var pts = PackedVector2Array()
	for i in range(points * 2):
		var r = outer_r if i % 2 == 0 else inner_r
		var angle = (float(i) / float(points * 2)) * TAU
		pts.append(Vector2(cos(angle), sin(angle)) * r)
	
	draw_polygon(pts, [Color(0.5, 0, 0.7, 0.8)])
	for i in range(pts.size()):
		draw_line(pts[i], pts[(i+1)%pts.size()], Color(0.8, 0.3, 1.0, 1.0), 2.0)

func _on_body_entered(body: Node) -> void:
	if body == source_ball:
		return
	if body is Ball and (not is_instance_valid(source_ball) or source_ball.is_hostile_to_ball(body)):
		_try_poison(body)

func _on_area_entered(area: Area2D) -> void:
	if area == source_ball:
		return
	if area is EmpressSpawnling and (not is_instance_valid(source_ball) or source_ball.is_hostile_to_spawnling(area)):
		_try_sting_spawnling(area)

func _try_poison(ball: Ball) -> void:
	if ball in _hit_cooldowns or ball.is_dead:
		return
		
	if ball.has_method("apply_poison"):
		# Immediate damage
		var attacker = source_ball if is_instance_valid(source_ball) else null
		ball.take_damage(immediate_damage, attacker)
		# Dot poison
		ball.apply_poison(poison_damage, poison_duration)
		_hit_cooldowns[ball] = 0.5 # Prevent spamming every frame

func _try_sting_spawnling(spawnling: EmpressSpawnling) -> void:
	if spawnling in _hit_cooldowns or spawnling.is_dead:
		return
	var attacker = source_ball if is_instance_valid(source_ball) else null
	spawnling.take_damage(immediate_damage + poison_damage * 0.45, attacker)
	_hit_cooldowns[spawnling] = 0.5
