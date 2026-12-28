// Filets de lumière au fond de l'eau, sous le niveau de Landmarks.WATER. Le monde sert de repère : ils passent d'une surface à l'autre.
const float WATER_LEVEL = -1.3;

vec3 caustics(sampler2D noise_map, vec3 at, float time) {
	vec2 plane = at.xz + at.y * 0.6;
	float a = texture(noise_map, plane / 16.0 + time * vec2(0.013, 0.008)).r;
	float b = texture(noise_map, plane / 13.0 - time * vec2(0.009, 0.014)).r;
	float web = 1.0 - smoothstep(0.0, 0.055, abs(a - b));
	return vec3(0.55, 1.0, 0.92) * (web * web * 0.55 + 0.05) * smoothstep(WATER_LEVEL, WATER_LEVEL - 0.6, at.y);
}
