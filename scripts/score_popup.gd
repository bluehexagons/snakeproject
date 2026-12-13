extends Label
class_name ScorePopup

const LIFETIME := 0.8

var camera: Camera3D
var world_position: Vector3
var points := 0
var elapsed := 0.0
var last_pickup := 0.0

func can_combine(world_point: Vector3) -> bool:
	return elapsed < 0.45 and world_position.distance_squared_to(world_point) < 2.56

func add_points(amount: int) -> void:
	points += amount
	text = "+%d" % points
	reset_size()
	pivot_offset = size * 0.5
	last_pickup = elapsed

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= LIFETIME:
		queue_free()
		return

	var lift := lerpf(24.0, 50.0, ease(elapsed / LIFETIME, 0.5))
	var screen_position := camera.unproject_position(world_position) - Vector2(0.0, lift)
	# Give combined pickups another pulse without restarting the rising text.
	var pulse := clampf((elapsed - last_pickup) / 0.24, 0.0, 1.0)
	scale = Vector2.ONE * (1.0 + 0.15 * sin(PI * pulse))
	var inset := size * scale * 0.5 + Vector2.ONE * 5.0
	var center := screen_position.clamp(inset, get_viewport_rect().size - inset)
	position = (center - pivot_offset).round()
	modulate = Color.WHITE.lerp(Color(1.0, 0.84, 0.51), pulse)
	modulate.a = smoothstep(0.0, 0.08, elapsed) * (1.0 - smoothstep(0.45, LIFETIME, elapsed))
