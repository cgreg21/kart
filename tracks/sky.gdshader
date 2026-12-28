shader_type sky;
// Dégradé, soleil et nuages dessinés. Sans TIME : le reflet du ciel n'est calculé qu'une fois.

uniform vec3 top_color : source_color = vec3(0.13, 0.42, 0.86);
uniform vec3 horizon_color : source_color = vec3(0.74, 0.88, 0.97);
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shadow : source_color = vec3(0.74, 0.82, 0.93);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon_color, top_color, pow(up, 0.55));
	if (LIGHT0_ENABLED) {
		float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		color += vec3(1.0, 0.92, 0.7) * (smoothstep(0.9985, 0.9992, sun) + 0.22 * pow(sun, 90.0));
	}
	// Projection sur un plafond : les nuages s'aplatissent vers l'horizon.
	vec2 uv = EYEDIR.xz / (up + 0.22) * 0.32;
	float shape = textureLod(noise, uv, 0.0).r;
	float light = textureLod(noise, uv + vec2(0.018, -0.03), 0.0).r;
	float cover = smoothstep(0.56, 0.63, shape) * smoothstep(0.02, 0.14, EYEDIR.y);
	color = mix(color, mix(cloud_color, cloud_shadow, smoothstep(-0.03, 0.09, light - 0.56)), cover * 0.92);
	COLOR = color;
}
