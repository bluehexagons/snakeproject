shader_type canvas_item;

void fragment() {
	vec2 p = UV;
	float corners = smoothstep(0.0, 0.065, min(p.x, 1.0 - p.x));
	float bevel = exp(-p.y * 43.0) * 0.20;
	float frost = exp(-p.y * 5.0) * 0.10;
	float ribbon = exp(-abs(p.y + p.x * 0.34 - 0.40) * 17.0) * 0.075;
	float lower_edge = exp(-(1.0 - p.y) * 68.0) * 0.14;
	vec3 cool = mix(vec3(0.41, 0.81, 0.98), vec3(0.67, 0.66, 1.0), p.x);
	COLOR *= vec4(cool, (bevel + frost + ribbon + lower_edge) * corners);
}
