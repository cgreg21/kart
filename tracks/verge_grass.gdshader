shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
// Brins des bas-côtés : même teinte que le sol au pied (voir ground.gdshader), pointe claire, vent, retrait au loin.

uniform vec3 base_color : source_color;
uniform vec3 patch_color : source_color;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float range = 62.0;
// 1 : fleurs, dont la couleur change par exemplaire.
uniform float petals = 0.0;
varying vec3 tint;

#ifdef SUN_MAP
varying flat float sunny; // Une seule lecture par touffe.
#include "res://tracks/sun_shade.gdshaderinc"
#endif

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	float seed = fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 437.58);
	// Chaque touffe rentre dans le sol à sa propre distance : la limite ne se voit pas.
	float away = distance(root, CAMERA_POSITION_WORLD) / range;
	VERTEX -= up * dot(VERTEX - root, up) * smoothstep(0.55 + 0.3 * seed, 0.7 + 0.3 * seed, away) * 1.1;
	float gust = textureLod(noise, root.xz / 40.0 + TIME * vec2(0.05, 0.03), 0.0).r - 0.5;
	float flutter = sin(TIME * 3.1 + seed * 6.28) * 0.25;
	VERTEX.xz += vec2(0.8, 0.5) * (gust * 0.5 + flutter * 0.12) * UV.y * UV.y * length(MODEL_MATRIX[1].xyz) * (1.0 - 0.8 * petals);

	float wide = textureLod(noise, root.xz / 170.0, 0.0).r;
	float fine = textureLod(noise, root.xz / 23.0, 0.0).r;
	vec3 ground = mix(base_color, patch_color, smoothstep(0.34, 0.7, wide) * 0.45) * (0.8 + 0.38 * smoothstep(0.28, 0.74, fine));
	tint = mix(ground * 0.6, mix(ground, patch_color, 0.22 * seed) * (1.15 + 0.3 * seed), UV.y);
	if (petals > 0.5 && UV.x > 0.25) {
		vec3 bloom = seed < 0.55 ? vec3(0.95, 0.94, 0.88) : (seed < 0.8 ? vec3(1.0, 0.62, 0.05) : vec3(0.85, 0.08, 0.32));
		tint = UV.x > 0.75 ? vec3(0.95, 0.5, 0.03) : bloom;
	}
	NORMAL = up;
#ifdef SUN_MAP
	sunny = sunlight_point(root + up * 0.15, SUN_BIAS);
#endif
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = tint * vec3(0.5, 0.48, 0.2); // Le soleil traverse les brins.
#ifdef SUN_MAP
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sunny);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL; // Éclairé comme le sol, des deux côtés.
}
