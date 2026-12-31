shader_type spatial;
render_mode cull_disabled;
// Barrière : socle clair, bandeau alterné. UV.x = hauteur (m), 0.7 et plus sur le dessus ; UV.y = distance (m).

uniform vec3 base_color : source_color = vec3(0.93, 0.93, 0.95);
uniform vec3 accent_color : source_color = vec3(0.88, 0.16, 0.14);
uniform float glow = 0.0;
// 1 : socle en pierres de taille sous des blocs peints.
uniform float masonry = 0.0;
uniform vec3 stone_color : source_color = vec3(0.86, 0.73, 0.54);

varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"
#ifdef SUN_MAP
#include "res://tracks/sun_shade.gdshaderinc"
#endif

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
	float panel = fract(UV.y / 6.0);
	vec3 color = base_color;
	float soft = fwidth(UV.x) + 0.0001;
	color = mix(color, mix(accent_color, base_color, step(0.5, panel)), smoothstep(0.42 - soft, 0.42 + soft, UV.x));
	vec2 block = vec2(UV.y / 1.5 + 0.5 * step(0.12, UV.x), (UV.x + 0.3) / 0.42);
	float tint = fract(sin(dot(floor(block), vec2(12.9898, 78.233))) * 43758.5453);
	vec2 joint = min(fract(block), 1.0 - fract(block)) * vec2(1.5, 0.42);
	vec3 stones = stone_color * (0.8 + 0.3 * tint) * mix(0.65, 1.0, smoothstep(0.015, 0.05 + fwidth(UV.y), min(joint.x, joint.y)));
	color = mix(color, stones, masonry * (1.0 - smoothstep(0.42 - soft, 0.42 + soft, UV.x)));
	float seam = fwidth(UV.y) + 0.0001;
	color *= 1.0 - 0.3 * (1.0 - smoothstep(0.05, 0.05 + seam, abs(fract(UV.y / 3.0) - 0.5) * 3.0)) * step(seam, 0.5);
	color *= mix(0.5, 1.0, smoothstep(-0.2, 0.35, UV.x)); // Ombre de contact au pied.
	ALBEDO = color;
	EMISSION = accent_color * glow;
	// Profil bombé, laqué.
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * (smoothstep(-0.1, 0.7, UV.x) - 0.5) * 0.7);
	if (world.y < water_level) {
		EMISSION += caustics(world, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, TIME) * (ALBEDO * 0.8 + 0.05);
		ALBEDO *= dimmed(world);
	}
	ROUGHNESS = 0.24;
	SPECULAR = 0.65;
#ifdef SUN_MAP
	float sun = sunlight(world, plain, -VERTEX.z);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
}
