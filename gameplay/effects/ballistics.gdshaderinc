// Chute avec rebonds, calculée d'un coup depuis le départ. `climb` : vitesse vers le haut, `high` : hauteur au-dessus de la route.
// Rend la hauteur et la vitesse verticale à l'instant `t` ; `rest` reçoit l'instant de l'arrêt.
vec2 fall(float t, float climb, float high, float gravity, float bounce, int bounces, out float rest) {
	float impact = sqrt(climb * climb + 2.0 * gravity * high);
	float land = (climb + impact) / gravity;
	rest = land;
	for (int i = 0; i < bounces && t > land; i++) {
		t -= land;
		high = 0.0;
		impact *= bounce;
		climb = impact;
		land = 2.0 * climb / gravity;
		rest += land;
	}
	t = min(t, land);
	return vec2(max(high + climb * t - 0.5 * gravity * t * t, 0.0), climb - gravity * t);
}
