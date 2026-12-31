shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha, shadows_disabled;
// Kart devenu Fantôme : ses couleurs pâlies, translucides, avec un liseré bleu qui ondule.

uniform sampler2D couleur : source_color, filter_linear_mipmap;
// De 0 (kart normal) à 1.
uniform float power = 1.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.02 * sin(world.y * 7.0 + TIME * 6.0) * power;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.6);
	vec3 paint = texture(couleur, UV).rgb;
	vec3 pale = mix(vec3(dot(paint, vec3(0.3, 0.6, 0.1))), paint, 0.35) * vec3(0.75, 0.9, 1.25);
	ALBEDO = mix(pale, vec3(0.75, 0.9, 1.0) * 1.25, rim);
	ALPHA = mix(1.0, 0.3 + 0.6 * rim + 0.08 * sin(world.y * 9.0 - TIME * 5.0), power);
}
