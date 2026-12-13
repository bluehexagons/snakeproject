extends MeshInstance3D

const SIDES := 8
static var cut: ArrayMesh

func _ready() -> void:
	if cut == null:
		cut = _brilliant_cut()
	mesh = cut

static func _brilliant_cut() -> ArrayMesh:
	# Offset the small inner octagon by half a face, so the crown catches
	# the light at alternating angles as the pickup turns.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var table := Vector3(0, 0.24, 0)
	var tip := Vector3(0, -0.33, 0)
	for i in SIDES:
		var angle := TAU * i / SIDES
		var step := TAU / SIDES
		var left := Vector3(cos(angle), 0, sin(angle)) * 0.32
		var right := left.rotated(Vector3.DOWN, step)
		var inner := left.rotated(Vector3.DOWN, step * 0.5) * 0.53 + Vector3.UP * 0.20
		var next := inner.rotated(Vector3.DOWN, step)
		_facet(surface, table, inner, next)
		_facet(surface, inner, left, right)
		_facet(surface, inner, right, next)
		_facet(surface, tip, right, left)
	surface.generate_normals()
	return surface.commit()

static func _facet(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Barycentric coordinates let the material polish the edges of each cut.
	surface.set_color(Color.RED)
	surface.add_vertex(a)
	surface.set_color(Color(0, 1, 0))
	surface.add_vertex(b)
	surface.set_color(Color.BLUE)
	surface.add_vertex(c)
