shader_type canvas_item;

#include "res://shaders/space.gdshaderinc"

void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	COLOR *= vec4(starfield(p), 1.0);
}
