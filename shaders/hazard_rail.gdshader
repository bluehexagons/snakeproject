shader_type spatial;

uniform vec4 rail_color : source_color = vec4(0.037, 0.065, 0.07, 1.0);
uniform vec4 lamp_color : source_color = vec4(1.0, 0.15, 0.105, 1.0);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 edge = abs(world_position.xz);
	float along = edge.x > edge.y ? world_position.z : world_position.x;
	float panel = fract(along * 0.88 + 0.5);
	float lamp = smoothstep(0.08, 0.13, panel) * (1.0 - smoothstep(0.83, 0.89, panel));
	float cross_rail = max(edge.x, edge.y);
	float corner = smoothstep(10.08, 10.44, min(edge.x, edge.y));
	float spine = max(cross_rail - 10.80, (edge.x + edge.y - 21.36) * 0.7071);
	float strip = 1.0 - smoothstep(0.045, 0.078, abs(spine));
	float upper_face = smoothstep(0.33, 0.46, world_position.y);
	float lens = smoothstep(0.11, 0.23, panel) * (1.0 - smoothstep(0.79, 0.88, panel));
	float signal = mix(lamp, 1.0, corner) * strip * upper_face;
	// Ruby lenses sit inside the sill, behind a continuous danger line.
	float facets = abs(panel - 0.5) + 0.84 * abs(cross_rail - 11.08);
	float crown = (1.0 - smoothstep(0.25, 0.32, facets)) * (1.0 - corner);
	float highlight = (1.0 - smoothstep(0.01,0.075,abs(facets - 0.19))) * crown;
	float shine = (0.52 + 0.36 * sin(along * 1.8)) * highlight;
	float cut = (panel - 0.50) + (cross_rail - 11.08) * 0.62;
	float facet = smoothstep(-0.04, 0.04, cut) * crown;
	float glint = exp(-abs(cut - 0.17) * 24.0) * crown;
	vec3 casing = rail_color.rgb + lamp_color.rgb * lens * 0.10;
	ALBEDO = mix(casing, vec3(0.22 + 0.39 * facet, 0.024, 0.048), crown);
	EMISSION = lamp_color.rgb * (0.85 * signal + 0.34 * strip * upper_face + 0.26 * crown)
		+ vec3(0.53,0.26,0.18) * shine + vec3(0.51,0.34,0.28) * glint;
	ROUGHNESS = mix(0.54, 0.22, crown);
	SPECULAR = 0.23 + crown * 0.30;
}
