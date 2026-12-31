// Ombres du décor immobile, calculées d'avance (tools/bake_shadows.gd) et lues dans une texture : le circuit vu depuis le soleil,
// où chaque point porte la profondeur (m) de la première surface éclairée. Réglages globaux posés par SunShade ; éteint ailleurs.
global uniform sampler2D sun_map : filter_nearest, repeat_disable;
// Du monde vers la texture : colonne et ligne (texels), profondeur (m).
global uniform mat4 sun_space;
// Taille de la texture (texels), étendue des profondeurs (m), 1 si le circuit a ses ombres.
global uniform vec4 sun_map_size;
// Lampes de deux salles, quatre au plus dans chacune : une par colonne, place (m) et portée (m) ; portée nulle, pas de lampe.
global uniform mat4 sun_lamps_first;
global uniform mat4 sun_lamps_next;
// Boules (m) qui contiennent tout ce qu'elles éclairent, deux salles au plus : ailleurs, rien à calculer.
global uniform vec4 sun_room_first;
global uniform vec4 sun_room_next;
// Leur couleur commune (énergie comprise) et leur atténuation.
global uniform vec4 sun_lamp_color;

// Marge de profondeur (m) et recul le long de la normale (m) : sans eux, une surface se ferait de l'ombre.
// La marge grandit au loin, où s'affichent les versions simplifiées des modèles, un peu en retrait de celles du calcul.
const float SUN_BIAS = 0.14;
const float SUN_BIAS_FAR = 0.75;
const float SUN_OFFSET = 0.1;
// Texels par mètre : 1 / SunShade.TEXEL.
const float SUN_TEXELS = 7.142857;
// Largeur minimale du fondu (texels).
const float SUN_SOFT = 2.6;

// Un point de lecture : quatre texels, fondus selon sa place entre eux. `slope` : pente de la surface (m par texel).
float sun_reached(vec2 at, vec2 from, vec2 slope, float depth) {
	vec2 corner = floor(at - 0.5) + 1.0;
	vec2 part = at + 0.5 - corner;
	vec4 first = textureGather(sun_map, corner / sun_map_size.xy) * sun_map_size.z;
	float here = depth + dot(corner - from, slope);
	vec4 lit = step(here + 0.5 * vec4(slope.y - slope.x, slope.x + slope.y, slope.x - slope.y, -slope.x - slope.y), first);
	return mix(mix(lit.w, lit.z, part.x), mix(lit.x, lit.y, part.x), part.y);
}

// Part du soleil reçue par un point, de 0 à 1. `normal` : celle de la surface, dans le monde ; nulle pour un feuillage ou un kart.
// SUN_FINE (ombres élevées) : quatre points au lieu de deux. `across`, `down` : ce que couvre un pixel sur la texture (texels) ; `away` : distance à l'œil (m).
float sunlight_at(vec3 place, vec3 normal, vec2 across, vec2 down, float away) {
	if (sun_map_size.w < 0.5) return 1.0;
	vec3 at = (sun_space * vec4(place + normal * SUN_OFFSET, 1.0)).xyz;
	if (any(lessThan(at.xy, vec2(16.0))) || any(greaterThan(at.xy, sun_map_size.xy - 16.0)) || at.z < 0.0) return 1.0;
	// Pente de la surface vue du soleil (m par texel) : chaque point voisin est comparé à sa propre profondeur.
	vec2 slope = vec2(0.0);
	float facing = 1.0;
	if (dot(normal, normal) > 0.5) {
		vec3 n = mat3(sun_space) * normal;
		facing = smoothstep(0.0, 0.1, -n.z);
		if (facing <= 0.0) return 0.0; // Dos au soleil.
		slope = clamp(-n.xy / (SUN_TEXELS * min(n.z, -0.05)), vec2(-5.0), vec2(5.0)) / SUN_TEXELS;
	}
	float depth = at.z - SUN_BIAS - SUN_BIAS_FAR * smoothstep(35.0, 70.0, away);
	// Points répartis sur l'empreinte du pixel : bord doux de près, lissé par la perspective au loin.
	across *= clamp(SUN_SOFT / max(length(across), 0.001), 1.0, 1000.0) * min(1.0, 20.0 / max(length(across), 0.001));
	down *= clamp(SUN_SOFT / max(length(down), 0.001), 1.0, 1000.0) * min(1.0, 20.0 / max(length(down), 0.001));
#ifdef SUN_FINE
	float sum = sun_reached(at.xy - 0.375 * across + 0.125 * down, at.xy, slope, depth);
	sum += sun_reached(at.xy - 0.125 * across - 0.375 * down, at.xy, slope, depth);
	sum += sun_reached(at.xy + 0.125 * across + 0.375 * down, at.xy, slope, depth);
	sum += sun_reached(at.xy + 0.375 * across - 0.125 * down, at.xy, slope, depth);
	return sum * 0.25 * facing;
#else
	vec2 wide = dot(down, down) > dot(across, across) ? 0.27 * down + 0.12 * across : 0.27 * across + 0.12 * down;
	return 0.5 * facing * (sun_reached(at.xy - wide, at.xy, slope, depth) + sun_reached(at.xy + wide, at.xy, slope, depth));
#endif
}

float sunlight(vec3 place, vec3 normal, float away) {
	vec2 on_map = (sun_space * vec4(place, 1.0)).xy;
	return sunlight_at(place, normal, dFdx(on_map), dFdy(on_map), away);
}

// Une seule lecture, là où se trouve le point : pour ce qui bouge, absent de la texture, et les modèles du lointain (`margin` en m).
float sunlight_point(vec3 place, float margin) {
	if (sun_map_size.w < 0.5) return 1.0;
	vec3 at = (sun_space * vec4(place, 1.0)).xyz;
	return any(lessThan(at.xy, vec2(2.0))) || any(greaterThan(at.xy, sun_map_size.xy - 2.0)) ? 1.0 : sun_reached(at.xy, at.xy, vec2(0.0), at.z - margin);
}

// Ne retire que la lumière du soleil, pas celle du ciel : le moteur n'offre que l'ombre de contact pour l'atteindre. `now` : AO et AO_LIGHT_AFFECT
// voulus par la matière ; rend ceux qui donnent en plus l'ombre du soleil.
vec2 sun_shaded(vec2 now, float sun) {
	float direct = mix(1.0, now.x, now.y) * sun;
	float sky = min(now.x, 1.0 - 0.05 * (1.0 - sun));
	return sky > 0.9999 ? now : vec2(sky, (1.0 - direct) / (1.0 - sky));
}

// L'ombre éteint aussi les lampes : lumière à rendre sous un toit. Elle varie doucement : calculée aux sommets, à appeler dans vertex().
varying float sun_lamp;

float lamps_at(vec3 place, vec3 normal) {
	bool here = distance(place, sun_room_first.xyz) < sun_room_first.w;
	if (!here && distance(place, sun_room_next.xyz) >= sun_room_next.w) return 0.0;
	mat4 row = here ? sun_lamps_first : sun_lamps_next;
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 to = row[i].xyz - place;
		float d = max(length(to), 0.1);
		if (d < row[i].w) {
			float fade = 1.0 - pow(d / row[i].w, 4.0);
			sum += fade * fade * pow(d, -sun_lamp_color.w) * max(dot(normal, to / d), 0.0);
		}
	}
	return sum;
}

// À multiplier par la couleur de la surface.
vec3 lamplight(float sun) {
	return sun_lamp_color.rgb * (sun_lamp * (1.0 - sun));
}
