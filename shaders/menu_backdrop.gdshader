shader_type canvas_item;

#include "res://shaders/cut_glass.gdshaderinc"

void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	COLOR *= vec4(cut_glass(p), 1.0);
}
