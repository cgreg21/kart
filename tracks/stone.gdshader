shader_type spatial;
// Maçonnerie : UV en mètres (le long, vers le haut), blocs décalés d'une rangée sur deux.

uniform vec3 base_color : source_color = vec3(0.72, 0.68, 0.6);
// 1 : blocs taillés ; 0 : roche brute.
uniform float masonry = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = UV / vec2(1.7, 0.85);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 soft = fwidth(cell);
	vec2 edge = min(fract(cell), 1.0 - fract(cell));
	float joint = 1.0 - smoothstep(0.03, 0.06 + soft.x, edge.x) * smoothstep(0.05, 0.1 + soft.y, edge.y);
	float tint = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);
	vec2 bumps = texture(grain, UV / 4.0).rg * 2.0 - 1.0;
	float rough = 0.6 + 0.8 * texture(noise, UV / 26.0).r;
	vec3 color = base_color * mix(rough, 0.86 + 0.24 * tint, masonry) * (1.0 + (bumps.x + bumps.y) * 0.4);
	ALBEDO = color * (1.0 - 0.4 * joint * masonry * step(max(soft.x, soft.y), 0.6));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	if (world.y < WATER_LEVEL) EMISSION = caustics(noise, world, TIME) * 0.7;
}
