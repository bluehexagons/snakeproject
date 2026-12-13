shader_type spatial;
render_mode blend_mix, depth_draw_never;

#include "res://shaders/glass_tiles.gdshaderinc"

uniform vec4 inlay_color : source_color = vec4(0.76, 0.60, 0.26, 1.0);
uniform float glass_opacity : hint_range(0.0, 1.0) = 0.86;

varying vec2 surface_position;

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = surface_position;
	float seam;
	float finish;
	vec3 glass = glass_tiles(p, seam, finish);

	vec2 edge = abs(p);
	float long_axis = max(edge.x, edge.y);
	float short_axis = min(edge.x, edge.y);
	// Pair the long corner rule with a small engraved lozenge.
	float corner = stroke(abs(long_axis - 9.94), 0.021) * smoothstep(8.64, 8.86, short_axis);
	float inset = stroke(abs(long_axis - 9.83), 0.012) * smoothstep(9.14, 9.42, short_axis);
	float lozenge = abs(edge.x - 9.94) + abs(edge.y - 9.94);
	corner *= smoothstep(0.10, 0.16, lozenge);
	corner = max(corner, stroke(abs(lozenge - 0.16), 0.026) + stroke(lozenge, 0.054));
	corner = max(corner, inset * 0.68);
	float side_marks = stroke(short_axis, 0.027)
		* (smoothstep(9.55, 9.62, long_axis) - smoothstep(9.94, 10.00, long_axis));
	float inlay = corner * 0.76 + side_marks * 0.58;
	ALBEDO = mix(mix(glass, seam_color.rgb, seam), inlay_color.rgb, inlay);
	ALPHA = mix(glass_opacity, 0.98, max(seam, inlay));
	ROUGHNESS = mix(finish, 0.35, inlay);
	SPECULAR = 0.47;
}
