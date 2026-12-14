shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float elapsed;
varying vec3 hue;
varying float brightness;
varying float trail;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	trail = step(0.88, seed.w);
	// The leading tip and the tail sample the same streamline. Ease in and
	// out before wrapping to the other side, even when seen at an angle.
	float age = fract(seed.x + elapsed * (0.065 + 0.075 * seed.z));
	float x = 27.0 * (age - 0.5);
	float lane = (seed.y - 0.5) * 20.0;
	float gust = sin(elapsed * 1.27 - lane * 0.45);
	x += gust * 0.46;
	x -= (1.0 - UV.x) * mix(0.10 + 0.14 * seed.z, 2.1 + 2.2 * seed.z, trail);
	float curl = x * 0.62 + lane * 0.54 - elapsed * 0.81;
	float z = lane - x * 0.16 + 0.52 * sin(curl) + 0.18 * sin(curl * 1.93);
	float y = 0.68 + 1.65 * seed.z + 0.36 * cos(curl);
	float width = mix(0.055 + seed.w * 0.09, 0.060, trail);
	VERTEX = vec3(x, y, z + width * (UV.y - 0.5));
	float flash = pow(0.5 + 0.5 * sin(elapsed * 2.4 + seed.y * 83.0), 3.0);
	brightness = smoothstep(0.0, 0.17, age) * (1.0 - smoothstep(0.85, 1.0, age))
		* (0.26 + 0.46 * flash + 0.16 * gust);
	hue = mix(vec3(0.41, 0.94, 1.0), vec3(1.0, 0.83, 0.46), step(0.73, seed.z));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dust = max(0.0, 1.0 - dot(p, p));
	float thread = (1.0 - abs(p.y)) * smoothstep(0.0, 0.78, UV.x)
		* (1.0 - smoothstep(0.80, 1.0, UV.x));
	ALBEDO = hue;
	ALPHA = brightness * mix(dust * dust, thread * 0.58, trail);
}
