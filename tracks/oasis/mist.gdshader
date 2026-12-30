shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// Embruns au pied d'une cascade : bouffées tournées vers la caméra, qui gonflent, montent et s'effacent.
uniform vec3 color : source_color = vec3(1.0, 0.86, 0.76);
varying float life;

void vertex() {
	float luck = fract(sin(float(INSTANCE_ID) * 12.99) * 43758.5);
	life = fract(TIME * (0.16 + 0.1 * luck) + luck);
	float size = mix(0.45, 1.5, life);
	vec3 home = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(sin(luck * 40.0) * 3.0 * life, life * 9.0, cos(luck * 40.0) * 3.0 * life);
	float unit = length(MODEL_MATRIX[0].xyz);
	vec3 seen = (VIEW_MATRIX * vec4(home, 1.0)).xyz + vec3(VERTEX.xy * unit * size, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
}

void fragment() {
	float round_ = max(1.0 - length(UV * 2.0 - 1.0), 0.0);
	ALBEDO = color;
	ALPHA = round_ * round_ * 0.34 * smoothstep(0.0, 0.2, life) * (1.0 - life);
}
