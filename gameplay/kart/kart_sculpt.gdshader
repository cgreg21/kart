shader_type spatial;
// Modèles sculptés : textures cuites par tools/blender. « matiere » : ombre de contact, rugosité, métal.
// Couleur d'équipe : pièces dont le sommet a le rouge à 0, et zones où l'alpha de « couleur » vaut 0,5.

uniform vec3 team : source_color = vec3(1.0);
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D matiere : hint_default_white, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D lueur : source_color, hint_default_black, filter_linear_mipmap;

varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 surface = texture(matiere, UV).rgb;
	vec4 paint = texture(couleur, UV);
	ALBEDO = paint.rgb * mix(vec3(1.0), team, max(1.0 - COLOR.r, clamp((1.0 - paint.a) * 2.0, 0.0, 1.0)));
	AO = surface.r;
	AO_LIGHT_AFFECT = 0.1;
	ROUGHNESS = surface.g;
	METALLIC = surface.b;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	EMISSION = texture(lueur, UV).rgb * 1.6;
	if (world.y < water_level) { // Les filets de lumière courent sur la carrosserie.
		EMISSION += caustics(world, smoothstep(-0.2, 0.7, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y), TIME) * (ALBEDO * 1.1 + 0.12);
	}
	// Vernis sur les surfaces lisses, liseré clair pour détacher le kart du bitume.
	CLEARCOAT = smoothstep(0.5, 0.35, surface.g) * (1.0 - surface.b);
	CLEARCOAT_ROUGHNESS = 0.06;
	RIM = 0.15;
	RIM_TINT = 0.4;
}
