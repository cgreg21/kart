// Filets de lumière au fond de l'eau, sous le niveau de Landmarks.WATER. Le monde sert de repère : ils passent d'une surface à l'autre.
// Relevé au-dessus de tout pour un circuit entièrement sous-marin (TrackLook.water_level).
uniform float water_level = -1.3;

// Éclairement calculé par tools/make_caustics.py, rangé en racine carrée ; réglage global du projet, commun à tous les matériaux.
global uniform sampler2D caustic_map : repeat_enable, filter_linear_mipmap_anisotropic;

vec3 caustic_light(vec2 at) {
	vec3 root = texture(caustic_map, at).rgb;
	return root * root * 9.0;
}

// Lumière ajoutée (à multiplier par la couleur de la surface). `up` : 1 pour un sol, 0 pour un mur. Deux réseaux qui se croisent et se
// tordent : les mailles s'ouvrent et se referment au lieu de glisser d'un bloc.
vec3 caustics(vec3 at, float up, float time) {
	vec2 plane = at.xz + at.y * vec2(0.55, 0.7); // Les rayons viennent de biais : sur un mur, les filets montent.
	float below = max(water_level - at.y, 0.0);
	bool ocean = water_level > 100.0;
	float size = ocean ? 30.0 : 9.5; // Fond de l'océan : grandes mailles douces.
	vec2 warp = vec2(sin(plane.y * 0.42 + time * 0.9) + 0.5 * sin(plane.x * 0.77 - time * 1.3), cos(plane.x * 0.38 - time * 0.8) + 0.5 * cos(plane.y * 0.83 + time * 1.1));
	vec2 one = (plane + warp * 0.42) / size + time * vec2(0.031, 0.019);
	vec2 two = mat2(vec2(0.78, 0.62), vec2(-0.62, 0.78)) * (plane - warp * 0.34) / (size * 1.33) - time * vec2(0.024, 0.033);
	vec3 a = caustic_light(one);
	vec3 b = caustic_light(two);
	vec3 net = mix(min(a, b), sqrt(a * b), 0.6);
	net = max(net - 0.42, 0.0);
	// Une vague qui passe concentre la lumière ici, l'éteint là.
	float breath = 0.75 + 0.45 * sin(plane.x * 0.11 + time * 0.7) * sin(plane.y * 0.09 - time * 0.55);
	float deep = ocean ? 0.42 : smoothstep(0.0, 0.7, below) * mix(1.0, 0.55, smoothstep(5.0, 16.0, below));
	return vec3(0.72, 0.97, 1.0) * net * breath * deep * mix(0.6, 1.0, clamp(up, 0.0, 1.0));
}

// Part de lumière du jour qui reste entre les filets : le fond s'assombrit pour qu'ils ressortent.
float dimmed(vec3 at) {
	return water_level > 100.0 ? 1.0 : mix(1.0, 0.55, smoothstep(0.0, 3.0, water_level - at.y));
}

// Écume (0 à 1) là où une surface sort de l'eau : un liseré qui va et vient, puis une vaguelette qui se retire dessous.
// Peinte sur les berges et non sur l'eau : comparer les profondeurs obligerait à recopier tout l'écran (8 images/s perdues).
float foam(sampler2D noise_map, vec3 at, float time) {
	float height = at.y - water_level;
	if (abs(height) > 0.6) return 0.0;
	float drift = texture(noise_map, at.xz / 19.0 + time * vec2(0.016, 0.009)).r;
	height += (texture(noise_map, at.xz / 5.0 + time * vec2(0.03, -0.02)).r - 0.5) * 0.3 - 0.05 * sin(time * 1.1 + drift * 9.0);
	float edge = 1.0 - smoothstep(0.05, 0.11, abs(height - 0.03));
	float ripple = fract(time * 0.3 + drift * 1.5);
	return max(edge, (1.0 - smoothstep(0.015, 0.05, abs(height + 0.06 + ripple * 0.3))) * (1.0 - ripple));
}
