shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Cascade : nappe qui tombe, filets et écume. UV : (part de la largeur, mètres parcourus) ; UV2.y : part de la chute, de 0 en haut à 1 en bas.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.1, 0.62, 0.68);
uniform vec3 foam : source_color = vec3(1.0, 0.93, 0.86);
uniform float wide = 12.0;

void fragment() {
	float speed = TIME * 0.9;
	vec2 at = vec2(UV.x * wide, UV.y);
	float strands = texture(grain, vec2(at.x / 4.0, at.y / 26.0 - speed * 0.55)).r;
	float veil = texture(noise, vec2(at.x / 9.0 + 0.3, at.y / 40.0 - speed * 0.4)).r;
	float white = smoothstep(0.35, 0.8, strands * 0.65 + veil * 0.45 + UV2.y * 0.22);
	float edge = min(UV.x, 1.0 - UV.x) * wide;
	ALBEDO = mix(deep, foam, white);
	EMISSION = ALBEDO * 0.22;
	ROUGHNESS = 0.25;
	ALPHA = smoothstep(0.0, 1.4, edge - veil * 1.1) * mix(0.72, 0.97, white);
}
