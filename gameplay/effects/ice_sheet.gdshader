shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// Verglas du Givre (GroundTrail) : il gagne la route depuis l'axe, se fissure en profondeur, blanchit au bord, puis fond en flaque.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float half_width = 2.4;
// Durée de la glace, de sa fonte et de la flaque qui sèche (s).
uniform float lasting = 11.0;
uniform float melting = 1.2;
uniform float drying = 2.5;

void fragment() {
	float age = now - UV2.y;
	float rough = texture(noise, UV * vec2(0.12, 0.1)).r;
	float fine = texture(noise, UV * 0.6 + 0.37).r;
	float cap = clamp(UV2.x / 1.8, 0.0, 1.0);
	float reach = (1.0 - exp(-age * 5.5)) * sqrt(1.0 - (1.0 - cap) * (1.0 - cap));
	float edge = 0.6 + 0.34 * rough + 0.1 * (fine - 0.3);
	float inside = reach * edge - abs(UV.x) / half_width;
	if (inside < -0.05) {
		discard;
	}
	float melt = smoothstep(lasting - melting * 1.6, lasting, age);
	float ice = smoothstep(0.0, 0.05, inside - melt * (0.35 + 0.5 * fine));
	float wet = smoothstep(0.0, 0.06, inside + 0.04) * smoothstep(0.3, 1.0, melt) * smoothstep(lasting + drying, lasting, age);

	// Fissures vues à travers la glace : elles glissent avec le regard.
	vec3 eye = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), max(dot(VIEW, NORMAL), 0.22));
	vec2 slide = -eye.xy / eye.z;
	float top = texture(cracks, UV * 0.19).r;
	float small = texture(cracks, (UV.yx + slide.yx * 0.05) * 0.47 + 0.3).r;
	float deep = texture(cracks, (UV + slide * 0.2) * 0.27 + 0.5).r;
	float cloud = texture(noise, (UV + slide * 0.3) * 0.15).r;
	float veins = smoothstep(0.03, 0.006, top); // Fêlures nettes et droites, puis de plus fines là où la glace a travaillé.
	veins = max(veins, smoothstep(0.03, 0.0, small) * smoothstep(0.5, 0.62, rough) * 0.8);
	float bruise = smoothstep(0.16, 0.0, top) * 0.28; // Glace blanchie le long des fêlures.
	float veins_deep = smoothstep(0.05, 0.0, deep) * 0.4;
	float rim = smoothstep(0.2, 0.02, inside) * (0.6 + 0.4 * fine);
	float frost = clamp(max(rim, smoothstep(0.56, 0.78, fine) * 0.4) + bruise, 0.0, 1.0);

	vec3 body = mix(vec3(0.05, 0.27, 0.52), vec3(0.24, 0.58, 0.8), smoothstep(0.25, 0.75, cloud));
	body = mix(body, vec3(0.5, 0.8, 0.94), veins_deep);
	body = mix(body, vec3(0.8, 0.92, 0.98), max(veins * 0.9, frost));
	float glint = smoothstep(0.8, 0.95, texture(noise, UV * 2.3 + slide * 0.35).r) * smoothstep(0.4, 0.6, cloud);

	ALBEDO = mix(vec3(0.02, 0.05, 0.08), body, ice);
	EMISSION = (body * 0.1 + vec3(0.8, 0.95, 1.0) * glint * 0.9) * ice;
	ROUGHNESS = mix(0.05, mix(0.14, 0.7, frost), ice);
	SPECULAR = 0.55;
	RIM = 0.0;
	float grazing = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 3.0);
	ALPHA = max(ice * clamp(0.7 + 0.3 * max(frost, veins) + 0.2 * grazing, 0.0, 1.0), wet * 0.42);
}
