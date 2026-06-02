extends StaticBody2D

var team_id: int = 0
var cloud_radius: float = 160.0
var vulnerability_mult: float = 1.4
var slow_mult: float = 0.5
var silence_duration: float = 1.2
var duration: float = 5.0
var cooldown: float = 8.0

var _timer: float = 0.0
var _avg_center: Vector2
var _gm: Node = null

func setup_fixture(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	var stats: Dictionary = item_def.get("stats", {})
	team_id = team
	cloud_radius = float(stats.get("cloud_radius", 160.0))
	vulnerability_mult = float(stats.get("vulnerability_mult", 1.4))
	slow_mult = float(stats.get("slow_mult", 0.5))
	silence_duration = float(stats.get("silence_duration", 1.2))
	duration = float(stats.get("duration", 5.0))
	cooldown = float(stats.get("cooldown", 8.0))
	_avg_center = avg_center
	_timer = 2.0 # Wait a bit before first cloud

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		return
		
	_timer -= delta
	if _timer <= 0:
		_spawn_cursed_cloud()
		_timer = cooldown

func _spawn_cursed_cloud() -> void:
	var cloud_script := load("res://scripts/cursed_ink_cloud.gd")
	var cloud := Area2D.new()
	cloud.set_script(cloud_script)
	cloud.global_position = _avg_center
	
	cloud.setup_cloud(team_id, cloud_radius, duration, vulnerability_mult, slow_mult, silence_duration)
	get_parent().add_child(cloud)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(0.2, 0.1, 0.3), 0.2)
	tween.tween_property(self, "modulate", Color.WHITE, 0.3)
