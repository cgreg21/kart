shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// Encre du poulpe, par-dessus le kart et son pilote : des taches luisantes qui dégoulinent, puis s'effacent.

// De 0 à 1.
uniform float power = 1.0;
// Encre, ou givre.
uniform vec3 tint : source_color = vec3(0.235, 0.115, 0.333);

varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX += NORMAL * 0.008;
}

float splat(vec3 p) {
	vec3 q = p * 3.1;
	q.xz += 0.35 * sin(q.y * 1.7 + vec2(0.0, 2.0));
	return sin(q.x + 1.3) * sin(q.y * 0.6 + 0.4) + sin(q.y * 0.7 + q.z) * sin(q.x * 1.6 + q.z * 0.8);
}

void fragment() {
	float ink = splat(local) + local.y * 0.35;
	float edge = mix(1.7, 0.42, power);
	ALBEDO = tint;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	ALPHA = 0.96 * smoothstep(edge, edge + 0.07, ink);
}
