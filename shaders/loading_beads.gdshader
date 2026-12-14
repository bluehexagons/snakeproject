shader_type canvas_item;

void fragment() {
	vec2 point = UV * vec2(152.0, 36.0);
	float index = floor((point.x - 6.0) / 28.0);
	float phase = TIME * 3.8 - index * 0.65;
	float lift = pow(0.5 + 0.5 * cos(phase), 2.0);
	vec2 p = vec2(mod(point.x - 6.0, 28.0) - 14.0, point.y - 20.0 + 6.0 * lift);
	p /= 8.0 + 1.4 * lift;
	float radius = length(p);
	float rim = smoothstep(0.71, 1.0, radius);
	float return_light = exp(-3.8 * dot(p - vec2(0.22, 0.45), p - vec2(0.22, 0.45)));
	vec2 spot = p - vec2(-0.32 + 0.18 * sin(phase), -0.47);
	float key = exp(-24.0 * dot(spot, spot));
	vec3 tint = mix(vec3(0.13, 0.96, 0.81), vec3(1.0, 0.61, 0.13), 1.0 - step(0.5, abs(index - 2.0)));
	vec3 color = tint * (0.34 + return_light * 0.83 + lift * 0.19)
		+ vec3(1.0, 0.98, 0.88) * (key + rim * 0.46);
	float edge = 1.0 - smoothstep(0.91, 1.05, radius);
	float glow = (1.0 - smoothstep(1.0, 1.44, radius)) * 0.27 * lift;
	COLOR *= vec4(color, max(edge, glow) * step(0.0, index) * step(index, 4.0));
}
