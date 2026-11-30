shader_type spatial;

uniform vec4 glaze_color : source_color = vec4(0.065, 0.165, 0.139, 1.0);
uniform vec4 light_glaze : source_color = vec4(0.101, 0.217, 0.170, 1.0);
uniform vec4 grout_color : source_color = vec4(0.055, 0.074, 0.069, 1.0);
uniform vec4 inlay_color : source_color = vec4(0.53, 0.57, 0.43, 1.0);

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
	float distance_to_grout = TILE_RADIUS - length(max(tile_corner, vec2(0.0)))
		- min(max(tile_corner.x, tile_corner.y), 0.0);
	float grout_aa = max(fwidth(distance_to_grout), 0.004) * 0.5;
	float grout = 1.0 - smoothstep(0.036 - grout_aa, 0.036 + grout_aa, distance_to_grout);

	vec3 glaze = mix(glaze_color.rgb, light_glaze.rgb, mod(tile.x + tile.y, 2.0));
	float kiln_tone = fract(sin(dot(tile, vec2(74.57, 21.41))) * 5312.8);
	glaze *= 0.96 + kiln_tone * 0.08;
	float lip = stroke(min(cell.x, cell.y) * TILE_SIZE, 0.081) * (1.0 - grout);
	glaze += inlay_color.rgb * lip * 0.055;

	vec2 edge = abs(p);
	float long_axis = max(edge.x, edge.y);
	float short_axis = min(edge.x, edge.y);
	float corner = stroke(abs(long_axis - 9.94), 0.025) * smoothstep(8.7, 8.76, short_axis);
	float side_marks = stroke(short_axis, 0.027)
		* (smoothstep(9.55, 9.62, long_axis) - smoothstep(9.94, 10.00, long_axis));
	ALBEDO = mix(mix(glaze, grout_color.rgb, grout), inlay_color.rgb, corner * 0.76 + side_marks * 0.58);
	ROUGHNESS = mix(0.62 - lip * 0.08, 0.88, grout);
	SPECULAR = 0.30;
}
