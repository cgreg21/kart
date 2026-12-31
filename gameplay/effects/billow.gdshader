shader_type spatial;
render_mode cull_back, shadows_disabled, specular_disabled, diffuse_lambert_wrap, skip_vertex_transform;
// Nuages d'une explosion (Explosion) : des boules cabossées qui gonflent d'un coup, brûlent, noircissent, puis sont rongées par du bruit.
#include "res://gameplay/effects/billow.gdshaderinc"

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float big = texture(noise, ball.xy * 0.17 + ball.zx * 0.13 + seed + vec2(0.0, -ran * 0.25)).r;
	float small = texture(noise, ball.xy * 0.42 + ball.zy * 0.36 + seed.yx + vec2(0.0, -ran * 0.5)).r;
	float grain = big * 0.65 + small * 0.35;
	// Rongé par les creux, du bord vers le centre.
	if (grain + facing * 0.35 < smoothstep(0.4, 1.0, ran) * 1.15) {
		discard;
	}
	float heat = heated * (0.72 - ran * 2.1 + (grain - 0.47) * 1.7 + (0.62 - puffed) * 0.9 + facing * 0.12);
	float lit = smoothstep(0.0, 0.22, heat) * heated;
	// Ventre et creux dans l'ombre : le volume se lit même sans soleil.
	vec3 smoke = COLOR.rgb * (0.66 + 0.3 * skyward) * (0.45 + 0.85 * puffed) * (0.9 + 0.3 * grain);
	ALBEDO = smoke * (1.0 - lit);
	EMISSION = burn(heat) * lit + COLOR.rgb * 0.08 * (1.0 - lit);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
