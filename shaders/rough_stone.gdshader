shader_type spatial;

#include "res://shaders/mineral.gdshaderinc"

// Keep the per-object tint and impact parameters shared by PhysicsObject.
uniform vec4 glass_tint : source_color;
uniform vec4 glow_tint : source_color;
uniform float glow_strength = 0.3;
uniform float impact : hint_range(0.0, 1.0) = 0.0;
varying vec3 stone_position;

void vertex() {
	stone_position = VERTEX;
}

void fragment() {
	vec3 p = stone_position;
	// Broad mineral bands continue over the softened edges. Keep the
	// surface satin except for the fine, more reflective quartz seams.
	float cloud = mineral_noise(p.xz * 2.5 + p.y * vec2(1.25, -1.63));
	float silk = mineral_noise(p.xy * 5.4 + p.z * vec2(1.3, 3.2));
	float layer = dot(p, vec3(0.79, -1.17, 1.32)) + 0.39 * cloud + 0.095 * silk;
	float grain = mineral_noise(p.yz * 17.0 + p.x * vec2(8.5, 11.0));
	float distance_to_vein = abs(fract(layer + 0.023 * grain) - 0.5);
	float aa = min(0.13, fwidth(layer) * 0.5);
	float vein = 1.0 - smoothstep(0.002, 0.022 + aa, distance_to_vein);
	float ribbon = 1.0 - smoothstep(0.0, 0.08, abs(distance_to_vein - 0.094));
	float banding = cos(layer * 106.814) * (1.0 - smoothstep(0.008, 0.029, aa));
	float bands = (0.047 + 0.061 * banding) * ribbon;
	float satin = 0.24 + 0.21 * cloud + 0.076 * silk + 0.065 * grain;
	vec3 stone = glass_tint.rgb * (satin + 0.23 * vein + bands);
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-normalize(VIEW), normalize(NORMAL));
	float key = max(dot(reflected, normalize(vec3(-0.43, 0.86, 0.26))), 0.0);
	float strip = exp(-abs(reflected.x + 0.53 * reflected.z + 0.49) * 11.0);
	vec3 glint = vec3(0.75, 0.87, 1.0) * (0.16 * pow(key, 25.0) + 0.065 * strip);
	ALBEDO = mix(stone, vec3(0.92), impact);
	ROUGHNESS = 0.37 + silk * 0.10 + 0.06 * grain - vein * 0.20;
	SPECULAR = 0.35 + vein * 0.18;
	EMISSION = glow_tint.rgb * glow_strength * (0.22 + vein * 0.17) + glint + vec3(impact * 0.38);
}
