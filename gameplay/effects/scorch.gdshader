shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Route brûlée par le Piment (GroundTrail) : croûte noircie en relief, braises au fond des fissures, lueur des flammes. Elle refroidit, puis s'efface.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float half_width = 2.0;
// Durée des flammes, puis de la suie (s).
uniform float burning = 4.5;
uniform float cooling = 5.0;

void fragment() {
	float age = now - UV2.y;
	float rough = texture(noise, UV * vec2(0.16, 0.13)).r;
	float fine = texture(noise, UV * 0.55).r;
	float cap = clamp(UV2.x / 1.5, 0.0, 1.0);
	float reach = smoothstep(0.0, 0.35, age) * sqrt(1.0 - (1.0 - cap) * (1.0 - cap));
	float across = abs(UV.x) / half_width;
	float lit = smoothstep(0.0, 0.2, age) * smoothstep(burning + 0.3, burning - 0.9, age);
	float inside = reach * (0.45 + 0.42 * rough + 0.14 * fine) - across;
	float soot = smoothstep(0.0, 0.2, inside) * (0.8 + 0.2 * fine) * smoothstep(burning + cooling, burning + cooling * 0.35, age);
	// Plaques bombées entre les fissures : flanc éclairé d'un côté, à l'ombre de l'autre.
	vec2 at = UV * 0.3 + (rough - 0.5) * 0.05;
	float plate = texture(cracks, at).r;
	float slope = plate - texture(cracks, at + vec2(0.012, 0.009)).r;
	float dome = smoothstep(0.03, 0.4, plate);
	vec3 crust = vec3(0.022, 0.016, 0.015) * (0.5 + dome) + vec3(0.16, 0.12, 0.1) * clamp(slope * 2.2, 0.0, 1.0) * dome;
	// Braises vues au fond : elles glissent sous la croûte avec le regard.
	vec3 eye = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), max(dot(VIEW, NORMAL), 0.25));
	float bed = texture(cracks, at - eye.xy / eye.z * 0.018).r;
	float heat = smoothstep(burning + cooling * 0.75, burning * 0.6, age + rough * 2.2) * smoothstep(0.02, 0.28, inside);
	float pulse = 0.7 + 0.3 * sin(now * 4.0 + rough * 30.0);
	float open = smoothstep(0.17, 0.05, plate); // Ouverture de la fissure en surface.
	float ember = open * smoothstep(0.2, 0.0, bed) * heat * pulse;
	float halo = smoothstep(0.42, 0.04, plate) * heat;
	vec3 glow = mix(vec3(1.0, 0.1, 0.01), vec3(1.7, 0.75, 0.14), ember) * ember * 1.3 + vec3(0.55, 0.07, 0.01) * halo * halo * 0.5;
	// Les flammes éclairent la route, un peu au-delà de la suie.
	float flicker = 0.8 + 0.2 * sin(now * 17.0 + UV.y * 1.3) * sin(now * 11.0 - UV.y * 0.7);
	glow += vec3(0.95, 0.27, 0.03) * 0.34 * lit * flicker * pow(clamp(reach - across, 0.0, 1.0), 1.3) * (0.45 + 0.75 * dome);
	ALBEDO = crust * soot + glow;
	ALPHA = soot;
}
