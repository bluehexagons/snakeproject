uniform vec4 deep_color : source_color = vec4(0.033, 0.047, 0.060, 1.0);
uniform vec4 jade_glass : source_color = vec4(0.105, 0.25, 0.23, 1.0);
uniform vec4 plum_glass : source_color = vec4(0.24, 0.17, 0.28, 1.0);

float rounded_box(vec2 p, vec2 half_size, float radius) {
	vec2 corner = abs(p) - half_size + radius;
	return length(max(corner, vec2(0.0))) + min(max(corner.x, corner.y), 0.0) - radius;
}

float fill_shape(float distance_to_edge) {
	float aa = max(fwidth(distance_to_edge), 0.002) * 0.65;
	return 1.0 - smoothstep(-aa, aa, distance_to_edge);
}

vec3 moving_glass(vec2 p) {
	mat2 diagonal = mat2(vec2(0.875, 0.484), vec2(-0.484, 0.875));
	vec2 lane = diagonal * p;
	float row = floor(lane.y / 7.4);
	float direction = mod(row, 2.0) * 2.0 - 1.0;
	// Adjacent rows glide past one another. The panes also rock and bob within
	// their cells, which are larger than their full range of motion.
	lane.x += direction * TIME * 0.76 + mod(row, 3.0) * 4.3;
	vec2 cell_size = vec2(13.0, 7.4);
	vec2 tile = floor(lane / cell_size);
	vec2 local = mod(lane, cell_size) - cell_size * 0.5;
	float phase = tile.x * 1.52 + tile.y * 2.39;
	local.y += sin(TIME * 0.82 + phase) * 0.46;
	float angle = sin(TIME * 0.61 + phase) * 0.094;
	float sine = sin(angle);
	float cosine = cos(angle);
	local = mat2(vec2(cosine, sine), vec2(-sine, cosine)) * local;

	float wide = mod(tile.x + tile.y, 3.0);
	vec2 half_size = vec2(4.18 + wide * 0.55, 2.36);
	float pane = fill_shape(rounded_box(local, half_size, 0.32));
	float inset = fill_shape(rounded_box(local, half_size - 0.084, 0.28));
	float shade = 0.27 + 0.11 * wide;
	vec3 tint = mix(jade_glass.rgb, plum_glass.rgb, mod(tile.x - tile.y, 3.0) * 0.5);
	vec3 color = mix(deep_color.rgb, tint, pane * shade);
	color += tint * (pane - inset) * 0.49;
	float reflection = fill_shape(local.y + half_size.y + local.x * 0.56 - 1.40);
	color += tint * reflection * inset * 0.16;

	return color;
}
