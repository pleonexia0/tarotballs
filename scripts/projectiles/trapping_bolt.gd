extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 1200.0
var team_id: int = 0
var damage: float = 15.0
var bind_duration: float = 1.5
var bleed_damage: float = 8.0

func setup_trapping_bolt(dir: Vector2, team: int, dmg: float, bind: float, bleed: float) -> void:
	direction = dir
	team_id = team
	damage = dmg
	bind_duration = bind
	bleed_damage = bleed
	rotation = direction.angle()

func _ready() -> void:
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	if position.length() > 5000:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body is Ball:
		if body.team_id != team_id and not body.is_dead:
			body.take_damage(damage)
			if body.has_method("apply_forced_freeze"):
				body.apply_forced_freeze(bind_duration)
			if body.has_method("apply_gutted"):
				body.apply_gutted(1, 3.0, bleed_damage / 3.0, 0.2, 3)
			queue_free()
	elif body is StaticBody2D and not body.is_in_group("pseudo_fixture"):
		queue_free()
