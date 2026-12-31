shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled;
// Flammes en volume (ItemFire) : un coeur brûlant dans une enveloppe translucide, déformés et rongés par un bruit qui monte. Plus on voit
// de feu en épaisseur, plus il est clair et dense. UV : tour, hauteur ; COLOR.r : 1 pour le coeur.
// INSTANCE_CUSTOM : instant où elle s'allume (s), phase, durée (s).

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;

varying flat vec2 seed;
varying flat float core;
varying vec3 round_at; // Direction autour de l'axe, et hauteur.
varying float power;

void vertex() {
	float age = now - INSTANCE_CUSTOM.r;
	float phase = INSTANCE_CUSTOM.g * TAU;
	seed = vec2(INSTANCE_CUSTOM.g * 7.3, INSTANCE_CUSTOM.g * 3.1);
	core = COLOR.r;
	float y = UV.y;
	vec2 way = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
	round_at = vec3(way, y);
	// Elle jaillit plus haut que sa taille, puis se couche.
	power = clamp(age / 0.14, 0.0, 1.0) * smoothstep(INSTANCE_CUSTOM.b, INSTANCE_CUSTOM.b - 1.0, age);
	float size = power * (1.0 + 0.5 * exp(-age * 7.0));
	float lick = textureLod(noise, way * 0.07 + vec2(0.0, y * 0.16 - now * 0.5) + seed, 0.0).r - 0.5;
	float drift = textureLod(noise, vec2(y * 0.12 - now * 0.33, INSTANCE_CUSTOM.g) + seed.yx, 0.0).r - 0.5;
	float beat = 1.0 + 0.1 * sin(now * 12.0 + phase) + 0.07 * sin(now * 19.0 + phase * 3.0);
	VERTEX.xz *= max(1.0 + lick * 3.0 * smoothstep(0.05, 0.6, y), 0.12) * mix(0.6, 1.0, power);
	VERTEX.xz += vec2(drift, 0.6 * drift + 0.12 * sin(now * 5.0 + phase + y * 3.0)) * 1.7 * y * y;
	VERTEX.y *= size * beat * (1.0 + lick * 0.5 * y);
	VERTEX *= step(0.001, size);
}

vec3 burn(float heat) {
	vec3 color = mix(vec3(0.6, 0.045, 0.0), vec3(0.88, 0.1, 0.004), smoothstep(0.0, 0.25, heat));
	color = mix(color, vec3(1.08, 0.24, 0.012), smoothstep(0.2, 0.48, heat));
	color = mix(color, vec3(1.22, 0.55, 0.04), smoothstep(0.45, 0.74, heat));
	color = mix(color, vec3(1.35, 0.98, 0.26), smoothstep(0.74, 0.98, heat));
	return mix(color, vec3(1.5, 1.4, 0.85), smoothstep(1.0, 1.25, heat));
}

void fragment() {
	float y = round_at.z;
	float deep = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); // Épaisseur traversée.
	float big = texture(noise, round_at.xy * 0.1 + vec2(0.0, y * 0.28 - now * 0.62) + seed.yx).r;
	float small = texture(noise, round_at.xy * 0.26 + vec2(0.37, y * 0.62 - now * 1.15) + seed).r;
	// Langues et creux : le feu est rongé jusqu'au coeur, de plus en plus vers la pointe.
	float torn = (big - 0.44) * (1.3 + 1.3 * y) + (small - 0.45) * (0.8 + 1.1 * y);
	float heat = deep * (1.0 - 0.62 * y) - torn * 0.9;
	float foot = smoothstep(0.0, 0.2, y + 0.06 * small);
	float near = smoothstep(0.7, 2.4, -VERTEX.z); // Contre la caméra, on ne verrait que des pans.
	float veil = smoothstep(0.07, mix(0.34, 0.2, y), heat) * near * foot * smoothstep(1.0, 0.82, y) * power * mix(0.8, 0.95, core);
	if (veil < 0.01) {
		discard;
	}
	heat = heat * mix(0.62, 0.72, core) + core * (0.46 - 0.62 * y);
	ALBEDO = burn(heat) * veil;
	ALPHA = min(veil * mix(0.82, 1.3, y), 0.96); // Vers la pointe, un bord mince cache le ciel, sinon il vire au rose ; en bas, il laisse voir le coeur.
}
