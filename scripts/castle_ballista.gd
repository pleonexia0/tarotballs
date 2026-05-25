extends StaticBody2D

var team_id: int = 0
var bolt_damage: float = 6.0
var broken_arrow_damage: float = 3.0
var broken_arrow_duration: float = 5.0
var armor_break_stacks: int = 1
var cooldown: float = 5.0

var _timer: float = 0.0
var _avg_center: Vector2
var _gm: Node = null

func setup_ballista(item_def: Dictionary, team: int, avg_center: Vector2) -> void:
	var stats: Dictionary = item_def.get("stats", {})
	team_id = team
	bolt_damage = float(stats.get("bolt_damage", 6.0))
	broken_arrow_damage = float(stats.get("broken_arrow_damage", 3.0))
	broken_arrow_duration = float(stats.get("broken_arrow_duration", 5.0))
	armor_break_stacks = int(stats.get("armor_break_stacks", 1))
	cooldown = float(stats.get("cooldown", 5.0))
	_avg_center = avg_center
	_timer = cooldown # 初次发射等待一个完整冷却周期

func _ready() -> void:
	_gm = get_tree().root.find_child("GameManager", true, false)

func _physics_process(delta: float) -> void:
	if _gm and not _gm.match_active:
		return
		
	_timer -= delta
	if _timer <= 0:
		_fire_bolt()
		_timer = cooldown

func _fire_bolt() -> void:
	var bolt_script := load("res://scripts/projectiles/ballista_bolt.gd")
	var bolt := Area2D.new()
	bolt.set_script(bolt_script)
	
	# 弩箭朝向：0号团队向右（敌方半场），1号团队向左
	var direction := Vector2.RIGHT if team_id == 0 else Vector2.LEFT
	
	# 设置初始位置为弩机的中心
	bolt.global_position = _avg_center
	
	bolt.setup_bolt(direction, team_id, bolt_damage, armor_break_stacks, broken_arrow_damage, broken_arrow_duration)
	get_parent().add_child(bolt)
	
	# 视觉反馈：弩机发射时的轻微震动或闪烁
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(1.5, 1.5, 1.5), 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)
