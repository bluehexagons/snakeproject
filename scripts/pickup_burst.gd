extends MeshInstance3D

func _ready() -> void:
	# Headless rendering has no shader defaults to read back. Provide both
	# endpoints so the cleanup callback runs with or without a GPU.
	var tween := create_tween()
	tween.tween_method(_set_progress, 0.0, 1.0, $Sparks.lifetime)
	tween.tween_callback(queue_free)

func _set_progress(progress: float) -> void:
	material_override.set_shader_parameter("progress", progress)
