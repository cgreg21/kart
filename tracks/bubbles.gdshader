shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Chapelets de bulles qui montent du fond jusqu'à la surface. Un exemplaire par bulle : X, sa taille (m) ; Y, la hauteur d'eau (m).
// Aucune particule à calculer : la place de chaque bulle se déduit de l'heure.

varying float force;
varying float turn;

float chance(vec3 at, float salt) {
	return fract(sin(dot(at, vec3(12.99, 37.72, 78.23)) + salt) * 4375.85);
}

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float high = length(MODEL_MATRIX[1].xyz);
	float luck = chance(foot, 0.0);
	// Les grosses montent plus vite. Un chapelet souffle par bouffées, puis se tait.
	float life = high / (0.8 + size * 5.0);
	float age = TIME / life + luck;
	float up = fract(age);
	float puff = step(0.3, chance(vec3(floor(age), luck, foot.x), 2.0));
	float grown = size * mix(0.55, 1.25, up) * smoothstep(0.0, 0.04, up) * smoothstep(1.0, 0.985, up) * puff; // L'eau pèse moins en haut : elles gonflent.
	float wave = TIME * (2.2 + luck) + luck * 40.0;
	vec3 at = foot + vec3(sin(wave) * 0.16 + sin(up * 5.0 + luck * 9.0) * 0.35, up * high, cos(wave * 0.9) * 0.16 + cos(up * 4.0 + luck * 5.0) * 0.3);
	float wobble = 1.0 + 0.16 * sin(wave * 3.0); // Elles s'aplatissent en montant.
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 above = INV_VIEW_MATRIX[1].xyz;
	at += (right * VERTEX.x * wobble + above * VERTEX.y / wobble) * grown;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	float away = distance(at, CAMERA_POSITION_WORLD);
	force = smoothstep(0.8, 2.5, away) * smoothstep(60.0, 40.0, away) * step(CAMERA_POSITION_WORLD.y, foot.y + high + 0.2); // Vues d'en dessous seulement.
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float shell = smoothstep(0.55, 0.93, r) * smoothstep(1.0, 0.94, r);
	float shine = smoothstep(0.3, 0.08, length(p - vec2(-0.36, -0.42))); // Reflet du soleil, et son renvoi en face.
	float back = smoothstep(0.42, 0.95, r) * smoothstep(1.0, 0.94, r) * smoothstep(0.2, 0.9, dot(normalize(p), vec2(0.6, 0.8)));
	ALBEDO = mix(vec3(0.62, 0.88, 1.0), vec3(1.0), max(shine, back * 0.7));
	ALPHA = clamp(0.1 * step(r, 0.97) + 0.55 * shell + shine + 0.35 * back, 0.0, 1.0) * force;
}
