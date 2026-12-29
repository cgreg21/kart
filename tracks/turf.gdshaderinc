// Couleur de l'herbe (lawn = 1) ou du sable (0) en un point du monde : la même pour le terrain, les chemins et les quais,
// donc les fondus entre surfaces tombent toujours juste. verge_grass.gdshader reprend les deux premières lignes.
vec3 turf(sampler2D noise_map, sampler2D grain_map, vec2 at, vec3 base, vec3 dry, float grassy) {
	vec3 color = mix(base, dry, smoothstep(0.34, 0.7, texture(noise_map, at / 170.0).r) * mix(0.7, 0.45, grassy));
	color *= 0.8 + 0.38 * smoothstep(0.28, 0.74, texture(noise_map, at / 23.0).r);
	vec2 blades = texture(grain_map, at / vec2(3.4, 4.6)).rg * 2.0 - 1.0;
	vec2 close = texture(grain_map, at.yx / vec2(1.1, 1.7)).rg * 2.0 - 1.0;
	color *= 1.0 + (blades.x + blades.y) * mix(0.5, 0.22, grassy) + (close.x - close.y) * mix(0.4, 0.12, grassy);
	// Brins couchés : deux trames étirées et croisées, visibles de près.
	float strands = texture(grain_map, mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * at / vec2(0.42, 1.9)).r
			+ texture(grain_map, mat2(vec2(0.77, -0.64), vec2(0.64, 0.77)) * at / vec2(0.5, 2.3)).r - 1.0;
	return mix(color, color * mix(vec3(0.62, 0.7, 0.55), vec3(1.3, 1.24, 1.1), smoothstep(-0.35, 0.35, strands)), 0.75 * grassy);
}

// Bord irrégulier d'un fondu, en mètres : grandes langues, puis mottes.
float ragged(sampler2D noise_map, sampler2D grain_map, vec2 at) {
	return (texture(noise_map, at / 19.0).r - 0.5) * 3.0 + (texture(noise_map, at / 4.3).r - 0.5) * 1.6 + (texture(grain_map, at / 0.9).r - 0.5) * 0.5;
}
