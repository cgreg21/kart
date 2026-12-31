shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Lueur posée sur la route sous une roue qui dérape, et anneau qui s'ouvre quand la charge monte d'un cran.

/// Horloge (s), force, phase, temps depuis le dernier cran (s).
instance uniform vec4 state = vec4(0.0, 0.0, 0.0, 9.0);
instance uniform vec3 tint = vec3(1.0);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	float angle = atan(at.y, at.x);
	float beat = 0.85 + 0.15 * sin(state.x * 39.0 + state.z) * sin(state.x * 23.0);
	float rays = 0.75 + 0.25 * sin(angle * 7.0 + state.x * 11.0 + state.z) * sin(angle * 4.0 - state.x * 17.0);
	float pool = pow(max(1.0 - r * 1.35, 0.0), 2.0) * rays * beat * state.y;
	float open = 1.0 - exp(-state.w * 11.0);
	float ring = smoothstep(0.16, 0.0, abs(r - open * 0.86)) * smoothstep(0.34, 0.06, state.w);
	float veil = clamp(pool * 1.1 + ring, 0.0, 1.0) * smoothstep(1.0, 0.9, r);
	ALBEDO = mix(tint * 1.25, mix(tint, vec3(1.0), 0.6) * 1.5, smoothstep(0.45, 1.0, veil)) * veil;
	ALPHA = veil * 0.45;
}
