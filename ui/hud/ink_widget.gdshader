shader_type canvas_item;
// Taches d'encre à l'écran (InkWidget) : une éclaboussure fondue d'un seul tenant, bombée et luisante, dont les coulures descendent par à-coups.
// UV : place dans le repère de la tache, dont le rayon vaut 1 ; son numéro voyage dans l'abscisse, par pas de 8.

const int LIMBS = 13;
const int RAYS = 6;
const int DRIPS = 3;

uniform sampler2D noise : repeat_enable, filter_linear;
/// Age (s), étalement, part séchée de 0 à 1, hasard.
uniform vec4 blots[9];
/// Par tache : rayons (bout x, y, rayon au bout, au départ), coulures (x, longueur, largeur, retard), gouttes (x, y, rayon, 0).
uniform vec4 limbs[117];
/// Pixels par rayon de chaque tache.
uniform float scales[9];

varying flat int which;
varying vec2 spot;

void vertex() {
	which = int(floor(UV.x / 8.0));
	spot = vec2(UV.x - float(which) * 8.0 - 4.0, UV.y);
}

float melt(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

/// Trait dont le rayon passe de `r0` à `r1`.
float taper(vec2 p, vec2 a, vec2 b, float r0, float r1) {
	vec2 along = b - a;
	float t = clamp(dot(p - a, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
	return length(p - a - along * t) - mix(r0, r1, t);
}

float blot(vec2 p, int i) {
	vec4 own = blots[i];
	float open = own.y;
	int first = i * LIMBS;
	float rough = texture(noise, p * 0.11 + own.w).r - 0.45;
	float d = length((p - vec2(0.12 * sin(own.w * 40.0), 0.0)) * vec2(1.0 + 0.16 * sin(own.w * 90.0), 1.0)) - 0.74 * open;
	if (d < -0.28 && own.z <= 0.0) {
		return d; // En plein milieu, le reste ne change rien.
	}
	for (int k = 0; k < RAYS; k++) {
		vec4 ray = limbs[first + k];
		vec2 tip = ray.xy * open;
		d = melt(d, taper(p, tip * 0.3, tip, ray.w * open, ray.z * 0.45 * open), 0.22);
		d = melt(d, length(p - tip) - ray.z * open, 0.07);
	}
	for (int k = 0; k < DRIPS && p.y > 0.0; k++) {
		vec4 drip = limbs[first + RAYS + k];
		float age = max(own.x - drip.w, 0.0);
		// Elle retient son souffle, puis file.
		float run = drip.y * (1.0 - exp(-0.55 * (age + 0.28 * sin(age * 3.1 + drip.x * 9.0) * smoothstep(0.0, 0.6, age))));
		vec2 top = vec2(drip.x, 0.25) * open;
		vec2 end = vec2(drip.x * open + 0.03 * sin(p.y * 5.0 + drip.x * 20.0), 0.4 * open + run);
		d = melt(d, taper(p, top, end, drip.z * 1.5, drip.z * 0.6), 0.2);
		d = melt(d, length((p - end) * vec2(1.0, 0.8)) - drip.z * 1.25 * smoothstep(0.0, 0.3, run), 0.09);
	}
	for (int k = RAYS + DRIPS; k < LIMBS; k++) {
		vec4 drop = limbs[first + k];
		d = min(d, length(p - drop.xy * open) - drop.z * smoothstep(0.3, 1.0, open));
	}
	return d + rough * 0.13 + own.z * (0.3 + rough * 1.6); // Elle sèche par les bords, en s'effilochant.
}

void fragment() {
	int i = which;
	float d = blot(spot, i);
	float pixel = 1.0 / scales[i];
	float cover = smoothstep(pixel, -pixel, d);
	if (blots[i].x <= 0.0 || cover <= 0.0) {
		discard;
	}
	// Bombée au bord, plate au milieu ; la pente donne la lumière. Tirée des pixels voisins (dFdx), elle ferait des carrés.
	vec2 slope = vec2(0.0);
	if (d > -0.2) {
		const float STEP = 0.03;
		slope = vec2(blot(spot + vec2(STEP, 0.0), i) - d, blot(spot + vec2(0.0, STEP), i) - d) / STEP;
	}
	float bulge = smoothstep(-0.2, 0.0, d);
	vec3 n = normalize(vec3(slope * bulge * 1.5, 0.75));
	float wave = texture(noise, spot * 0.09 + blots[i].w - vec2(0.0, blots[i].x * 0.012)).r - 0.45;
	n = normalize(n + vec3(wave * 0.5, wave * 0.35, 0.0));
	float sky = smoothstep(0.1, 0.9, -n.y);
	float shine = smoothstep(0.78, 0.96, dot(n, normalize(vec3(-0.5, -0.62, 0.62))));
	float bounce = smoothstep(0.35, 0.95, dot(n, normalize(vec3(0.55, 0.7, 0.25))));
	vec3 color = mix(vec3(0.075, 0.025, 0.14), vec3(0.2, 0.09, 0.36), sky);
	color += vec3(0.3, 0.1, 0.5) * bounce * 0.7;
	color = mix(color, vec3(0.93, 0.88, 1.0), shine * 0.9);
	COLOR = vec4(color, cover * mix(0.97, 0.85, blots[i].z));
}
