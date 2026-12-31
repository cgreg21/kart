shader_type spatial;
render_mode cull_back, shadows_disabled, specular_disabled, diffuse_lambert_wrap, depth_draw_never, skip_vertex_transform;
// Fumée et poussière d'une traînée (PuffTrail) : les nuages des explosions, translucides et fondus sur les bords pour se mêler en un seul panache.
#include "res://gameplay/effects/billow.gdshaderinc"

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float grain = texture(noise, ball.xy * 0.24 + ball.zx * 0.19 + seed + vec2(0.0, -ran * 0.35)).r;
	float veil = smoothstep(0.12, 0.85, facing + (grain - 0.47) * 1.1 - ran * 0.3) * smoothstep(1.0, 0.35, ran);
	if (veil < 0.01) {
		discard;
	}
	float heat = heated * (0.8 - ran * 1.9 + (grain - 0.47) * 1.6 + facing * 0.15);
	float lit = smoothstep(0.0, 0.22, heat) * heated;
	ALBEDO = COLOR.rgb * (0.78 + 0.22 * skyward) * (0.7 + 0.45 * puffed) * (1.0 - lit);
	EMISSION = burn(heat) * lit + COLOR.rgb * 0.1 * (1.0 - lit);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = veil * mix(0.62, 0.9, max(lit, heated * 0.6));
}
