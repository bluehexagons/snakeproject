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
	vec2 p = stone_position.xz + stone_position.y * vec2(0.57, -0.43);
	float cloud = mineral_noise(p * 4.3);
	float grit = mineral_noise(p * 15.0);
	float cleavage = abs(fract(dot(p, vec2(1.2, 2.7)) + cloud * 0.68) - 0.5);
	float vein = 1.0 - smoothstep(0.02, 0.06 + fwidth(cleavage), cleavage);
	float flecks = smoothstep(0.64, 0.92, grit);
	vec3 stone = glass_tint.rgb * (0.25 + 0.28 * cloud + 0.32 * grit + 0.14 * vein);
	ALBEDO = mix(stone, vec3(0.92), impact);
	ROUGHNESS = clamp(0.54 + grit * 0.36 - flecks * 0.64 - vein * 0.23, 0.17, 0.91);
	SPECULAR = 0.33 + flecks * 0.47;
	EMISSION = glow_tint.rgb * glow_strength * (0.22 + vein * 0.17) + vec3(impact * 0.38);
}
