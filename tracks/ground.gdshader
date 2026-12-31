shader_type spatial;
// Prairie ou sable, calés sur le monde pour que les surfaces se raccordent.
// Bas-côtés seulement : bandes de tonte et ombre au pied de la barrière, d'après UV (écart à l'axe, distance).

uniform vec3 base_color : source_color = vec3(0.24, 0.47, 0.13);
uniform vec3 patch_color : source_color = vec3(0.42, 0.57, 0.16);
uniform float wet_below = -100.0;
uniform float mown = 0.0;
// Écart à l'axe de la barrière (m) ; 0 : pas de barrière.
uniform float wall = 0.0;
// Écart à l'axe du bord de la chaussée (m) ; 0 : loin de la route.
uniform float kerb = 0.0;
// 1 : herbe, 0 : sable.
uniform float lawn = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
// Rivages : altitude au-dessus de laquelle le sol prend la couleur du terrain voisin ; -100 : jamais.
uniform float turf_above = -100.0;
uniform vec3 turf_color : source_color;
uniform vec3 turf_dry : source_color;
uniform float turf_lawn = 1.0;
// 1 : dalles jointes, pour les villes et les quais.
uniform float paved = 0.0;
varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"
#ifdef SUN_MAP
#include "res://tracks/sun_shade.gdshaderinc"
#endif
#include "res://tracks/turf.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef SUN_MAP
	sun_lamp = lamps_at(world, normalize(MODEL_NORMAL_MATRIX * NORMAL));
#endif
}

void fragment() {
#ifdef SUN_MAP
	vec3 plain = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; // Avant le relief de la matière.
#endif
	vec2 blades = texture(grain, world.xz / vec2(3.4, 4.6)).rg * 2.0 - 1.0;
	vec3 color = turf(noise, grain, world.xz, base_color, patch_color, lawn);
	if (paved > 0.5) {
		vec2 cell = world.xz / 2.4;
		vec2 gap = min(fract(cell), 1.0 - fract(cell)) * 2.4;
		float blur = max(fwidth(world.x), fwidth(world.z));
		float tint = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);
		color *= 0.88 + 0.24 * tint * smoothstep(1.6, 0.4, blur);
		color *= 1.0 - 0.35 * (1.0 - smoothstep(0.03, 0.07 + blur, min(gap.x, gap.y))) * smoothstep(0.8, 0.2, blur);
	}
	if (turf_above > -50.0) // Rivage : l'herbe du terrain descend en langues sur la grève.
		color = mix(color, turf(noise, grain, world.xz, turf_color, turf_dry, turf_lawn),
				smoothstep(-0.12, 0.12, world.y - turf_above + ragged(noise, grain, world.xz) * 0.16));
	color *= 1.0 - 0.45 * step(0.1, kerb) * exp(-6.0 * max(abs(UV.x) - kerb, 0.0)); // Terre sombre au ras du vibreur.
	color *= 1.0 + mown * 0.13 * (step(0.5, fract(UV.y / 12.0)) * 2.0 - 1.0);
	color *= mix(1.0, smoothstep(-0.25, 1.1, wall - abs(UV.x)), 0.55 * step(0.1, wall));
	color *= mix(0.72, 1.0, smoothstep(wet_below, wet_below + 0.5, world.y));
	// Prairie : le vent y couche de longues vagues, et les pointes des brins luisent à contre-jour vers l'horizon.
	float gust = texture(noise, world.xz / 40.0 + TIME * vec2(0.05, 0.03)).r - 0.5;
	float graze = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	color *= 1.0 + lawn * (1.0 - paved) * (0.3 * gust * smoothstep(0.2, 0.9, graze) + 0.26 * graze * graze * graze);
	ALBEDO = mix(color, vec3(0.97, 1.0, 1.0), foam(noise, world, TIME));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	if (world.y < water_level) {
		EMISSION = caustics(world, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, TIME) * (ALBEDO * 1.3 + 0.12);
		ALBEDO *= dimmed(world);
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(blades.x, 0.0, blades.y, 0.0)).xyz * mix(0.45, 0.2, lawn) * (1.0 - 0.7 * paved));
#ifdef SUN_MAP
	float sun = sunlight(world, plain, -VERTEX.z);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
}
