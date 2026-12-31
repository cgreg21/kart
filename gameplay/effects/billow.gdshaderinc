// Nuages communs aux explosions (billow.gdshader, nets) et aux traînées (smoke.gdshader, fondus) : mouvement, gonflement et couleur du feu.
// Repère de chacun : X = chemin parcouru, Y = haut, long comme son rayon. INSTANCE_CUSTOM : naissance (s), durée (s), graine, chaleur de 0 à 1.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float now = 0.0;
/// Montée à la fin (m).
instance uniform float rise = 1.0;
/// Vivacité du gonflement : fort, il éclate ; faible, il s'étale peu à peu.
instance uniform float swell = 11.0;

varying flat vec2 seed;
varying flat float heated;
varying float ran;
varying vec3 ball;
varying float puffed;
varying float skyward;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	ran = clamp(age / INSTANCE_CUSTOM.y, 0.0, 1.0);
	seed = vec2(INSTANCE_CUSTOM.z * 5.7, INSTANCE_CUSTOM.z * 9.1);
	heated = INSTANCE_CUSTOM.w;
	ball = VERTEX;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 up = MODEL_MATRIX[1].xyz / size;
	// Des bosses rondes, comme un chou-fleur : un bruit fin donnait du papier froissé.
	vec3 turned = VERTEX * mat3(vec3(0.8, 0.6, 0.0), vec3(-0.48, 0.64, 0.6), vec3(0.36, -0.48, 0.8)) * 3.1 + INSTANCE_CUSTOM.z * 40.0 + ran * 0.8;
	vec3 wave = abs(sin(turned));
	puffed = (wave.x + wave.y + wave.z) / 3.0;
	float out_way = 1.0 - exp(-5.5 * age / INSTANCE_CUSTOM.y);
	float grown = (1.0 - exp(-swell * age / INSTANCE_CUSTOM.y)) * (1.0 + 0.25 * ran) * step(0.0, age) * step(ran, 0.999);
	vec3 at = MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz * out_way + up * rise * ran * ran;
	vec3 center = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	grown *= smoothstep(size * 0.6, size * 0.6 + 2.5, -center.z); // Contre la caméra, elle cacherait tout.
	VERTEX = center + mat3(VIEW_MATRIX) * (VERTEX * size * grown * (0.72 + 0.44 * puffed));
	skyward = dot(NORMAL, up);
	NORMAL = normalize(mat3(VIEW_MATRIX) * NORMAL);
}

vec3 burn(float heat) {
	vec3 color = mix(vec3(0.5, 0.03, 0.0), vec3(0.95, 0.16, 0.005), smoothstep(0.0, 0.3, heat));
	color = mix(color, vec3(1.2, 0.5, 0.03), smoothstep(0.28, 0.6, heat));
	return mix(color, vec3(1.5, 1.15, 0.45), smoothstep(0.6, 1.0, heat));
}
