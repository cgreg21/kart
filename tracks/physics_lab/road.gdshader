shader_type spatial;
render_mode cull_disabled; // Le dessous se voit sur les boucles, vrilles et ponts.
// Bitume, terre ou glace, et marquages. UV.x = distance au centre (m), UV.y = distance parcourue (m).

uniform vec3 base_color : source_color = vec3(0.3, 0.295, 0.3);
uniform vec3 line_color : source_color = vec3(0.95, 0.95, 0.9);
uniform vec3 kerb_color : source_color = vec3(0.85, 0.12, 0.09);
uniform vec3 dust_color : source_color = vec3(0.45, 0.4, 0.3);
uniform float half_width = 7.0;
uniform float marking = 1.0;
// Autre route posée sur le tracé (UV2.x = 1) : elle en prend la couleur et perd ses marquages.
uniform vec3 merge_color : source_color = vec3(0.3);
// Autre route aux raccords fondus : UV2 = débord hors de la chaussée du tracé, puis marge avant la limite de l'évasement (m). Le reste est caché.
uniform float flared = 0.0;
uniform float glow = 0.0;
uniform float surface_roughness = 0.7;
// Habillage (TrackLook) : 0 bitume, 1 dalles de pierre, 2 planches, 3 plaques rivetées, 4 glace, 5 lapis à étoiles d'or.
uniform int kind = 0;
uniform vec3 kerb_light : source_color = vec3(0.95, 0.95, 0.9);
uniform float kerb_width = 0.6;
// Ligne du bord allumée ; noir : simple peinture.
uniform vec3 edge_glow : source_color = vec3(0.0);
uniform float dashes = 1.0;
uniform float borders = 1.0;
// Chevrons peints par groupes de trois.
uniform vec3 arrow_color : source_color = vec3(0.98, 0.82, 0.05);
uniform float arrows = 0.0;
uniform float wetness = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;

#include "res://tracks/caustics.gdshaderinc"
#ifdef SUN_MAP
#include "res://tracks/sun_shade.gdshaderinc"
#endif

// Étoile à huit branches au trait : deux carrés croisés. Rend la distance au contour (m).
float star(vec2 p, float size) {
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	return min(max(abs(p.x), abs(p.y)), max(abs(q.x), abs(q.y))) - size;
}

// Lapis : dalles bleu nuit irisées, étoiles et liserés d'or. Rend la couleur, puis la part d'or.
vec4 lapis(vec3 color, vec2 uv, float wear, float half_road) {
	vec2 size = vec2(1.6, 2.3);
	vec2 cell = uv / size;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	float tint = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);
	vec2 gap = min(fract(cell), 1.0 - fract(cell)) * size;
	float blur = max(fwidth(uv.y), fwidth(uv.x));
	color *= 0.7 + 0.65 * tint;
	color = mix(color, color.brg * 0.9 + color * 0.4, 0.28 * step(0.82, tint)); // Une dalle sur cinq tire sur le violet.
	color *= 1.0 - 0.5 * (1.0 - smoothstep(0.02, 0.05 + blur, min(gap.x, gap.y))) * smoothstep(0.8, 0.2, blur);
	float row = (fract(uv.y / 15.0) - 0.5) * 15.0;
	float large = abs(star(vec2(uv.x, row), 2.35));
	float small = abs(star(vec2(abs(uv.x) - half_road * 0.56, (fract(uv.y / 15.0 + 0.5) - 0.5) * 15.0), 0.85));
	float inlay = 1.0 - smoothstep(0.1, 0.13 + blur, min(large, small + 0.03));
	float trim = 1.0 - smoothstep(0.09, 0.12 + blur, abs(half_road - abs(uv.x) - 1.55));
	float gold = max(inlay, trim) * (0.78 + 0.22 * smoothstep(0.3, 0.6, wear));
	return vec4(mix(color, vec3(0.86, 0.55, 0.19) * (0.8 + 0.4 * wear), gold), gold);
}

// Dalles, planches et plaques : couleur, puis part de joint.
vec4 paving(vec3 color, vec2 uv, float wear, vec2 bumps) {
	vec2 size = kind == 1 ? vec2(2.1, 1.35) : (kind == 2 ? vec2(1000.0, 0.62) : vec2(4.4, 6.0));
	vec2 cell = uv / size;
	if (kind == 1) cell.x += 0.5 * mod(floor(cell.y), 2.0) + 0.17 * sin(floor(cell.y) * 2.4);
	vec2 at = fract(cell);
	vec2 gap = min(at, 1.0 - at) * size;
	float tint = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);
	float wide = kind == 2 ? 0.035 : 0.03;
	float blur = max(fwidth(uv.y), fwidth(uv.x));
	float joint = (1.0 - smoothstep(wide, wide + 0.03 + blur, kind == 2 ? gap.y : min(gap.x, gap.y))) * smoothstep(0.7, 0.15, blur);
	if (kind == 2) {
		float vein = texture(noise, vec2(uv.x / 9.0, uv.y * 1.7 + tint * 7.0)).r;
		color *= 0.8 + 0.32 * tint + 0.5 * (vein - 0.5);
		color = mix(color, color * 0.4 + vec3(0.3, 0.22, 0.14), smoothstep(0.6, 0.68, texture(noise, vec2(uv.x / 14.0 + tint, uv.y / 3.0)).r) * 0.55); // Peinture usée.
	} else {
		color *= (kind == 1 ? 0.74 + 0.5 * tint : 0.92 + 0.14 * tint) * (0.88 + 0.24 * wear) * (1.0 + (bumps.x + bumps.y) * 0.18);
	}
	if (kind == 3) { // Rivets aux coins des plaques.
		vec2 corner = abs(gap - 0.22);
		color *= 1.0 + 0.5 * (1.0 - smoothstep(0.04, 0.08 + blur, length(corner))) * smoothstep(0.2, 0.05, blur);
	}
	return vec4(color, joint);
}

float band(float value, float low, float high) {
	float soft = fwidth(value) + 0.0001;
	return smoothstep(low - soft, low + soft, value) - smoothstep(high - soft, high + soft, value);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef SUN_MAP
	sun_lamp = lamps_at(world, normalize(MODEL_NORMAL_MATRIX * NORMAL));
#endif
}

void fragment() {
#ifdef SUN_MAP
	vec3 plain = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; // Avant le relief de la matière.
#endif
	float across = abs(UV.x);
	float edge = half_width - across;
	if (flared > 0.5 && min(UV2.x, UV2.y) < 0.0) discard;
	float merged = flared > 0.5 ? smoothstep(4.6, 1.0, UV2.x) : smoothstep(0.25, 0.9, UV2.x);
	float paint = marking * (1.0 - merged);
	float inner = edge - (kerb_width - 0.6); // Un vibreur large repousse la ligne et le damier.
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

		vec3 color = mix(base_color, merge_color, merged) * mix(1.0, 0.8 + 0.4 * smoothstep(0.38, 0.62, wide), coarse);
		color *= 1.0 + (bumps.x + bumps.y) * 0.3 * coarse;
		// Granulat : taches larges comme la main et gravillons clairs, puis raccords de goudron.
		vec2 stones = texture(grain, UV.yx / 0.62).rg * 2.0 - 1.0;
		float mottle = texture(noise, UV / 5.5).r;
		float bitumen = kind == 0 ? coarse * paint * (1.0 - step(0.01, glow)) : 0.0;
		color *= 1.0 + bitumen * (smoothstep(0.36, 0.64, mottle) * 0.18 - 0.09 + (stones.x - stones.y) * 0.32);
		float seam = abs(fract(UV.y / 24.0 + 0.012 * (wide - 0.5)) - 0.5) * 24.0;
		color *= 1.0 - bitumen * 0.35 * (1.0 - smoothstep(0.05, 0.14 + fwidth(UV.y), seam));
		float joint_depth = 0.0;
		if (kind > 0 && kind < 4 && glow < 0.01) {
			vec4 laid = paving(mix(base_color, merge_color, merged), UV, wide, bumps);
			joint_depth = laid.a;
			color = laid.rgb * (1.0 - 0.6 * laid.a);
		} else if (kind == 4 && glow < 0.01) { // Glace : rayures de patins et neige poussée sur les bords.
			float scratch = max(texture(noise, vec2(UV.x * 0.7 + 0.10 * UV.y, UV.y / 16.0)).r, texture(noise, vec2(UV.x * 0.6 - 0.16 * UV.y, UV.y / 13.0)).r);
			color = mix(color, vec3(0.8, 0.9, 1.0), smoothstep(0.62, 0.72, scratch) * smoothstep(0.45, 0.62, mottle) * 0.16 + smoothstep(0.42, 0.66, wide) * 0.12);
			color = mix(color, vec3(0.9, 0.95, 1.0), smoothstep(3.2, 0.9, edge + bumps.x * 0.9 + (wide - 0.5) * 6.0) * 0.8);
		}
		float gilt = 0.0;
		if (kind == 5) {
			vec4 laid = lapis(mix(base_color, merge_color, merged), UV, wide, half_width);
			color = laid.rgb;
			gilt = laid.a * (1.0 - merged);
		}
		// Bandes transversales discrètes : elles donnent la sensation de vitesse.
		color *= 1.0 - 0.06 * step(0.5, fract(UV.y / 8.0));
		// Gomme déposée sur les trajectoires, poussière claire au bord.
		float rubber = smoothstep(2.0, 0.4, abs(across - half_width * 0.4)) * smoothstep(0.4, 0.58, streak) * paint * (kind == 2 || kind == 4 ? 0.25 : 1.0);
		color *= 1.0 - 0.3 * rubber;
		color = mix(color, dust_color, smoothstep(2.4, 0.7, edge) * smoothstep(0.42, 0.62, wide + bumps.x * 0.12) * 0.5 * paint * (kind == 0 ? 1.0 : 0.3));

		// Damier de part et d'autre de la chaussée : un repère de vitesse.
		float tiles = mod(floor(UV.y / 0.8) + floor((inner - 1.05) / 0.8), 2.0);
		color *= 1.0 + bitumen * (1.0 - merged) * band(inner, 1.05, 2.65) * (tiles * 0.42 - 0.24) * smoothstep(0.9, 0.3, fwidth(UV.y));
		// Antigravité : dalles jointes, et une file de balises allumées de chaque côté.
		float floating = step(0.01, glow);
		vec2 slab = min(fract(UV / vec2(2.0, 3.0)), 1.0 - fract(UV / vec2(2.0, 3.0))) * vec2(2.0, 3.0);
		color *= 1.0 - floating * (kind == 5 ? 0.0 : 0.35) * (1.0 - smoothstep(0.02, 0.06 + fwidth(UV.y), min(slab.x, slab.y)));
		float strip = band(edge, 1.1, 3.0) * floating * (1.0 - merged);
		color = mix(color, vec3(0.05, 0.2, 0.5), strip);
		vec2 lamp = vec2(edge - 2.05, (fract(UV.y / 5.0) - 0.5) * 5.0);
		lamp.y += abs(lamp.x) * 0.8; // Balise en pointe de flèche.
		float beacon = (1.0 - smoothstep(0.62, 0.7 + fwidth(UV.y) * 0.5, max(abs(lamp.x), abs(lamp.y) * 0.75))) * strip * (1.0 - merged);
		float pulse = 0.55 + 0.45 * sin((UV.y / 5.0 - TIME * 2.0) * 1.2);

		float dash = band(across, -1.0, 0.13) * step(0.5, fract(UV.y / 6.0)) * dashes;
		float border = band(inner, 0.75, 0.95) * borders;
		float worn = 1.0 - 0.35 * smoothstep(0.05, 0.4, bumps.y + (wide - 0.5));
		color = mix(color, line_color, clamp(dash + border, 0.0, 1.0) * paint * worn);

		if (arrows > 0.5) {
			float row = mod(UV.y, 54.0);
			float slant = row + across * 0.62;
			float into = slant - 4.6 * clamp(round((slant - 1.5) / 4.6), 1.0, 3.0);
			// Adouci selon l'UV, qui est continu : `fwidth(into)` tracerait un pointillé à chaque saut d'arrondi.
			float soft = fwidth(UV.y) + 0.62 * fwidth(across) + 0.0001;
			float chevron = smoothstep(0.6 - soft, 0.6, into) * (1.0 - smoothstep(2.4, 2.4 + soft, into)) * step(across, 2.5);
			color = mix(color, arrow_color, chevron * worn * paint * 0.92);
		}

		// Vibreurs : blocs bombés et vernis, séparés par un joint sombre.
		float on_kerb = (1.0 - smoothstep(kerb_width, kerb_width + 0.02, edge)) * paint;
		float block = fract(UV.y / 1.5);
		float joint = 1.0 - smoothstep(0.02, 0.05 + fwidth(UV.y), min(block, 1.0 - block));
		vec3 kerb = mix(kerb_light, kerb_color, step(0.5, fract(UV.y / 3.0))) * (1.0 - 0.35 * joint);
		color = mix(color, kerb, on_kerb);

		ALBEDO = mix(color, vec3(0.97, 1.0, 1.0), foam(noise, world, TIME));
		float sleek = surface_roughness - 0.14 * rubber;
		if (kind == 0 && glow < 0.01) { // Bitume vivant : poli par les pneus, mat et poreux ailleurs, reprises plus sombres et lisses.
			float mended = smoothstep(0.6, 0.63, wide) * paint;
			sleek -= bitumen * (0.09 * smoothstep(0.34, 0.7, streak) + 0.08 * smoothstep(0.35, 0.75, mottle) + 0.05 * mended);
			ALBEDO *= 1.0 - 0.07 * mended;
			ALBEDO *= mix(1.0, 1.0 - 0.3 * exp(-1.6 * max(edge - kerb_width, 0.0)), paint * (1.0 - on_kerb)); // Creux sombre au ras du vibreur.
			ALBEDO *= mix(vec3(1.0), vec3(1.05, 1.0, 0.93), smoothstep(0.35, 0.65, wide)); // Ton chaud ou froid d'une coulée à l'autre.
		}
		float puddle = wetness * smoothstep(0.3, 0.62, mottle * 0.5 + wide * 0.5);
		sleek = mix(sleek, 0.12, max(puddle, wetness * 0.45)) + 0.3 * joint_depth;
		ALBEDO *= 1.0 - 0.35 * wetness;
		if (kind == 5) { // Pierre polie : le couchant y glisse.
			sleek = mix(0.42 + 0.2 * mottle, 0.3, gilt);
			METALLIC = 0.55 * gilt;
		}
		ROUGHNESS = mix(sleek, 0.28, on_kerb);
		SPECULAR = 0.5;
		vec2 slope = bumps * 0.28 * coarse * (1.0 - on_kerb) * (1.0 - 0.75 * wetness);
		slope.x += sign(UV.x) * (0.5 - edge / kerb_width) * 0.9 * on_kerb;
		NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
		EMISSION = line_color * glow * (1.0 - merged) * clamp(dash + border + on_kerb, 0.0, 1.0) + vec3(0.1, 0.9, 1.0) * beacon * pulse;
		EMISSION += edge_glow * border * (1.0 - merged) * 1.6 + edge_glow * 0.1 * exp(-1.1 * max(inner - 0.95, 0.0)) * (1.0 - on_kerb) * paint;
		if (world.y < water_level) {
			EMISSION += caustics(world, 1.0, TIME) * (ALBEDO * 1.8 + 0.3);
			ALBEDO *= dimmed(world);
		}
	}
#ifdef SUN_MAP
	float sun = sunlight(world, plain, -VERTEX.z);
	EMISSION += ALBEDO * lamplight(sun);
	vec2 shade = sun_shaded(vec2(1.0, 0.0), sun);
	AO = shade.x;
	AO_LIGHT_AFFECT = shade.y;
#endif
}
