extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 1200.0
var team_id: int = 0
var damage: float = 15.0
var bind_duration: float = 1.5
var bleed_stacks: int = 3
var lifetime: float = 3.0
var turn_speed: float = 8.0

func setup_trapping_bolt(dir: Vector2, team: int, dmg: float, bind: float, stacks: int) -> void:
	direction = dir
	team_id = team
	damage = dmg
	bind_duration = bind
	bleed_stacks = stacks
	rotation = direction.angle()

	collision_layer = 8
	collision_mask = 1 | 4

	var shape_node := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(40, 12)
	shape_node.shape = rect_shape
	add_child(shape_node)

func _ready() -> void:
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if has_meta("homing_target") and is_instance_valid(get_meta("homing_target")):
		var target = get_meta("homing_target")
		if not target.get("is_dead"):
			var strength = float(get_meta("homing_strength", turn_speed))
			var desired_direction: Vector2 = (target.global_position - global_position).normalized()
			if direction.length_squared() <= 0.001:
				direction = desired_direction
			else:
				direction = direction.lerp(desired_direction, clampf(strength * delta, 0.0, 1.0)).normalized()
			rotation = direction.angle()

	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	queue_redraw()

func _on_body_entered(body: Node) -> void:
	if body is Ball:
		if body.team_id != team_id and not body.is_dead:
			body.take_damage(damage)
			if body.has_method("apply_forced_freeze"):
				body.apply_forced_freeze(bind_duration)
			if body.has_method("apply_speed_bleed"):
				body.apply_speed_bleed(bleed_stacks, 3.0, 5)
			queue_free()
	elif body is StaticBody2D and not body.is_in_group("pseudo_fixture"):
		queue_free()

func _draw() -> void:
	var shaft_color := Color(0.72, 0.48, 0.22)
	var accent_color := Color(0.92, 0.22, 0.42) if team_id == 0 else Color(0.9, 0.4, 0.4)
	var tip_color := Color(0.95, 0.95, 0.98)

	draw_line(Vector2(-16, 0), Vector2(12, 0), shaft_color, 3.0)
	draw_polyline(PackedVector2Array([
		Vector2(8, -5),
		Vector2(18, 0),
		Vector2(8, 5)
	]), tip_color, 3.0)
	draw_line(Vector2(-16, -5), Vector2(-9, 0), accent_color, 2.0)
	draw_line(Vector2(-16, 5), Vector2(-9, 0), accent_color, 2.0)
