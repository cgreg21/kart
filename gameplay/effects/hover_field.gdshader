shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lumière de l'antigravité, un seul mesh par kart (HoverField) : nappe au sol, champ entre roue et route, ruban derrière la roue, onde de choc.
// COLOR.r : pièce (0 nappe, 1/3 champ, 2/3 ruban, 1 onde de choc) ; COLOR.g : roue, sur 3. UV2 : centre de la roue.

uniform vec3 tint = vec3(0.15, 0.8, 1.0);
uniform vec3 edge = vec3(0.5, 0.22, 1.0);
// Repli de chaque roue, de 0 à 1.
uniform vec4 folds = vec4(0.0);
// Hauteur du sol dans le repère du kart, qui flotte (m).
uniform float ground = 0.0;
// Vitesse, de 0 à 1 ; courbure des rubans en virage ; onde de choc, de 1 à 0.
uniform float speed = 0.0;
uniform float bend = 0.0;
uniform float shock = 0.0;
uniform float flow = 0.0;

varying flat int kind;
varying float power;

void vertex() {
	kind = int(COLOR.r * 3.0 + 0.5);
	power = kind == 3 ? 1.0 : clamp(folds[int(COLOR.g * 3.0 + 0.5)], 0.0, 1.0);
	vec2 center = UV2;
	if (kind == 0) {
		VERTEX.xz = center + (VERTEX.xz - center) * mix(0.35, 1.0, power);
		VERTEX.y += ground;
	} else if (kind == 1) {
		VERTEX.xz = center + (VERTEX.xz - center) * mix(0.6, 1.0, power);
		VERTEX.y = mix(ground + 0.02, VERTEX.y, UV.y);
	} else if (kind == 2) {
		float along = UV.y;
		VERTEX.z = center.y + (VERTEX.z - center.y) * speed * power;
		VERTEX.x += bend * along * along;
	} else {
		VERTEX.y += ground;
		vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
		VERTEX = mix(VERTEX, eye, 0.07) * step(0.001, shock); // Avancée vers l'oeil, sans changer à l'écran : une route qui se tord l'avalerait.
	}
}

void fragment() {
	float light = 0.0;
	float outer = 0.0;
	if (kind == 0) {
		float d = length(UV);
		float angle = atan(UV.y, UV.x);
		float fade = smoothstep(1.0, 0.55, d);
		float rim = smoothstep(0.09, 0.0, abs(d - 0.56));
		float wave = fract(d * 2.6 - TIME * 1.7);
		float ripples = smoothstep(0.72, 0.9, wave) * smoothstep(1.0, 0.94, wave) * smoothstep(0.5, 0.65, d);
		float swirl = 0.7 + 0.3 * sin(angle * 3.0 + d * 7.0 - TIME * 9.0);
		light = 0.32 * fade * swirl + 0.95 * rim + 0.8 * ripples * fade;
		outer = smoothstep(0.5, 0.95, d);
	} else if (kind == 1) {
		float rays = 0.5 + 0.5 * sin(UV.x * TAU * 9.0 + UV.y * 3.0 - TIME * 7.0);
		rays *= 0.6 + 0.4 * sin(UV.x * TAU * 4.0 + TIME * 5.0);
		float foot = smoothstep(0.35, 0.0, UV.y) * 0.35;
		float neon = smoothstep(0.8, 1.0, UV.y);
		light = 0.1 + 0.42 * rays * (1.0 - 0.5 * UV.y) + foot + neon * 1.1;
		outer = 0.6 * (1.0 - UV.y);
	} else if (kind == 2) {
		float across = abs(UV.x * 2.0 - 1.0);
		float core = smoothstep(1.0, 0.0, across);
		float pulse = 0.65 + 0.35 * sin(UV.y * 14.0 - flow * 3.0);
		light = core * core * pow(1.0 - UV.y, 1.6) * pulse * 1.3 * smoothstep(0.25, 0.7, speed);
		outer = clamp(UV.y * 1.3 + across * 0.3, 0.0, 1.0);
	} else {
		float d = length(UV);
		float at = 1.0 - shock * shock;
		light = smoothstep(0.16, 0.0, abs(d - at * 0.92)) * shock * 1.6;
		outer = 0.4 * at;
	}
	vec3 color = mix(tint, edge, outer);
	ALBEDO = mix(color, vec3(1.0), smoothstep(0.9, 1.6, light) * 0.6) * light;
	ALPHA = power;
}
