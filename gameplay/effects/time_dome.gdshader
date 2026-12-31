shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Dôme du Sablier : une paroi d'ambre où le sable ruisselle et s'amasse au pied, un cadran à douze heures et une aiguille qui balaie.

// De 0 à 1.
instance uniform float power = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

/// Bruit autour du dôme ; `repeats.x` entier, pour qu'il se raccorde.
float grain(float turn, float high, vec2 repeats, float fall, float blur) {
	return textureLod(noise, vec2(turn * repeats.x, high * repeats.y + TIME * fall), blur).r;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float turn = atan(local.x, local.z) / TAU;
	float high = asin(clamp(local.y, -1.0, 1.0)) * 2.0 / PI;
	// Filets de sable, denses en bas : près du sommet, ils se resserreraient en aiguilles.
	float streams = smoothstep(0.4, 0.75, grain(turn, high, vec2(14.0, 0.3), 0.045, 1.5));
	float specks = smoothstep(0.4, 0.66, grain(turn, high, vec2(90.0, 9.0), 0.9, 0.0));
	float sand = streams * mix(0.35, 1.0, specks) * smoothstep(0.92, 0.45, high);
	float top = 0.012 + 0.06 * grain(turn, 0.0, vec2(2.0, 0.0), 0.02, 3.5);
	float heap = smoothstep(top + 0.006, top - 0.006, high);
	// Cadran : un trait par heure, plus long aux quarts.
	float hour = abs(fract(turn * 12.0 + 0.5) - 0.5);
	float quarter = step(abs(fract(turn * 4.0 + 0.5) - 0.5), 0.1);
	float mark = smoothstep(mix(0.03, 0.05, quarter), mix(0.018, 0.036, quarter), hour) * smoothstep(0.13, 0.14, high) * smoothstep(mix(0.2, 0.27, quarter), mix(0.19, 0.26, quarter), high);
	float behind = fract(TIME * 0.09 - turn); // Tours écoulés depuis le passage de l'aiguille.
	float sweep = (0.45 * exp(-behind * 16.0) + 0.55 * smoothstep(0.004, 0.0015, behind)) * smoothstep(0.98, 0.7, high);

	vec3 color = mix(vec3(0.88, 0.36, 0.02), vec3(1.0, 0.62, 0.1), clamp(sand + rim * 0.6, 0.0, 1.0));
	color = mix(color, vec3(1.0, 0.92, 0.58), clamp(mark + sweep * 0.9 + sand * specks * 0.3, 0.0, 1.0));
	color = mix(color, mix(vec3(0.86, 0.5, 0.1), vec3(1.0, 0.82, 0.36), 0.25 * specks + 0.75 * smoothstep(0.0, top, high)), heap);
	float side = FRONT_FACING ? 1.0 : 0.55; // La paroi du fond, ou vue de l'intérieur, reste discrète.
	ALBEDO = color;
	ALPHA = power * clamp(side * (0.13 + 0.6 * rim + 0.5 * sand + 0.8 * mark + 0.7 * sweep) + heap * 0.85, 0.0, 0.93) * smoothstep(-0.09, -0.02, local.y); // Rien sous la route : une route étroite montrerait une boule.
}
