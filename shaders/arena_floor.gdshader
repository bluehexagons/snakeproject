shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform vec4 glass_color : source_color = vec4(0.032, 0.16, 0.205, 1.0);
uniform vec4 light_glass : source_color = vec4(0.041, 0.193, 0.235, 1.0);
uniform vec4 seam_color : source_color = vec4(0.014, 0.055, 0.065, 1.0);
uniform vec4 inlay_color : source_color = vec4(0.76, 0.60, 0.26, 1.0);
uniform float glass_opacity : hint_range(0.0, 1.0) = 0.86;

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
	// Light catches the opposite edges of the recessed panes. A faint
	// double cut at each corner keeps the middle free for moving pieces.
	vec2 folded = abs(cell - 0.5);
	float bevel = 1.0 - smoothstep(0.05, 0.19, distance_to_seam);
	float groove = stroke(abs(distance_to_seam - 0.23), 0.015);
	float corner_cut = folded.x + folded.y;
	float diamond = stroke(abs(corner_cut - 0.84), 0.009) + stroke(abs(corner_cut - 0.76), 0.006);
	float shine = max(0.0, 0.45 - cell.x * 0.30 - cell.y * 0.40);
	glass += vec3(0.15,0.37,0.33) * (lip * 0.19 + bevel * shine + groove * 0.10 + diamond * 0.18);
	glass *= 1.0 - bevel * 0.27;
	float reflection = p.x + p.y * 0.48 + cell.x * 0.14 + sin(TIME * 0.28) * 0.48;
	glass += vec3(0.064, 0.12, 0.12) * (0.55 * exp(-0.34 * abs(reflection + 5.0))
		+ 0.26 * exp(-1.4 * abs(reflection - 6.0)));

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
