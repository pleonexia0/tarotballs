extends GPUParticles2D

var pop_color: Color = Color.WHITE

func _ready() -> void:
	# Override particle color with the ball's color
	var mat = process_material as ParticleProcessMaterial
	if mat:
		mat = mat.duplicate()
		mat.color = pop_color
		process_material = mat
	emitting = true
	one_shot = true
	await get_tree().create_timer(lifetime + 0.2).timeout
	queue_free()
