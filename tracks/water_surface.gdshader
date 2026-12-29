shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Surface d'un lac ou d'une plongée, visible du dessus comme du dessous. Calée sur le monde. UV2.y : part de la houle.

uniform vec3 water_color : source_color = vec3(0.08, 0.5, 0.68);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Bassins vus de dessus, (x, z) mini puis maxi : la profondeur se devine à la distance de la berge.
uniform vec4 basins[16];
uniform int basin_count = 0;

global uniform sampler2D caustic_map : repeat_enable, filter_linear_mipmap_anisotropic;

#include "res://tracks/water.gdshaderinc"

void vertex() {
	calm = VERTEX.xz;
	VERTEX = lifted(VERTEX, UV2.y, TIME);
}

void fragment() {
	if (!FRONT_FACING) { // Vue d'en dessous : un plafond clair, strié de lumière.
		// Au-dessus de la tête, le ciel ; plus loin, la surface devient un miroir du fond. Les vagues font onduler la limite.
		float crest;
		vec2 slope = water_slope(calm, TIME, -VERTEX.z, crest);
		vec3 down = normalize(vec3(slope.x, -1.0, slope.y) * vec3(1.6, 1.0, 1.6));
		float steep = dot((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, down);
		float window = smoothstep(0.22, 0.62, steep);
		vec2 drift = calm / 21.0 + slope * 0.35 + TIME * vec2(0.021, 0.013);
		vec3 root = texture(caustic_map, drift).rgb * texture(caustic_map, drift.yx * 1.37 - TIME * vec2(0.017, 0.026)).rgb;
		vec3 glitter = max(root * root * 40.0 - 0.12, 0.0);
		vec3 mirror = mix(vec3(0.03, 0.27, 0.46), vec3(0.09, 0.44, 0.68), 0.5 + 0.5 * crest);
		ALBEDO = vec3(0.0);
		EMISSION = mix(mirror, vec3(0.38, 0.78, 0.97), window) + glitter * mix(0.35, 0.9, window) * vec3(0.8, 1.0, 0.95);
		ALPHA = mix(0.93, 0.66, window);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		float inside = basin_count > 0 ? -1000.0 : 30.0;
		for (int i = 0; i < basin_count; i++) {
			vec2 side = min(calm - basins[i].xy, basins[i].zw - calm);
			inside = max(inside, min(side.x, side.y));
		}
		float patchy = texture(noise, calm / 58.0).r - 0.5; // Hauts-fonds et herbiers : la berge n'a pas une pente de baignoire.
		float depth = inside * 0.3 + patchy * 5.0 * smoothstep(0.0, 9.0, inside);
		float open = smoothstep(-0.5, 6.0, inside);
		float crest;
		vec2 slope = water_slope(calm, TIME, -VERTEX.z, crest) * mix(0.35, 1.0, open);
		float near = smoothstep(5.0, 17.0, -VERTEX.z); // Claire devant l'objectif : on suit le kart qui plonge avant la caméra.
		float caps = whitecaps(noise, calm, TIME, crest) * open * mix(0.3, 1.0, near);
		ALBEDO = mix(water_body(water_color * 1.7 + vec3(0.03, 0.07, 0.06), water_color * vec3(0.3, 0.46, 0.68), depth, crest * open), vec3(0.95, 0.99, 1.0), caps);
		ALPHA = max(mix(0.45, 0.97, 1.0 - exp(-max(depth, 0.0) * 0.7)) * mix(0.4, 1.0, near), caps);
		NORMAL = (VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz;
		ROUGHNESS = mix(mix(0.07, 0.24, smoothstep(20.0, 260.0, -VERTEX.z)), 0.7, caps);
		SPECULAR = 0.55;
	}
}
