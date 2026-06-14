extends StaticBody2D

var team_id: int = -1
var fire_interval: float = 1.2
var marble_count: int = 6
var marble_damage: float = 3.5
var arc_damage_per_sec: float = 8.0
var connection_radius: float = 150.0

var _cooldown_timer: float = 0.0
var _avg_center: Vector2 = Vector2.ZERO

func setup_fixture(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	team_id = team
	_avg_center = avg_center
	var stats = item_def.get("stats", {})
	fire_interval = stats.get("cooldown", 1.2)
	marble_count = int(stats.get("marble_count", 6))
	marble_damage = stats.get("marble_damage", 3.5)
	arc_damage_per_sec = stats.get("arc_damage_per_sec", 8.0)
	connection_radius = stats.get("connection_radius", 150.0)

func _ready() -> void:
	add_to_group("arena_fixtures")
	# We need to detect collisions from balls. 
	# Since it's a StaticBody2D, we'll rely on the Ball script calling a method or physics collision.
	# But most fixtures in this game use an Area2D for easier detection or meta tags.
	# Let's add a meta tag so Ball.gd knows it can trigger this.
	set_meta("is_interactive_fixture", true)

func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	queue_redraw()

# Called by Ball.gd when it hits this fixture
func on_hit_by_ball(_ball: Node2D) -> void:
	if _cooldown_timer <= 0.0:
		_trigger_burst()
		_cooldown_timer = fire_interval

func _trigger_burst() -> void:
	var marble_script: GDScript = load("res://scripts/projectiles/particle_charge_marble.gd")
	if not marble_script: return
	var emit_origin := _get_emit_origin()
	
	var stats = {
		"marble_damage": marble_damage,
		"arc_damage_per_sec": arc_damage_per_sec,
		"connection_radius": connection_radius
	}
	
	for i in range(marble_count):
		var dir = Vector2.RIGHT.rotated(randf() * TAU)
		var marble = Area2D.new()
		marble.set_script(marble_script)
		marble.global_position = emit_origin
		marble.call("setup_marble", self, dir, stats)
		get_parent().add_child.call_deferred(marble)
		
	# Visual effect
	_spawn_flash()

func _spawn_flash() -> void:
	var pulse_script = load("res://scripts/world_effect_pulse.gd")
	if not pulse_script: return
	var pulse = Node2D.new()
	pulse.set_script(pulse_script)
	pulse.global_position = _get_emit_origin()
	pulse.color = Color(0.4, 0.8, 1.0, 0.8)
	pulse.radius = 80.0
	pulse.duration = 0.3
	get_parent().add_child.call_deferred(pulse)

func _get_emit_origin() -> Vector2:
	return _avg_center if _avg_center != Vector2.ZERO else global_position

func _draw() -> void:
	var draw_origin := _avg_center
	if draw_origin == Vector2.ZERO:
		draw_origin = Vector2.ZERO
	draw_set_transform(draw_origin, 0.0, Vector2.ONE)

	# Draw the tower - High-tech metallic tower with blue energy coils
	var base_color = Color(0.2, 0.2, 0.25, 1.0)
	var energy_color = Color(0.4, 0.8, 1.0, 1.0)
	
	# Base
	draw_circle(Vector2.ZERO, 25.0, base_color)
	draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 32, Color(0.5, 0.5, 0.6, 1.0), 2.0)
	
	# Coils
	for i in range(3):
		var r = 10.0 + i * 6.0
		var alpha = 0.3 + 0.7 * (1.0 - (_cooldown_timer / fire_interval))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(energy_color.r, energy_color.g, energy_color.b, alpha * 0.5), 2.0)
		
	# Core
	var pulse = 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.01)
	draw_circle(Vector2.ZERO, 6.0 * pulse, energy_color)
	
	# Legendary glow
	draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color(1.0, 0.8, 0.2, 0.3), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
