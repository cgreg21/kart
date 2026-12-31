shader_type spatial;
// Maçonnerie : UV en mètres (le long, vers le haut), blocs décalés d'une rangée sur deux.

uniform vec3 base_color : source_color = vec3(0.72, 0.68, 0.6);
// 1 : blocs taillés ; 0 : roche brute.
uniform float masonry = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// Pavage : bords (x, z) mini puis maxi ; l'herbe gagne trois côtés, pas celui du quai (x maxi). Nul ailleurs.
uniform vec4 fringe = vec4(0.0);
uniform vec3 turf_color : source_color;
uniform vec3 turf_dry : source_color;
// Pierre de taille cuite dans Blender, un carreau tous les TILE mètres ; 0 : maçonnerie calculée.
uniform float carved = 0.0;
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D matiere : repeat_enable, filter_linear_mipmap;
const vec2 TILE = vec2(6.6, 6.0);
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
	if (carved > 0.0) {
		vec2 at = vec2(UV.x, -UV.y) / TILE;
		vec3 surface = texture(matiere, at).rgb;
		// Teinte lente d'un pan à l'autre : le carreau ne se répète pas à l'œil. Le ton moyen suit la couleur demandée.
		ALBEDO = texture(couleur, at).rgb * (0.72 + 0.5 * texture(noise, UV / 26.0).r) * base_color / vec3(0.72, 0.5, 0.25) * mix(0.75, 1.0, surface.r);
		vec3 across = dFdx(VERTEX), down = dFdy(VERTEX);
		vec2 u = dFdx(UV), w = dFdy(UV);
		float turn = u.x * w.y - u.y * w.x;
		if (abs(turn) > 1e-9) {
			vec3 tangent = normalize((across * w.y - down * u.y) / turn), binormal = normalize((down * u.x - across * w.x) / turn);
			vec3 tilt = texture(relief, at).rgb * 2.0 - 1.0;
			NORMAL = normalize(NORMAL * max(sqrt(max(1.0 - dot(tilt.xy, tilt.xy), 0.0)), 0.2) + tangent * tilt.x + binormal * tilt.y);
		}
	}
	if (fringe.z > fringe.x) {
		float inside = min(world.x - fringe.x, min(world.z - fringe.y, fringe.w - world.z)) + ragged(noise, grain, world.xz) * 0.8;
		// Les joints verdissent avant les dalles.
		float green = 1.0 - smoothstep(0.5, 1.1, inside - 1.6 * joint);
		ALBEDO = mix(ALBEDO, turf(noise, grain, world.xz, turf_color, turf_dry, 1.0), green);
	}
	ALBEDO = mix(ALBEDO, vec3(0.97, 1.0, 1.0), foam(noise, world, TIME));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	if (world.y < water_level) {
		EMISSION = caustics(world, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, TIME) * (ALBEDO * 1.3 + 0.12);
		ALBEDO *= dimmed(world);
	}
#ifdef SUN_MAP
	float sun = sunlight(world, plain, -VERTEX.z);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
}
