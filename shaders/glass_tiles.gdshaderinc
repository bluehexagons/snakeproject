#include "res://shaders/mineral.gdshaderinc"

uniform vec4 glass_color : source_color = vec4(0.032, 0.16, 0.205, 1.0);
uniform vec4 light_glass : source_color = vec4(0.041, 0.193, 0.235, 1.0);
uniform vec4 seam_color : source_color = vec4(0.014, 0.055, 0.065, 1.0);

const float TILE_SIZE = 22.0 / 6.0;
const float TILE_RADIUS = 0.13;

float stroke(float distance, float width) {
	float aa = max(fwidth(distance), 0.004);
	return 1.0 - smoothstep(width - aa * 0.5, width + aa * 0.5, distance);
}

vec3 glass_tiles(vec2 p, out float seam, out float finish) {
	vec2 tile_uv = (p + 11.0) / TILE_SIZE;
	vec2 tile = floor(tile_uv);
	vec2 cell = fract(tile_uv);
	vec2 tile_corner = (abs(cell - 0.5) - 0.5) * TILE_SIZE + TILE_RADIUS;
	float distance_to_seam = TILE_RADIUS - length(max(tile_corner, vec2(0.0)))
		- min(max(tile_corner.x, tile_corner.y), 0.0);
	float seam_aa = max(fwidth(distance_to_seam), 0.004) * 0.5;
	seam = 1.0 - smoothstep(0.036 - seam_aa, 0.036 + seam_aa, distance_to_seam);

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
	// Polish the upper lip and leave the etched channels frosted.
	float satin = mineral_noise(p * 8.0);
	float bloom = mineral_noise(p * 1.48);
	float etched = clamp(groove + diamond, 0.0, 1.0);
	finish = mix(0.29 + 0.05 * satin - lip * 0.09, 0.72, max(etched, seam));
	glass *= 0.91 + 0.10 * satin + 0.08 * bloom - bevel * 0.27;
	glass += vec3(0.25, 0.54, 0.51) * (lip * shine + etched * satin * 0.12);
	float reflection = p.x + p.y * 0.48 + cell.x * 0.14 + sin(TIME * 0.34) * 1.38;
	glass += vec3(0.064, 0.12, 0.12) * (0.55 * exp(-0.34 * abs(reflection + 5.0))
		+ 0.26 * exp(-1.4 * abs(reflection - 6.0)));

	// A narrow reflected panel breaks at every bevel.
	float panel = reflection - 1.2 + (grain_hash(tile) - 0.5) * 0.38;
	float glint = exp(-abs(panel) * 3.2) + 0.4 * exp(-abs(panel + 0.49) * 8.0);
	glass += vec3(0.046, 0.079, 0.084) * glint * (1.0 - etched);
	// The warmer reflected pane grazes the polished lips in sequence.
	float sweep = exp(-abs(panel + 4.8 + 3.4 * sin(TIME * 0.45)) * 0.78);
	glass += vec3(0.13, 0.14, 0.084) * sweep * (lip + 0.42 * bevel + 0.08);
	return glass;
}
