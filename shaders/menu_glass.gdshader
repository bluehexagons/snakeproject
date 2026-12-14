shader_type canvas_item;

#include "res://shaders/mineral.gdshaderinc"

void fragment() {
	vec2 p = UV;
	vec2 edge = min(p, 1.0 - p);
	float fade = smoothstep(0.0, 0.09, edge.x) * smoothstep(0.0, 0.09, edge.y);
	float band = p.x * 0.58 + p.y + 0.11 * sin(TIME * 0.54);
	float sheen = 0.13 * exp(-abs(band - 0.41) * 24.0)
		+ 0.06 * exp(-abs(band - 0.52) * 68.0)
		+ 0.036 * exp(-abs(band - 1.34) * 17.0);
	float frost = mineral_noise(p * vec2(85.0, 112.0));
	float etched = 1.0 - smoothstep(0.0, 0.07, abs(fract((p.x - p.y) * 18.0) - 0.5));
	COLOR *= vec4(0.64, 0.99, 0.90, (sheen + 0.025 * frost + 0.014 * etched) * fade);
}
