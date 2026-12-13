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
varying vec3 local_normal;
varying vec3 skin_normal;

void vertex() {
	local_normal = NORMAL;
	skin_normal = skin_basis * NORMAL;
}

// Fold all six sides of the sphere onto the same diamond lattice.
// Swapping or mirroring axes at a fold leaves the cut depth unchanged.
vec3 scaled_glass(vec3 glass, vec3 n, vec3 skin) {
	vec3 a = abs(skin);
	float low = min(a.x, min(a.y, a.z));
	float high = max(a.x, max(a.y, a.z));
	vec2 panel = vec2(a.x + a.y + a.z - low - high, low);
	vec2 grid = vec2(panel.x + panel.y, panel.x - panel.y) * 1.38;
	vec2 cut = grid - floor(grid + 0.5);
	// Curve each scale slightly into the next while keeping the folds
	// symmetric. Fine concentric cuts disappear at gameplay distance.
	float major = max(abs(cut.x), abs(cut.y));
	float minor = min(abs(cut.x), abs(cut.y));
	float extent = major + 0.37 * minor * minor;
	float bevel = abs(cut.x) > abs(cut.y) ? cut.x : -cut.y;
	float pixel = 1.38 * length(fwidth(n));
	float aa = clamp(pixel * 0.5, 0.02, 0.19);
	float seam = smoothstep(0.43 - aa, 0.43 + aa, extent);
	float facet = smoothstep(0.18 - aa, 0.18 + aa, extent);
	float detail = smoothstep(0.26, 0.72, n.y) * (1.0 - smoothstep(0.32, 0.72, pixel));
	// One off-center vein gives a whole revolution a distinct rhythm.
	float vein = dot(skin, vec3(0.48, 0.64, -0.60)) - 0.27;
	float thread = 1.0 - smoothstep(0.035, 0.10 + aa, abs(vein));
	float shade = 1.0 - smoothstep(0.02, 0.16 + aa, abs(vein - 0.18));
	// Wisps sit under the facets, so they roll with the stone.
	vec2 stone = skin.xz + skin.y * vec2(0.47, 0.74);
	float cloud = mineral_noise(stone * 4.6) - 0.5;
	float silk = mineral_noise(stone * vec2(8.0, 17.0) + cloud) - 0.5;
	float edge = 1.0 - smoothstep(0.0, aa + 0.02, abs(extent - 0.36));
	float fine = 1.0 - smoothstep(0.05, 0.16, pixel);
	float flute = 1.0 - smoothstep(0.0, aa + 0.016, abs(extent - 0.286));
	float ridge = sin(extent * 94.25) * (1.0 - seam);
	float line = (flute * 0.19 + ridge * 0.073) * fine;
	vec3 enamel = glass * (1.11 - 0.54 * seam + facet * bevel * 0.81 + 0.36 * cloud + 0.21 * silk + line);
	enamel += glass_tint.rgb * edge * (0.15 - aa * 0.55);
	enamel *= 1.0 - 0.38 * shade;
	enamel += (glass_tint.rgb * 0.26 + vec3(0.24)) * thread;
	if (scales == 2) {
		// Reserve the snout for the eyes and set a gold kite behind them.
		vec2 p = n.xz;
		enamel = mix(glass * 0.58, enamel, smoothstep(-0.46, -0.08, p.y));
		float nose = length((vec2(abs(p.x), p.y) - vec2(0.155, -0.735)) * vec2(1.35, 1.0));
		float nostril = 1.0 - smoothstep(0.03, 0.064 + aa, nose);
		enamel *= 1.0 - 0.87 * nostril * fine;
		enamel += vec3(0.19, 0.38, 0.30) * fine * exp(-abs(nose - 0.072) * 86.0);
		float kite = abs(p.x) + abs(p.y - 0.18) * 0.68;
		float width = clamp(fwidth(kite) * 0.5, 0.02, 0.12);
		float setting = 1.0 - smoothstep(0.26 - width, 0.26 + width, kite);
		vec3 gold = mix(vec3(1.0, 0.54, 0.07), vec3(1.0, 0.94, 0.49), step(p.x, 0.0));
		gold += vec3(0.0, 0.21, 0.35) * smoothstep(0.12, 0.22, kite);
		enamel *= 0.48 + 0.52 * smoothstep(0.26, 0.33, kite);
		float fillet = 1.0 - smoothstep(0.0, 0.012 + width, abs(kite - 0.337));
		enamel += vec3(0.41, 0.76, 0.54) * fillet * fine;
		float keel = abs(p.x) - abs(p.y - 0.18) * 0.68;
		gold *= 1.0 - 0.32 * smoothstep(-width, width, keel) * fine;
		gold += vec3(0.31, 0.22, 0.12) * fine * exp(-abs(keel) * 84.0);
		enamel = mix(enamel, gold, setting);
	}
	return mix(glass, enamel, detail);
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	vec3 view = normalize(VIEW);
	float facing = max(dot(normal, view), 0.0);
	float rim = pow(max(0.0, 1.0 - facing), 2.2);
	vec3 reflection = mat3(INV_VIEW_MATRIX) * reflect(-view, normal);

	// Broad studio light through the body, with a separate glossy outer
	// surface. The broken line in the reflection is the gap between panes.
	float key = max(dot(reflection, normalize(vec3(-0.43, 0.86, 0.26))), 0.0);
	float fill = max(dot(reflection, normalize(vec3(0.67, 0.48, -0.56))), 0.0);
	float bevel = smoothstep(-0.8, 0.88, reflection.y);
	float return_light = exp(-abs(facing - 0.46) * 12.0);
	vec3 ice = vec3(0.77, 0.98, 0.97);
	vec3 glass = glass_tint.rgb * (0.15 + bevel * 0.60 + 0.35 * return_light)
		+ glow_tint.rgb * glow_strength * (0.14 + rim * 0.30);
	if (scales != 0) {
		glass = scaled_glass(glass, normalize(local_normal), normalize(skin_normal));
	}
	float window = reflection.x + 0.53 * reflection.z + 0.49;
	float strip = 1.0 - smoothstep(0.043, 0.096, abs(window));
	float trace = 1.0 - smoothstep(0.012, 0.042, abs(window + 0.17));
	float softbox = smoothstep(-0.10, 0.42, reflection.y) * (0.48 * strip + 0.30 * trace);
	float shine = pow(key, 95.0) * 0.86 + pow(key, 13.0) * 0.32;
	float bounce = pow(fill, 16.0) * 0.39 + pow(fill, 110.0) * 0.48;
	glass = mix(glass, mix(glass_tint.rgb, ice, 0.40), rim) + glass_tint.rgb * rim * 0.28;
	glass += ice * (softbox + bounce) + vec3(1.0, 0.96, 0.86) * shine;
	ALBEDO = mix(glass, vec3(1.0), impact * 0.7);
	ALPHA = clamp(opacity + rim * 0.40 + (shine + softbox + bounce) * 0.55 + impact * 0.23, 0.0, 0.99);
}
