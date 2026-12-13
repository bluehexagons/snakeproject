shader_type spatial;
render_mode unshaded;

uniform bool bezel = false;

void fragment() {
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-normalize(VIEW), normalize(NORMAL));
	float band = reflected.x + 0.68 * reflected.z;
	float gleam = exp(-abs(band - 0.38) * 7.0);
	float sky = smoothstep(-0.74, 0.88, reflected.y);
	vec3 warm = vec3(1.0, 0.59, 0.06);
	vec3 white_gold = vec3(1.0, 0.97, 0.72);
	if (bezel) {
		vec3 brass = mix(vec3(0.62, 0.29, 0.04), white_gold, sky);
		ALBEDO = brass + warm * 0.22 + white_gold * gleam;
	} else {
		float edge = min(COLOR.r, min(COLOR.g, COLOR.b));
		float width = clamp(fwidth(edge), 0.02, 0.25);
		float lip = 1.0 - smoothstep(0.0, width, edge);
		float return_light = 0.5 + 0.5 * sin(5.1 * band + reflected.y * 3.0);
		vec3 stone = mix(vec3(0.96, 0.32, 0.015), warm, return_light);
		stone += vec3(0.14, 0.31, 0.19) * sky;
		ALBEDO = mix(stone, white_gold, lip * 0.46) + white_gold * gleam * 0.86;
	}
}
