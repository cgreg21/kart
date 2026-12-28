shader_type spatial;
// Flèches lumineuses qui défilent vers l'avant. UV.x : -1 à 1 en travers ; UV.y : mètres vers l'avant.

uniform vec3 arrow_color : source_color = vec3(1.0, 0.7, 0.1);
uniform vec3 base_color : source_color = vec3(0.1, 0.1, 0.14);
uniform float speed = 3.0;
uniform float glow = 0.8;

void fragment() {
	float wave = fract((UV.y + abs(UV.x) * 1.2 - TIME * speed) / 1.7);
	float soft = fwidth(UV.y) / 1.7 + 0.01;
	float arrow = smoothstep(0.0, soft, wave) * (1.0 - smoothstep(0.5, 0.5 + soft, wave)) * (1.0 - smoothstep(0.84, 0.88, abs(UV.x)));
	float rim = smoothstep(0.92, 0.95, abs(UV.x));
	ALBEDO = mix(base_color, arrow_color, max(arrow, rim * 0.7));
	EMISSION = arrow_color * glow * (arrow * (1.0 - 0.7 * wave) + rim * 0.4);
	ROUGHNESS = 0.8; // Mat : le reflet du soleil effacerait les flèches.
	SPECULAR = 0.2;
}
