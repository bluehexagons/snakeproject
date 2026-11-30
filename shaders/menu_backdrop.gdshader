shader_type canvas_item;

#include "res://shaders/moving_glass.gdshaderinc"

void fragment() {
	vec2 p = (UV - 0.5) * 32.0;
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	COLOR *= vec4(moving_glass(p), 1.0);
}
