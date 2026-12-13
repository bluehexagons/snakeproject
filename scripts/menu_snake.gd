extends Control

# Model coordinates in the 600 × 540 title illustration, from head to tail.
const BEADS = [
	Vector3(206, 172, 132), Vector3(367, 139, 92), Vector3(470, 192, 82),
	Vector3(482, 293, 74), Vector3(406, 358, 66), Vector3(308, 366, 59),
	Vector3(252, 417, 51), Vector3(274, 476, 44), Vector3(339, 496, 36),
	Vector3(397, 498, 29), Vector3(443, 484, 22), Vector3(470, 464, 15),
]
const ART_SIZE = Vector2(600, 540)

var beads: Array[ColorRect]
var elapsed := 0.0

func _ready() -> void:
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://shaders/pearl.gdshader")
	for i in BEADS.size():
		var bead := ColorRect.new()
		bead.material = enamel
		bead.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bead.size = Vector2.ONE * BEADS[i].z * 2.0
		bead.modulate = Color.WHITE.lerp(Color(0.35, 0.72, 0.96), float(i) / BEADS.size())
		bead.z_index = BEADS.size() - i
		add_child(bead)
		beads.append(bead)
	$Face.z_index = BEADS.size() + 1
	_process(0.0)

func _draw() -> void:
	for star in [Vector3(32, 214, 12), Vector3(315, 38, 16), Vector3(548, 86, 8),
			Vector3(568, 395, 17), Vector3(175, 442, 10), Vector3(198, 396, 5)]:
		draw_set_transform(Vector2(star.x, star.y), 0.16, Vector2.ONE * star.z)
		draw_colored_polygon(PackedVector2Array([Vector2.UP, Vector2(0.18, -0.18),
			Vector2(0.72, 0), Vector2(0.18, 0.18), Vector2.DOWN,
			Vector2(-0.18, 0.18), Vector2(-0.72, 0), Vector2(-0.18, -0.18)]), Color("a9edff"))

func _process(delta: float) -> void:
	elapsed += delta
	for i in beads.size():
		var model: Vector3 = BEADS[i]
		var phase := elapsed * 1.55 - i * 0.44
		var drift := Vector2(5.0 * cos(phase), 8.0 * sin(phase))
		beads[i].position = Vector2(model.x, model.y) + drift - beads[i].size * 0.5
	$Face.position = beads[0].position
	$Gem.position.y = 287.0 + 7.0 * cos(elapsed * 1.8)
	$Gem.rotation = 0.12 * sin(elapsed * 1.8)
