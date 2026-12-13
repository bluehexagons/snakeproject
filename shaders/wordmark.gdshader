shader_type canvas_item;

#include "res://shaders/mineral.gdshaderinc"

void fragment() {
	// Cut a narrow bevel inside the Inkscape outlines. Keep the lower
	// gold filigree thin enough to survive the smaller portrait layout.
	vec2 step_uv = TEXTURE_PIXEL_SIZE * 2.5;
	float upper = texture(TEXTURE, UV - step_uv).a;
	float lower = texture(TEXTURE, UV + step_uv).a;
	float letters = 1.0 - smoothstep(0.59, 0.63, UV.y);
	float bevel = (lower - upper) * letters;
	float satin = mineral_noise(UV * vec2(38.0, 66.0)) - 0.5;
	float across = UV.x + 0.14 * UV.y;
	float glint = exp(-abs(across - 0.58 - 0.80 * sin(TIME * 0.37)) * 33.0);
	float facets = 0.055 * sin(across * 31.0) + 0.05 * satin;
	COLOR.rgb *= 0.96 + facets + min(bevel, 0.0) * 0.38;
	COLOR.rgb += vec3(0.95, 1.0, 0.98) * (0.39 * max(bevel, 0.0) + 0.31 * glint);
}
