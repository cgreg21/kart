shader_type canvas_item;
// Flou de mouvement de la caméra : filé radial avec la vitesse, horizontal dans les virages.
// Le centre bas, où se trouve le kart suivi, reste net.
// Sous l'eau, dans la même passe : l'image ondule, bleuit et s'irise vers les bords ; des gouttes coulent sur l'objectif en ressortant.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;
uniform float turn = 0.0;
// Point de fuite, en part de l'écran.
uniform vec2 focus = vec2(0.5, 0.42);

// 0 à l'air libre, 1 immergé ; jusqu'à 2 quand la caméra crève la surface.
uniform float water = 0.0;
uniform float drops = 0.0;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap; // tracks/grain.tres, carte de normales.
uniform vec3 water_tint : source_color = vec3(0.8, 0.93, 1.0);

// Rendu arcade : couleurs franches, ombres bleutées jamais noires, hautes lumières chaudes, contours raffermis. 0 : image brute.
uniform float look = 0.0;
uniform float detail = 1.0; // Écart (pixels d'écran) entre deux pixels de la 3D, souvent dessinée plus petite puis agrandie.
// Soleil : place à l'écran, force (0 : hors du champ) et couleur. Il n'éblouit que si rien ne le cache.
uniform vec2 sun_at = vec2(0.5);
uniform float sun_force = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0, 0.94, 0.82);

const int TAPS = 7;
const vec3 EYE = vec3(0.2126, 0.7152, 0.0722);

// Raffermit les contours sans liseré : le résultat reste entre le plus clair et le plus sombre des voisins.
vec3 crisp(vec2 at, vec3 here, vec2 pixel) {
	vec3 a = textureLod(screen, at + vec2(pixel.x, 0.0), 0.0).rgb;
	vec3 b = textureLod(screen, at - vec2(pixel.x, 0.0), 0.0).rgb;
	vec3 c = textureLod(screen, at + vec2(0.0, pixel.y), 0.0).rgb;
	vec3 d = textureLod(screen, at - vec2(0.0, pixel.y), 0.0).rgb;
	vec3 low = min(here, min(min(a, b), min(c, d)));
	vec3 high = max(here, max(max(a, b), max(c, d)));
	return clamp(here + (here * 4.0 - a - b - c - d) * 0.42, low, high);
}

vec3 graded(vec3 c) {
	float light = dot(c, EYE);
	float most = max(c.r, max(c.g, c.b));
	float vivid = most - min(c.r, min(c.g, c.b));
	c = mix(vec3(light), c, 1.0 + 0.6 * (1.0 - vivid) * smoothstep(0.02, 0.2, vivid)); // Les teintes ternes montent, les vives ne bavent pas, les gris restent gris.
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.5); // Contraste doux.
	float dark = 1.0 - smoothstep(0.0, 0.45, light);
	float bright = smoothstep(0.55, 1.0, light);
	c += vec3(0.012, 0.024, 0.05) * dark; // Ombres éclairées par le ciel.
	c *= mix(vec3(1.08), vec3(1.05, 1.04, 1.015), bright);
	float leaf = clamp((c.g - max(c.r, c.b)) * 4.0, 0.0, 1.0);
	c += vec3(-0.015, 0.02, -0.03) * leaf; // Verts pleins.
	float sky = clamp((c.b - max(c.r, c.g * 0.92)) * 3.5, 0.0, 1.0) * smoothstep(0.35, 0.7, light);
	c -= vec3(0.13, 0.05, -0.02) * sky; // Ciel et mer profonds : le bleu clair tournait au blanc.
	vec3 over = max(c - 0.92, 0.0); // Épaule : les blancs s'arrondissent au lieu de s'écraser.
	return min(c, vec3(0.92)) + over / (1.0 + over * 6.0);
}

// Part visible du soleil : la même pour toute l'image, donc lue une fois par sommet et non par pixel.
varying flat float sun_seen;

void vertex() {
	sun_seen = 0.0;
	if (look > 0.0 && sun_force > 0.0) {
		vec2 size = vec2(textureSize(screen, 0));
		for (int i = 0; i < 5; i++) {
			float a = float(i) * 1.2566;
			vec2 at = sun_at + vec2(cos(a), sin(a) * size.x / size.y) * 0.007;
			sun_seen += smoothstep(0.8, 0.97, dot(textureLod(screen, clamp(at, 0.001, 0.999), 0.0).rgb, EYE)) * 0.2;
		}
	}
}

// Voile de lumière autour du soleil, avec de larges rayons à peine visibles.
vec3 dazzle(vec2 uv, float ratio) {
	vec2 from = (uv - sun_at) * vec2(1.0, 1.0 / ratio);
	float away = length(from);
	float angle = atan(from.y, from.x);
	float ray = 0.8 + 0.2 * sin(angle * 9.0 + TIME * 0.15) * sin(angle * 5.0 - TIME * 0.1);
	return sun_color * (0.34 * exp(-away * 7.0) + 0.13 * exp(-away * 2.2) * ray) * sun_seen * sun_force;
}

// Décalage de l'image vue à travers l'eau : deux houles lentes et un frisson.
vec2 refraction(vec2 uv, float time) {
	vec2 bend = vec2(sin(uv.y * 11.0 + time * 1.9) + 0.6 * sin(uv.y * 23.0 - time * 2.7 + uv.x * 7.0),
			cos(uv.x * 9.0 - time * 1.6) + 0.6 * cos(uv.x * 19.0 + time * 2.4 + uv.y * 8.0));
	return bend * vec2(0.0036, 0.0052) + (texture(ripples, uv * vec2(0.17, 0.1) + time * vec2(0.012, -0.02)).rg - 0.5) * 0.012;
}

void fragment() {
	vec2 away = SCREEN_UV - focus;
	vec2 kart = (SCREEN_UV - vec2(0.5, 0.68)) * vec2(1.7, 1.35);
	vec2 at = SCREEN_UV;
	if (water > 0.001) { // Moitié moins autour du kart : on doit pouvoir viser. Un peu resserré pour ne jamais lire hors de l'image.
		at = mix(at, (at - 0.5) * 0.975 + 0.5, min(water, 1.0)) + refraction(SCREEN_UV, TIME) * water * mix(0.45, 1.0, smoothstep(0.08, 0.45, length(kart)));
	}
	if (drops > 0.001) {
		vec2 cell = SCREEN_UV * vec2(9.0, 4.5) + vec2(0.0, -TIME * 0.55);
		vec2 seed = fract(sin(vec2(dot(floor(cell), vec2(12.99, 78.23)), dot(floor(cell), vec2(39.35, 11.14)))) * 4375.85);
		vec2 from = (fract(cell) - 0.3 - 0.4 * seed) * vec2(1.5, 1.0);
		float bead = smoothstep(0.24, 0.05, length(from)) * step(0.45, seed.x) * drops;
		at -= from * bead * 0.13; // Chaque goutte fait loupe.
	}
	float edge = smoothstep(0.16, 0.62, length(away)) * smoothstep(0.24, 0.5, length(kart));
	vec3 total = textureLod(screen, at, 0.0).rgb;
	if (edge > 0.02 && strength + abs(turn) > 0.002) { // Un tiers de l'image reste net : inutile d'y lire sept fois l'écran.
		vec2 smear = (away * strength + vec2(turn, 0.0)) * edge;
		// Décalage pseudo-aléatoire : remplace les fantômes répétés par un grain fin.
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
		for (int i = 1; i < TAPS; i++) {
			float t = (float(i) + jitter) / float(TAPS) - 0.5;
			total += textureLod(screen, at - smear * t, 0.0).rgb;
		}
		total /= float(TAPS);
	} else if (look > 0.0) {
		total = mix(total, crisp(at, total, SCREEN_PIXEL_SIZE * detail), look);
	}
	if (water > 0.001) {
		float sink = min(water, 1.0);
		vec2 fringe = away * 0.007 * sink; // Le rouge et le bleu se séparent vers les bords.
		total.r = mix(total.r, textureLod(screen, at + fringe, 0.0).r, 0.6);
		total.b = mix(total.b, textureLod(screen, at - fringe, 0.0).b, 0.6);
		float rim = smoothstep(0.35, 0.85, length(SCREEN_UV - 0.5));
		total = mix(total, total * water_tint + vec3(0.0, 0.012, 0.035), sink) * (1.0 - 0.3 * rim * sink);
	}
	if (look > 0.0) {
		vec3 fine = clamp(total, 0.0, 1.0);
		if (sun_force * sun_seen > 0.0) {
			vec3 glare = dazzle(SCREEN_UV, SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x);
			fine = 1.0 - (1.0 - fine) * (1.0 - glare);
		}
		total = mix(total, graded(fine), look);
	}
	COLOR = vec4(total, 1.0);
}
