// Eau vue du dessus, commune à la mer et aux lacs. Le reflet du ciel et l'éclat du soleil viennent de l'éclairage du moteur :
// il suffit d'une surface lisse et de vraies pentes. Aucune lecture de la profondeur de l'écran (elle coûterait 8 images/s).
#include "res://tracks/waves.gdshaderinc"
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap_anisotropic; // tracks/grain.tres, carte de normales.
uniform float swell = 1.0; // Force de la houle.
varying vec2 calm; // Point du plan au repos, avant que la vague ne le déplace.

// `weight` : 0 au bord d'un bassin ou d'un maillage grossier, 1 au milieu. Voir WaterSheet.
vec3 lifted(vec3 at, float weight, float time) {
	vec2 slope;
	vec2 push;
	float height = swell_at(at.xz, time, slope, push);
	return at + vec3(push.x, height, push.y) * swell * weight;
}

// Pente de la surface : la houle, puis vagues et friselis qui dérivent chacun de leur côté. `crest` : 1 au sommet d'une grosse vague.
vec2 water_slope(vec2 at, float time, float away, out float crest) {
	vec2 slope;
	vec2 push;
	float height = swell_at(at, time, slope, push) * swell;
	float near = smoothstep(330.0, 50.0, away);
	crest = height / 0.6 * near;
	vec2 waves = texture(ripples, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at / 53.0 + time * vec2(-0.021, 0.034)).rg - 0.5;
	vec2 fine = texture(ripples, mat2(vec2(0.5, -0.87), vec2(0.87, 0.5)) * at / 15.0 + time * vec2(0.075, 0.046)).rg - 0.5;
	return slope * swell * near * 1.35 + waves * 0.4 + fine * 0.26;
}

// Couleur propre de l'eau : le fond clair s'éteint avec la profondeur (m), les crêtes laissent passer la lumière.
vec3 water_body(vec3 shallow, vec3 deep, float depth, float crest) {
	vec3 body = mix(shallow, deep, 1.0 - exp(-max(depth, 0.0) * 0.55));
	body *= mix(0.62, 1.12, smoothstep(-0.8, 0.5, crest)); // Creux sombres.
	return mix(body, shallow * 1.15 + 0.03, smoothstep(0.05, 1.05, crest) * 0.62); // Crêtes minces, traversées par le jour.
}

// Moutons : écume déchirée sur les plus hautes crêtes, qui file avec elles et traîne un peu derrière.
float whitecaps(sampler2D noise_map, vec2 at, float time, float crest) {
	vec2 along = vec2(dot(at, vec2(-0.53, 0.85)) / 15.0, dot(at, vec2(0.85, 0.53)) / 5.0 - time * 0.3); // Étirée le long de la crête, emportée par elle.
	float torn = texture(noise_map, along).r;
	float wide = texture(noise_map, at / 71.0 - time * vec2(0.008, 0.013)).r;
	return smoothstep(0.55, 1.05, crest + (torn - 0.5) * 1.6 + (wide - 0.5) * 0.9) * smoothstep(0.42, 0.62, torn) * 0.9;
}
