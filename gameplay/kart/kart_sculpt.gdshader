shader_type spatial;
// Modèles sculptés : textures cuites par tools/blender. « matiere » : ombre de contact, rugosité, métal.
// Rouge du sommet à 0 : pièce à la couleur d'équipe.

uniform vec3 team : source_color = vec3(1.0);
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D matiere : hint_default_white, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D lueur : source_color, hint_default_black, filter_linear_mipmap;

void fragment() {
	vec3 surface = texture(matiere, UV).rgb;
	ALBEDO = texture(couleur, UV).rgb * mix(team, vec3(1.0), COLOR.r);
	AO = surface.r;
	AO_LIGHT_AFFECT = 0.1;
	ROUGHNESS = surface.g;
	METALLIC = surface.b;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	EMISSION = texture(lueur, UV).rgb * 1.6;
	// Vernis sur les surfaces lisses, liseré clair pour détacher le kart du bitume.
	CLEARCOAT = smoothstep(0.5, 0.35, surface.g) * (1.0 - surface.b);
	CLEARCOAT_ROUGHNESS = 0.06;
	RIM = 0.15;
	RIM_TINT = 0.4;
}
