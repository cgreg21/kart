// Filets de lumière au fond de l'eau, sous le niveau de Landmarks.WATER. Le monde sert de repère : ils passent d'une surface à l'autre.
const float WATER_LEVEL = -1.3;

vec3 caustics(sampler2D noise_map, vec3 at, float time) {
	vec2 plane = at.xz + at.y * 0.6;
	float a = texture(noise_map, plane / 16.0 + time * vec2(0.013, 0.008)).r;
	float b = texture(noise_map, plane / 13.0 - time * vec2(0.009, 0.014)).r;
	float web = 1.0 - smoothstep(0.0, 0.055, abs(a - b));
	return vec3(0.55, 1.0, 0.92) * (web * web * 0.55 + 0.05) * smoothstep(WATER_LEVEL, WATER_LEVEL - 0.6, at.y);
}

// Écume (0 à 1) là où une surface sort de l'eau : un liseré qui va et vient, puis une vaguelette qui se retire dessous.
// Peinte sur les berges et non sur l'eau : comparer les profondeurs obligerait à recopier tout l'écran (8 images/s perdues).
float foam(sampler2D noise_map, vec3 at, float time) {
	float height = at.y - WATER_LEVEL;
	if (abs(height) > 0.6) return 0.0;
	float drift = texture(noise_map, at.xz / 19.0 + time * vec2(0.016, 0.009)).r;
	height += (texture(noise_map, at.xz / 5.0 + time * vec2(0.03, -0.02)).r - 0.5) * 0.3 - 0.05 * sin(time * 1.1 + drift * 9.0);
	float edge = 1.0 - smoothstep(0.05, 0.11, abs(height - 0.03));
	float ripple = fract(time * 0.3 + drift * 1.5);
	return max(edge, (1.0 - smoothstep(0.015, 0.05, abs(height + 0.06 + ripple * 0.3))) * (1.0 - ripple));
}
