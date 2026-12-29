shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Faisceau de phare : dense au cœur, nul sur les bords et au bout. COLOR.a : force le long du faisceau.

uniform vec3 tint : source_color = vec3(1.0, 0.9, 0.62);
uniform float strength = 0.1;

void fragment() {
	float core = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint;
	ALPHA = COLOR.a * core * core * core * strength;
}
