shader_type canvas_item;

void fragment() {
	vec2 axis = COLOR.rg * 2.0 - 1.0;
	float taper = COLOR.b;
	float y = UV.y;
	float side = abs(y);
	float height = sqrt(max(0.0, 1.0 - y*y));
	// Two crossing families of cuts form a continuous lozenge pattern.
	vec2 grid = vec2(UV.x + y, UV.x - y) * 1.62;
	vec2 local = fract(grid) - 0.5;
	vec2 cell = floor(grid);
	float seed = fract(dot(cell, vec2(0.38197, 0.61803)) + cell.x * cell.y * 0.1732);
	float facet = max(abs(local.x), abs(local.y));
	float direction = abs(local.x) > abs(local.y) ? local.x : -local.y;
	float footprint = max(fwidth(grid.x), fwidth(grid.y));
	float aa = clamp(footprint * 0.65, 0.007, 0.22);
	float seam = smoothstep(0.5 - aa, 0.5, facet);
	float edge = 1.0 - smoothstep(0.0, aa, abs(facet - 0.412));
	float crown = 1.0 - smoothstep(0.21, 0.21 + aa, facet);
	float bevel = direction * (1.0 - crown);
	vec3 normal = normalize(vec3(axis * y, height));
	vec3 view = reflect(vec3(0.0, 0.0, -1.0), normal);
	float light = dot(normal, normalize(vec3(-0.5, -0.73, 0.4)));
	float wave = sin(TIME * 0.73);
	float strip = view.x * 0.62 + view.y * 0.78 - 0.16 * wave + 0.23 * bevel;
	float sparkle = smoothstep(0.89, 0.998, dot(view, normalize(vec3(-0.36, -0.54, 0.74))));
	float refraction = clamp(0.34 + 0.27 * light + 0.30 * seed + 0.78 * bevel, 0.0, 1.0);
	vec3 stone = mix(vec3(0.001,0.077,0.12),vec3(0.02,0.86,0.68), refraction*refraction);
	stone += vec3(0.04,0.25,0.30) * smoothstep(0.52,0.82,side);
	stone *= 0.72 + 0.28 * height + crown * 0.16;
	stone += vec3(0.3,0.74,0.72) * (edge * 0.34 + smoothstep(0.84, 0.98, refraction));
	stone *= 1.0 - 0.7 * seam;
	float spine = 1.0 - smoothstep(0.245,0.26,abs(y) + abs(fract(UV.x * 0.81) - 0.5) * 1.54);
	float core = 1.0 - smoothstep(0.17,0.19,abs(y) + abs(fract(UV.x * 0.81) - 0.5) * 1.54);
	float setting = max(spine - core, smoothstep(0.94,0.966,side));
	vec3 metal = mix(vec3(0.63,0.34,0.09),vec3(1.0,0.97,0.7), 0.5 + 0.5 * sin(UV.x*4.0 + y*11.0));
	stone = mix(stone, metal, setting * (1.0 - smoothstep(0.72,1.0,taper)));
	// Blend out subpixel facets at the tip and on smaller displays.
	float diffuse = 0.22 + 0.48 * light + 0.18 * height;
	stone = mix(stone, vec3(0.025,0.66,0.61) * diffuse, smoothstep(0.24,0.68,footprint));
	float reflection = smoothstep(0.64,0.69,-strip) * (1.0 - smoothstep(0.7,0.84,-strip));
	stone += vec3(0.64,0.96,0.93) * (0.52 * reflection + sparkle * 0.62 + exp(-abs(strip-0.79)*22.0)*0.39);
	COLOR = vec4(stone, 1.0 - smoothstep(1.0 - fwidth(y),1.0,side));
}
