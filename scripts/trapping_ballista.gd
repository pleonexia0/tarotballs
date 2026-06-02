extends StaticBody2D

var team_id: int = 0
var damage: float = 15.0
var bind_duration: float = 1.5
var bleed_damage: float = 8.0
var cooldown: float = 3.5

var _timer: float = 0.0
var _avg_center: Vector2
var _gm: Node = null

func setup_ballista(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	var stats: Dictionary = item_def.get("stats", {})
	team_id = team
	damage = float(stats.get("damage", 15.0))
	bind_duration = float(stats.get("bind_duration", 1.5))
	bleed_damage = float(stats.get("bleed_damage", 8.0))
	cooldown = float(stats.get("cooldown", 3.5))
	_avg_center = avg_center
	_timer = cooldown

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		return
		
	_timer -= delta
	if _timer <= 0:
		_fire_trapping_bolt()
		_timer = cooldown

func _fire_trapping_bolt() -> void:
	var bolt_script := load("res://scripts/projectiles/trapping_bolt.gd")
	if not bolt_script:
		# Fallback to standard bolt if trapping_bolt not yet implemented
		bolt_script = load("res://scripts/projectiles/ballista_bolt.gd")
		
	var bolt := Area2D.new()
	bolt.set_script(bolt_script)
	var direction := Vector2.RIGHT if team_id == 0 else Vector2.LEFT
	bolt.global_position = _avg_center
	
	if bolt.has_method("setup_trapping_bolt"):
		bolt.call("setup_trapping_bolt", direction, team_id, damage, bind_duration, bleed_damage)
	else:
		bolt.call("setup_bolt", direction, team_id, damage, 0, 0, 0)
		
	get_parent().add_child(bolt)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(2.0, 1.2, 1.2), 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)
