shader_type spatial;
render_mode cull_disabled;
// Panneau de diodes en travers de la route : chevrons qui filent vers l'avant. UV en mètres (écart à l'axe, avancée).

uniform vec3 low_color : source_color = vec3(0.02, 0.1, 0.55);
uniform vec3 high_color : source_color = vec3(0.1, 0.75, 1.0);
uniform vec3 mark_color : source_color = vec3(0.95, 1.0, 1.0);
uniform float half_width = 7.0;
uniform float depth = 4.5;

void fragment() {
	vec2 cell = UV / 0.24;
	float fade = smoothstep(0.9, 0.35, max(fwidth(cell.x), fwidth(cell.y))); // De loin, les diodes se fondent.
	float diode = mix(0.75, smoothstep(0.48, 0.3, length(fract(cell) - 0.5)) * 1.25, fade);
	vec2 at = (floor(cell) + 0.5) * 0.24;
	float lane = abs(mod(at.x + 2.2, 4.4) - 2.2);
	float chevron = step(fract((at.y + lane * 0.75) / 3.0 - TIME * 1.5), 0.3) * step(lane, 1.75);
	float stripe = 0.55 + 0.45 * step(0.5, fract(at.y / 0.96 - TIME * 0.8));
	vec3 color = mix(low_color, high_color, clamp(at.y / depth, 0.0, 1.0)) * stripe;
	color = mix(color, mark_color, chevron);
	float frame = step(half_width - 0.25, abs(UV.x)) + step(UV.y, 0.18) + step(depth - 0.18, UV.y);
	ALBEDO = mix(vec3(0.02, 0.03, 0.06), vec3(0.35), clamp(frame, 0.0, 1.0));
	EMISSION = color * diode * 1.15 * (1.0 - clamp(frame, 0.0, 1.0));
	ROUGHNESS = 0.4;
	SPECULAR = 0.3;
}
