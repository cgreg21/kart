// Houle : quatre trains de vagues qui se croisent et se renforcent par endroits. Partagée par l'eau (water.gdshaderinc)
// et par ce qui flotte (sculpt_motion.gdshaderinc) : un bateau monte avec la vague qui passe dessous.
// Rend la hauteur (m) ; `slope` : pente ; `push` : glissement horizontal, qui pince les crêtes et creuse les creux.
float swell_at(vec2 at, float time, out vec2 slope, out vec2 push) {
	const vec4 wave[4] = {vec4(0.85, 0.53, 0.29, 0.30), vec4(0.33, 0.94, 0.47, 0.19), vec4(-0.62, 0.78, 0.78, 0.11), vec4(0.97, -0.24, 1.25, 0.065)}; // Direction, 2 pi / longueur (1/m), hauteur (m).
	float gather = 0.8 + 0.45 * sin(at.x * 0.043 + time * 0.23) * sin(at.y * 0.037 - time * 0.19); // Groupes de vagues.
	at += vec2(sin(at.y * 0.031 + time * 0.07) + sin(at.y * 0.013 + 1.3), sin(at.x * 0.027 - time * 0.05) + sin(at.x * 0.011 + 0.4)) * 7.0; // Fronts courbes : sans cela, une trame se voit de haut.
	float height = 0.0;
	slope = vec2(0.0);
	push = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		float turn = dot(wave[i].xy, at) * wave[i].z - time * sqrt(9.8 * wave[i].z) * 0.85 + float(i) * 1.7;
		float high = wave[i].w * gather;
		height += sin(turn) * high;
		slope += wave[i].xy * cos(turn) * high * wave[i].z;
		push += wave[i].xy * cos(turn) * high * 0.9;
	}
	return height;
}
