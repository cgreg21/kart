// Forme de la bulle, commune à sa paroi et à sa lentille : elles doivent se superposer.

// Ampleur du tremblement et éclatement, de 0 à 1.
uniform float jelly = 0.0;
uniform float burst = 0.0;

float swell(vec3 p) {
	return sin(p.y * 4.0 + TIME * 3.7) + sin(p.x * 5.0 - TIME * 2.9 + p.z * 2.0) * 0.7;
}

vec3 wobbled(vec3 p) {
	return p * (1.0 + swell(p) * (0.006 + 0.045 * jelly));
}

// Éclatement : le trou s'ouvre au sommet et court jusqu'au sol. Négatif dans le trou.
float torn(vec3 p) {
	float ragged = 0.12 * sin(p.x * 11.0 + p.y * 7.0) + 0.08 * sin(p.y * 19.0 - p.z * 13.0);
	return 1.15 - 2.4 * burst + ragged * step(0.001, burst) - p.y;
}
