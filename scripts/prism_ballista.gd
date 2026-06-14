extends StaticBody2D

var team_id: int = 0
var beam_damage: float = 3.5
var beam_slow: float = 0.4
var beam_duration: float = 4.0
var cooldown: float = 6.0

var _timer: float = 0.0
var _beam_active_timer: float = 0.0
var _avg_center: Vector2
var _gm: Node = null
var _beam_line: Line2D
var _beam_area: Area2D

func setup_fixture(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	var stats: Dictionary = item_def.get("stats", {})
	team_id = team
	beam_damage = float(stats.get("beam_damage", 3.5))
	beam_slow = float(stats.get("beam_slow", 0.4))
	beam_duration = float(stats.get("beam_duration", 4.0))
	cooldown = float(stats.get("cooldown", 6.0))
	_avg_center = avg_center
	_timer = cooldown

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)
	
	_beam_line = Line2D.new()
	_beam_line.width = 12.0
	_beam_line.default_color = Color(0.4, 0.8, 1.0, 0.0) # Transparent blue
	_beam_line.add_point(Vector2.ZERO)
	_beam_line.add_point(Vector2.RIGHT * 1000.0 if team_id == 0 else Vector2.LEFT * 1000.0)
	add_child(_beam_line)
	_beam_line.position = _avg_center - global_position
	
	_beam_area = Area2D.new()
	_beam_area.collision_layer = 0
	_beam_area.collision_mask = 1 | 32 # Balls and hostile summons
	var shape = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(1000.0, 20.0)
	shape.shape = rect
	shape.position = Vector2(500.0, 0.0) if team_id == 0 else Vector2(-500.0, 0.0)
	_beam_area.add_child(shape)
	add_child(_beam_area)
	_beam_area.position = _avg_center - global_position
	_beam_area.monitoring = false

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		return
		
	if _beam_active_timer > 0.0:
		_beam_active_timer -= delta
		_process_beam_hit(delta)
		if _beam_active_timer <= 0.0:
			_deactivate_beam()
	else:
		_timer -= delta
		if _timer <= 0.0:
			_activate_beam()
			_timer = cooldown

func _activate_beam() -> void:
	_beam_active_timer = beam_duration
	_beam_line.default_color.a = 0.7
	_beam_area.monitoring = true
	
	var tween = create_tween()
	tween.tween_property(_beam_line, "width", 24.0, 0.1)
	tween.parallel().tween_property(_beam_line, "default_color:a", 0.8, 0.1)

func _deactivate_beam() -> void:
	_beam_area.monitoring = false
	var tween = create_tween()
	tween.tween_property(_beam_line, "width", 0.0, 0.3)
	tween.parallel().tween_property(_beam_line, "default_color:a", 0.0, 0.3)

func _process_beam_hit(delta: float) -> void:
	for body in _beam_area.get_overlapping_bodies():
		_try_damage_beam_target(body, delta)
	for area in _beam_area.get_overlapping_areas():
		_try_damage_beam_target(area, delta)

func _try_damage_beam_target(target: Node, delta: float) -> void:
	if not target.has_method("take_damage"):
		return
	if bool(target.get("is_dead")):
		return
	if target is Ball:
		var target_ball: Ball = target
		if target_ball.team_id == team_id:
			return
		target_ball.take_damage(beam_damage * delta, null, false, true)
		if target_ball.has_method("apply_slow"):
			target_ball.apply_slow(beam_slow, 0.2)
		else:
			target_ball.linear_velocity *= (1.0 - beam_slow * delta * 5.0)
		return
	var target_team_id = target.get("team_id")
	if target_team_id != null:
		if int(target_team_id) == team_id:
			return
		target.take_damage(beam_damage * delta, null)
		return
	var source_ball = target.get("source_ball")
	if is_instance_valid(source_ball) and source_ball is Ball:
		if int(source_ball.team_id) == team_id:
			return
		target.take_damage(beam_damage * delta, null)
