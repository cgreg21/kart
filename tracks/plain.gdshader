shader_type spatial;
render_mode cull_disabled;
// Double d'un StandardMaterial3D opaque, qui sait lire les ombres calculées du décor (SunShade.dress).

uniform vec4 albedo : source_color = vec4(1.0);
uniform float vertex_colors = 0.0;
uniform float roughness = 0.8;
uniform float metallic = 0.0;
uniform sampler2D finish : hint_default_white, filter_nearest;
uniform sampler2D varnish : hint_default_black, filter_nearest;
uniform sampler2D glow : source_color, hint_default_white, filter_nearest;
uniform vec4 emission : source_color = vec4(0.0);
uniform float emission_energy = 1.0;
uniform float glow_added = 0.0;
uniform float clearcoat = 0.0;
uniform float clearcoat_roughness = 0.06;
uniform float rim = 0.0;
uniform float rim_tint = 0.0;
// 0 : pièce mobile, absente de la texture ; seule compte sa place.
uniform float planted = 1.0;
varying vec3 world;

#include "res://tracks/sun_shade.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_lamp = lamps_at(world, normalize(MODEL_NORMAL_MATRIX * NORMAL));
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
	vec3 surface = texture(finish, UV).rgb;
	ALBEDO = albedo.rgb * mix(vec3(1.0), COLOR.rgb, vertex_colors);
	ROUGHNESS = roughness * surface.g;
	METALLIC = metallic * surface.b;
	CLEARCOAT = clearcoat * texture(varnish, UV).r;
	CLEARCOAT_ROUGHNESS = clearcoat_roughness;
	RIM = rim;
	RIM_TINT = rim_tint;
	vec3 light = texture(glow, UV).rgb;
	EMISSION = mix(emission.rgb * light, emission.rgb + light, glow_added) * emission_energy;
	vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float sun = planted > 0.5 ? sunlight(world, facing, -VERTEX.z) : sunlight_point(world, SUN_BIAS);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
}
