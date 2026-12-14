shader_type spatial;

uniform vec4 rail_color : source_color = vec4(0.037, 0.065, 0.07, 1.0);
uniform vec4 lamp_color : source_color = vec4(1.0, 0.15, 0.105, 1.0);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 edge = abs(world_position.xz);
	float along = min(edge.x, edge.y);
	float across = max(edge.x, edge.y);
	// Nine whole rubies on either side of the center, with a separate
	// stone on each miter. Keep the illuminated inner line continuous.
	float panel = fract(along / 1.09 + 0.5) - 0.5;
	float corner = smoothstep(10.16, 10.38, along);
	float spine = max(across - 10.80, (edge.x + edge.y - 21.36) * 0.7071);
	float strip = 1.0 - smoothstep(0.046, 0.069, abs(spine));
	float upper_face = smoothstep(0.33, 0.46, world_position.y);
	float lens = 1.0 - smoothstep(0.34, 0.42, abs(panel));
	float signal = mix(lens, 1.0, corner) * strip * upper_face;

	vec2 p = vec2(panel * 1.09, across - 11.13);
	if (along > 10.37) {
		p = edge - 10.93;
	}
	float cut = abs(p.x) + abs(p.y);
	float aa = clamp(fwidth(cut) * 0.5, 0.006, 0.07);
	float crown = 1.0 - smoothstep(0.269 - aa, 0.269 + aa, cut);
	float seat = 1.0 - smoothstep(0.31 - aa, 0.31 + aa, cut);
	float lip = 1.0 - smoothstep(0.0, 0.019 + aa, abs(cut - 0.242));
	float table = 1.0 - smoothstep(0.14 - aa, 0.14 + aa, cut);
	float facet = dot(sign(p), vec2(0.14, -0.20));
	float gleam = 0.52 + 0.36 * sin(along * 1.8 - TIME * 1.32);
	float slash = exp(-abs(p.x + 0.66 * p.y - 0.12) * 36.0);
	vec3 casing = rail_color.rgb + lamp_color.rgb * lens * 0.075;
	casing *= 1.0 - seat * 0.81;
	float ruby = mix(0.44 + facet, 0.23 + 0.28 * gleam, table);
	ALBEDO = mix(casing, vec3(ruby, 0.016, 0.033), crown);
	EMISSION = lamp_color.rgb * (0.85 * signal + 0.34 * strip * upper_face + 0.25 * crown)
		+ vec3(0.65, 0.36, 0.24) * crown * (slash * gleam + lip * 0.56);
	ROUGHNESS = mix(0.54, 0.22, crown);
	SPECULAR = 0.23 + crown * 0.30;
}
