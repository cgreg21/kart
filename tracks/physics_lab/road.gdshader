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
varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"

const float KERB = 0.6;

float band(float value, float low, float high) {
	float soft = fwidth(value) + 0.0001;
	return smoothstep(low - soft, low + soft, value) - smoothstep(high - soft, high + soft, value);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
		// Granulat : taches larges comme la main et gravillons clairs, puis raccords de goudron.
		vec2 stones = texture(grain, UV.yx / 0.62).rg * 2.0 - 1.0;
		float mottle = texture(noise, UV / 5.5).r;
		float bitumen = coarse * marking * (1.0 - step(0.01, glow));
		color *= 1.0 + bitumen * (smoothstep(0.36, 0.64, mottle) * 0.18 - 0.09 + (stones.x - stones.y) * 0.32);
		float seam = abs(fract(UV.y / 24.0 + 0.012 * (wide - 0.5)) - 0.5) * 24.0;
		color *= 1.0 - bitumen * 0.35 * (1.0 - smoothstep(0.05, 0.14 + fwidth(UV.y), seam));
		// Bandes transversales discrètes : elles donnent la sensation de vitesse.
		color *= 1.0 - 0.06 * step(0.5, fract(UV.y / 8.0));
		// Gomme déposée sur les trajectoires, poussière claire au bord.
		float rubber = smoothstep(2.0, 0.4, abs(across - half_width * 0.4)) * smoothstep(0.4, 0.58, streak) * marking;
		color *= 1.0 - 0.3 * rubber;
		color = mix(color, dust_color, smoothstep(2.4, 0.7, edge) * smoothstep(0.42, 0.62, wide + bumps.x * 0.12) * 0.5 * marking);

		// Damier de part et d'autre de la chaussée : un repère de vitesse.
		float tiles = mod(floor(UV.y / 0.8) + floor((edge - 1.05) / 0.8), 2.0);
		color *= 1.0 + bitumen * band(edge, 1.05, 2.65) * (tiles * 0.42 - 0.24) * smoothstep(0.9, 0.3, fwidth(UV.y));
		// Antigravité : dalles jointes, et une file de balises allumées de chaque côté.
		float floating = step(0.01, glow);
		vec2 slab = min(fract(UV / vec2(2.0, 3.0)), 1.0 - fract(UV / vec2(2.0, 3.0))) * vec2(2.0, 3.0);
		color *= 1.0 - floating * 0.35 * (1.0 - smoothstep(0.02, 0.06 + fwidth(UV.y), min(slab.x, slab.y)));
		float strip = band(edge, 1.1, 3.0) * floating;
		color = mix(color, vec3(0.05, 0.2, 0.5), strip);
		vec2 lamp = vec2(edge - 2.05, (fract(UV.y / 5.0) - 0.5) * 5.0);
		lamp.y += abs(lamp.x) * 0.8; // Balise en pointe de flèche.
		float beacon = (1.0 - smoothstep(0.62, 0.7 + fwidth(UV.y) * 0.5, max(abs(lamp.x), abs(lamp.y) * 0.75))) * strip;
		float pulse = 0.55 + 0.45 * sin((UV.y / 5.0 - TIME * 2.0) * 1.2);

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

		ALBEDO = mix(color, vec3(0.97, 1.0, 1.0), foam(noise, world, TIME));
		ROUGHNESS = mix(surface_roughness - 0.14 * rubber, 0.35, on_kerb);
		SPECULAR = 0.45;
		vec2 slope = bumps * 0.28 * coarse * (1.0 - on_kerb);
		slope.x += sign(UV.x) * (0.5 - edge / KERB) * 0.9 * on_kerb;
		NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
		EMISSION = line_color * glow * clamp(dash + border + on_kerb, 0.0, 1.0) + vec3(0.1, 0.9, 1.0) * beacon * pulse;
		if (world.y < WATER_LEVEL) EMISSION += caustics(noise, world, TIME);
	}
}
