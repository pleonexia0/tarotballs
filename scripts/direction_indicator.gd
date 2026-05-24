extends Node2D

func _draw() -> void:
    var direction = get_meta("direction", Vector2.RIGHT)
    var color = get_meta("color", Color(1, 1, 1, 0.8))
    
    var head_len = 20.0
    var shaft_len = 40.0
    var shaft_width = 4.0
    
    var end = direction * shaft_len
    var right = direction.rotated(PI/2)
    
    # Draw shaft
    draw_line(Vector2.ZERO, end, color, shaft_width)
    
    # Draw arrow head
    var p1 = end
    var p2 = end - direction * head_len + right * head_len * 0.6
    var p3 = end - direction * head_len - right * head_len * 0.6
    draw_polygon(PackedVector2Array([p1, p2, p3]), PackedColorArray([color]))
