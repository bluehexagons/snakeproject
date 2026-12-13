shader_type spatial;
render_mode unshaded;

uniform bool pupil = false;
varying vec3 sphere;

void vertex() {
	sphere = NORMAL;
}

void fragment() {
	vec2 p = normalize(sphere).xz;
	float radius = length(p);
	vec3 color = vec3(0.009, 0.036, 0.048);
	if (pupil) {
		color += vec3(0.05, 0.18, 0.16) * pow(radius, 4.0);
		color += vec3(0.12, 0.17, 0.22) * exp(-abs(p.x + p.y * 0.4 + 0.26) * 12.0);
	} else {
		vec3 amber = mix(vec3(0.78, 0.23, 0.025), vec3(1.0, 0.90, 0.34), smoothstep(0.36, 0.78, radius));
		// Resolve fine radial striations only on the enlarged menu eyes.
		float detail = 1.0 - smoothstep(0.09, 0.31, length(fwidth(p)));
		float angle = atan(p.y, p.x + 0.0001);
		float iris = sin(angle * 26.0 + radius * 4.0) + sin(angle * 39.0);
		amber *= 1.0 + detail * (iris * 0.13 - p.y * 0.25);
		amber += vec3(0.35, 0.26, 0.23) * exp(-abs(radius - 0.74) * 26.0);
		color = mix(amber, vec3(0.12, 0.048, 0.01), smoothstep(0.81, 0.98, radius));
	}
	float glint = 1.0 - smoothstep(0.11, 0.32, length(p - vec2(-0.26, -0.39)));
	float spark = 1.0 - smoothstep(0.03, 0.14, length(p - vec2(0.18, -0.18)));
	ALBEDO = color + vec3(1.0, 0.99, 0.90) * (glint + spark * 0.84);
}
