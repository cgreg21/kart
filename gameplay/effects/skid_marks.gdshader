shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Traces de pneus. INSTANCE_CUSTOM.x : heure de pose (s), comparée à `now`.

uniform float now = 0.0;
uniform float life = 14.0;
varying float fade;

void vertex() {
	fade = 1.0 - smoothstep(0.55, 1.0, (now - INSTANCE_CUSTOM.x) / life);
}

void fragment() {
	float profile = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	profile *= 1.0 - 0.35 * smoothstep(0.08, 0.03, abs(UV.x - 0.5)); // Rainure centrale du pneu.
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * profile * fade;
}
