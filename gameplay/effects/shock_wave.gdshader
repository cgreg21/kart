shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Onde de choc : une collerette qui court sur la route en se déchirant. UV : tour, profil de l'intérieur vers la crête.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
/// Temps écoulé (s), durée (s), rayon final (m), graine.
instance uniform vec4 state = vec4(0.0, 0.5, 4.0, 0.0);
instance uniform vec3 tint = vec3(1.0);

varying float ran;

void vertex() {
	ran = clamp(state.x / state.y, 0.0, 1.0);
	float open = 1.0 - pow(1.0 - ran, 3.0);
	float torn = textureLod(noise, vec2(UV.x * 2.0, state.w + ran * 0.2), 0.0).r;
	VERTEX.xz *= state.z * open;
	VERTEX.y *= state.z * (1.0 - ran) * (0.4 + 1.3 * torn);
	VERTEX *= step(0.0, state.x) * step(ran, 0.999);
}

void fragment() {
	float torn = texture(noise, vec2(UV.x * 5.0, UV.y * 0.25 - ran * 0.6 + state.w)).r;
	float crest = smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.6, UV.y);
	float veil = clamp(crest * 1.25 - (torn * 1.3 - 0.2) * (0.25 + 1.5 * ran), 0.0, 1.0) * smoothstep(1.0, 0.55, ran);
	ALBEDO = mix(tint * tint, mix(tint, vec3(1.0), 0.3) * 1.1, smoothstep(0.2, 0.9, veil)) * veil;
	ALPHA = veil * 0.7;
}
