shader_type spatial;
// Décor de la ville : modèles de tools/blender/ville.py. Couleur sRGB par sommet, teinte par exemplaire.
// UV.x : lueur, de 0 à 1. UV.y : animation. 0 fixe, 1 cristal parcouru d'éclairs, 2 façade à fenêtres, 3 balise qui bat, 4 anneau qui défile.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float energy = 1.5;
varying vec3 model;
varying vec3 shape;
varying float glow;
varying flat float mode;
varying flat float seed;

void vertex() {
	model = VERTEX;
	shape = NORMAL;
	glow = UV.x;
	mode = floor(UV.y * 1.001 + 0.5);
	seed = fract(MODEL_MATRIX[3].x * 0.137 + MODEL_MATRIX[3].z * 0.071);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 color = COLOR.rgb;
	vec3 light = color * glow * energy;
	float rough = 0.55;
	if (mode == 1.0) { // Cristal : lignes de crête du bruit, à deux vitesses, qui claquent par à-coups.
		vec2 at = vec2(atan(model.z, model.x) * 1.4, model.y * 0.23);
		float a = abs(texture(noise, at * 0.42 + vec2(0.0, TIME * 0.09 + seed)).r - 0.5);
		float b = abs(texture(noise, at * 0.95 - vec2(TIME * 0.05, seed)).r - 0.5);
		float flicker = 0.7 + 0.3 * step(0.35, hash(vec2(floor(TIME * 9.0), seed)));
		float bolt = max(1.0 - smoothstep(0.004, 0.028, a), 0.6 * (1.0 - smoothstep(0.003, 0.018, b))) * flicker;
		float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		light = color * (0.5 + 0.7 * rim + 0.25 * sin(TIME * 2.0 + model.y * 0.6)) + vec3(0.95, 0.75, 1.0) * bolt * 1.6;
		rough = 0.15;
	} else if (mode == 2.0) { // Façade : une fenêtre par case, éteinte, chaude, cyan ou violette.
		float across = abs(shape.x) > abs(shape.z) ? model.z : model.x;
		vec2 grid = vec2(across / 2.4, model.y / 3.2);
		vec2 cell = floor(grid);
		vec2 part = fract(grid);
		float pick = hash(cell + floor(seed * 90.0) + floor(shape.xz * 2.0) * 17.0);
		float blur = clamp(max(fwidth(grid.x), fwidth(grid.y)) * 1.6, 0.0, 1.0);
		float pane = step(0.16, part.x) * step(part.x, 0.84) * step(0.28, part.y) * step(part.y, 0.78);
		vec3 lamp = pick < 0.55 ? vec3(0.0) : pick < 0.72 ? vec3(1.0, 0.62, 0.2) : pick < 0.88 ? vec3(0.15, 0.75, 1.0) : vec3(0.75, 0.25, 1.0);
		vec3 far = vec3(0.3, 0.2, 0.32) * 0.4;
		light = mix(lamp * pane, far, blur) * step(abs(shape.y), 0.5) * glow;
		light += color * 0.1; // Halo de la ville sur les murs.
	} else if (mode == 3.0) {
		light *= 0.45 + 0.75 * (0.5 + 0.5 * sin(TIME * 2.4 + seed * 40.0));
	} else if (mode == 4.0) {
		light *= 0.45 + 0.9 * step(0.45, fract(atan(model.z, model.x) * 1.9 - TIME * 0.6));
	}
	ALBEDO = color * (1.0 - 0.7 * glow * step(mode, 1.5));
	EMISSION = light;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
