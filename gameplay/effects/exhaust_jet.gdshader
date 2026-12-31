shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled;
// Jet de feu d'un pot d'échappement (ExhaustJet) : un coeur blanc dans une enveloppe teintée, déchirés par un bruit qui file vers l'arrière.
// UV : tour, distance au pot ; COLOR.r : 1 pour le coeur.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
/// Horloge (s), force de 0 à 1, phase, longueur (m).
instance uniform vec4 state = vec4(0.0, 1.0, 0.0, 1.0);
instance uniform vec3 tint = vec3(1.0, 0.5, 0.1);
/// Largeur (m), puis déport de la pointe dans les virages (m).
instance uniform vec2 shape = vec2(0.2, 0.0);

varying flat float core;
varying vec3 round_at;
varying flat vec3 axis;

void vertex() {
	core = COLOR.r;
	axis = normalize(MODELVIEW_MATRIX[2].xyz);
	float y = UV.y;
	vec2 way = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
	round_at = vec3(way, y);
	float lick = textureLod(noise, way * 0.09 + vec2(state.z, y * 0.22 - state.x * 1.5), 0.0).r - 0.5;
	float beat = 1.0 + 0.09 * sin(state.x * 47.0 + state.z * 9.0) + 0.06 * sin(state.x * 71.0);
	float loose = smoothstep(0.08, 0.7, y);
	VERTEX.xy *= shape.x * max(1.0 + lick * 2.6 * loose, 0.1) * mix(0.5, 1.0, state.y);
	VERTEX.z *= state.w * state.y * beat * (1.0 + lick * 0.7 * y);
	VERTEX.x += shape.y * y * y;
	VERTEX.y += 0.12 * state.w * y * y; // La chaleur le relève.
}

void fragment() {
	float y = round_at.z;
	float deep = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); // Épaisseur traversée.
	float big = texture(noise, round_at.xy * 0.12 + vec2(state.z + 0.4, y * 0.34 - state.x * 1.9)).r;
	float small = texture(noise, round_at.xy * 0.3 + vec2(state.z, y * 0.7 - state.x * 3.1)).r;
	float torn = (big - 0.44) * (0.3 + 2.0 * y) + (small - 0.45) * (0.25 + 1.4 * y);
	// Vu dans l'axe, on traverse le jet en longueur : le coeur reste plein et la pointe s'efface devant lui, sinon des trous sombres s'y dessinent.
	float through = pow(clamp(dot(axis, VIEW), 0.0, 1.0), 3.0);
	float heat = deep * (1.0 - 0.55 * y) - torn * 0.9 * (1.0 - through * mix(0.55, 0.85, core)) + 0.4 * through * (1.0 - y) * mix(0.4, 1.0, core);
	float veil = smoothstep(0.06, 0.3, heat) * smoothstep(1.0, 0.8, y) * mix(0.82, 0.95, core) * smoothstep(0.0, 0.25, state.y) * (1.0 - 0.6 * through * smoothstep(0.25, 0.8, y));
	if (veil < 0.01) {
		discard;
	}
	heat = heat * 0.72 + core * (0.7 - 0.62 * y) + 0.2 * through;
	vec3 color = mix(tint * tint * 0.75, tint * 1.15, smoothstep(0.05, 0.4, heat)); // Au carré, la teinte se sature : orange, puis rouge.
	color = mix(color, mix(tint, vec3(1.0), 0.5) * 1.35, smoothstep(0.42, 0.72, heat));
	color = mix(color, vec3(1.55), smoothstep(0.75, 1.05, heat));
	ALBEDO = color * veil;
	ALPHA = min(veil * mix(0.8, 1.1, y), 0.96);
}
