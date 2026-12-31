shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Pièces emportées en rond (Swirl) : ce que la Tornade aspire, ou le sable suspendu sous le dôme du Sablier.
// INSTANCE_CUSTOM : hauteur et tour de départ de 0 à 1, écart à l'axe de 0 à 1, taille (m).

/// Horloge (s), rotation (rad/s), montée (hauteurs par seconde), rotation sur soi (rad/s).
instance uniform vec4 flow = vec4(0.0, 1.0, 0.1, 3.0);
/// Rayon, hauteur (m), puis 1 pour un dôme au lieu d'un entonnoir, et lueur propre.
instance uniform vec4 room = vec4(1.0, 1.0, 0.0, 0.1);

mat3 turned(vec3 a) {
	vec3 c = cos(a);
	vec3 s = sin(a);
	return mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x));
}

void vertex() {
	float y = fract(INSTANCE_CUSTOM.x + flow.x * flow.z * (0.7 + 0.6 * INSTANCE_CUSTOM.z));
	float angle = TAU * INSTANCE_CUSTOM.y + flow.x * flow.y * (1.3 - 0.6 * INSTANCE_CUSTOM.z);
	float wide = room.z > 0.5 ? sqrt(1.0 - y * y) * INSTANCE_CUSTOM.z : (0.28 + 0.85 * y) * (0.75 + 0.6 * INSTANCE_CUSTOM.z);
	mat3 pose = turned(vec3(1.0, 1.7, 0.0) * (flow.x * flow.w + INSTANCE_CUSTOM.y * 40.0));
	float size = INSTANCE_CUSTOM.w * smoothstep(0.0, 0.12, y) * smoothstep(1.0, 0.86, y);
	VERTEX = pose * VERTEX * size + vec3(sin(angle) * wide * room.x, y * room.y, cos(angle) * wide * room.x);
	NORMAL = pose * NORMAL;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * room.w;
	ROUGHNESS = 0.7;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
