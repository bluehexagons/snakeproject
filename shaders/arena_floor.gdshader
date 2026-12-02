shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform vec4 glass_color : source_color = vec4(0.06, 0.19, 0.38, 1.0);
uniform vec4 light_glass : source_color = vec4(0.08, 0.23, 0.43, 1.0);
uniform vec4 seam_color : source_color = vec4(0.047, 0.085, 0.14, 1.0);
uniform vec4 inlay_color : source_color = vec4(0.53, 0.57, 0.43, 1.0);
uniform float glass_opacity : hint_range(0.0, 1.0) = 0.63;

const float TILE_SIZE = 22.0 / 6.0;
const float TILE_RADIUS = 0.13;

varying vec2 surface_position;

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float stroke(float distance, float width) {
	float aa = max(fwidth(distance), 0.004);
	return 1.0 - smoothstep(width - aa * 0.5, width + aa * 0.5, distance);
}

void fragment() {
	vec2 p = surface_position;
	vec2 tile_uv = (p + 11.0) / TILE_SIZE;
	vec2 tile = floor(tile_uv);
	vec2 cell = fract(tile_uv);
	vec2 tile_corner = (abs(cell - 0.5) - 0.5) * TILE_SIZE + TILE_RADIUS;
	float distance_to_seam = TILE_RADIUS - length(max(tile_corner, vec2(0.0)))
		- min(max(tile_corner.x, tile_corner.y), 0.0);
	float seam_aa = max(fwidth(distance_to_seam), 0.004) * 0.5;
	float seam = 1.0 - smoothstep(0.036 - seam_aa, 0.036 + seam_aa, distance_to_seam);

	vec3 glass = mix(glass_color.rgb, light_glass.rgb, mod(tile.x + tile.y, 2.0));
	float lip = stroke(min(cell.x, cell.y) * TILE_SIZE, 0.081) * (1.0 - seam);
	glass += inlay_color.rgb * lip * 0.055;

	vec2 edge = abs(p);
	float long_axis = max(edge.x, edge.y);
	float short_axis = min(edge.x, edge.y);
	float corner = stroke(abs(long_axis - 9.94), 0.025) * smoothstep(8.7, 8.76, short_axis);
	float side_marks = stroke(short_axis, 0.027)
		* (smoothstep(9.55, 9.62, long_axis) - smoothstep(9.94, 10.00, long_axis));
	float inlay = corner * 0.76 + side_marks * 0.58;
	ALBEDO = mix(mix(glass, seam_color.rgb, seam), inlay_color.rgb, inlay);
	ALPHA = mix(glass_opacity, 0.98, max(seam, inlay));
	ROUGHNESS = mix(0.50 - lip * 0.08, 0.80, seam);
	SPECULAR = 0.35;
}
