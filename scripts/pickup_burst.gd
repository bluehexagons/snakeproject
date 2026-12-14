extends MeshInstance3D

func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(material_override, "shader_parameter/progress", 1.0, $Sparks.lifetime).from(0.0)
	tween.tween_callback(queue_free)
