shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform;
// Débris d'une explosion (Explosion). Repère de chacun : X = vitesse de départ, Y = haut, long comme sa taille, Z = axe de rotation, long comme sa vitesse (rad/s).
// INSTANCE_CUSTOM : durée (s), hauteur du départ (m), graine, instant du départ (s).

instance uniform float now = 0.0;
/// 0 : il rebondit ; 1 : il s'écrase en flaque ; 2 : il plane.
instance uniform float manner = 0.0;
/// Rugosité, puis lueur propre.
instance uniform vec2 look = vec2(0.5, 0.1);
#include "res://gameplay/effects/ballistics.gdshaderinc"

mat3 turn(vec3 axis, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 t = axis * (1.0 - c);
	return mat3(vec3(t.x * axis.x + c, t.x * axis.y + s * axis.z, t.x * axis.z - s * axis.y),
			vec3(t.x * axis.y - s * axis.z, t.y * axis.y + c, t.y * axis.z + s * axis.x),
			vec3(t.x * axis.z + s * axis.y, t.y * axis.z - s * axis.x, t.z * axis.z + c));
}

void vertex() {
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 up = MODEL_MATRIX[1].xyz / size;
	vec3 own = MODEL_MATRIX[0].xyz;
	float spin = length(MODEL_MATRIX[2].xyz);
	vec3 axis = MODEL_MATRIX[2].xyz / max(spin, 0.001);
	float climb = dot(own, up);
	vec3 flat_way = own - up * climb;
	float life = INSTANCE_CUSTOM.x;
	float t = now - INSTANCE_CUSTOM.w;
	float gone = smoothstep(life, life * 0.8, t) * step(t, life);
	float rest;
	float height;
	vec3 shape = VERTEX;
	vec3 facing = NORMAL;
	if (manner < 1.5) {
		height = fall(t, climb, INSTANCE_CUSTOM.y, 19.0, 0.42, manner > 0.5 ? 0 : 3, rest).x;
	} else { // Plume, confetti : freiné par l'air, il descend en se balançant.
		rest = life;
		height = max(INSTANCE_CUSTOM.y + climb * (1.0 - exp(-3.0 * t)) / 3.0 - 0.75 * t * t, 0.0);
		flat_way += cross(up, normalize(flat_way + vec3(0.001))) * sin(t * 5.0 + INSTANCE_CUSTOM.z * TAU) * 1.4;
	}
	float moving = min(t, rest);
	float drag = manner > 1.5 ? 2.6 : 0.7;
	mat3 pose = turn(axis, spin * moving * (manner > 1.5 ? 0.35 : 1.0));
	shape = pose * shape;
	facing = pose * facing;
	if (manner > 0.5 && manner < 1.5) { // Il s'étire en vol, puis s'étale.
		float spread = smoothstep(0.0, 0.09, t - rest);
		float along = dot(shape, up);
		shape += up * along * (0.35 * (1.0 - spread) - 0.82 * spread) + (shape - up * along) * 0.95 * spread;
		facing = normalize(mix(facing, up, 0.7 * spread));
	}
	vec3 at = MODEL_MATRIX[3].xyz + flat_way * (1.0 - exp(-drag * moving)) / drag + up * (height - INSTANCE_CUSTOM.y + size * 0.2);
	vec3 center = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	VERTEX = center + mat3(VIEW_MATRIX) * shape * size * gone * smoothstep(0.8, 2.2, -center.z);
	NORMAL = normalize(mat3(VIEW_MATRIX) * facing);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = look.x;
	EMISSION = COLOR.rgb * look.y;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
