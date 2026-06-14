extends Node2D

var team_id: int = -1 # Set by GameManager
var fire_interval: float = 10.0
var impact_damage: float = 20.0
var drag_speed: float = 450.0

var _timer: float = 0.0
var _is_active: bool = false
var _avg_center: Vector2 = Vector2.ZERO

func setup_fixture(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	team_id = team
	_avg_center = avg_center
	var stats = item_def.get("stats", {})
	fire_interval = stats.get("fire_interval", 10.0)
	impact_damage = stats.get("impact_damage", 20.0)
	drag_speed = stats.get("drag_speed", 450.0)

func _ready() -> void:
	# Start with a bit of a delay so it doesn't fire instantly on spawn
	_timer = 2.0 
	_is_active = true
	add_to_group("arena_fixtures")

func _physics_process(delta: float) -> void:
	if not _is_active: return
	
	# Only countdown during active match (GameManager handles pausing via process_mode if needed)
	_timer -= delta
	if _timer <= 0.0:
		_timer = fire_interval
		_fire()
	
	queue_redraw()

func _fire() -> void:
	var target := _find_nearest_enemy()
	if not target: return
	var emit_origin := _get_emit_origin()
	
	var dir := (target.global_position - emit_origin).normalized()
	if dir.length_squared() <= 0.001:
		dir = Vector2.RIGHT if team_id == 0 else Vector2.LEFT
	var spawn_offset := dir * 42.0
	
	var bolt_script: GDScript = load("res://scripts/projectiles/abyssal_anchor_bolt.gd")
	if not bolt_script: return
	
	var bolt: Area2D = Area2D.new()
	bolt.set_script(bolt_script)
	bolt.global_position = emit_origin + spawn_offset
	bolt.call("setup_bolt", self, emit_origin, dir, {
		"impact_damage": impact_damage,
		"drag_speed": drag_speed
	})
	get_parent().add_child.call_deferred(bolt)
	
	# Visual feedback for firing
	_spawn_flash_effect()

func _find_nearest_enemy() -> Ball:
	var nearest: Ball = null
	var nearest_dist: float = INF
	
	for ball in get_tree().get_nodes_in_group("balls"):
		if not is_instance_valid(ball) or ball.is_dead: continue
		if ball.team_id == team_id: continue # Friendly
		
		var dist: float = _get_emit_origin().distance_to(ball.global_position)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = ball
	
	return nearest

func _get_emit_origin() -> Vector2:
	return _avg_center if _avg_center != Vector2.ZERO else global_position

func _spawn_flash_effect() -> void:
	var pulse_script = load("res://scripts/world_effect_pulse.gd")
	if not pulse_script: return
	
	var pulse = Node2D.new()
	pulse.set_script(pulse_script)
	pulse.global_position = _get_emit_origin()
	pulse.color = Color(0.6, 0.2, 0.8, 0.8)
	pulse.radius = 60.0
	pulse.duration = 0.4
	get_parent().add_child.call_deferred(pulse)

func _draw() -> void:
	var draw_origin := _get_emit_origin()
	draw_set_transform(draw_origin, 0.0, Vector2.ONE)

	# Draw the gun base - A heavy, dark iron turret with a rotating top
	var base_color: Color = Color(0.1, 0.1, 0.12, 1.0)
	var accent_color: Color = Color(0.3, 0.1, 0.5, 1.0) # Purple abyss energy
	
	# Static base
	draw_circle(Vector2.ZERO, 30.0, base_color)
	draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 32, Color(0.4, 0.4, 0.4, 1.0), 3.0)
	
	# Energy core
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	draw_circle(Vector2.ZERO, 10.0 * pulse, accent_color)
	
	# Legendary glow
	draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 32, Color(1.0, 0.8, 0.2, 0.3), 2.0)
	
	# Timer arc
	var ratio: float = clampf(1.0 - (_timer / fire_interval), 0.0, 1.0)
	draw_arc(Vector2.ZERO, 35.0, -PI/2, -PI/2 + TAU * ratio, 32, Color(1.0, 0.8, 0.2, 0.8), 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
