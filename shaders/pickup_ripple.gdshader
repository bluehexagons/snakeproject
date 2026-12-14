shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float edge = 0.16 + 0.76 * progress * (2.0 - progress);
	float d = r - edge;
	float width = max(fwidth(r), 0.009);
	float ring = 1.0 - smoothstep(0.0, width + 0.016, abs(d));
	float echo = 1.0 - smoothstep(0.0, width + 0.008, abs(d + 0.105));
	// Eight small bright caustics skim along the outer rim.
	vec2 n = p / max(0.001, r);
	float fold = 2.0 * n.x * n.y;
	float petals = 1.0 - 2.0 * fold * fold;
	float glint = pow(petals * petals, 4.0);
	float crest = (ring + 0.35 * echo) * (0.34 + 0.64 * glint);
	float pool = exp(-6.0 * abs(d)) * 0.27 + exp(-6.0 * r * r) * 0.36;
	ALBEDO = mix(vec3(1.0, 0.49, 0.08), vec3(1.0, 0.92, 0.58), ring);
	ALPHA = (crest + pool) * (1.0 - smoothstep(0.0, 1.0, progress))
		* (1.0 - smoothstep(0.88, 1.0, r));
}
