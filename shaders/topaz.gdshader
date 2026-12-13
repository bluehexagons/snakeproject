shader_type spatial;
render_mode unshaded;

uniform bool bezel = false;
varying vec3 cut_position;

void vertex() {
	cut_position = VERTEX;
}

void fragment() {
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-normalize(VIEW), normalize(NORMAL));
	float band = reflected.x + 0.68 * reflected.z;
	float gleam = exp(-abs(band - 0.38) * 8.0);
	float sky = smoothstep(-0.74, 0.88, reflected.y);
	vec3 warm = vec3(1.0, 0.57, 0.07);
	vec3 white_gold = vec3(1.0, 0.97, 0.72);
	if (bezel) {
		float spread = smoothstep(0.26, 1.26, fwidth(band));
		float bounce = 0.5 + 0.5 * sin(band * 5.6 + 0.83) * (1.0 - spread);
		vec3 brass = mix(vec3(0.49, 0.19, 0.037), white_gold, sky * 0.43 + bounce * 0.35);
		ALBEDO = brass + warm * 0.22 + white_gold * mix(gleam * 0.81, 0.20, spread);
	} else {
		// The crown and pavilion are cut in the mesh. Reflect a second
		// octagon through each face, displaced by the viewing angle.
		vec2 p = cut_position.xz * 3.08 + 0.14 * reflected.xz;
		vec2 q = abs(p);
		float radius = max(max(q.x, q.y), (q.x + q.y) * 0.7071);
		float aa = clamp(length(fwidth(p)), 0.01, 0.35);
		float line = abs(fract(radius * 2.4) - 0.5);
		float ray = min(min(q.x, q.y), 0.7071 * abs(q.x - q.y));
		float detail = 1.0 - smoothstep(0.08, 0.28, aa);
		float lip = 1.0 - smoothstep(0.01, 0.045 + aa, line);
		float star = 1.0 - smoothstep(0.03, 0.19 + aa, ray);
		float return_light = 0.5 + 0.5 * sin(5.1 * band + reflected.y * 3.0);
		vec3 stone = mix(vec3(0.82, 0.19, 0.008), warm, return_light);
		stone += vec3(0.17, 0.23, 0.098) * sky;
		stone *= 0.86 + 0.14 * smoothstep(0.15, 0.59, radius);
		stone += vec3(0.21, 0.18, 0.09) * detail * star;
		ALBEDO = stone + white_gold * (gleam * 0.81 + detail * lip * 0.26);
	}
}
