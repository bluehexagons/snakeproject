shader_type spatial;
render_mode unshaded;

uniform bool pupil = false;
varying vec3 sphere;

void vertex() {
	sphere = NORMAL;
}

void fragment() {
	vec3 n = normalize(sphere);
	float radius = length(n.xz);
	vec3 amber = mix(vec3(0.83, 0.29, 0.035), vec3(1.0, 0.92, 0.42), smoothstep(0.28, 0.78, radius));
	vec3 color = pupil ? vec3(0.009, 0.036, 0.048) : mix(amber, vec3(0.12, 0.048, 0.01), smoothstep(0.81, 0.98, radius));
	float glint = 1.0 - smoothstep(0.12, 0.34, length(n.xz - vec2(-0.26, -0.39)));
	ALBEDO = color + vec3(1.0, 0.99, 0.90) * glint;
}
