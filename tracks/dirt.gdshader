shader_type spatial;
render_mode depth_draw_never;
// Chemin de terre des raccourcis, posé sur le bas-côté : ornières, herbe au milieu, bords et bouts qui se fondent dans ce qu'il recouvre.
// UV : écart à l'axe et distance (m). UV2.x : distance au bout le plus proche. COLOR.r : 1 là où le bas-côté continue dessous.

uniform vec3 base_color : source_color;
uniform vec3 turf_color : source_color;
uniform vec3 turf_dry : source_color;
uniform float lawn = 1.0;
uniform float half_width = 4.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;

#include "res://tracks/turf.gdshaderinc"

#ifdef SUN_MAP
#include "res://tracks/sun_shade.gdshaderinc"
#endif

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
	vec2 at = world.xz;
	float across = abs(UV.x);
	float rough = ragged(noise, grain, at);
	vec2 clods = texture(grain, at / 1.9).rg * 2.0 - 1.0;
	vec2 pebbles = texture(grain, at.yx / 0.55).rg * 2.0 - 1.0;
	vec3 dirt = base_color * (0.8 + 0.4 * texture(noise, at / 9.0).r) * (1.0 + (clods.x + clods.y) * 0.35 + (pebbles.x - pebbles.y) * 0.25);
	// Deux ornières tassées, plus sombres.
	float rut = 1.0 - smoothstep(0.25, 0.75, abs(across - 0.95 - 0.12 * rough));
	dirt *= 1.0 - 0.28 * rut;
	// L'herbe gagne par les bords et par touffes entre les ornières.
	float edge = half_width - across + rough * 0.55;
	float green = 1.0 - smoothstep(0.55, 1.15, edge);
	green = max(green, (1.0 - smoothstep(0.15, 0.55, across)) * smoothstep(0.25, 0.7, rough) * 0.85);
	ALBEDO = mix(dirt, turf(noise, grain, at, turf_color, turf_dry, lawn), green);
	// Au bord, le vrai bas-côté apparaît ; aux bouts, la terre s'éparpille sur le bitume.
	float side = smoothstep(0.05, 0.7, edge);
	float end = smoothstep(-0.2, 2.6, UV2.x + rough * 1.6 + pebbles.x * 0.8);
	ALPHA = mix(1.0, side, COLOR.r) * end;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(clods.x, 0.0, clods.y, 0.0)).xyz * 0.3);
#ifdef SUN_MAP
	float sun = sunlight(world, plain, -VERTEX.z);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
}
