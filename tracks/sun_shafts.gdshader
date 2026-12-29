shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Rayon de soleil sous l'eau : une lame penchée comme la lumière, large de X et haute de Y, qui pivote vers la caméra.

global uniform sampler2D caustic_map : repeat_enable, filter_linear_mipmap_anisotropic;
const vec3 LEAN = vec3(0.45, 1.0, -0.5); // Vers le soleil.
varying float force;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float high = length(MODEL_MATRIX[1].xyz);
	vec3 seen = foot + LEAN * high * 0.5 - CAMERA_POSITION_WORLD;
	vec3 side = normalize(cross(LEAN, seen));
	float sway = sin(TIME * 0.35 + foot.x + foot.z) * 0.7;
	vec3 at = foot + LEAN * high * VERTEX.y + side * (VERTEX.x * wide * mix(1.35, 0.8, VERTEX.y) + sway * (1.0 - VERTEX.y));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	float away = length(seen);
	force = smoothstep(3.0, 9.0, away) * smoothstep(75.0, 35.0, away) * (0.6 + 0.4 * sin(TIME * 0.6 + foot.x * 1.7 + foot.z))
			* step(CAMERA_POSITION_WORLD.y, foot.y + high + 0.2); // Vus d'en dessous seulement.
	UV2 = foot.xz;
}

void fragment() {
	float strands = texture(caustic_map, vec2(UV.x * 0.22 + UV2.x * 0.13 + TIME * 0.012, UV2.y * 0.17 + TIME * 0.02)).g; // Ce que laissent passer les vagues.
	float edge = sin(UV.x * PI);
	edge *= edge * edge;
	ALBEDO = vec3(0.7, 1.0, 0.92);
	ALPHA = edge * smoothstep(0.95, 0.25, UV.y) * smoothstep(0.0, 0.12, UV.y) * (0.25 + 1.6 * strands * strands) * 0.5 * force;
}
