shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Comète : par-dessus le kart et son pilote, des bandes arc-en-ciel qui filent vers l'arrière et un liseré éclatant.

// De 0 à 1 ; clignote sur la fin.
uniform float power = 1.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX += NORMAL * 0.012;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.0);
	float flow = local.z * 0.9 - TIME * 2.6 + local.y * 0.5;
	vec3 hue = 0.5 + 0.5 * cos(6.2832 * (flow + vec3(0.0, 0.33, 0.67)));
	float band = 0.55 + 0.45 * sin(flow * 12.0);
	ALBEDO = mix(hue * (0.75 + 0.45 * band), vec3(1.25), 0.6 * rim);
	ALPHA = (0.42 + 0.16 * band + 0.4 * rim) * power;
}
