shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Lave ou acide : croûte sombre fendue par des veines lumineuses qui dérivent. Calée sur le monde.

uniform vec3 crust_color : source_color = vec3(0.13, 0.03, 0.02);
uniform vec3 deep_color : source_color = vec3(1.0, 0.2, 0.01);
uniform vec3 hot_color : source_color = vec3(1.0, 0.75, 0.2);
// Part de croûte : 0 pour un liquide pur.
uniform float crust = 1.0;
uniform float energy = 1.5;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	vec2 bend = vec2(texture(noise, at / 90.0 + TIME * 0.004).r, texture(noise, at.yx / 80.0 - TIME * 0.005).r) - 0.5;
	float a = texture(noise, at / 46.0 + bend * 0.7 + TIME * vec2(0.006, 0.003)).r;
	float b = texture(noise, at / 21.0 - bend * 0.5 - TIME * vec2(0.004, 0.007)).r;
	float vein = 1.0 - smoothstep(0.0, 0.09, abs(a - 0.5) * (0.6 + b));
	float heat = clamp(vein + smoothstep(0.52, 0.66, b) * 0.6, 0.0, 1.0);
	float plate = (1.0 - heat) * crust;
	vec3 light = mix(deep_color, hot_color, heat * heat);
	ALBEDO = mix(vec3(0.05), crust_color, plate);
	EMISSION = light * energy * (1.0 - 0.88 * plate);
	ROUGHNESS = mix(0.35, 0.9, plate);
}
