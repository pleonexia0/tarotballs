extends StaticBody2D
class_name ArenaSkillBarrier

var duration: float = 5.0
var thickness: float = 18.0
var start_point: Vector2 = Vector2.ZERO
var end_point: Vector2 = Vector2.RIGHT * 80.0
var _length: float = 80.0
var _collision_shape: CollisionShape2D = null

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	_rebuild_shape()

func _physics_process(delta: float) -> void:
	duration -= delta
	if duration <= 0.0:
		queue_free()

func _rebuild_shape() -> void:
	var line := end_point - start_point
	_length = maxf(line.length(), thickness)
	global_position = (start_point + end_point) * 0.5
	rotation = line.angle()
	if _collision_shape == null:
		_collision_shape = CollisionShape2D.new()
		add_child(_collision_shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(_length, thickness)
	_collision_shape.shape = rect
	_collision_shape.position = Vector2.ZERO
	queue_redraw()

func get_closest_point(world_pos: Vector2) -> Vector2:
	var line: Vector2 = end_point - start_point
	var length_squared: float = line.length_squared()
	if length_squared <= 0.001:
		return start_point
	var t: float = clampf((world_pos - start_point).dot(line) / length_squared, 0.0, 1.0)
	return start_point + line * t

func _draw() -> void:
	var rect := Rect2(Vector2(-_length * 0.5, -thickness * 0.5), Vector2(_length, thickness))
	draw_rect(rect, Color(0.45, 0.9, 1.0, 0.55))
	draw_rect(rect.grow(-3.0), Color(0.92, 0.98, 1.0, 0.82))
