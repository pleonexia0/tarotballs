extends Area2D

var team_id: int
var cooldown: float = 10.0
var warning_duration: float = 1.2
var active_duration: float = 2.2
var pull_radius: float = 140.0
var pull_force: float = 800.0

var _timer: float = 0.0
var _gm: Node = null
var _anchor_pos: Vector2 = Vector2.ZERO

func setup_anchor(team: int, stats: Dictionary, avg_center: Vector2 = Vector2.ZERO) -> void:
	team_id = team
	_anchor_pos = avg_center
	cooldown = float(stats.get("cooldown", 10.0))
	warning_duration = float(stats.get("warning_duration", 1.2))
	active_duration = float(stats.get("active_duration", 2.2))
	pull_radius = float(stats.get("pull_radius", 140.0))
	pull_force = float(stats.get("pull_force", 800.0))
	# Initial delay so it doesn't trigger immediately at round start
	_timer = cooldown * 0.5 

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		return
		
	_timer -= delta
	if _timer <= 0:
		_trigger_vortex()
		_timer = cooldown

func _trigger_vortex() -> void:
	var vortex_script: GDScript = load("res://scripts/gravity_anchor_vortex.gd")
	var vortex: Node2D = Node2D.new()
	vortex.set_script(vortex_script)
	
	vortex.setup_vortex(
		team_id, 
		warning_duration, 
		active_duration, 
		pull_radius, 
		pull_force
	)
	
	get_parent().add_child(vortex)
	# Set position AFTER adding to tree to ensure global_position works correctly
	vortex.global_position = _anchor_pos
