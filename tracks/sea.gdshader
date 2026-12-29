shader_type spatial;
// Pleine mer et lagon. UV2.x : 0 au rivage, 1 au large (toujours 1 hors du lagon). UV2.y : part de la houle.

uniform vec3 deep_color : source_color = vec3(0.04, 0.4, 0.62);
uniform vec3 shallow_color : source_color = vec3(0.2, 0.78, 0.78);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

#include "res://tracks/water.gdshaderinc"

void vertex() {
	calm = VERTEX.xz;
	VERTEX = lifted(VERTEX, UV2.y, TIME);
}

void fragment() {
	float a = texture(noise, calm / 60.0 + TIME * vec2(0.012, 0.007)).r;
	float b = texture(noise, calm / 37.0 - TIME * vec2(0.009, 0.013)).r;
	float crest;
	vec2 slope = water_slope(calm, TIME, -VERTEX.z, crest);
	float open = smoothstep(0.02, 0.3, UV2.x);
	float off = clamp(UV2.x + (a - 0.5) * 0.35 * open * smoothstep(1.0, 0.7, UV2.x), 0.0, 1.0); // Bancs de sable et tombants.
	vec3 color = water_body(shallow_color, deep_color, off * off * 9.0, crest * open);
	// Écume : un liseré au rivage, une vague qui arrive, et des moutons au large.
	float roll = 0.10 + 0.045 * sin(TIME * 0.9 + b * 9.0);
	float foam = 1.0 - smoothstep(0.03, 0.045, abs(UV2.x - roll) + 0.05 * a);
	foam = max(foam, 1.0 - smoothstep(0.045, 0.06, UV2.x + 0.04 * a));
	foam = max(foam * 0.9, whitecaps(noise, calm, TIME, crest) * open * smoothstep(600.0, 200.0, -VERTEX.z));
	ALBEDO = mix(color, vec3(0.96, 0.99, 1.0), foam);
	NORMAL = (VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz;
	ROUGHNESS = mix(mix(0.09, 0.3, smoothstep(20.0, 500.0, -VERTEX.z)), 0.8, foam);
	SPECULAR = 0.5;
}
