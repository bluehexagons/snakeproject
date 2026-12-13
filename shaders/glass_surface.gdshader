shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, unshaded, shadows_disabled;

uniform vec4 glass_tint : source_color = vec4(0.32, 0.73, 0.96, 1.0);
uniform vec4 glow_tint : source_color = vec4(0.21, 0.62, 0.85, 1.0);
uniform float glow_strength = 0.3;
uniform float opacity : hint_range(0.0, 1.0) = 0.52;
uniform float impact : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 normal = normalize(NORMAL);
	vec3 view = normalize(VIEW);
	float facing = max(dot(normal, view), 0.0);
	float rim = pow(1.0 - facing, 2.2);
	vec3 reflection = mat3(INV_VIEW_MATRIX) * reflect(-view, normal);

	// Align the glass highlights with the studio sky in world space.
	float key = pow(max(dot(reflection, normalize(vec3(-0.43, 0.86, 0.26))), 0.0), 13.0);
	float fill = pow(max(dot(reflection, normalize(vec3(0.67, 0.48, -0.56))), 0.0), 7.0);
	float bevel = smoothstep(-0.75, 0.85, reflection.y);
	// The inner edge returns a narrow band of tinted light. The broad
	// reflected strips stay fixed to the studio as the camera orbits.
	float return_light = exp(-abs(facing - 0.45) * 13.0);
	float panel = abs(reflection.x + 0.53 * reflection.z + 0.48);
	float ribbon = 1.0 - smoothstep(0.048, 0.15, panel);
	vec3 ice = vec3(0.72, 0.97, 0.94);
	vec3 glass = glass_tint.rgb * (0.25 + bevel * 0.53 + 0.32 * return_light)
		+ glow_tint.rgb * glow_strength * (0.17 + rim * 0.25);
	glass = mix(glass, mix(glass_tint.rgb, ice, 0.37), rim * 0.84);
	glass += vec3(1.0, 0.91, 0.77) * key * 0.79 + ice * fill * 0.38;
	glass += ice * ribbon * (0.14 + 0.38 * bevel) + glass_tint.rgb * rim * 0.34;
	ALBEDO = mix(glass, vec3(1.0), impact * 0.7);
	ALPHA = clamp(opacity + rim * 0.41 + key * 0.38 + fill * 0.14 + impact * 0.23,
		0.0, 0.98);
}
