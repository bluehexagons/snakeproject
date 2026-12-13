shader_type canvas_item;

void fragment() {
	vec2 point = UV * vec2(152.0, 36.0);
	vec2 gem = vec2(mod(point.x - 6.0, 28.0) - 14.0, point.y - 18.0);
	float index = floor((point.x - 6.0) / 28.0);
	float wave = pow(0.5 + 0.5 * cos(TIME * 6.0 - index * 1.15), 2.0);
	float size = abs(gem.x) * 1.2 + abs(gem.y);
	float edge = 1.0 - smoothstep(10.0, 11.5, size);
	float crown = 1.0 - smoothstep(5.0, 6.0, size);
	float band = 1.0 - smoothstep(0.5, 1.6, abs(size - 9.0));
	float facet = 0.68 + 0.27 * sign(gem.x - gem.y) * (1.0 - crown);
	vec3 tint = mix(vec3(0.16,0.89,0.72), vec3(1.0,0.92,0.53), wave);
	vec3 color = tint * (facet + wave * 0.33) + vec3(0.6,0.83,0.8) * band;
	float bounded = step(0.0, index) * step(index, 4.0);
	COLOR *= vec4(color, (edge + exp(-size * 0.17) * wave) * bounded);
}
