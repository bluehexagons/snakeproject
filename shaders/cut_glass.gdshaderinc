// Opposed cuts in a field of smoked, blue-green glass. Use the same
// coordinate scale for the title, transitions and the table under the arena.
vec3 cut_glass(vec2 p) {
	vec2 q = (p + vec2(0.7, 0.45)) * vec2(4.0, 3.0);
	vec2 lattice = vec2(q.x - q.y, q.x + q.y);
	vec2 cell = floor(lattice);
	vec2 uv = fract(lattice) - 0.5;
	float id = fract(dot(cell, vec2(0.38197, 0.26795)));
	float cut = max(abs(uv.x), abs(uv.y));
	float slope = (abs(uv.x) > abs(uv.y)) ? uv.x : -uv.y;
	float aa = max(fwidth(lattice.x), 0.001);
	float bevel = smoothstep(0.444, 0.455, cut);
	float seam = smoothstep(0.5 - aa * 1.25, 0.5, cut);
	float inset = 1.0 - smoothstep(0.001, aa * 1.3, abs(cut - 0.414));
	float ripple = sin((cut * 42.0 + id) * 6.283) * (1.0 - smoothstep(0.005, 0.013, aa));
	float sheen = 0.12 + 0.47 * id + (0.3 + 0.45 * bevel) * slope + 0.05 * ripple;
	sheen += inset * 0.32 + bevel * 0.09 - seam * 0.28;
	float lamp = exp(-3.2 * dot(p - vec2(0.4, -0.17), p - vec2(0.4, -0.17)));
	float band = exp(-4.0 * abs(p.x + 0.63 * p.y + 0.37));
	vec3 tint = mix(vec3(0.012,0.035,0.054), vec3(0.026,0.20,0.20), lamp * 0.8 + band * 0.38);
	tint += vec3(0.04,0.095,0.095) * sheen;
	return tint * (1.0 - smoothstep(0.38, 1.17, length(p)) * 0.58);
}
