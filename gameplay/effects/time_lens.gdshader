shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Le temps se déforme derrière la paroi du Sablier : l'image y ondule en cercles lents et se courbe vers le bord.
// Lire l'écran oblige le moteur à le copier : ItemHourglass ne montre cette lentille que de près et de l'extérieur.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
/// Déviation (m).
instance uniform float bend = 1.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

vec3 seen(vec2 at) {
	return textureLod(screen, clamp(at, 0.002, 0.998), 0.0).rgb;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float side = 1.0 - facing * facing;
	// Des ronds qui s'écartent du centre, comme sur l'eau, au ralenti.
	float ring = sin(side * 26.0 - TIME * 2.2) * smoothstep(0.0, 0.15, side) * (1.0 - side);
	vec2 shift = n.xy * (side * side * side * 1.6 + ring * 0.5) + vec2(sin(local.y * 14.0 + TIME * 1.3), 0.0) * 0.07;
	vec2 scale = abs(vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1])) * 0.5 / max(-VERTEX.z, 1.0);
	vec2 move = shift * bend * scale * vec2(-1.0, 1.0);
	ALBEDO = vec3(seen(SCREEN_UV + move * 0.94).r, seen(SCREEN_UV + move).g, seen(SCREEN_UV + move * 1.06).b);
	ALPHA = smoothstep(0.0, 0.02, local.y);
}
