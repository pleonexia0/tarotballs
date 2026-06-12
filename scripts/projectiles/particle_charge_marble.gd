extends Area2D
class_name ParticleChargeMarble

var source_fixture: Node2D = null
var team_id: int = -1
var damage: float = 3.5
var arc_damage_per_sec: float = 8.0
var connection_radius: float = 150.0
var speed: float = 600.0
var bounces_left: int = 4

var _velocity: Vector2 = Vector2.ZERO
var _trail_points: Array[Vector2] = []
var _trail_lifetime: float = 1.0
var _trail_timer: float = 0.0

func setup_marble(source: Node2D, direction: Vector2, stats: Dictionary) -> void:
	source_fixture = source
	team_id = source.get("team_id") if "team_id" in source else -1
	_velocity = direction.normalized() * speed
	damage = stats.get("marble_damage", 3.5)
	arc_damage_per_sec = stats.get("arc_damage_per_sec", 8.0)
	connection_radius = stats.get("connection_radius", 150.0)
	
	# Set up collision
	collision_layer = 32 # Projectile layer
	collision_mask = 1 | 4 # Balls and Walls

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("projectiles")
	add_to_group("charge_marbles")
	
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child.call_deferred(shape)

func _physics_process(delta: float) -> void:
	# Update trail points
	_trail_timer += delta
	if _trail_timer >= 0.05:
		_trail_timer = 0.0
		_trail_points.push_front(global_position)
		if _trail_points.size() > 10:
			_trail_points.pop_back()
			
	# Move
	position += _velocity * delta
	
	# Damage nearby enemies (Arc trail damage)
	_process_arc_damage(delta)
	
	# Jacob's Ladder effect damage
	_process_connection_damage(delta)
	
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if is_queued_for_deletion(): return
	if body == source_fixture: return
	
	if body is Ball:
		if body.team_id != team_id and not body.is_dead:
			body.take_damage(damage, null, false, true)
			_ricochet(body)
	elif body is StaticBody2D:
		_ricochet(body)

func _ricochet(node: Node) -> void:
	var current_dir := _velocity.normalized()
	var bounce_dir := -current_dir
	if node is Node2D:
		var diff: Vector2 = global_position - node.global_position
		if diff.length_squared() > 0.001:
			bounce_dir = diff.normalized()
	
	_velocity = bounce_dir * speed
	bounces_left -= 1
	if bounces_left <= 0:
		queue_free()

func _process_arc_damage(delta: float) -> void:
	# Damage enemies near the trail
	if _trail_points.is_empty(): return
	
	for enemy in get_tree().get_nodes_in_group("balls"):
		if not is_instance_valid(enemy) or enemy.is_dead or enemy.team_id == team_id: continue
		
		# Check distance to trail segments
		for i in range(_trail_points.size() - 1):
			var p1 = _trail_points[i]
			var p2 = _trail_points[i+1]
			var dist = _dist_to_segment(enemy.global_position, p1, p2)
			if dist < enemy.ball_radius + 10.0:
				enemy.take_damage(arc_damage_per_sec * delta, null, false, true)
				break

func _process_connection_damage(delta: float) -> void:
	# Check other marbles in the group
	var siblings = get_tree().get_nodes_in_group("charge_marbles")
	for sibling in siblings:
		if sibling == self or not is_instance_valid(sibling): continue
		
		var dist_sq = global_position.distance_squared_to(sibling.global_position)
		if dist_sq < connection_radius * connection_radius:
			# Damage enemies between us
			for enemy in get_tree().get_nodes_in_group("balls"):
				if not is_instance_valid(enemy) or enemy.is_dead or enemy.team_id == team_id: continue
				
				var enemy_dist = _dist_to_segment(enemy.global_position, global_position, sibling.global_position)
				if enemy_dist < enemy.ball_radius + 5.0:
					enemy.take_damage(arc_damage_per_sec * 1.5 * delta, null, false, true)

func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab = b - a
	var ap = p - a
	var t = ap.dot(ab) / ab.length_squared()
	t = clampf(t, 0.0, 1.0)
	var closest_point = a + t * ab
	return p.distance_to(closest_point)

func _draw() -> void:
	# Draw marble core
	var color = Color(0.4, 0.8, 1.0, 1.0)
	draw_circle(Vector2.ZERO, 6.0, color)
	draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
	
	# Draw electric trail
	if _trail_points.size() > 1:
		for i in range(_trail_points.size() - 1):
			var p1 = to_local(_trail_points[i])
			var p2 = to_local(_trail_points[i+1])
			var alpha = 1.0 - (float(i) / _trail_points.size())
			_draw_electric_arc(p1, p2, Color(0.6, 0.9, 1.0, alpha * 0.6), 2.0)
			
	# Draw connections to siblings (Jacob's Ladder)
	var siblings = get_tree().get_nodes_in_group("charge_marbles")
	for sibling in siblings:
		if sibling == self or not is_instance_valid(sibling): continue
		var dist_sq = global_position.distance_squared_to(sibling.global_position)
		if dist_sq < connection_radius * connection_radius:
			var target_pos = to_local(sibling.global_position)
			_draw_electric_arc(Vector2.ZERO, target_pos, Color(0.8, 1.0, 1.0, 0.8), 3.0)

func _draw_electric_arc(from: Vector2, to: Vector2, arc_color: Color, width: float) -> void:
	var dist = from.distance_to(to)
	if dist < 2.0: return
	
	var steps = int(dist / 10.0) + 2
	var points = PackedVector2Array()
	points.append(from)
	
	var dir = (to - from).normalized()
	var normal = Vector2(-dir.y, dir.x)
	
	for i in range(1, steps - 1):
		var t = float(i) / (steps - 1)
		var p = from.lerp(to, t)
		var offset = normal * randf_range(-4.0, 4.0)
		points.append(p + offset)
		
	points.append(to)
	draw_polyline(points, arc_color, width)
	# Inner bright line
	draw_polyline(points, Color.WHITE, width * 0.4)
