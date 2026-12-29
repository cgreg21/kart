shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
// Flocons, pétales, braises, bulles ou spores : un nuage de carrés qui se répète autour de chaque caméra, sans script.
// COLOR : place du grain dans la boîte (r, g, b) et son hasard (a). UV : coin du carré.

uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 box_size = vec3(44.0, 20.0, 44.0);
uniform vec3 drift = vec3(0.6, -1.4, 0.3);
uniform float swing = 0.8;
uniform float size = 0.09;
uniform float spin = 1.0;
uniform float glow = 1.0;
// 0 : rond, 1 : pétale, 2 : bulle.
uniform int shape = 0;
varying float alpha;

void vertex() {
	vec3 seed = COLOR.rgb;
	float luck = COLOR.a;
	vec3 at = seed * box_size + drift * TIME * (0.7 + 0.6 * luck);
	at += vec3(sin(TIME * 0.9 + luck * 40.0), 0.0, cos(TIME * 0.7 + luck * 60.0)) * swing;
	at = mod(at - CAMERA_POSITION_WORLD + box_size * 0.5, box_size) - box_size * 0.5;
	float away = length(at / (box_size * 0.5));
	alpha = smoothstep(1.0, 0.7, away) * smoothstep(0.05, 0.12, away);
	float turn = TIME * spin * (1.0 + luck) + luck * 30.0;
	vec2 corner = (UV - 0.5) * size * (0.6 + 0.8 * luck);
	corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner;
	corner.x *= shape == 1 ? 0.35 + 0.65 * abs(sin(turn * 1.7)) : 1.0;
	VERTEX = CAMERA_POSITION_WORLD + at + INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	float body = smoothstep(1.0, 0.55, r);
	if (shape == 1) body = 1.0 - smoothstep(0.75, 0.9, length(vec2(at.x * 1.5, at.y)) + 0.2 * at.y);
	if (shape == 2) body = smoothstep(1.0, 0.85, r) * (0.25 + 0.75 * smoothstep(0.55, 0.85, r)) + smoothstep(0.3, 0.1, length(at - vec2(-0.35, 0.35)));
	ALBEDO = tint * glow;
	ALPHA = clamp(body, 0.0, 1.0) * alpha;
}
