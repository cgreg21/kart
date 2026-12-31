shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Étincelles du dérapage (DriftSparks) : des traits étirés dans le sens de leur vol, qui retombent et rebondissent deux fois sur la route.
// Tout se calcule ici depuis la naissance. Repère de chaque étincelle : X = vitesse prise au kart, Y = haut de la route, Z = vitesse propre, puis son départ.
// INSTANCE_CUSTOM : naissance (s), durée (s), hauteur du départ (m), largeur (m).

instance uniform float now = 0.0;
/// Longueur maximale d'un trait (m).
instance uniform float longest = 0.5;
#include "res://gameplay/effects/ballistics.gdshaderinc"
const float GRAVITY = 17.0;
const float BOUNCE = 0.52;

varying flat vec3 tint;
varying float left;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	left = 1.0 - age / INSTANCE_CUSTOM.y;
	tint = COLOR.rgb;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 own = MODEL_MATRIX[2].xyz;
	float high = INSTANCE_CUSTOM.z;
	float climb = dot(own, up);
	vec3 flat_way = own - up * climb;
	float rest;
	vec2 drop = fall(age, climb, high, GRAVITY, BOUNCE, 2, rest);
	float height = drop.x + 0.02;
	vec3 at = MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz * age + flat_way * (1.0 - exp(-1.8 * age)) / 1.8 + up * (height - INSTANCE_CUSTOM.z);
	vec3 speed = flat_way * exp(-1.8 * age) + up * drop.y;
	vec3 center = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec3 along = mat3(VIEW_MATRIX) * speed;
	vec3 side = normalize(cross(along, center) + vec3(0.0001));
	float reach = clamp(length(along) * 0.07, 0.12, longest);
	float alive = step(0.0, age) * step(0.0, left) * smoothstep(1.2, 3.0, -center.z); // Contre la caméra, elle barrerait l'image.
	VERTEX = center + (normalize(along + vec3(0.0001)) * (UV.y - 0.8) * reach + side * (UV.x - 0.5) * INSTANCE_CUSTOM.w * (0.35 + 0.65 * left)) * alive;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// Une goutte : tête ronde et blanche, queue effilée et teintée.
	float across = abs(UV.x - 0.5) * 2.0;
	float body = pow(UV.y, 1.4) * sqrt(max(1.0 - pow(UV.y, 9.0), 0.0));
	float glow = clamp(1.0 - across / max(body, 0.02), 0.0, 1.0);
	float hot = smoothstep(0.5, 0.95, glow) * smoothstep(0.45, 0.85, UV.y);
	float veil = smoothstep(0.0, 0.4, glow) * smoothstep(0.0, 0.3, left);
	ALBEDO = mix(mix(tint, vec3(1.0), 0.12) * 1.7, mix(tint, vec3(1.0), 0.7) * 1.7, hot) * veil;
	ALPHA = veil * 0.85;
}
