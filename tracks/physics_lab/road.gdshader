shader_type spatial;
// Marquages procéduraux. UV.x = distance au centre (m), UV.y = distance parcourue (m).

uniform vec3 base_color : source_color = vec3(0.23, 0.24, 0.27);
uniform vec3 line_color : source_color = vec3(0.95, 0.95, 0.9);
uniform vec3 kerb_color : source_color = vec3(0.85, 0.15, 0.12);
uniform float half_width = 7.0;
uniform float marking = 1.0;
uniform float glow = 0.0;
uniform float surface_roughness = 0.85;

float band(float value, float low, float high) {
	float soft = fwidth(value) + 0.0001;
	return smoothstep(low - soft, low + soft, value) - smoothstep(high - soft, high + soft, value);
}

void fragment() {
	float across = abs(UV.x);
	float edge = half_width - across;
	vec3 color = base_color;
	// Bandes transversales discrètes : elles donnent la sensation de vitesse.
	color *= 1.0 - 0.10 * step(0.5, fract(UV.y / 8.0));
	float dash = band(across, -1.0, 0.13) * step(0.5, fract(UV.y / 6.0));
	float border = band(edge, 0.75, 0.95);
	color = mix(color, line_color, clamp(dash + border, 0.0, 1.0) * marking);
	vec3 kerb = mix(line_color, kerb_color, step(0.5, fract(UV.y / 3.0)));
	float on_kerb = (1.0 - smoothstep(0.6, 0.62, edge)) * marking;
	color = mix(color, kerb, on_kerb);
	ALBEDO = color;
	ROUGHNESS = surface_roughness;
	EMISSION = line_color * glow * clamp(dash + border + on_kerb, 0.0, 1.0);
}
