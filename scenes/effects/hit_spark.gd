extends GPUParticles2D

func _ready() -> void:
	emitting = true
	one_shot = true
	# Self-destruct after particles finish
	await get_tree().create_timer(lifetime + 0.1).timeout
	queue_free()
