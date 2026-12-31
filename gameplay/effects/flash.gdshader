shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Éclat bref d'un choc : une étoile de bande dessinée tournée vers la caméra.

/// Temps écoulé (s), durée (s), largeur (m), graine.
instance uniform vec4 state = vec4(0.0, 0.12, 2.0, 0.0);
instance uniform vec3 tint = vec3(1.0, 0.6, 0.2);

void vertex() {
	float ran = state.x / state.y;
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	center *= 1.0 - min(0.12, 0.6 / max(length(center), 0.1)); // Un peu devant ce qui éclate.
	float size = state.z * (0.45 + 0.55 * sqrt(clamp(ran, 0.0, 1.0))) * step(ran, 1.0);
	VERTEX = center + vec3(VERTEX.xy * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	float angle = atan(at.y, at.x) / TAU + state.w;
	float ran = state.x / state.y;
	float spike = abs(fract(angle * 9.0) - 0.5) * 2.0;
	float wide = 0.42 + 0.5 * pow(spike, 1.6) * (0.65 + 0.35 * sin(angle * TAU * 4.0 + state.w * 20.0));
	float body = smoothstep(wide, wide - 0.07, r);
	float hollow = smoothstep(ran * 0.95 - 0.35, ran * 0.95, r + 0.05); // Elle se vide par le centre.
	float veil = body * hollow;
	float heart = smoothstep(wide * 0.8, wide * 0.45, r);
	ALBEDO = mix(tint * 1.25, mix(tint, vec3(1.0), 0.8) * 1.5, heart) * veil;
	ALPHA = veil * 0.9;
}
