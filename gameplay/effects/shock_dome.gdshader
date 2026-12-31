shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled;
// Dôme de l'Onde : une coque lumineuse, visible sur son pourtour seulement, qui s'éteint en atteignant sa portée.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.9);
/// 1 au départ, 0 à la portée maximale.
instance uniform float left = 1.0;

void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float grain = texture(noise, UV * vec2(4.0, 2.0) + vec2(0.0, left * 0.8)).r;
	float veil = clamp(pow(rim, 3.5) * (0.7 + 0.8 * grain) + pow(rim, 9.0), 0.0, 1.0) * smoothstep(0.0, 0.45, left);
	ALBEDO = mix(tint * vec3(1.0, 0.82, 0.55), vec3(1.4), smoothstep(0.35, 1.0, veil)) * veil;
	ALPHA = veil * 0.7;
}
