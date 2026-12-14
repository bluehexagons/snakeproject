extends MultiMeshInstance3D

# Trails and dust share a single draw. The shader bends each strip in local
# space, so no particle physics or gameplay random numbers are involved.
const COUNT := 112
const WIND := preload("res://shaders/board_air.gdshader")

@export var key: DirectionalLight3D
@export var fill: DirectionalLight3D

var elapsed := 0.0
var air := ShaderMaterial.new()
@onready var key_rest := key.rotation
@onready var key_energy := key.light_energy

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.shader = WIND
	air.render_priority = 3
	material_override = air
	var strip := PlaneMesh.new()
	strip.subdivide_width = 15
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = strip
	batch.instance_count = COUNT
	batch.custom_aabb = AABB(Vector3(-19, 0, -14), Vector3(38, 4, 28))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3581
	for index in COUNT:
		batch.set_instance_transform(index, Transform3D.IDENTITY)
		batch.set_instance_custom_data(index, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh = batch

func _process(delta: float) -> void:
	elapsed += delta
	air.set_shader_parameter(&"elapsed", elapsed)
	var sweep := sin(elapsed * 0.34)
	var lift := sin(elapsed * 0.59)
	key.rotation = key_rest + Vector3(0.044 * lift, 0.16 * sweep, 0.0)
	key.light_energy = key_energy * (1.0 + 0.055 * sweep)
	if fill:
		fill.light_energy = 0.43 - 0.07 * sweep + 0.035 * lift
