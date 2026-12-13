extends MeshInstance3D
class_name RollingGlass

var orientation := Basis.IDENTITY
var previous_position := Vector3.INF
@onready var radius := (mesh as SphereMesh).radius

# With no slip, a point on top travels forward as the bottom rolls into
# contact. Accumulate world-space turns so reversing retraces the pattern.
static func roll_step(travel: Vector3, ball_radius: float) -> Basis:
	travel.y = 0.0
	if travel.is_zero_approx():
		return Basis.IDENTITY
	return Basis(Vector3.UP.cross(travel).normalized(), travel.length() / ball_radius)

func _process(_delta: float) -> void:
	var pose := get_global_transform_interpolated()
	if previous_position.is_finite():
		var step := roll_step(pose.origin - previous_position, radius * pose.basis.x.length())
		orientation = (step * orientation).orthonormalized()
	previous_position = pose.origin

	# Sample the rotating skin independently of the head's steering yaw.
	# get_active_material also covers the temporary collision flash.
	var material := get_active_material(0) as ShaderMaterial
	material.set_shader_parameter(&"skin_basis", orientation.transposed() * pose.basis.orthonormalized())
