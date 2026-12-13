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
	float lip;
	vec3 glass = glass_tiles(p, seam, lip);

	vec2 edge = abs(p);
	float long_axis = max(edge.x, edge.y);
	float short_axis = min(edge.x, edge.y);
	float corner = stroke(abs(long_axis - 9.94), 0.025) * smoothstep(8.7, 8.76, short_axis);
	float side_marks = stroke(short_axis, 0.027)
		* (smoothstep(9.55, 9.62, long_axis) - smoothstep(9.94, 10.00, long_axis));
	float inlay = corner * 0.76 + side_marks * 0.58;
	ALBEDO = mix(mix(glass, seam_color.rgb, seam), inlay_color.rgb, inlay);
	ALPHA = mix(glass_opacity, 0.98, max(seam, inlay));
	ROUGHNESS = mix(0.31 - lip * 0.08, 0.66, seam);
	SPECULAR = 0.47;
}
