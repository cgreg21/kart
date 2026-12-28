shader_type spatial;
// Décor : couleur par sommet, teinte par exemplaire. UV.y : balancement au vent (m), donc végétal ; négatif : public qui saute.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 model;
varying float leafy;

void vertex() {
	model = VERTEX;
	leafy = step(0.001, UV.y);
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
	// Touffes de feuilles : une seule projection oblique suffit à cette distance.
	vec2 leaves = (texture(grain, vec2(model.x + model.z * 0.6, model.y - model.z * 0.5) / 5.5).rg * 2.0 - 1.0) * leafy;
	ALBEDO = COLOR.rgb * (1.0 + (leaves.x + leaves.y) * 0.6);
	NORMAL = normalize(NORMAL + vec3(leaves, 0.0) * 0.7);
	// Le soleil traverse un peu le feuillage.
	BACKLIGHT = COLOR.rgb * 0.35 * leafy;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
}
