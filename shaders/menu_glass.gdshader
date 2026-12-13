shader_type canvas_item;

void fragment() {
	vec2 p = UV;
	float fade = smoothstep(0.0, 0.12, min(p.x, 1.0-p.x))
		* smoothstep(0.0, 0.12, min(p.y, 1.0-p.y));
	float band = p.x * 0.58 + p.y;
	float sheen = 0.14 * exp(-abs(band - 0.41) * 24.0)
		+ 0.08 * exp(-abs(band - 0.52) * 68.0);
	COLOR *= vec4(0.68, 0.99, 0.88, sheen * fade);
}
