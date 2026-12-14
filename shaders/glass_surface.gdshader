shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, unshaded, shadows_disabled;

#include "res://shaders/mineral.gdshaderinc"

uniform vec4 glass_tint : source_color = vec4(0.32, 0.73, 0.96, 1.0);
uniform vec4 glow_tint : source_color = vec4(0.21, 0.62, 0.85, 1.0);
uniform float glow_strength = 0.3;
uniform float opacity : hint_range(0.0, 1.0) = 0.52;
uniform float impact : hint_range(0.0, 1.0) = 0.0;

uniform int scales : hint_enum("None", "Body", "Head") = 0;

uniform mat3 skin_basis = mat3(1.0);
varying vec3 local_point;
varying vec3 skin_point;

void vertex() {
	local_point = VERTEX;
	skin_point = VERTEX;
	if (scales == 1) {
		// Roll the entire carved bead, including its normals and inlay.
		mat3 roll = transpose(skin_basis);
		VERTEX = roll * VERTEX;
		// A thin polished outer surface softens reflections over the cuts.
		NORMAL = roll * normalize(mix(normalize(local_point), NORMAL, 0.19));
	} else if (scales == 2) {
		// The face steers independently above the turning mineral core.
		skin_point = skin_basis * VERTEX;
		NORMAL = normalize(mix(normalize(VERTEX), NORMAL, 0.48));
	}
}

vec3 jade(vec3 glass, vec3 skin, vec2 uv) {
	float pixel = length(fwidth(skin));
	float fine = 1.0 - smoothstep(0.047, 0.17, pixel);
	vec2 stone = skin.xz + skin.y * vec2(0.47, 0.74);
	float cloud = mineral_noise(stone * 3.5) - 0.5;
	float silk = mineral_noise(stone * vec2(6.0, 12.0) + cloud) - 0.5;
	float vein = dot(skin, vec3(0.48, 0.64, -0.60)) - 0.27 + cloud * 0.11;
	float thread = 1.0 - smoothstep(0.012, 0.075 + pixel, abs(vein));
	float shade = 1.0 - smoothstep(0.02, 0.21 + pixel, abs(vein - 0.18));
	vec3 enamel = glass * (1.04 + 0.26 * cloud + 0.14 * silk - 0.27 * shade);
	enamel += glass_tint.rgb * 0.30 * thread;

	if (scales == 1) {
		// Each lozenge spans one UV square, continuous across its quads.
		vec2 d = abs(uv * 2.0 - 1.0);
		float outer = max(d.x, d.y);
		float inner = min(d.x, d.y);
		float extent = outer + inner * inner * 0.13;
		float aa = clamp(pixel * 1.23, 0.018, 0.23);
		float seam = smoothstep(0.913 - aa, 1.0 + aa, extent);
		float bevel = smoothstep(0.58, 0.90, extent);
		float rim = 1.0 - smoothstep(0.0, 0.03 + aa, abs(extent - 0.77));
		float flute = 1.0 - smoothstep(0.0, 0.018 + aa, abs(extent - 0.61));
		float etched = sin(extent * 35.0) * (1.0 - bevel);
		enamel *= 1.04 - seam * 0.49 - bevel * 0.12 + fine * (flute * 0.13 + etched * 0.041);
		enamel += glass_tint.rgb * rim * (0.10 + fine * 0.16);
	} else {
		vec2 p = vec2(abs(local_point.x), local_point.z) / 0.4;
		float nostril = length((p - vec2(0.15, -0.777)) * vec2(1.28, 1.0));
		enamel *= 1.0 - fine * 0.95 * (1.0 - smoothstep(0.035, 0.070, nostril));
		float kite = p.x + 0.65 * abs(p.y - 0.1725);
		float line = abs(kite - 0.33);
		enamel *= 0.52 + 0.48 * smoothstep(0.235, 0.34, kite);
		float collar = abs(p.y - 0.74 + p.x * p.x * 0.52);
		float sweep = exp(-collar * 17.0) + 0.58 * exp(-abs(collar - 0.115) * 42.0);
		enamel *= 1.0 - 0.29 * sweep - 0.23 * exp(-line * 18.0);
		enamel += vec3(0.41, 0.81, 0.72) * fine * exp(-line * 59.0);
	}
	return mix(glass, enamel, 1.0 - smoothstep(0.28, 0.69, pixel));
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	vec3 view = normalize(VIEW);
	float facing = max(dot(normal, view), 0.0);
	float rim = pow(max(0.0, 1.0 - facing), 2.2);
	vec3 reflection = mat3(INV_VIEW_MATRIX) * reflect(-view, normal);

	// Broad studio light through the body, with a separate glossy outer
	// surface. The broken line in the reflection is the gap between panes.
	float sweep = sin(TIME * 0.34 + MODEL_MATRIX[3].x * 0.21 - MODEL_MATRIX[3].z * 0.12);
	float key = max(dot(reflection, normalize(vec3(-0.43 + 0.21 * sweep, 0.86, 0.26))), 0.0);
	float fill = max(dot(reflection, normalize(vec3(0.67, 0.48, -0.56))), 0.0);
	float bevel = smoothstep(-0.8, 0.88, reflection.y);
	float return_light = exp(-abs(facing - 0.46) * 12.0);
	vec3 ice = vec3(0.77, 0.98, 0.97);
	vec3 glass = glass_tint.rgb * (0.15 + bevel * 0.60 + 0.35 * return_light)
		+ glow_tint.rgb * glow_strength * (0.14 + rim * 0.30);
	if (scales != 0) {
		glass = jade(glass, normalize(skin_point), UV);
	}
	float window = reflection.x + 0.53 * reflection.z + 0.49 - 0.26 * sweep;
	float spread = clamp(fwidth(window) * 0.45, 0.009, 0.17);
	float strip = 1.0 - smoothstep(0.038 - spread, 0.089 + spread, abs(window));
	float trace = 1.0 - smoothstep(0.012 - spread, 0.042 + spread, abs(window + 0.17));
	float softbox = smoothstep(-0.10, 0.42, reflection.y) * (0.48 * strip + 0.30 * trace);
	if (scales == 2) {
		softbox *= smoothstep(-0.34, -0.08, local_point.z);
	}
	float shine = pow(key, 95.0) * 0.86 + pow(key, 13.0) * 0.32;
	float bounce = pow(fill, 16.0) * 0.39 + pow(fill, 110.0) * 0.48;
	glass = mix(glass, mix(glass_tint.rgb, ice, 0.40), rim) + glass_tint.rgb * rim * 0.21;
	glass += ice * (softbox + bounce) + vec3(1.0, 0.96, 0.86) * shine;
	// Amber and blue split along the inner edge of the clear shell.
	float internal = exp(-abs(facing - 0.32) * 17.0);
	glass += mix(ice, vec3(1.0, 0.68, 0.27), smoothstep(-0.6, 0.6, reflection.x))
		* internal * (0.14 + 0.12 * reflection.z);
	ALBEDO = mix(glass, vec3(1.0), impact * 0.7);
	ALPHA = clamp(opacity + rim * 0.40 + (shine + softbox + bounce) * 0.55 + impact * 0.23, 0.0, 0.99);
}
