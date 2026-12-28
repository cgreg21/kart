shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Surface d'un lac ou d'une plongée, visible du dessus comme du dessous. Calée sur le monde.

uniform vec3 water_color : source_color = vec3(0.08, 0.5, 0.68);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise, world.xz / 19.0 + TIME * vec2(0.016, 0.009)).r;
	float b = texture(noise, world.xz / 12.0 - TIME * vec2(0.011, 0.017)).r;
	float glint = smoothstep(1.1, 1.2, a + b);
	ALBEDO = water_color * (0.85 + 0.4 * a) + glint * 0.2;
	ALPHA = 0.6 + 0.12 * glint;
	if (!FRONT_FACING) { // Vue d'en dessous : un plafond clair, strié de lumière.
		float streak = smoothstep(0.98, 1.2, a + b);
		ALBEDO = vec3(0.12, 0.42, 0.42);
		EMISSION = vec3(0.45, 0.95, 0.9) * (0.35 + 0.75 * streak);
		ALPHA = 0.72 + 0.25 * streak;
	}
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
