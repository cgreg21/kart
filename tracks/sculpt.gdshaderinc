// Décors sculptés dans Blender (tools/blender) : textures cuites. « matiere » : ombre de contact, rugosité, métal.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D matiere : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D lueur : source_color, hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float lamps = 0.6;
uniform float sway = 0.0; // Balancement (m) au bas d'une pièce pendue par l'origine.
uniform vec3 tint : source_color = vec3(1.0); // Couleur des zones teintées : alpha de « couleur » à 0,5.
varying vec3 world;
#include "res://tracks/sculpt_motion.gdshaderinc"
#include "res://tracks/caustics.gdshaderinc"
#ifdef SUN_MAP
#include "res://tracks/sun_shade.gdshaderinc"
#endif

void vertex() {
#ifdef FEUILLES
	// Rafales : de longues vagues de vent qui traversent le paysage.
	vec3 home = MODEL_MATRIX[3].xyz;
	float gust = 0.7 + 1.3 * smoothstep(0.1, 0.9, sin(TIME * 0.55 - home.x * 0.03 - home.z * 0.018) * 0.5 + 0.5);
	float phase = TIME * 1.6 + home.x * 0.21 + home.z * 0.17;
	VERTEX.xz += vec2(sin(phase) + 0.35 * gust + 0.25 * sin(phase * 2.7 + VERTEX.y * 9.0), cos(phase * 0.83)) * sway * gust * VERTEX.y * VERTEX.y;
#endif
	if (motion > 0) {
		vec3 at = VERTEX * unit;
		moved(at, NORMAL, MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz, TIME);
		VERTEX = at / unit;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef SUN_MAP
	sun_lamp = lamps_at(world, normalize(MODEL_NORMAL_MATRIX * NORMAL));
#endif
}

void fragment() {
#ifdef SUN_MAP
#ifdef FEUILLES
	vec3 plain = vec3(0.0);
#else
	vec3 plain = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
#endif
#endif
	vec2 contact = vec2(1.0, 0.0);
	vec4 paint = texture(couleur, UV);
	ALBEDO = paint.rgb * COLOR.rgb * mix(tint, vec3(1.0), smoothstep(0.55, 0.95, paint.a));
	SPECULAR = 0.35;
	// Même lumière que les pilotes : liseré clair sur les contours, vernis sur les surfaces lisses.
	RIM = 0.22;
	RIM_TINT = 0.6;
#ifdef LOIN
	ROUGHNESS = 0.85;
	ALBEDO *= mix(0.6, 1.0, texture(matiere, UV).r);
	EMISSION = texture(lueur, UV).rgb * 1.6 * lamps;
#else
	vec3 surface = texture(matiere, UV).rgb;
	contact = vec2(surface.r, 0.25);
	ROUGHNESS = surface.g;
	METALLIC = surface.b;
	CLEARCOAT = 0.7 * smoothstep(0.5, 0.3, surface.g) * (1.0 - surface.b);
	CLEARCOAT_ROUGHNESS = 0.12;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	EMISSION = texture(lueur, UV).rgb * 2.2 * lamps;
	// Grain fin, visible de tout près seulement : la texture cuite n'a que quelques centimètres de précision.
	float near = smoothstep(30.0, 6.0, -VERTEX.z);
	ALBEDO *= 1.0 + (texture(grain, vec2(world.x + world.z, world.y) * 0.45).r - 0.5) * 0.18 * near;
#endif
	if (motion >= 13) { // Sous l'eau : les caustiques courent sur les algues et les bêtes, comme sur le fond.
		EMISSION += ALBEDO * caustics(world, 0.8, TIME) * 1.3;
		ALBEDO *= dimmed(world);
	}
#ifdef FEUILLES
	BACKLIGHT = paint.rgb * vec3(0.75, 0.8, 0.35); // Feuilles traversées par le soleil : plus vertes, plus chaudes.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
#endif
#ifdef SUN_MAP
#ifdef LOIN
	float sun = sunlight_point(world + plain * 0.4, 0.8) * smoothstep(0.0, 0.1, -(mat3(sun_space) * plain).z);
#else
	float sun = sunlight(world, plain, -VERTEX.z);
#endif
	EMISSION += ALBEDO * lamplight(sun);
	contact = sun_shaded(contact, sun);
#endif
	AO = contact.x;
	AO_LIGHT_AFFECT = contact.y;
}
