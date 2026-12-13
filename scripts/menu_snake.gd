extends Control

const ART_SIZE := Vector2(600, 600)
const STEPS := 240

func _ready() -> void:
	var spine := Curve2D.new()
	spine.add_point(Vector2(414, 166), Vector2.ZERO, Vector2(32, -65))
	spine.add_point(Vector2(292, 91), Vector2(84, 0), Vector2(-93, 0))
	spine.add_point(Vector2(121, 197), Vector2(0, -65), Vector2(0, 123))
	spine.add_point(Vector2(461, 396), Vector2(0, -122), Vector2(0, 69))
	spine.add_point(Vector2(295, 508), Vector2(90, 0), Vector2(-110, 0))
	spine.add_point(Vector2(137, 406), Vector2(0, 62), Vector2(0, -70))
	spine.add_point(Vector2(243, 406), Vector2(0, -65))

	var mesh := _sweep(spine)
	$Body.mesh = mesh
	$Shadow.mesh = mesh

func _sweep(spine: Curve2D) -> ArrayMesh:
	# Bake the ribbon once. The transverse axis in vertex color lets the
	# shader light each scale in the same frame as the rest of the coil.
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := spine.get_baked_length()
	var phase := 0.0
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var pose := spine.sample_baked_with_rotation(t * length, true)
		var radius := 42.0 * (1.0 - 0.66 * t * t - 0.33 * pow(t, 8.0))
		phase += length / STEPS / maxf(radius, 12.0)
		for side in [-1.0, 1.0]:
			strip.set_uv(Vector2(phase, side))
			strip.set_color(Color(pose.y.x * 0.5 + 0.5, pose.y.y * 0.5 + 0.5, t))
			var point: Vector2 = pose.origin + pose.y * radius * side
			strip.add_vertex(Vector3(point.x, point.y, 0.0))
		if i > 0:
			var n := i * 2
			for index in [n - 2, n - 1, n, n, n - 1, n + 1]:
				strip.add_index(index)
	return strip.commit()
