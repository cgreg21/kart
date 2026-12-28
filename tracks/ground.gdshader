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
varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"
#include "res://tracks/turf.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 blades = texture(grain, world.xz / vec2(3.4, 4.6)).rg * 2.0 - 1.0;
	vec3 color = turf(noise, grain, world.xz, base_color, patch_color, lawn);
	if (turf_above > -50.0) // Rivage : l'herbe du terrain descend en langues sur la grève.
		color = mix(color, turf(noise, grain, world.xz, turf_color, turf_dry, turf_lawn),
				smoothstep(-0.12, 0.12, world.y - turf_above + ragged(noise, grain, world.xz) * 0.16));
	color *= 1.0 - 0.45 * step(0.1, kerb) * exp(-6.0 * max(abs(UV.x) - kerb, 0.0)); // Terre sombre au ras du vibreur.
	color *= 1.0 + mown * 0.13 * (step(0.5, fract(UV.y / 12.0)) * 2.0 - 1.0);
	color *= mix(1.0, smoothstep(-0.25, 1.1, wall - abs(UV.x)), 0.55 * step(0.1, wall));
	color *= mix(0.72, 1.0, smoothstep(wet_below, wet_below + 0.5, world.y));
	ALBEDO = mix(color, vec3(0.97, 1.0, 1.0), foam(noise, world, TIME));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	if (world.y < WATER_LEVEL) EMISSION = caustics(noise, world, TIME);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(blades.x, 0.0, blades.y, 0.0)).xyz * mix(0.45, 0.2, lawn));
}
