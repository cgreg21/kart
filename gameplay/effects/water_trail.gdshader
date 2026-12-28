shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Sillage sous l'eau. UV.x : -1 à 1 en travers ; UV.y : mètres parcourus ; UV2.x : âge de 0 à 1.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void fragment() {
	float across = abs(UV.x);
	float curl = texture(noise, vec2(UV.x * 0.11, UV.y / 9.0 - TIME * 0.12)).r;
	float foam = texture(noise, vec2(UV.x * 0.25 + curl * 0.35, UV.y / 4.5)).r;
	float body = smoothstep(0.42, 0.6, foam) * smoothstep(1.0, 0.55, across);
	float edges = smoothstep(0.24, 0.0, abs(across - 0.78 + (curl - 0.5) * 0.7)); // Deux filets ondulants.
	float jet = smoothstep(0.35, 0.0, across) * (1.0 - UV2.x);
	ALBEDO = mix(vec3(0.62, 0.97, 0.96), vec3(1.0), edges);
	ALPHA = clamp(body * 0.7 + edges * 0.95 + jet * 0.6, 0.0, 0.95) * smoothstep(1.0, 0.25, UV2.x) * smoothstep(0.0, 0.06, UV2.x);
}
