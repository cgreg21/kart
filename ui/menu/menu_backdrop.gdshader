shader_type canvas_item;
// Fond animé des menus : bandes obliques, damier et route en boucle qui défilent, ou photo floue d'un circuit.

uniform vec3 color : source_color = vec3(0.9, 0.3, 0.2);
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform float photo_share = 0.0;
uniform vec2 screen = vec2(1280.0, 720.0);

void fragment() {
	vec2 at = UV * screen;
	float slope = at.x + at.y * 0.6 - TIME * 26.0;
	float bands = smoothstep(0.0, 0.02, abs(fract(slope / 260.0) - 0.5) - 0.25);
	vec3 base = mix(color * 1.12, color * 0.5, UV.y * 0.8 + 0.15 * UV.x);
	base *= 1.0 + 0.07 * bands;
	// Damier penché qui s'estompe vers le milieu.
	vec2 grid = vec2(at.x + at.y * 0.2 - TIME * 14.0, at.y) / 46.0;
	float check = mod(floor(grid.x) + floor(grid.y), 2.0);
	float edge = smoothstep(0.34, 0.62, abs(UV.y - 0.5));
	base = mix(base, base * 0.72, check * edge);
	// La boucle du logo, en grand : une route bordée de clair dont les tirets tournent.
	vec2 from = at - vec2(0.9, 0.66) * screen;
	float away = length(from) / 560.0;
	float road = smoothstep(0.700, 0.704, away) * smoothstep(1.0, 0.996, away);
	float rim = road * (1.0 - smoothstep(0.716, 0.720, away) * smoothstep(0.984, 0.980, away));
	float turn = fract(atan(from.y, from.x) / 6.28318 * 18.0 + TIME * 0.12);
	float dash = smoothstep(0.836, 0.840, away) * smoothstep(0.864, 0.860, away) * step(turn, 0.55);
	base = mix(base, color * mix(1.3, 0.8, UV.y), road * 0.45);
	base = mix(base, vec3(0.99, 0.91, 0.765), max(rim, dash) * 0.34);
	if (photo_share > 0.0) {
		vec3 view = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float angle = float(i) * 0.785;
			view += textureLod(photo, UV + vec2(cos(angle), sin(angle) * 1.6) * 0.012, 3.0).rgb;
		}
		base = mix(base, view / 8.0 * 0.62 + color * 0.05 * bands, photo_share);
	}
	COLOR = vec4(base, 1.0);
}
