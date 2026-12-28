shader_type sky;
// Dégradé, soleil et nuages dessinés. Sans TIME : le reflet du ciel n'est calculé qu'une fois.

uniform vec3 top_color : source_color = vec3(0.07, 0.33, 0.83);
uniform vec3 horizon_color : source_color = vec3(0.7, 0.87, 0.97);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_shadow : source_color = vec3(0.66, 0.76, 0.9);
// Vu seulement dans les reflets : sans lui, le dessous des karts brillerait comme le ciel.
uniform vec3 ground_color : source_color = vec3(0.34, 0.38, 0.3);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon_color, top_color, pow(up, 0.55));
	if (LIGHT0_ENABLED) {
		float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		color += vec3(1.0, 0.92, 0.7) * (smoothstep(0.9985, 0.9992, sun) + 0.22 * pow(sun, 90.0));
	}
	// Projection sur un plafond : les nuages s'aplatissent vers l'horizon.
	vec2 uv = EYEDIR.xz / (up + 0.3) * 0.17;
	float puffs = textureLod(noise, uv * 3.7, 0.0).r;
	float shape = mix(textureLod(noise, uv, 0.0).r, puffs, 0.17);
	float light = mix(textureLod(noise, uv + vec2(0.012, -0.02), 0.0).r, puffs, 0.24);
	float cover = smoothstep(0.515, 0.585, shape) * smoothstep(0.02, 0.12, EYEDIR.y);
	color = mix(color, mix(cloud_color, cloud_shadow, smoothstep(0.54, 0.68, light)), cover * 0.95);
	if (AT_CUBEMAP_PASS) {
		color = mix(ground_color, color, smoothstep(-0.06, 0.02, EYEDIR.y));
	}
	COLOR = color;
}
