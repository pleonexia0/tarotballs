extends Area2D
class_name RollingLogProjectile

var team_id: int = -1
var velocity: Vector2 = Vector2.ZERO
var speed: float = 950.0
var damage: float = 12.0
var knockback: float = 1200.0
var width: float = 160.0
var length: float = 60.0
var lifetime: float = 2.5
var _hit_cooldowns: Dictionary = {}

func _ready() -> void:
    # Layer 8 for projectiles
    collision_layer = 8
    # Mask 1 for balls
    collision_mask = 1
    add_to_group("projectiles")
    
    body_entered.connect(_on_body_entered)
    
    var shape := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = Vector2(length, width)
    shape.shape = rect
    add_child(shape)
    
    # Rotate the projectile based on velocity
    if velocity.length() > 0:
        rotation = velocity.angle()

func _physics_process(delta: float) -> void:
    lifetime -= delta
    if lifetime <= 0.0:
        queue_free()
        return
        
    position += velocity * delta
    
    # Update hit cooldowns
    var to_remove = []
    for id in _hit_cooldowns:
        _hit_cooldowns[id] -= delta
        if _hit_cooldowns[id] <= 0:
            to_remove.append(id)
    for id in to_remove:
        _hit_cooldowns.erase(id)
        
    queue_redraw()

func _draw() -> void:
    # Draw the log
    var rect_pos = Vector2(-length/2, -width/2)
    var rect_size = Vector2(length, width)
    
    # Outer glow
    draw_rect(Rect2(rect_pos - Vector2(4, 4), rect_size + Vector2(8, 8)), Color(0.6, 0.4, 0.2, 0.2), true)
    # Main log body
    draw_rect(Rect2(rect_pos, rect_size), Color(0.45, 0.25, 0.05, 0.9), true)
    # Highlights/Bark texture
    for i in range(3):
        var y_off = -width/2 + (width/4) * (i + 1)
        draw_line(Vector2(-length/2 + 5, y_off), Vector2(length/2 - 5, y_off), Color(0.3, 0.15, 0.0, 0.5), 2.0)
    
    # Front spike/impact area
    var front_x = length/2
    draw_line(Vector2(front_x, -width/2), Vector2(front_x, width/2), Color(1.0, 0.8, 0.4, 0.8), 3.0)

func _on_body_entered(body: Node) -> void:
    # Only target Balls as requested (transparent to buildings/allies)
    if not body is Ball:
        return
        
    var target_team: int = body.team_id
    if target_team == team_id and team_id != -1:
        return # Friendly fire off
            
    var body_id = body.get_instance_id()
    if _hit_cooldowns.has(body_id):
        return
        
    # Apply damage and knockback
    body.take_damage(damage)
    if body is RigidBody2D:
        var kb_dir = velocity.normalized()
        if body.has_method("apply_external_impulse"):
            body.apply_external_impulse(kb_dir * knockback)
        else:
            body.apply_central_impulse(kb_dir * knockback)
        
    # 0.5s cooldown per target to avoid multi-hits in one frame
    _hit_cooldowns[body_id] = 0.5
