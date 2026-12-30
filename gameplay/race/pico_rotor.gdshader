shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Hélice de Pico lancée à pleine vitesse : trois pales floues qui tournent dans l'anneau.

uniform float way = 1.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	float turn = fract((atan(at.y, at.x) / TAU + TIME * 2.3 * way) * 3.0);
	float blade = smoothstep(0.0, 0.5, turn) * smoothstep(1.0, 0.85, turn);
	ALBEDO = mix(vec3(0.75, 0.88, 0.92), vec3(1.0, 0.62, 0.2), smoothstep(0.78, 0.84, r));
	ALPHA = (0.16 + 0.5 * blade) * smoothstep(1.0, 0.94, r) * smoothstep(0.2, 0.3, r);
}
