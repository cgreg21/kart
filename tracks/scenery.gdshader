shader_type spatial;
// Décor : couleur par sommet, teinte par exemplaire. UV.y : balancement au vent (m), donc végétal ; négatif : public qui saute.
// UV.x : matière de la pièce, (PartMesh.Finish + 0,5) / nombre de matières.

const float FINISHES = 10.0; // PartMesh.Finish.size().

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// Éclat des lampes et des fenêtres : faible en plein jour.
uniform float lamps = 0.6;
uniform vec3 window_warm : source_color = vec3(1.0, 0.62, 0.2);
uniform vec3 window_cool : source_color = vec3(0.15, 0.75, 1.0);
varying vec3 model;
varying vec3 shape;
varying float leafy;
varying flat float kind;
varying flat float seed;

#ifdef SUN_MAP
varying vec3 world;
#include "res://tracks/sun_shade.gdshaderinc"
#endif

void vertex() {
	model = VERTEX;
	shape = NORMAL;
	leafy = step(0.001, UV.y);
	kind = floor(UV.x * FINISHES);
	vec3 origin = MODEL_MATRIX[3].xyz;
	seed = fract(origin.x * 0.137 + origin.z * 0.071);
	if (UV.y > 0.0) {
		float phase = TIME * 1.7 + origin.x * 0.13 + origin.z * 0.17 + VERTEX.y * 0.35 + VERTEX.x * 0.5;
		VERTEX.xz += vec2(sin(phase), cos(phase * 0.8)) * UV.y;
	} else if (UV.y < 0.0) {
		vec2 seat = floor(vec2(VERTEX.x / 1.5, VERTEX.z / 1.6) + 0.5);
		VERTEX.y -= abs(sin(TIME * 5.0 + seat.x * 2.4 + seat.y * 1.7)) * UV.y;
	}
#ifdef SUN_MAP
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_lamp = lamps_at(world, normalize(MODEL_NORMAL_MATRIX * NORMAL));
#endif
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Une fenêtre par case : éteinte, chaude ou froide. De loin, une lueur moyenne.
vec3 windows() {
	float across = abs(shape.x) > abs(shape.z) ? model.z : model.x;
	vec2 grid = vec2(across / 2.4, model.y / 3.2);
	vec2 cell = floor(grid);
	vec2 part = fract(grid);
	float pick = hash(cell + floor(seed * 90.0) + floor(shape.xz * 2.0) * 17.0);
	float blur = clamp(max(fwidth(grid.x), fwidth(grid.y)) * 1.6, 0.0, 1.0);
	float pane = step(0.16, part.x) * step(part.x, 0.84) * step(0.28, part.y) * step(part.y, 0.78);
	vec3 lamp = pick < 0.55 ? vec3(0.0) : (pick < 0.8 ? window_warm : window_cool);
	return mix(lamp * pane, (window_warm + window_cool) * 0.06, blur) * step(abs(shape.y), 0.5);
}

void fragment() {
#ifdef SUN_MAP
	vec3 plain = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; // Avant le relief de la matière.
#endif
	// Touffes de feuilles : une seule projection oblique suffit à cette distance.
	vec2 leaves = (texture(grain, vec2(model.x + model.z * 0.6, model.y - model.z * 0.5) / 5.5).rg * 2.0 - 1.0) * leafy;
	ALBEDO = COLOR.rgb * (1.0 + (leaves.x + leaves.y) * 0.6);
	NORMAL = normalize(NORMAL + vec3(leaves, 0.0) * 0.7);
	// Le soleil traverse un peu le feuillage.
	BACKLIGHT = COLOR.rgb * 0.35 * leafy;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	if (kind > 0.5) {
		float rim = 1.0 - abs(dot(NORMAL, VIEW));
		vec2 around = vec2(atan(model.z, model.x) * 1.4, model.y * 0.23);
		if (kind < 1.5) { // Peinture
			ROUGHNESS = 0.35;
			SPECULAR = 0.5;
		} else if (kind < 2.5) { // Métal
			ROUGHNESS = 0.34;
			METALLIC = 0.6;
			ALBEDO *= 0.75 + 0.5 * rim;
		} else if (kind < 4.5) { // Lampe, feu
			EMISSION = COLOR.rgb * 1.5 * lamps;
		} else if (kind < 5.5) { // Façade
			EMISSION = windows() * 1.5 * lamps + COLOR.rgb * 0.08 * lamps;
		} else if (kind < 6.5) { // Glace : translucide, veinée
			float vein = abs(texture(noise, vec2(model.x + model.z, model.y) * 0.11).r - 0.5);
			ALBEDO = mix(COLOR.rgb, vec3(0.92, 0.98, 1.0), smoothstep(0.03, 0.0, vein) * 0.3);
			EMISSION = COLOR.rgb * (0.16 + 0.45 * rim * rim);
			ROUGHNESS = 0.12;
			SPECULAR = 0.7;
		} else if (kind < 7.5) { // Cristal : lignes de crête du bruit, à deux vitesses, qui claquent par à-coups
			float a = abs(texture(noise, around * vec2(0.16, 0.13) + vec2(0.0, TIME * 0.05 + seed)).r - 0.5);
			float b = abs(texture(noise, around * vec2(0.32, 0.26) - vec2(TIME * 0.03, seed)).r - 0.5);
			float flicker = 0.7 + 0.3 * step(0.35, hash(vec2(floor(TIME * 9.0), seed)));
			float bolt = max(1.0 - smoothstep(0.003, 0.016, a), 0.6 * (1.0 - smoothstep(0.002, 0.010, b))) * flicker;
			EMISSION = COLOR.rgb * (0.5 + 0.7 * rim * rim + 0.25 * sin(TIME * 2.0 + model.y * 0.6)) + vec3(0.95, 0.75, 1.0) * bolt * 1.6;
			ALBEDO *= 0.3;
			ROUGHNESS = 0.15;
		} else if (kind < 8.5) { // Eau qui tombe
			float streak = texture(noise, vec2((model.x + model.z) * 0.35, model.y * 0.035 + TIME * 0.55)).r;
			ALBEDO = mix(COLOR.rgb, vec3(0.95, 1.0, 1.0), smoothstep(0.45, 0.62, streak));
			EMISSION = COLOR.rgb * 0.25;
			ROUGHNESS = 0.25;
		} else { // Métal en fusion, lave
			float crust = texture(noise, vec2((model.x + model.z) * 0.11, model.y * 0.05 + TIME * 0.12)).r;
			EMISSION = mix(vec3(1.0, 0.16, 0.01), vec3(1.0, 0.72, 0.18), smoothstep(0.36, 0.62, crust)) * 1.7;
			ALBEDO = vec3(0.1);
		}
	}
#ifdef SUN_MAP
	float sun = sunlight(world, plain, -VERTEX.z);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
}
