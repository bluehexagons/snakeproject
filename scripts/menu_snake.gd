extends Node3D

const BEAD := preload("res://scenes/snake_bead.tscn")
const SPAN := 7.2
const SPACING := 0.77
const NECK_LENGTH := 1.12
const IDLE_DISTANCE := 0.16
const IDLE_RATE := 0.84
const START := 0.21

@onready var camera: Camera3D = $Camera
@onready var head: RollingGlass = $Pieces/Head
@onready var gem: MeshInstance3D = $Pieces/Gem

var spine := Curve2D.new()
var chain: Array[RollingGlass] = []
var time := 0.0

func _ready() -> void:
	spine.bake_interval = 0.02
	spine.add_point(Vector2(1.30, -1.25), Vector2.ZERO, Vector2(0.77, -0.17))
	spine.add_point(Vector2(0, -2.67), Vector2(1.83, 0), Vector2(-1.25, 0))
	spine.add_point(Vector2(-1.87, -1.52), Vector2(0, -0.71), Vector2(0, 1.70))
	spine.add_point(Vector2(1.87, 1.45), Vector2(0, -1.61), Vector2(0, 0.79))
	spine.add_point(Vector2(0, 2.65), Vector2(1.04, 0), Vector2(-1.0, 0))
	spine.add_point(Vector2(-1.78, 1.30), Vector2(0, 0.81))

	chain.append(head)
	# Leave enough room at both ends for the idle motion. The tighter
	# bend behind the larger head needs a longer first arc.
	var body_length := spine.get_baked_length() - NECK_LENGTH - START - IDLE_DISTANCE
	for index in 1 + floori(body_length / SPACING):
		var bead: RollingGlass = BEAD.instantiate()
		$Pieces.add_child(bead)
		chain.append(bead)
	# Each rolling surface has a different orientation. Leave the shared
	# source materials untouched when switching between menu and arena.
	for index in chain.size():
		var bead := chain[index]
		bead.set_surface_override_material(0, bead.get_active_material(0).duplicate())
		if index > 0:
			bead.set_chain_index(index)
	_pose(0.0)

func _process(delta: float) -> void:
	time += delta
	_pose(time)

func _pose(seconds: float) -> void:
	var distance := START + IDLE_DISTANCE * sin(seconds * IDLE_RATE)
	for index in chain.size():
		var bead := chain[index]
		var point := spine.sample_baked(distance, true)
		bead.position = Vector3(point.x, bead.radius * bead.scale.x, point.y)
		distance += NECK_LENGTH if index == 0 else SPACING
	head.look_at(Vector3(gem.position.x, head.position.y, gem.position.z))
	gem.position.y = 0.57 + 0.08 * sin(seconds * 1.75)
	gem.rotation.y = seconds * 0.85
	$Pieces/Gem/Glow.light_energy = 1.85 + 0.27 * sin(seconds * 1.75)

func fit_area(area: Rect2, viewport: Vector2) -> void:
	$Pieces.visible = area.size.y > 130
	$Pieces.process_mode = Node.PROCESS_MODE_INHERIT if $Pieces.visible else Node.PROCESS_MODE_DISABLED
	set_process($Pieces.visible)
	var span := minf(area.size.x, area.size.y) if $Pieces.visible else viewport.y
	var units_per_pixel := SPAN / maxf(span, 1.0)
	var offset := (viewport * 0.5 - area.get_center()) * units_per_pixel
	camera.size = viewport.y * units_per_pixel
	camera.position = Vector3(offset.x, 9.0, offset.y)
