shader_type spatial;
// Salles de Riviera : pierre, enduit, voliges ou tuiles cuites dans Blender, choisies par la finition de chaque face (PartMesh.Finish).
// La teinte vient de la couleur par sommet. Les faces sont planes : le plan de texture se déduit de leur normale.

const float FINISHES = 10.0;

uniform sampler2D stone_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D tile_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tile_relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 face;
varying flat float kind;

#ifdef SUN_MAP
#include "res://tracks/sun_shade.gdshaderinc"
#endif

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef SUN_MAP
	sun_lamp = lamps_at(world, normalize(MODEL_NORMAL_MATRIX * NORMAL));
#endif
	face = MODEL_NORMAL_MATRIX * NORMAL;
	kind = floor(UV.x * FINISHES);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
#ifdef SUN_MAP
	vec3 plain = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; // Avant le relief de la matière.
#endif
	vec3 n = normalize(face);
	vec3 side = abs(n.y) > 0.98 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 rise = cross(n, side);
	vec2 at = vec2(dot(world, side), dot(world, rise));
	float broad = texture(noise, at / 23.0).r;
	float fine = texture(grain, at * 0.35).r - 0.5;
	vec3 tilt = vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	if (kind < 0.5) { // Pierre de taille
		vec2 uv = vec2(at.x, -at.y) / vec2(6.6, 6.0);
		ALBEDO = texture(stone_color, uv).rgb / vec3(0.72, 0.5, 0.25) * COLOR.rgb * (0.7 + 0.5 * broad);
		tilt = texture(stone_relief, uv).rgb * 2.0 - 1.0;
	} else if (kind < 1.5) { // Enduit patiné
		float worn = smoothstep(0.55, 0.75, texture(noise, at / vec2(7.0, 19.0)).r);
		ALBEDO = COLOR.rgb * (0.82 + 0.3 * broad + 0.16 * fine) * (1.0 - 0.18 * worn);
	} else if (kind < 2.5) { // Tuiles, dans le sens de la pente
		vec2 uv = vec2(at.x, at.y) / vec2(4.08, 4.96);
		ALBEDO = texture(tile_color, uv).rgb * (0.75 + 0.5 * broad);
		tilt = texture(tile_relief, uv).rgb * 2.0 - 1.0;
	} else { // Voliges
		float row = at.y / 0.32;
		float gap = smoothstep(0.42, 0.49, abs(fract(row) - 0.5));
		float tone = fract(sin(floor(row) * 12.9898) * 43758.5453);
		float vein = texture(noise, vec2(at.x * 0.05 + tone, at.y * 0.9)).r;
		ALBEDO = COLOR.rgb * (0.55 + 0.7 * vein + 0.25 * tone) * (1.0 - 0.6 * gap);
		ROUGHNESS = 0.78;
	}
	vec3 u = (VIEW_MATRIX * vec4(side, 0.0)).xyz;
	vec3 v = (VIEW_MATRIX * vec4(rise, 0.0)).xyz;
	NORMAL = normalize(NORMAL * max(tilt.z, 0.3) + u * tilt.x + v * tilt.y);
#ifdef SUN_MAP
	float sun = sunlight(world, plain, -VERTEX.z);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
}
