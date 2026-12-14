shader_type canvas_item;

#include "res://shaders/cut_glass.gdshaderinc"

void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 offset = p - vec2(0.28 * sin(TIME * 0.72), -0.08);
	vec3 pool = vec3(0.009, 0.035, 0.047) + vec3(0.012, 0.119, 0.108) * exp(-3.8 * dot(offset, offset));
	COLOR *= vec4(mix(pool, cut_glass(p), 0.32), 1.0);
}
