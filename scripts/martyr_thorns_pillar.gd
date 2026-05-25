extends StaticBody2D
class_name MartyrThornsPillar

const BLOOD_NEEDLE_SCRIPT_PATH: String = "res://scripts/martyr_blood_needle.gd"

var team_id: int = -1
var source_ball: Ball = null
var needle_interval: float = 1.6
var needle_damage: float = 2.2
var needle_speed: float = 420.0
var needle_turn_speed: float = 1.55
var bleed_duration: float = 4.0
var bleed_base: float = 0.45
var bleed_speed: float = 0.2
var bleed_max_stacks: int = 3
var pillar_radius: float = 26.0
var _fire_timer: float = 0.6

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	add_to_group("pseudo_fixture")
	set_meta("fixture_item_id", "martyr_thorns_pillar")
	set_meta("team_id", team_id)
	set_meta("bleed_duration", bleed_duration)
	set_meta("bleed_base", bleed_base)
	set_meta("bleed_speed", bleed_speed)
	set_meta("bleed_max_stacks", bleed_max_stacks)
	
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = pillar_radius
	shape.shape = circle
	add_child(shape)

func _physics_process(delta: float) -> void:
	_fire_timer -= delta
	if _fire_timer > 0.0:
		queue_redraw()
		return
	_fire_timer = maxf(0.35, needle_interval)
	var target := _find_nearest_enemy_ball()
	if not is_instance_valid(target):
		queue_redraw()
		return
	_launch_blood_needle(target)
	queue_redraw()

func _draw() -> void:
	var base_color := Color(0.42, 0.08, 0.10, 0.94) if team_id == 0 else Color(0.56, 0.10, 0.14, 0.94)
	var spike_color := Color(0.94, 0.78, 0.82, 0.98)
	draw_circle(Vector2.ZERO, pillar_radius + 6.0, Color(base_color.r, base_color.g, base_color.b, 0.18))
	for i in range(6):
		var angle := TAU * float(i) / 6.0
		var tip := Vector2.RIGHT.rotated(angle) * (pillar_radius + 12.0)
		var left := Vector2.RIGHT.rotated(angle - 0.24) * (pillar_radius - 5.0)
		var right := Vector2.RIGHT.rotated(angle + 0.24) * (pillar_radius - 5.0)
		draw_polygon(PackedVector2Array([tip, left, right]), PackedColorArray([spike_color]))
	draw_circle(Vector2.ZERO, pillar_radius, base_color)
	draw_circle(Vector2.ZERO, pillar_radius * 0.45, Color(0.80, 0.24, 0.28, 0.95))

func _find_nearest_enemy_ball() -> Ball:
	var nearest: Ball = null
	var nearest_dist := 360.0
	for node in get_tree().get_nodes_in_group("balls"):
		if not (node is Ball):
			continue
		var ball: Ball = node
		if ball.is_dead or ball.team_id == team_id:
			continue
		var dist := global_position.distance_to(ball.global_position)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = ball
	return nearest

func _launch_blood_needle(target: Ball) -> void:
	var script := load(BLOOD_NEEDLE_SCRIPT_PATH)
	if script == null:
		return
	var needle := Area2D.new()
	needle.set_script(script)
	needle.global_position = global_position
	needle.source_team_id = team_id
	needle.target_ball = target
	needle.speed = needle_speed
	needle.turn_speed = needle_turn_speed
	needle.damage = needle_damage
	needle.bleed_duration = bleed_duration
	needle.bleed_base = bleed_base
	needle.bleed_speed = bleed_speed
	needle.bleed_max_stacks = bleed_max_stacks
	var launch_dir := (target.global_position - global_position).normalized()
	if launch_dir.length_squared() <= 0.001:
		launch_dir = Vector2.RIGHT.rotated(randf() * TAU)
	needle.set_launch_direction(launch_dir.rotated(randf_range(-0.18, 0.18)))
	get_parent().add_child.call_deferred(needle)
