shader_type sky;

float softbox(vec3 ray, vec3 direction, vec2 size) {
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), direction));
	vec3 up = cross(direction, right);
	vec2 p = abs(vec2(dot(ray, right), dot(ray, up)));
	float box = max(p.x / size.x, p.y / size.y);
	return smoothstep(0.0, 0.08, dot(ray, direction)) * (1.0 - smoothstep(0.72, 1.0, box));
}

void sky() {
	// Keep the visible backdrop dark and bake the static studio lights into
	// the radiance cubemap for the ceramic glaze and rail.
	COLOR = vec3(0.009, 0.014, 0.021);
	if (AT_CUBEMAP_PASS) {
		COLOR += vec3(0.10, 0.13, 0.17) * smoothstep(-0.4, 0.9, EYEDIR.y);
		COLOR += vec3(2.1, 1.70, 1.18) * softbox(EYEDIR,
			normalize(vec3(-0.43, 0.86, 0.26)), vec2(0.39, 0.17));
		COLOR += vec3(0.45, 0.91, 1.45) * softbox(EYEDIR,
			normalize(vec3(0.67, 0.48, -0.56)), vec2(0.25, 0.32));
	}
}
