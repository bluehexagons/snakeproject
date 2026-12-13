shader_type spatial;

#include "res://shaders/glass_tiles.gdshaderinc"
#include "res://shaders/cut_glass.gdshaderinc"

varying vec2 surface_position;

void vertex() {
	surface_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = surface_position;
	float seam;
	float finish;
	vec3 glass = glass_tiles(p * 2.0 + vec2(0.4, -0.65), seam, finish);
	// Keep the table bright beneath the beads and let it fade behind the controls.
	float pool = 1.0 - smoothstep(1.4, 5.7, length(p * vec2(1.1, 0.88)));
	vec3 surround = vec3(0.009, 0.03, 0.04) + cut_glass(p / 9.0) * 0.29;
	ALBEDO = mix(surround, mix(glass, seam_color.rgb, seam), 0.78 * pool);
	ROUGHNESS = mix(0.77, finish, pool);
	SPECULAR = 0.14;
}
