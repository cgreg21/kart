shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Profondeur vue du soleil, sur deux canaux de 8 bits (tools/bake_shadows.gd). Route évasée : mêmes parties cachées que road.gdshader.
uniform float range = 100.0;
uniform float flared = 0.0;

void fragment() {
	if (flared > 0.5 && min(UV2.x, UV2.y) < 0.0) discard;
	float d = clamp(-VERTEX.z / range, 0.0, 1.0) * 255.0;
	ALBEDO = vec3(floor(d) / 255.0, fract(d), 0.0);
}
