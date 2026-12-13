shader_type spatial;
render_mode unshaded;

void fragment() {
	// Both domes use the same circular coordinates, including their rims.
	vec2 p = (UV - 0.5) / 0.48;
	float radius = length(p);
	float aa = clamp(length(fwidth(p)) * 0.33, 0.016, 0.16);
	float detail = 1.0 - smoothstep(0.05, 0.18, aa);
	float angle = atan(p.y, p.x + 0.0001);
	float rays = sin(angle * 21.0 + radius * 3.6) + 0.7 * sin(angle * 36.0);
	vec3 amber = mix(vec3(0.80, 0.27, 0.035), vec3(1.0, 0.89, 0.30), smoothstep(0.29, 0.72, radius));
	amber *= 1.0 + detail * (rays * 0.115 + p.y * 0.19);
	vec3 ink = vec3(0.008, 0.029, 0.037);
	float slit = length(vec2(p.x * (2.34 + p.y * p.y * 1.75), p.y));
	vec3 lens = mix(ink, amber, smoothstep(0.70 - aa, 0.70 + aa, slit));
	lens = mix(lens, ink, smoothstep(0.81 - aa, 0.82 + aa, radius));
	lens += vec3(0.20, 0.78, 0.65) * detail * exp(-abs(radius - 0.94) * 42.0);
	float window = exp(-abs(p.x + 0.51 * p.y + 0.37) * 6.0);
	float gleam = 1.0 - smoothstep(0.095, 0.149 + aa, length(p - vec2(-0.17, -0.32)));
	float spark = 1.0 - smoothstep(0.04, 0.09 + aa, length(p - vec2(0.17, -0.20)));
	ALBEDO = lens + vec3(0.88, 0.98, 1.0) * (gleam + spark * 0.77 + window * 0.24);
}
