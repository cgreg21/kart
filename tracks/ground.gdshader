shader_type spatial;
// Prairie ou sable, calés sur le monde pour que les surfaces se raccordent.
// Bas-côtés seulement : bandes de tonte et ombre au pied de la barrière, d'après UV (écart à l'axe, distance).

uniform vec3 base_color : source_color = vec3(0.24, 0.47, 0.13);
uniform vec3 patch_color : source_color = vec3(0.42, 0.57, 0.16);
uniform float wet_below = -100.0;
uniform float mown = 0.0;
// Écart à l'axe de la barrière (m) ; 0 : pas de barrière.
uniform float wall = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wide = texture(noise, world.xz / 170.0).r;
	float fine = texture(noise, world.xz / 23.0).r;
	vec2 blades = texture(grain, world.xz / vec2(3.4, 4.6)).rg * 2.0 - 1.0;
	vec2 close = texture(grain, world.zx / vec2(1.1, 1.7)).rg * 2.0 - 1.0; // Brins, visibles de près.
	vec3 color = mix(base_color, patch_color, smoothstep(0.4, 0.62, wide) * 0.7);
	color *= 0.84 + 0.3 * smoothstep(0.42, 0.58, fine);
	color *= 1.0 + (blades.x + blades.y) * 0.5 + (close.x - close.y) * 0.4;
	color *= 1.0 + mown * 0.13 * (step(0.5, fract(UV.y / 12.0)) * 2.0 - 1.0);
	color *= mix(1.0, smoothstep(-0.25, 1.1, wall - abs(UV.x)), 0.55 * step(0.1, wall));
	color *= mix(0.72, 1.0, smoothstep(wet_below, wet_below + 0.5, world.y));
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	if (world.y < WATER_LEVEL) EMISSION = caustics(noise, world, TIME);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(blades.x, 0.0, blades.y, 0.0)).xyz * 0.45);
}
