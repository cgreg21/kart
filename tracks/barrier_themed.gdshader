shader_type spatial;
render_mode cull_disabled;
// Barrières des circuits à thème (TrackLook.Barrier). UV.x = hauteur (m), UV.y = distance (m), UV2.x = face : 0 côté route, 1 dessus, 2 dos.
// Les barrières ajourées ne gardent que la face côté route.

uniform int kind = 1;
uniform float top = 0.7;
uniform vec3 base_color : source_color = vec3(0.4, 0.38, 0.45);
uniform vec3 accent_color : source_color = vec3(0.88, 0.16, 0.14);
uniform vec3 light_color : source_color = vec3(1.0, 0.65, 0.1);
uniform float light = 1.0;
// Écart entre deux poteaux (m), à garder égal à celui de Scenery.posts().
uniform float bay = 5.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

float box(vec2 p, vec2 half_size, float soft) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(-soft, soft, max(d.x, d.y));
}

float clover(vec2 p, float r) {
	return min(length(abs(p) - vec2(r * 0.72, 0.0)), length(abs(p) - vec2(0.0, r * 0.72))) - r * 0.62;
}

void fragment() {
	float y = UV.x;
	float x = UV.y;
	float face = UV2.x;
	float t = clamp(y / top, 0.0, 1.0);
	float soft = fwidth(x) + fwidth(y) + 0.001;
	float far = smoothstep(0.35, 1.2, fwidth(x));
	vec3 color = base_color;
	vec3 glow = vec3(0.0);
	float rough = 0.6;
	float metal = 0.0;
	float bump = 0.35;
	float along = fract(x / bay);
	float from_post = (0.5 - abs(along - 0.5)) * bay;

	if (kind == 1) { // Glissière à panneaux lumineux.
		float third = (fract(x / 3.2) - 0.5) * 3.2;
		float panel = box(vec2(third, y - top * 0.55), vec2(1.05, top * 0.13), soft) * step(face, 0.5);
		float frame = box(vec2(third, y - top * 0.55), vec2(1.25, top * 0.23), soft);
		color = mix(base_color * (0.85 + 0.3 * step(top * 0.86, y)), base_color * 0.45, frame);
		color = mix(color, base_color * 1.35, step(abs(third), 1.6) * step(1.42, abs(third)));
		color = mix(color, light_color, panel);
		glow = light_color * mix(panel, 0.25, far) * 1.5;
		rough = 0.4;
		metal = 0.3;
	} else if (kind == 2) { // Lisses de bois ronds.
		float low = abs(y - top * 0.38);
		float high = abs(y - top * 0.86);
		float r = top * 0.13;
		if (face > 0.5 || min(low, high) > r) discard;
		float round_part = min(low, high) / r;
		float vein = texture(noise, vec2(x / 5.0, y * 1.6)).r;
		color = base_color * (0.75 + 0.6 * vein) * (1.1 - 0.6 * round_part * round_part);
		bump = 0.0;
		rough = 0.85;
	} else if (kind == 3) { // Balustrade à quatre-feuilles éclairés.
		vec2 at = vec2((fract(x / 1.7) - 0.5) * 1.7, y - top * 0.5);
		float hole = clover(at, top * 0.24);
		float open = (1.0 - smoothstep(-soft, soft, hole)) * step(face, 0.5);
		float ring = (1.0 - smoothstep(0.03, 0.05 + soft, abs(hole - 0.04))) * step(face, 0.5);
		float grain_part = texture(noise, vec2(x, y) / 3.0).r;
		color = base_color * (0.8 + 0.4 * grain_part) * (1.0 + 0.3 * ring);
		color *= 1.0 - 0.35 * (1.0 - smoothstep(0.02, 0.05 + soft, abs(y - top * 0.88))) - 0.35 * (1.0 - smoothstep(0.02, 0.05 + soft, abs(y - top * 0.14)));
		color = mix(color, light_color * 0.6, open);
		glow = light_color * mix(open * (1.0 - 0.45 * length(at) / top), 0.2, far) * 1.3;
		rough = 0.75;
	} else if (kind == 4) { // Grillage entre deux cadres, rétroéclairé ou ajouré.
		vec2 cell = vec2(x + y, x - y) / 0.16;
		float wire = smoothstep(0.3, 0.42, max(abs(fract(cell.x) - 0.5), abs(fract(cell.y) - 0.5)));
		wire = mix(wire, 0.55, smoothstep(0.05, 0.2, fwidth(x)));
		float base = step(y, top * 0.3);
		float frame = max(max(step(top * 0.88, y), base), step(from_post, 0.12));
		vec2 lamp_at = vec2((along - 0.5) * bay, y - top * 0.13);
		float lamp = box(lamp_at, vec2(0.42, top * 0.06), soft) * step(face, 0.5);
		color = mix(base_color * mix(0.55, 1.1, wire), base_color, frame);
		color = mix(color, vec3(0.32, 0.31, 0.3), base);
		glow = light_color * lamp * 1.4;
		color = mix(color, light_color, lamp);
		if (light > 1.0) { // Derrière, la fournaise.
			glow += accent_color * (1.0 - frame) * (1.0 - wire) * 1.3 * step(face, 0.5);
			float hazard = step(0.5, fract((x + y) / 0.7)) * base * step(from_post, 0.9);
			color = mix(color, vec3(0.95, 0.62, 0.05), hazard);
		} else if (face > 0.5 && face < 1.5 || frame < 0.5 && (wire < 0.5 || face > 0.5)) {
			discard;
		}
		metal = 0.6 * (1.0 - base);
		rough = 0.4;
	} else if (kind == 5) { // Panneaux à chevrons entre des lisses ou des blocs.
		float cycle = fract(x / 9.6) * 9.6;
		float on = step(cycle, 4.8);
		float wave = fract((x + abs(y - top * 0.5) * 1.1) / 1.2);
		float mark = smoothstep(0.0, soft, wave) * (1.0 - smoothstep(0.5, 0.5 + soft, wave));
		float inside = step(top * 0.16, y) * step(y, top * 0.86) * step(0.18, cycle) * step(cycle, 4.62) * step(face, 0.5);
		color = mix(base_color, mix(base_color * 0.3, accent_color, mark), on * inside);
		if (light > 1.0) { // Entre les panneaux, tubes de la station.
			float rail = min(abs(y - top * 0.42), abs(y - top * 0.72));
			color = mix(color, base_color * (1.3 - rail * 3.0) * step(rail, 0.09), (1.0 - on) * step(top * 0.25, y) * step(face, 0.5));
			vec2 lamp_at = vec2(cycle - 7.2, y - top * 0.1);
			float lamp = box(lamp_at, vec2(0.4, 0.05), soft);
			color = mix(color, light_color, lamp);
			glow = light_color * lamp * 1.5;
		} else {
			color = mix(color, light_color, step(top * 0.9, y)); // Neige sur le dessus.
		}
		rough = 0.5;
	} else if (kind == 6) { // Corde qui pend de poteau en poteau, au-dessus d'une plinthe.
		float sag = top * (0.92 - 0.34 * (1.0 - pow(abs(along * 2.0 - 1.0), 2.0)));
		float r = 0.075;
		float rope = abs(y - sag);
		float plinth = step(y, top * 0.2);
		if (plinth < 0.5 && (rope > r || face > 0.5)) discard;
		float twist = 0.72 + 0.4 * step(0.5, fract((x + (y - sag) * 1.4) / 0.13));
		color = mix(light_color * mix(twist, 0.92, far) * (1.15 - 0.7 * rope / r), base_color, plinth);
		bump = 0.0;
		rough = 0.9;
	} else if (kind == 7) { // Panneaux ailés, cadre de laiton.
		vec2 at = vec2((along - 0.5) * bay, y - top * 0.5);
		float inside = box(at, vec2(bay * 0.5 - 0.35, top * 0.36), soft) * step(face, 0.5);
		float wing = 0.0;
		for (int i = 0; i < 3; i++) {
			float feather = at.y + 0.16 * top - float(i) * top * 0.15 - at.x * 0.16;
			wing = max(wing, box(vec2(at.x - 0.05 * float(i), feather), vec2(0.5 + 0.22 * float(i), top * 0.052), soft));
		}
		color = mix(base_color, mix(accent_color, vec3(0.96, 0.88, 0.74), wing), inside);
		metal = 0.6 * (1.0 - inside);
		rough = 0.4;
	} else if (kind == 8) { // Vagues en écailles, crème sur bleu nuit.
		vec2 at = vec2(x / 2.2, y / top * 1.25);
		float mark = 0.0;
		for (int i = 2; i >= 0; i--) { // Du haut vers le bas : la rangée basse passe devant.
			float row = float(i);
			vec2 center = vec2(floor(at.x + 0.5 * mod(row, 2.0)) + 0.5 - 0.5 * mod(row, 2.0), row * 0.5 - 0.1);
			float d = length((at - center) * vec2(1.0, 0.9));
			if (d < 0.5) {
				mark = 0.0;
				for (int k = 0; k < 2; k++) mark = max(mark, 1.0 - smoothstep(0.022, 0.03 + soft * 0.45, abs(d - 0.46 + float(k) * 0.17)));
			}
		}
		mark = mix(mark, 0.3, far) * step(face, 0.5) * step(y, top * 0.88) * step(0.0, y);
		color = mix(base_color, light_color, mark);
		color = mix(color, accent_color, step(top * 0.92, y));
		rough = 0.45;
	} else if (kind == 9) { // Moucharabieh lumineux entre deux lisses d'or.
		float band_ = smoothstep(top * 0.24, top * 0.24 + soft, y) * (1.0 - smoothstep(top * 0.8 - soft, top * 0.8, y));
		vec2 at = vec2(x, y - top * 0.52) / 0.62;
		vec2 slant = vec2(at.x + at.y, at.x - at.y);
		vec2 cell = abs(fract(slant) - 0.5);
		float lace = smoothstep(0.38, 0.44, max(cell.x, cell.y));
		lace = max(lace, 1.0 - smoothstep(0.03, 0.08, abs(length(fract(slant) - 0.5) - 0.2)));
		lace = mix(lace, 0.45, far);
		float flow = 0.8 + 0.2 * sin(x * 0.5 - TIME * 2.4);
		float inside = band_ * step(face, 0.5);
		color = mix(base_color * (0.85 + 0.25 * texture(noise, vec2(x, y) / 2.0).r), mix(light_color * 0.55, accent_color, lace), inside);
		glow = light_color * inside * mix(1.0, 0.3, lace) * flow * 1.15;
		if (face > 1.5) glow = light_color * band_ * mix(1.0, 0.3, lace) * 0.8;
		metal = 0.5 * (1.0 - inside);
		rough = mix(0.38, 0.3, inside);
	}
	color *= mix(0.55, 1.0, smoothstep(-0.2, 0.3, y)); // Ombre de contact au pied.
	ALBEDO = color;
	EMISSION = glow;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * (t - 0.5) * bump);
}
