shader_type spatial;
render_mode unshaded;

#include "res://shaders/mineral.gdshaderinc"

// Brushed gold lips enclosing a fluted malachite band.
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 e = abs(p);
	float along = e.x > e.y ? p.y : p.x;
	float edge = max(max(e.x,e.y), (e.x + e.y - 6.44) * 0.7071);
	float depth = max(0.0, -world_position.y);
	float band = edge - 11.46 + depth * 0.35;
	float grain = 0.5 + 0.5 * cos(p.x * 0.85 - p.y * 0.66);
	float sheen = 0.5 + 0.5 * sin(p.x * 0.72 + p.y * 0.31);
	float cut = abs(fract(along * 1.45) - 0.5);
	float groove = smoothstep(0.29, 0.47, cut);
	vec3 brass = mix(vec3(0.46,0.26,0.08), vec3(1.0,0.9,0.57), sheen * 0.6 + grain * 0.4);
	vec3 mineral = mix(vec3(0.012,0.079,0.092),vec3(0.09,0.54,0.44), 0.18 + 0.33 * grain + 0.26 * cut);
	mineral *= (1.0 - 0.68 * groove) * (0.72 + 0.28 * cos(band * 32.0));
	float setting = max(1.0 - smoothstep(0.08,0.14,band), smoothstep(0.46,0.52,band));
	// Hairline milling follows the length of each rail.
	float brush = mineral_noise(vec2(along * 1.8, (band + depth) * 18.0));
	brass *= 0.79 + 0.34 * brush;
	brass += vec3(0.42, 0.39, 0.33) * pow(sheen, 14.0);
	float vein = mineral_noise(vec2(along * 2.1, band * 5.0));
	mineral *= 0.79 + 0.44 * vein;
	vec3 top = mix(mineral, brass, setting);
	top += vec3(0.58,0.49,0.28) * exp(-abs(band - 0.58) * 18.0);
	vec3 side = mix(mineral, brass, 0.62) * (0.31 + sheen * 0.46);
	side += brass * (exp(-abs(depth - 0.32) * 20.0) + exp(-abs(depth - 0.88) * 30.0)) * 0.58;
	ALBEDO = mix(top, side, smoothstep(0.04,0.22,depth));
}
