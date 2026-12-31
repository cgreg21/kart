shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Bulle de savon : paroi irisée, reflets de dessin animé, tremblement. Sphère de rayon 1.

#include "res://gameplay/effects/shield_bubble.gdshaderinc"

// Usure en fin de vie, de 0 à 1.
uniform float worn = 0.0;
uniform vec3 tint : source_color = vec3(0.35, 0.8, 1.0);

varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX = wobbled(VERTEX);
}

void fragment() {
	float hole = torn(local);
	if (burst > 0.0 && hole < 0.0) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float rim = 1.0 - abs(dot(n, VIEW));
	float flow = local.y * 2.2 + 0.55 * sin(local.x * 3.0 + TIME * 0.9) + 0.4 * sin(local.z * 4.0 - TIME * 0.7 + local.y * 3.0);
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (flow * 0.42 + rim * 0.8 + TIME * 0.06 + vec3(0.0, 0.33, 0.67)));
	float shell = pow(rim, 2.6);
	vec3 color = mix(tint, mix(tint, film, 0.75), smoothstep(0.15, 0.75, rim));
	float alpha = 0.05 + 0.13 * smoothstep(0.35, 0.8, rim) + 0.62 * shell;
	if (FRONT_FACING) {
		// Reflet du ciel en haut à gauche, sa goutte, et le contre-jour en bas à droite.
		float arc = smoothstep(0.075, 0.035, abs(length(n.xy) - 0.74)) * smoothstep(0.80, 0.93, dot(normalize(n.xy + 1e-4), vec2(-0.707, 0.707)));
		float drop = smoothstep(0.075, 0.045, distance(n.xy, vec2(-0.14, 0.72)));
		float back = smoothstep(0.05, 0.02, abs(length(n.xy) - 0.84)) * smoothstep(0.88, 0.97, dot(normalize(n.xy + 1e-4), vec2(0.707, -0.707))) * 0.6;
		float shine = max(max(arc, drop), back);
		color = mix(color, vec3(1.0), shine);
		alpha = max(alpha, shine * 0.92);
	} else {
		alpha *= 0.45;
	}
	// En fin de vie, la paroi s'amincit par bandes et bat de plus en plus vite.
	alpha *= 1.0 - worn * (0.35 + 0.35 * sin(TIME * 16.0)) * smoothstep(-0.4, 0.6, sin(flow * 5.0));
	float edge = burst > 0.0 ? smoothstep(0.16, 0.0, hole) : 0.0;
	ALBEDO = mix(color, vec3(1.0), edge);
	ALPHA = clamp(max(alpha, edge * 0.95), 0.0, 1.0) * (1.0 - burst * burst);
}
