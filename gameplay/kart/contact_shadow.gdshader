shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Ombre de contact (KartVisuals) : une tache serrée et sombre sous chaque pneu, une autre plus douce sous le châssis. Repère du kart, en mètres.

// Roues avant puis arrière : écart à l'axe, position en long, rayon, demi-largeur.
uniform vec4 front = vec4(0.6, -0.8, 0.3, 0.12);
uniform vec4 rear = vec4(0.6, 0.8, 0.35, 0.15);
// Repli des roues avant et arrière, de 0 à 1 : à plat, elles couvrent un disque.
uniform vec2 folds = vec2(0.0);
// 1 : pas d'ombre portée (ombres basses), celle-ci s'élargit pour garder le kart posé.
uniform float alone = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

float wheel(vec4 axle, float fold) {
	vec2 away = abs(vec2(abs(at.x) - axle.x, at.y - axle.y));
	float gap = length(max(away - vec2(axle.w * 0.85, axle.z * 0.3), 0.0)); // Pneu debout : l'empreinte, un peu débordée.
	float upright = 0.9 * smoothstep(0.13, 0.0, gap) + 0.4 * smoothstep(0.38, 0.0, gap);
	float flat_one = 0.75 * smoothstep(axle.z * 1.25, axle.z * 0.7, length(away));
	return min(mix(upright, flat_one, clamp(fold, 0.0, 1.0)), 0.92);
}

void fragment() {
	vec2 middle = vec2(0.0, (front.y + rear.y) * 0.5);
	vec2 half_size = vec2(min(front.x, rear.x) - 0.1, (rear.y - front.y) * 0.5);
	float body = 0.72 * smoothstep(0.45, 0.0, length(max(abs(at - middle) - half_size, 0.0)));
	float light = (1.0 - body) * (1.0 - wheel(front, folds.x)) * (1.0 - wheel(rear, folds.y));
	if (alone > 0.0) {
		vec2 around = vec2(max(front.x + front.w, rear.x + rear.w), (rear.y - front.y) * 0.5 + rear.z) - 0.25;
		light *= 1.0 - 0.6 * alone * smoothstep(0.85, 0.0, length(max(abs(at - middle) - around, 0.0)));
	}
	ALBEDO = vec3(0.012, 0.012, 0.03);
	ALPHA = 1.0 - light;
}
