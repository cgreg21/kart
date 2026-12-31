shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Appel d'air. Rubans : UV.x de -1 à 1 en travers, UV.y de 0 (devant) à 1 (derrière), UV2 = décalage du ruban et charge à laquelle il paraît.
// Anneau du boost : UV2.x négatif. Le mesh n'a pas de largeur : chaque filet s'élargit ici selon NORMAL.

uniform float strength = 0.0;
uniform float phase = 0.0;
// Passage de l'anneau d'avant en arrière, de 0 à 1.
uniform float ring = 1.0;
uniform vec3 tint : source_color = vec3(0.75, 0.93, 1.0);

const float TRAIL = 0.75;

void vertex() {
	float half_width = 0.06 + 0.07 * fract(UV2.x * 13.7);
	if (UV2.x < 0.0) {
		half_width = 0.17;
		VERTEX.xy = (VERTEX.xy - vec2(0.0, 0.75)) * mix(0.55, 1.3, ring) + vec2(0.0, 0.75);
		VERTEX.z += mix(-3.0, 1.6, ring);
	}
	VERTEX += NORMAL * half_width * UV.x;
}

void fragment() {
	float across = abs(UV.x);
	if (UV2.x < 0.0) {
		ALBEDO = mix(vec3(1.0), tint, across);
		ALPHA = smoothstep(1.0, 0.45, across) * 0.95 * (1.0 - ring * ring) * smoothstep(0.0, 0.1, ring);
	} else {
		// Chaque filet file vers l'arrière : tête ronde, queue effilée.
		float back = fract(phase * (0.8 + 0.5 * UV2.x) + UV2.x * 7.31) * (1.0 + TRAIL) - UV.y;
		float along = clamp(back / TRAIL, 0.0, 1.0);
		float width = sqrt(smoothstep(0.0, 0.12, along)) * (1.0 - along);
		float body = step(0.0, back) * smoothstep(width, width * 0.55 - 0.01, across);
		float shown = smoothstep(UV2.y - 0.05, UV2.y + 0.12, strength);
		ALBEDO = mix(vec3(1.0), tint, smoothstep(0.1, 0.8, along + across * 0.4));
		ALPHA = body * shown * mix(0.5, 0.9, clamp(strength, 0.0, 1.0)) * smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.8, UV.y);
	}
}
