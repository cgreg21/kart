shader_type spatial;
// Visage-écran d'un pilote robot : yeux et bouche dessinés d'après l'humeur (KartFace). UV de 0 à 1, v vers le bas.

uniform vec3 light : source_color = vec3(0.25, 1.0, 0.97);
// Ouverture de la bouche, coins relevés, sourcils levés, sourcils froncés, paupières baissées ; voir KartFace.
uniform float mouth = 0.5;
uniform float corners = 0.2;
uniform float brows = 0.0;
uniform float frown = 0.0;
uniform float lids = 0.0;
uniform vec2 gaze = vec2(0.0);

const float ASPECT = 1.587;

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

void fragment() {
	// Repère centré, y vers le haut, hauteur de l'écran = 1.
	vec2 p = vec2((UV.x - 0.5) * ASPECT, 0.5 - UV.y);
	vec2 eye = vec2(abs(p.x) - 0.4, p.y - 0.12 - brows * 0.03);
	eye -= vec2(gaze.x * sign(p.x), gaze.y) * 0.16;
	float inner = -eye.x; // Positif vers le nez.
	// Œil souriant : arc ouvert vers le bas.
	vec2 low = eye + vec2(0.0, 0.06);
	float arc = low.y > 0.0 ? abs(length(low) - 0.145) : min(length(low - vec2(0.145, 0.0)), length(low + vec2(0.145, 0.0)));
	arc -= 0.045;
	// Œil ouvert : ovale que paupière et sourcil froncé rognent.
	float open = max(1.0 - lids, 0.12);
	float oval = (length(eye / vec2(0.105, 0.155 * open)) - 1.0) * 0.1 * open;
	oval = max(oval, (eye.y - 0.1 + max(frown, 0.0) * (0.05 + inner * 0.75) + min(frown, 0.0) * inner * 0.5) * 0.8);
	// Œil sonné : croix.
	float cross_eye = min(segment(eye, vec2(-0.09), vec2(0.09)), segment(eye, vec2(-0.09, 0.09), vec2(0.09, -0.09))) - 0.032;
	float joy = smoothstep(-0.1, 0.18, corners) * (1.0 - smoothstep(0.2, 0.6, frown)) * (1.0 - smoothstep(0.5, 0.9, lids) * step(corners, 0.15));
	float shape = mix(oval, arc, joy);
	shape = mix(shape, cross_eye, smoothstep(0.9, 1.1, -frown));
	// Bouche : trait courbe qui s'ouvre vers le bas.
	vec2 m = p - vec2(gaze.x * 0.05, -0.2);
	float bend = clamp(corners, -1.0, 1.0);
	float wide = 0.13 + 0.05 * max(bend, 0.0);
	float line = bend * 0.32 * m.x * m.x / wide - 0.012 * bend;
	float deep = max(mouth, 0.0) * 0.15 * sqrt(max(1.0 - m.x * m.x / (wide * wide), 0.0));
	float lips = max(m.y - line - 0.016, line - deep - 0.016 - m.y);
	lips = max(lips, abs(m.x) - wide);
	shape = min(shape, lips);
	// Deux petits voyants sur les joues.
	vec2 cheek = vec2(abs(abs(p.x) - 0.6) - 0.028, abs(p.y + 0.09) - 0.017);
	shape = min(shape, max(cheek.x - 0.02, cheek.y));
	float soft = fwidth(p.y) + 0.004;
	float lit = 1.0 - smoothstep(-soft, soft, shape);
	float halo = exp(-max(shape, 0.0) * 22.0) * 0.16;
	ALBEDO = vec3(0.0016, 0.0018, 0.0028);
	ROUGHNESS = 0.12;
	EMISSION = light * (lit * 1.35 + halo) * (0.94 + 0.06 * step(0.5, fract(UV.y * 48.0)));
}
