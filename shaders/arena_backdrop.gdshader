shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/moving_glass.gdshaderinc"

varying vec2 surface_position;

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = surface_position;
	// A shallow offset shadow and a tighter contact shadow seat the arena
	// above the moving glass without a glow around the field.
	float shadow = fill_shape(rounded_box(p - vec2(0.64, 0.88), vec2(12.55), 0.68));
	float contact = fill_shape(rounded_box(p - vec2(0.32, 0.40), vec2(12.44), 0.56));
	ALBEDO = moving_glass(p) * (1.0 - shadow * 0.22 - contact * 0.29);
}
