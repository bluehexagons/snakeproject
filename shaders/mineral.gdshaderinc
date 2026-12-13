// Material-space value noise. Fade unresolved grains toward their mean so
// the texture stays attached to moving pieces without sparkling at a distance.
float grain_hash(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float mineral_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	float a = mix(grain_hash(cell), grain_hash(cell + vec2(1.0, 0.0)), t.x);
	float b = mix(grain_hash(cell + vec2(0.0, 1.0)), grain_hash(cell + vec2(1.0)), t.x);
	float footprint = max(fwidth(p.x), fwidth(p.y));
	return mix(mix(a, b, t.y), 0.5, smoothstep(0.7, 1.6, footprint));
}
