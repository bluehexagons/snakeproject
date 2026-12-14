extends Camera3D
class_name GameCamera

const ARENA_FRAME_SIZE = 26.0
const ARENA_BOTTOM = -1.17
const ARENA_TOP = 3.0
const ORBIT_DISTANCE = 30.0
const ANGLED_TILT = deg_to_rad(39.0)
const ORBIT_DURATION = 0.5

var is_third_person: bool = false
var _tilt := 0.0
var _focus := Vector2.ZERO
var _motion := 0.0
var _elapsed := 0.0
var _play_area: Rect2
var _orbit: Tween

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	keep_aspect = Camera3D.KEEP_HEIGHT
	_play_area = get_viewport().get_visible_rect()
	_set_tilt(0.0)

func fit_arena(play_area: Rect2) -> void:
	_play_area = play_area
	_update_framing()

# Called only during play. The camera itself can still orbit in quick pause.
func follow(player: Player, delta: float) -> void:
	_elapsed += delta
	var position_xz := Vector2(player.position.x, player.position.z)
	var velocity := Vector2(player.linear_velocity.x, player.linear_velocity.z)
	var target := (position_xz + velocity * 0.32).limit_length(11.0)
	# Keep the lead inside the framing margin, including the far base corner.
	var weight := 1.0 - exp(-delta * 3.2)
	_focus = _focus.lerp(target * 0.032, weight)
	_motion = lerpf(_motion, smoothstep(0.0, player.max_speed, velocity.length()), weight)
	_update_framing()

func _set_tilt(tilt: float) -> void:
	_tilt = tilt
	_update_framing()

func _update_framing() -> void:
	# Keep overhead perfectly vertical. In the angled view the camera slowly
	# rises at speed, without changing the steering axes.
	var tilt := _tilt * (1.0 + 0.025 * sin(_elapsed * 0.47) - 0.047 * _motion)
	position = Vector3(0, cos(tilt), sin(tilt)) * ORBIT_DISTANCE
	rotation.x = tilt - PI * 0.5
	var viewport_size := get_viewport().get_visible_rect().size
	# Project the padded arena bounds onto the camera's vertical axis.
	var vertical_span := ARENA_FRAME_SIZE * cos(tilt) + (ARENA_TOP - ARENA_BOTTOM) * sin(tilt)
	var units_per_pixel := maxf(
		ARENA_FRAME_SIZE / maxf(1.0, _play_area.size.x),
		vertical_span / maxf(1.0, _play_area.size.y)
	)
	units_per_pixel *= 1.0 + 0.016 * _motion
	var screen_offset := (_play_area.get_center() - viewport_size * 0.5) * units_per_pixel
	size = viewport_size.y * units_per_pixel
	h_offset = -screen_offset.x + _focus.x
	v_offset = screen_offset.y - _focus.y * cos(tilt) + (ARENA_TOP + ARENA_BOTTOM) * 0.5 * sin(tilt)

func toggle_view() -> void:
	set_view(not is_third_person, true)

func set_view(angled: bool, animate: bool) -> void:
	is_third_person = angled
	if _orbit:
		_orbit.kill()
	var target := ANGLED_TILT if angled else 0.0
	if not animate:
		_set_tilt(target)
		return
	_orbit = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_orbit.tween_method(_set_tilt, _tilt, target, ORBIT_DURATION)
