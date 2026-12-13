shader_type canvas_item;

void fragment() {
	// A narrow reflection travels across the polished faces.
	float d = UV.x + UV.y * 0.48 - (0.72 + sin(TIME * 0.44) * 1.15);
	float light = exp(-abs(d) * 28.0) + 0.28 * exp(-abs(d - 0.10) * 65.0);
	COLOR.rgb += vec3(0.23, 0.30, 0.29) * light * COLOR.a;
}
