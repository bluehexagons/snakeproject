extends Node

# Work in logical pixels for layout and pointer input. Leave the 3D viewport
# at the window's full resolution, even on large desktop displays.
const DESIGN_SIZE := Vector2(1440, 810)

func _ready() -> void:
	get_window().size_changed.connect(_update_scale)
	_update_scale()

static func scale_for_size(pixels: Vector2i, device_scale: float) -> float:
	var landscape := Vector2(maxi(pixels.x, pixels.y), mini(pixels.x, pixels.y))
	var fit := landscape / DESIGN_SIZE
	# Reuse font and vector rasterizations during a continuous window resize.
	var scale_factor := floorf(minf(fit.x, fit.y) * 8.0) / 8.0
	return maxf(device_scale, scale_factor)

func _update_scale() -> void:
	var window := get_window()
	# Web touch targets should always be at least their size in CSS pixels.
	var device_scale := maxf(1.0, DisplayServer.screen_get_scale()) if OS.has_feature("web") else 1.0
	var scale_factor := scale_for_size(window.size, device_scale)
	if not is_equal_approx(window.content_scale_factor, scale_factor):
		window.content_scale_factor = scale_factor
