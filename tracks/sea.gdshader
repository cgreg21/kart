shader_type spatial;
// Mer : reflets qui dérivent. UV2.x : 0 au rivage, 1 au large (toujours 1 hors du lagon).

uniform vec3 deep_color : source_color = vec3(0.04, 0.4, 0.62);
uniform vec3 shallow_color : source_color = vec3(0.2, 0.78, 0.78);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise, world.xz / 60.0 + TIME * vec2(0.012, 0.007)).r;
	float b = texture(noise, world.xz / 37.0 - TIME * vec2(0.009, 0.013)).r;
	float waves = a + b;
	vec3 color = mix(shallow_color, deep_color, smoothstep(0.0, 1.0, UV2.x));
	color = mix(color, color * 1.35 + 0.05, smoothstep(1.06, 1.12, waves));
	// Écume : un liseré au rivage et une vague qui arrive.
	float swell = 0.10 + 0.035 * sin(TIME * 0.9 + b * 9.0);
	float foam = 1.0 - smoothstep(0.03, 0.045, abs(UV2.x - swell) + 0.05 * a);
	foam = max(foam, 1.0 - smoothstep(0.045, 0.06, UV2.x + 0.04 * a));
	ALBEDO = mix(color, vec3(0.96, 0.99, 1.0), foam * 0.9);
	ROUGHNESS = 0.3;
	SPECULAR = 0.4;
}
