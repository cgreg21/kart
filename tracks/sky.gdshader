shader_type sky;
// Dégradé, astre et nuages dessinés. Sans TIME : le reflet du ciel n'est calculé qu'une fois.

uniform vec3 top_color : source_color = vec3(0.07, 0.33, 0.83);
uniform vec3 horizon_color : source_color = vec3(0.7, 0.87, 0.97);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_shadow : source_color = vec3(0.66, 0.76, 0.9);
// Vu seulement dans les reflets : sans lui, le dessous des karts brillerait comme le ciel.
uniform vec3 ground_color : source_color = vec3(0.34, 0.38, 0.3);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Bas : ciel couvert ; haut : dégagé.
uniform float cloud_edge = 0.515;
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.7);
// Cosinus du rayon du disque.
uniform float sun_disc = 0.9985;
uniform float sun_halo = 0.22;
uniform float sun_spread = 90.0;
// Place de l'astre dans le ciel ; nulle : celle de la lumière.
uniform vec3 sun_place = vec3(0.0);
// 1 : pleine lune, avec ses mers.
uniform float moon = 0.0;
uniform float stars = 0.0;
uniform float aurora = 0.0;
uniform float bend = 0.55;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float cumulus(vec2 at) {
	return mix(textureLod(noise, at, 0.0).r, textureLod(noise, at * 3.7, 0.0).r, 0.17);
}

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon_color, top_color, pow(up, bend));
	if (stars > 0.0) {
		vec3 cell = floor(EYEDIR * 190.0);
		float spark = hash(cell);
		vec3 from = fract(EYEDIR * 190.0) - 0.5;
		color += vec3(0.9, 0.95, 1.0) * step(0.9965, spark) * smoothstep(0.45, 0.1, length(from)) * stars * smoothstep(0.05, 0.4, up);
	}
	if (aurora > 0.0 && up > 0.02) { // Rideaux : des lignes sinueuses au sol, étirées vers le haut par tranches.
		vec3 veil = vec3(0.0);
		for (int i = 0; i < 18; i++) {
			float rise = float(i) / 17.0;
			vec2 at = EYEDIR.xz / (up + 0.04) * (0.75 + 0.75 * rise);
			float fold = at.y * 0.8 + 1.1 * sin(at.x * 0.55 + 0.7) + 0.35 * sin(at.x * 1.7 + at.y * 0.4);
			float line = smoothstep(0.86, 1.0, sin(fold * 1.25));
			float pleats = 0.55 + 0.45 * sin(at.x * 7.0 + 2.0 * sin(at.x * 2.3));
			veil += mix(vec3(0.05, 0.95, 0.55), vec3(0.5, 0.18, 0.95), smoothstep(0.1, 0.9, rise)) * line * pleats * (1.0 - rise) * smoothstep(0.0, 0.12, rise);
		}
		color += veil * 0.13 * aurora * smoothstep(0.06, 0.24, up);
	}
	if (LIGHT0_ENABLED) {
		vec3 place = dot(sun_place, sun_place) > 0.1 ? normalize(sun_place) : LIGHT0_DIRECTION;
		float sun = max(dot(EYEDIR, place), 0.0);
		float disc = smoothstep(sun_disc, sun_disc + (1.0 - sun_disc) * 0.45, sun);
		float face = mix(1.0, 0.72 + 0.5 * smoothstep(0.4, 0.58, textureLod(noise, EYEDIR.xy * 1.6, 0.0).r), moon);
		color = mix(color, sun_color * face, disc * moon);
		color += sun_color * (disc * (1.0 - moon) + sun_halo * pow(sun, sun_spread));
	}
	// Projection sur un plafond : les nuages s'aplatissent vers l'horizon.
	vec2 uv = EYEDIR.xz / (up + 0.3) * 0.17;
	vec3 toward = dot(sun_place, sun_place) > 0.1 ? normalize(sun_place) : (LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.5, 0.7, -0.5));
	vec2 to_sun = normalize(toward.xz / (max(toward.y, 0.0) + 0.3) * 0.17 - uv + 0.0001);
	// Cirrus : un voile étiré, très haut, seulement là où le ciel n'est pas dégagé par le thème.
	float veil_high = textureLod(noise, uv * vec2(0.8, 1.7) + 0.37, 0.0).r;
	color = mix(color, cloud_color, smoothstep(0.46, 0.72, veil_high) * 0.2 * smoothstep(0.6, 0.53, cloud_edge) * smoothstep(0.08, 0.35, EYEDIR.y));
	// Cumulus : la même forme, relue un peu plus près du soleil. Plus dense de ce côté-là, le point est à l'ombre.
	float fine = textureLod(noise, uv * 11.0, 0.0).r;
	float shape = cumulus(uv) + (fine - 0.5) * 0.05;
	float ahead = cumulus(uv + to_sun * 0.012);
	float cover = smoothstep(cloud_edge, cloud_edge + 0.045, shape) * smoothstep(0.02, 0.12, EYEDIR.y);
	float thick = smoothstep(cloud_edge + 0.02, cloud_edge + 0.2, shape);
	float shade = clamp(0.12 + (ahead - shape) * 7.0 + 0.75 * thick - (fine - 0.5) * 0.7, 0.0, 1.0);
	vec3 cloud = mix(cloud_color, cloud_shadow, shade);
	cloud += sun_color * (1.0 - thick) * 0.3 * pow(max(dot(EYEDIR, toward), 0.0), 6.0); // Liseré doré autour du soleil.
	cloud = mix(horizon_color, cloud, smoothstep(0.0, 0.3, EYEDIR.y) * 0.75 + 0.25); // Les plus lointains se fondent dans la brume.
	color = mix(color, cloud, cover * 0.96);
	if (AT_CUBEMAP_PASS) {
		color = mix(ground_color, color, smoothstep(-0.06, 0.02, EYEDIR.y));
	}
	COLOR = color;
}
