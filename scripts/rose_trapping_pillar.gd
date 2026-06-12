extends StaticBody2D

var team_id: int = 0
var bind_duration: float = 2.2
var bleed_stacks: int = 4
var bleed_duration: float = 4.2
var bleed_max_stacks: int = 5
var trigger_radius: float = 140.0
var cooldown: float = 5.0

var _timer: float = 0.0
var _avg_center: Vector2
var _gm: Node = null
var _trigger_area: Area2D

func setup_fixture(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	var stats: Dictionary = item_def.get("stats", {})
	team_id = team
	bind_duration = float(stats.get("bind_duration", 2.2))
	bleed_stacks = int(stats.get("bleed_stacks", 4))
	bleed_duration = float(stats.get("bleed_duration", 4.2))
	bleed_max_stacks = int(stats.get("bleed_max_stacks", 5))
	trigger_radius = float(stats.get("trigger_radius", 140.0))
	cooldown = float(stats.get("cooldown", 5.0))
	_avg_center = avg_center

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)
	
	_trigger_area = Area2D.new()
	_trigger_area.collision_layer = 0
	_trigger_area.collision_mask = 1 # Balls
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = trigger_radius
	shape.shape = circle
	_trigger_area.add_child(shape)
	add_child(_trigger_area)
	_trigger_area.position = _avg_center - global_position

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		return
		
	if _timer > 0.0:
		_timer -= delta
		return
		
	for body in _trigger_area.get_overlapping_bodies():
		if body is Ball and body.team_id != team_id and not body.is_dead:
			_trigger_vines(body)
			_timer = cooldown
			break

func _trigger_vines(target: Ball) -> void:
	# Visual effect: Rose vine pulse
	if target.has_method("_spawn_world_effect_pulse"):
		target.call("_spawn_world_effect_pulse", target.global_position, Color(0.8, 0.1, 0.3, 0.8), trigger_radius, 0.4)
	
	target.take_damage(5.0) # Small initial damage
	if target.has_method("apply_forced_freeze"):
		target.apply_forced_freeze(bind_duration)
	if target.has_method("apply_speed_bleed"):
		target.apply_speed_bleed(bleed_stacks, bleed_duration, bleed_max_stacks)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(2.5, 0.5, 1.0), 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.2)
