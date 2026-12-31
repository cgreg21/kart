shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Trace laissée sur la route par une explosion : suie en étoile encore rougeoyante, ou bitume fendu.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap;
/// Temps écoulé (s), durée (s), 1 pour des fissures, graine.
instance uniform vec4 state = vec4(0.0, 3.0, 0.0, 0.0);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	float angle = atan(at.y, at.x) / TAU;
	float ragged = texture(noise, vec2(angle * 3.0, state.w)).r;
	float open = smoothstep(0.0, 0.12, state.x);
	float edge = (0.45 + 0.75 * ragged) * open;
	float inside = smoothstep(edge, edge * 0.55, r);
	float left = smoothstep(state.y, state.y * 0.55, state.x) * smoothstep(1.0, 0.9, r);
	float line = 1.0 - smoothstep(0.02, 0.11, texture(cracks, at * 0.55 + state.w).r);
	float soot = inside * 0.78 * (0.75 + 0.5 * ragged);
	float split = line * smoothstep(edge * 1.2, edge * 0.7, r) * 0.9 + inside * 0.25;
	float veil = clamp(mix(soot, split, state.z), 0.0, 1.0) * left;
	float ember = line * inside * smoothstep(1.6, 0.1, state.x + r * 0.9) * (1.0 - state.z);
	ALBEDO = vec3(0.03, 0.026, 0.026) * veil + vec3(1.3, 0.42, 0.05) * ember;
	ALPHA = veil;
}
