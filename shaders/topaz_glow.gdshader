shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float halo = max(0.0, exp(-4.8 * dot(p, p)) - 0.009);
	ALBEDO = vec3(1.0, 0.55, 0.085);
	ALPHA = halo * 0.35;
}
