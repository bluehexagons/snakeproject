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

func _set_tilt(tilt: float) -> void:
	_tilt = tilt
	position = Vector3(0, cos(tilt), sin(tilt)) * ORBIT_DISTANCE
	# Orbit about the center on a single axis so the steering axes stay fixed.
	rotation.x = tilt - PI * 0.5
	_update_framing()

func _update_framing() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	# Project the padded arena bounds onto the camera's vertical axis.
	var vertical_span := ARENA_FRAME_SIZE * cos(_tilt) + (ARENA_TOP - ARENA_BOTTOM) * sin(_tilt)
	var units_per_pixel := maxf(
		ARENA_FRAME_SIZE / maxf(1.0, _play_area.size.x),
		vertical_span / maxf(1.0, _play_area.size.y)
	)
	var screen_offset := (_play_area.get_center() - viewport_size * 0.5) * units_per_pixel
	size = viewport_size.y * units_per_pixel
	h_offset = -screen_offset.x
	v_offset = screen_offset.y + (ARENA_TOP + ARENA_BOTTOM) * 0.5 * sin(_tilt)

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
