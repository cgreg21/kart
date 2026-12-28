shader_type spatial;
render_mode cull_disabled; // Le dessous se voit sur les boucles, vrilles et ponts.
// Bitume, terre ou glace, et marquages. UV.x = distance au centre (m), UV.y = distance parcourue (m).

uniform vec3 base_color : source_color = vec3(0.3, 0.295, 0.3);
uniform vec3 line_color : source_color = vec3(0.95, 0.95, 0.9);
uniform vec3 kerb_color : source_color = vec3(0.85, 0.12, 0.09);
uniform vec3 dust_color : source_color = vec3(0.45, 0.4, 0.3);
uniform float half_width = 7.0;
uniform float marking = 1.0;
uniform float glow = 0.0;
uniform float surface_roughness = 0.7;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;

const float KERB = 0.6;

float band(float value, float low, float high) {
	float soft = fwidth(value) + 0.0001;
	return smoothstep(low - soft, low + soft, value) - smoothstep(high - soft, high + soft, value);
}

void fragment() {
	float across = abs(UV.x);
	float edge = half_width - across;
	if (!FRONT_FACING) { // Caissons entre des poutres, filet lumineux sous les parties antigravité.
		float rail = abs(across - half_width * 0.55);
		float beam = 1.0 - step(0.35, min(rail, abs(fract(UV.y / 6.0) - 0.5) * 6.0));
		float floating = step(0.01, glow);
		ALBEDO = mix(mix(vec3(0.42, 0.41, 0.39), base_color * 1.6, floating), vec3(0.75, 0.77, 0.8), beam * 0.6);
		ROUGHNESS = 0.7;
		EMISSION = vec3(0.25, 0.75, 1.0) * band(rail, -1.0, 0.12) * floating;
	} else {
		vec2 bumps = texture(grain, UV / 1.7).rg * 2.0 - 1.0;
		float wide = texture(noise, UV / 45.0).r;
		float streak = texture(noise, vec2(UV.x / 11.0, UV.y / 160.0)).r;
		float coarse = smoothstep(0.25, 0.7, surface_roughness); // La glace reste lisse.

		vec3 color = base_color * mix(1.0, 0.8 + 0.4 * smoothstep(0.38, 0.62, wide), coarse);
		color *= 1.0 + (bumps.x + bumps.y) * 0.3 * coarse;
		// Bandes transversales discrètes : elles donnent la sensation de vitesse.
		color *= 1.0 - 0.06 * step(0.5, fract(UV.y / 8.0));
		// Gomme déposée sur les trajectoires, poussière claire au bord.
		float rubber = smoothstep(2.0, 0.4, abs(across - half_width * 0.4)) * smoothstep(0.4, 0.58, streak) * marking;
		color *= 1.0 - 0.3 * rubber;
		color = mix(color, dust_color, smoothstep(2.4, 0.7, edge) * smoothstep(0.42, 0.62, wide + bumps.x * 0.12) * 0.5 * marking);

		float dash = band(across, -1.0, 0.13) * step(0.5, fract(UV.y / 6.0));
		float border = band(edge, 0.75, 0.95);
		float worn = 1.0 - 0.35 * smoothstep(0.05, 0.4, bumps.y + (wide - 0.5));
		color = mix(color, line_color, clamp(dash + border, 0.0, 1.0) * marking * worn);

		// Vibreurs : blocs bombés et vernis, séparés par un joint sombre.
		float on_kerb = (1.0 - smoothstep(KERB, KERB + 0.02, edge)) * marking;
		float block = fract(UV.y / 1.5);
		float joint = 1.0 - smoothstep(0.02, 0.05 + fwidth(UV.y), min(block, 1.0 - block));
		vec3 kerb = mix(line_color, kerb_color, step(0.5, fract(UV.y / 3.0))) * (1.0 - 0.35 * joint);
		color = mix(color, kerb, on_kerb);

		ALBEDO = color;
		ROUGHNESS = mix(surface_roughness - 0.14 * rubber, 0.35, on_kerb);
		SPECULAR = 0.45;
		vec2 slope = bumps * 0.28 * coarse * (1.0 - on_kerb);
		slope.x += sign(UV.x) * (0.5 - edge / KERB) * 0.9 * on_kerb;
		NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
		EMISSION = line_color * glow * clamp(dash + border + on_kerb, 0.0, 1.0);
	}
}
