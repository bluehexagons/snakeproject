shader_type canvas_item;

void fragment() {
	COLOR = vec4(0.0, 0.022, 0.026, (1.0 - smoothstep(0.64, 1.0, abs(UV.y))) * 0.76);
}
