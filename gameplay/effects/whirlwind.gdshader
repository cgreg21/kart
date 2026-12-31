shader_type spatial;
render_mode cull_back, shadows_disabled, specular_disabled, diffuse_lambert_wrap, depth_draw_never;
// Vent de la Tornade (Whirlwind), haut de 1 : le corps, un nuage qui tourne sous un visage immobile, puis un voile de filets de vent autour.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
/// Peinture du modèle sculpté : seul le visage en est gardé.
uniform sampler2D couleur : source_color, filter_linear_mipmap;
/// Horloge (s), 1 pour le voile, tour où regarde le visage (rad), déport du sommet vers l'arrière.
instance uniform vec4 state = vec4(0.0);
instance uniform vec2 lean = vec2(0.0);

varying vec3 local;

/// Rubans en hélice, larges et doux, déchirés par le bruit. Les tours sont entiers : le motif se raccorde.
float gust(float turn, float y, float turns, float bands, float speed) {
	float torn = textureLod(noise, vec2(turn + state.x * speed, y * 1.3 - state.x * 0.2), 2.6).r - 0.45;
	return 0.5 + 0.5 * sin(TAU * (y * bands - (turn + state.x * speed) * turns) + torn * 9.0);
}

void vertex() {
	local = VERTEX;
	float y = VERTEX.y;
	float turn = atan(VERTEX.x, VERTEX.z) / TAU + state.z / TAU * (1.0 - state.y);
	float puff = textureLod(noise, vec2(turn + state.x * 1.4, y * 0.9 - state.x * 0.5), 2.0).r - 0.45;
	VERTEX.xz *= 1.0 + puff * mix(0.35, 0.7, state.y) * smoothstep(0.0, 0.3, y);
	// Il se tord comme une corde.
	VERTEX.xz += vec2(sin(y * 5.0 - state.x * 7.0), cos(y * 4.2 - state.x * 6.0)) * 0.045 * y * (1.3 - y) + lean * y * y;
}

void fragment() {
	float turn = atan(local.x, local.z) / TAU;
	float y = local.y;
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float broad = gust(turn, y, 1.0, 3.2, 1.3);
	float fine = gust(turn, y, 2.0, 7.0, 1.7);
	float wind = broad * 0.68 + fine * 0.32;
	vec3 tone = mix(vec3(0.07, 0.17, 0.38), vec3(0.27, 0.46, 0.74), smoothstep(0.1, 0.5, wind));
	tone = mix(tone, vec3(0.82, 0.92, 1.0), smoothstep(0.58, 0.95, wind)) * mix(0.8, 1.0, y) * mix(vec3(0.42, 0.55, 0.8), vec3(1.0), smoothstep(0.1, 0.65, facing));
	float veil;
	if (state.y < 0.5) {
		vec3 paint = texture(couleur, UV).rgb;
		// Le corps peint est bleuté ; yeux, sourcils et dents ne le sont pas.
		float face = smoothstep(0.24, 0.12, paint.b - paint.r) * step(0.02, local.z) * smoothstep(0.38, 0.42, y) * smoothstep(0.97, 0.93, y);
		veil = smoothstep(0.03, 0.34, facing + (wind - 0.4) * 0.35) * mix(0.75, 0.97, smoothstep(0.05, 0.35, y));
		veil = max(veil, face);
		tone = mix(tone, paint, face);
	} else {
		float away = abs(mod(turn * TAU - state.z + PI, TAU) - PI);
		float clear = smoothstep(1.25, 0.75, away) * smoothstep(0.36, 0.46, y) * smoothstep(1.0, 0.9, y); // Devant le visage, le voile s'ouvre.
		float strand = smoothstep(0.72, 0.98, fine) * 0.6 + smoothstep(0.8, 1.0, broad) * 0.45;
		veil = strand * smoothstep(0.0, 0.45, facing) * smoothstep(0.0, 0.12, y) * smoothstep(1.0, 0.72, y) * (1.0 - 0.92 * clear);
		tone = mix(tone, vec3(0.95, 0.98, 1.0), 0.7);
	}
	if (veil < 0.01) {
		discard;
	}
	ALBEDO = tone;
	EMISSION = tone * 0.12;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = min(veil, 1.0);
}
