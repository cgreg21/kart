shader_type spatial;
render_mode shadows_disabled;
// Mer de nuages vue d'en haut : deux bruits qui glissent, creux colorés, crêtes éclairées.

uniform vec3 light_color : source_color = vec3(1.0, 0.86, 0.86);
uniform vec3 shade_color : source_color = vec3(0.72, 0.55, 0.78);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz / 420.0;
	float big = texture(noise, at + TIME * vec2(0.002, 0.001)).r;
	float small = texture(noise, at * 3.3 - TIME * vec2(0.003, 0.002)).r;
	float puff = big * 0.65 + small * 0.35;
	float lit = texture(noise, at + vec2(0.02, 0.03) + TIME * vec2(0.002, 0.001)).r * 0.65 + small * 0.35;
	vec3 color = mix(shade_color, light_color, smoothstep(0.36, 0.6, puff + (puff - lit) * 1.6));
	ALBEDO = color * 0.45;
	EMISSION = color * 0.55;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
