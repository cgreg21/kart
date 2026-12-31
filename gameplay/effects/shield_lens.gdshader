shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Réfraction de la bulle : l'image derrière elle, grossie au centre et tordue vers le bord, où les couleurs se séparent.
// Lire l'écran oblige le moteur à le copier : ShieldBubble ne montre cette lentille que de près.
#include "res://gameplay/effects/shield_bubble.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
// Déviation au bord, en mètres ; ShieldBubble l'éteint avec la distance.
uniform float bend = 0.6;

varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX = wobbled(VERTEX);
}

vec3 seen(vec2 at) {
	return textureLod(screen, clamp(at, 0.002, 0.998), 0.0).rgb;
}

void fragment() {
	if (burst > 0.0 && torn(local) < 0.0) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float side = 1.0 - facing * facing; // Carré de la distance au centre : 0 au milieu, 1 au bord.
	// Vaguelettes de la paroi.
	vec2 ripple = vec2(sin(local.y * 9.0 + TIME * 3.1 + local.z * 4.0), sin(local.x * 8.0 - TIME * 2.6 + local.y * 5.0));
	// Presque rien jusqu'aux deux tiers : le kart, au milieu, garde sa forme.
	vec2 shift = n.xy * (0.06 + side * side * side * side) + ripple * (0.02 + 0.13 * jelly) * (0.25 + side);
	shift *= bend * (1.0 - burst);
	// Mètres -> part de l'écran, dont l'axe vertical descend.
	vec2 scale = abs(vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1])) * 0.5 / max(-VERTEX.z, 0.5);
	vec2 move = shift * scale * vec2(-1.0, 1.0);
	float fringe = 0.07 * side;
	ALBEDO = vec3(seen(SCREEN_UV + move * (1.0 - fringe)).r, seen(SCREEN_UV + move).g, seen(SCREEN_UV + move * (1.0 + fringe)).b);
}
