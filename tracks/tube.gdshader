shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// Tube de transport : paroi translucide et chevrons qui filent. UV.x : tour du tube ; UV.y : mètres parcourus.

uniform vec3 color : source_color = vec3(0.1, 0.85, 0.95);

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float around = abs(fract(UV.x * 2.0) - 0.5) * 2.0; // 0 au milieu de chaque flanc.
	float wave = fract((UV.y + around * 3.2) / 9.0 - TIME * 0.7);
	float pair = step(wave, 0.13) + step(0.2, wave) * step(wave, 0.33);
	float arrow = pair * step(around, 0.42);
	ALBEDO = color * (0.05 + 0.5 * rim + arrow * 0.85);
	FOG = vec4(0.0);
}
