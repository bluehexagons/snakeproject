shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.66, 0.19, 1.0);
uniform float attack = 0.08;
varying float light;

void vertex() {
	// Keep the diffraction spikes facing the camera in either view. Particle
	// age drives the sparkle so the whole effect freezes with the emitter.
	float age = INSTANCE_CUSTOM.y;
	light = smoothstep(0.0, attack, age) * (1.0 - smoothstep(attack, 1.0, age));
	float span = length(MODEL_MATRIX[0].xyz) * (0.52 + 0.48 * light);
	float angle = INSTANCE_CUSTOM.x + age * 0.55;
	vec2 axis = vec2(cos(angle), sin(angle)) * span;
	MODELVIEW_MATRIX = mat4(vec4(axis, 0.0, 0.0), vec4(-axis.y, axis.x, 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0), MODELVIEW_MATRIX[3]);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float radius = length(p);
	float rays = exp(-28.0 * p.x * p.y - 2.2 * radius) * (1.0 - smoothstep(0.60, 1.0, radius));
	float core = 1.0 - smoothstep(0.0, 0.32, p.x + p.y);
	ALBEDO = mix(tint.rgb, vec3(1.0), core);
	ALPHA = (core + rays + 0.24 * exp(-6.0 * radius * radius)) * light * tint.a;
}
