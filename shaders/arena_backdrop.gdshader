shader_type spatial;
render_mode unshaded, shadows_disabled;

#include "res://shaders/cut_glass.gdshaderinc"

float shadow_mask(vec2 p, float size) {
	vec2 outside = max(abs(p) - vec2(size - 0.64), vec2(0.0));
	return 1.0 - smoothstep(0.5, 0.79, length(outside));
}

varying vec2 surface_position;

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = surface_position;
	// A shallow offset shadow and a tighter contact shadow seat the arena
	// above the smoked glass without a glow around the field.
	float shadow = shadow_mask(p - vec2(0.64, 0.88), 12.55);
	float contact = shadow_mask(p - vec2(0.32, 0.40), 12.44);
	ALBEDO = cut_glass(p / 32.0) * (1.0 - shadow * 0.22 - contact * 0.29);
}
