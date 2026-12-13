shader_type canvas_item;

// Orthographic sphere with two soft boxes reflected in its enamel.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = dot(p, p);
	float edge = fwidth(d);
	vec3 n = vec3(p, sqrt(max(0.0, 1.0 - d)));
	float light = max(0.0, dot(n, normalize(vec3(-0.48,-0.82,0.44))));
	vec3 body = mix(vec3(0.045,0.10,0.49), vec3(0.015,0.49,1.0), n.z * 0.8 + light * 0.55);
	body = mix(body, vec3(0.18,0.96,1.0), light * light * 0.91);
	float rim = pow(1.0 - n.z, 2.1);
	body += vec3(0.5,0.93,1.0) * rim;
	body += vec3(0.10,0.24,0.6) * exp(-45.0 * (n.z - 0.39) * (n.z - 0.39));
	float glint = dot(n, normalize(vec3(-0.36,-0.66,0.68)));
	body += vec3(0.75,1.0,1.0) * (0.22 * pow(max(glint,0.0),25.0) + 0.64 * smoothstep(0.976,0.992,glint));
	body += vec3(0.24,0.47,0.61) * smoothstep(0.988,0.999,dot(n, normalize(vec3(0.72,-0.4,0.54))));
	COLOR *= vec4(body, 1.0 - smoothstep(1.0 - edge,1.0,d));
}
