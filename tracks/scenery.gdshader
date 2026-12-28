shader_type spatial;
// Décor : couleur par sommet, teinte par exemplaire. UV.y : balancement au vent (m) ; négatif : public qui saute.

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	if (UV.y > 0.0) {
		float phase = TIME * 1.7 + origin.x * 0.13 + origin.z * 0.17 + VERTEX.y * 0.35 + VERTEX.x * 0.5;
		VERTEX.xz += vec2(sin(phase), cos(phase * 0.8)) * UV.y;
	} else if (UV.y < 0.0) {
		vec2 seat = floor(vec2(VERTEX.x / 1.5, VERTEX.z / 1.6) + 0.5);
		VERTEX.y -= abs(sin(TIME * 5.0 + seat.x * 2.4 + seat.y * 1.7)) * UV.y;
	}
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
