shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Paupières de Pico, posées sur ses yeux peints. « paupieres » : hauteur dans l'œil, présence de l'œil, côté (tools/blender/pico.py).

uniform sampler2D paupieres : hint_default_black, filter_linear;
// Fermeture de l'œil droit et du gauche, de 0 à 1.
uniform vec2 shut = vec2(0.0);

void vertex() {
	VERTEX += NORMAL * 0.003;
}

void fragment() {
	vec3 eye = texture(paupieres, UV).rgb;
	float edge = mix(shut.y, shut.x, step(0.5, eye.b)) * 0.86;
	float lid = eye.g * smoothstep(edge + 0.02, edge - 0.02, eye.r) * step(0.01, edge);
	float lash = smoothstep(edge - 0.16, edge - 0.12, eye.r);
	ALBEDO = mix(vec3(0.86, 0.80, 0.74), vec3(0.02, 0.02, 0.06), lash);
	ROUGHNESS = 0.75;
	ALPHA = lid;
}
