shader_type spatial;
// Prairie ou sable : deux échelles de taches, calées sur le monde pour que les surfaces se raccordent.

uniform vec3 base_color : source_color = vec3(0.32, 0.5, 0.22);
uniform vec3 patch_color : source_color = vec3(0.45, 0.55, 0.22);
uniform float wet_below = -100.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wide = texture(noise, world.xz / 170.0).r;
	float fine = texture(noise, world.xz / 23.0).r;
	vec3 color = mix(base_color, patch_color, smoothstep(0.42, 0.62, wide) * 0.6);
	color *= 0.9 + 0.2 * smoothstep(0.44, 0.56, fine);
	color *= mix(0.72, 1.0, smoothstep(wet_below, wet_below + 0.5, world.y));
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
