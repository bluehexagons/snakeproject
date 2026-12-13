float star_hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 starfield(vec2 p) {
	vec2 nebula = p - vec2(0.33,-0.08);
	vec3 sky = vec3(0.017,0.037,0.115)
		+ vec3(0.012,0.135,0.26) * exp(-3.9 * dot(nebula,nebula))
		+ vec3(0.075,0.024,0.145) * exp(-4.0 * dot(p+vec2(0.42,0.27),p+vec2(0.42,0.27)));
	vec2 grid = p * 12.0;
	vec2 cell = floor(grid);
	float id = star_hash(cell);
	vec2 local = fract(grid) - (vec2(star_hash(cell+1.2),star_hash(cell-3.4)) * 0.76 + 0.12);
	float dist = length(local);
	float radius = 0.007 + 0.017 * id * id;
	if (id > 0.94) {
		dist *= 0.32 + 2.6 * sqrt(abs(local.x * local.y) / max(dot(local,local),0.0001));
	}
	float star = 1.0 - smoothstep(radius * 0.32, radius + 0.01, dist);
	return sky + vec3(0.58,0.85,1.0) * star * (0.18 + 0.61 * id * id);
}
