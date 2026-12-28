shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Surface d'un lac ou d'une plongée, visible du dessus comme du dessous. Calée sur le monde.

uniform vec3 water_color : source_color = vec3(0.08, 0.5, 0.68);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Distance, le long du regard, entre la surface et ce qui se trouve derrière.
float depth_behind(vec2 screen, mat4 inverse_projection, vec3 surface) {
	vec3 ndc = vec3(screen * 2.0 - 1.0, texture(depth_map, screen).r);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = ndc.z * 2.0 - 1.0;
#endif
	vec4 behind = inverse_projection * vec4(ndc, 1.0);
	return distance(behind.xyz / behind.w, surface);
}

void fragment() {
	float a = texture(noise, world.xz / 19.0 + TIME * vec2(0.016, 0.009)).r;
	float b = texture(noise, world.xz / 12.0 - TIME * vec2(0.011, 0.017)).r;
	float glint = smoothstep(1.1, 1.2, a + b);
	ALBEDO = water_color * (0.85 + 0.4 * a) + glint * 0.2;
	ALPHA = 0.6 + 0.12 * glint;
	if (FRONT_FACING) { // Écume contre les berges, la route et les karts : un liseré, puis une vaguelette qui s'en éloigne.
		float shore = depth_behind(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX);
		float ragged = (texture(noise, world.xz / 5.0 + TIME * vec2(0.03, -0.02)).r - 0.5) * 1.1;
		float foam = 1.0 - smoothstep(0.12, 0.3, shore + ragged);
		float ripple = fract(TIME * 0.35 + a * 1.5);
		foam = max(foam, (1.0 - smoothstep(0.04, 0.13, abs(shore + ragged - 0.3 - ripple * 1.1))) * (1.0 - ripple) * 0.6);
		ALBEDO = mix(ALBEDO, vec3(0.97, 1.0, 1.0), foam);
		ALPHA = mix(ALPHA, 0.9, foam);
	}
	if (!FRONT_FACING) { // Vue d'en dessous : un plafond clair, strié de lumière.
		float streak = smoothstep(0.98, 1.2, a + b);
		ALBEDO = vec3(0.12, 0.42, 0.42);
		EMISSION = vec3(0.45, 0.95, 0.9) * (0.35 + 0.75 * streak);
		ALPHA = 0.72 + 0.25 * streak;
	}
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
