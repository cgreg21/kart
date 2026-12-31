class_name KartStats
extends Resource
## Tous les réglages de conduite. Provenance des valeurs : docs/REFERENCE_MK8DX.md.
## [M] = mesurée sur vidéo, [D] = documentée par la communauté (convertie), [E] = estimée, à calibrer.

@export_group("Vitesse")
## [E] Échelle choisie pour un kart de 2 m ; la référence n'a pas d'équivalent en mètres.
@export_range(5.0, 80.0, 0.1, "suffix:m/s") var max_speed: float = 29.0
## [D] Rapprochement relatif de la vitesse cible.
@export_range(0.1, 3.0, 0.01, "suffix:/s") var acceleration_response: float = 0.75
## [D] Plafond d'accélération.
@export_range(1.0, 60.0, 0.1, "suffix:m/s²") var acceleration_limit: float = 21.0
## [E] Vise légèrement au-delà du maximum pour l'atteindre réellement.
@export_range(1.0, 1.2, 0.005) var acceleration_overshoot: float = 1.04
## [E]
@export_range(0.0, 5.0, 0.01, "suffix:/s") var rolling_resistance: float = 0.7
## [E]
@export_range(1.0, 100.0, 0.5, "suffix:m/s²") var brake_deceleration: float = 32.0
## [E]
@export_range(1.0, 30.0, 0.1, "suffix:m/s") var reverse_speed: float = 9.0
## [E] Retour à la vitesse normale après un boost.
@export_range(0.1, 10.0, 0.1, "suffix:/s") var overspeed_response: float = 1.6
## [E] Ralentissement en entrant hors-piste.
@export_range(0.1, 10.0, 0.1, "suffix:/s") var offroad_response: float = 3.5
## [E] Part de la gravité ressentie dans les pentes.
@export_range(0.0, 1.0, 0.01) var slope_influence: float = 0.12

@export_group("Direction")
## [E] Vitesse de lacet à basse vitesse, puis à vitesse maximale.
@export_range(10.0, 180.0, 1.0, "suffix:°/s") var steer_rate_low: float = 80.0
@export_range(10.0, 180.0, 1.0, "suffix:°/s") var steer_rate_high: float = 42.0
## [E] Rayon de braquage minimal : empêche de pivoter sur place.
@export_range(0.5, 20.0, 0.1, "suffix:m") var min_turn_radius: float = 4.5
## [E] Part de la direction conservée en l'air.
@export_range(0.0, 1.0, 0.01) var air_steer_factor: float = 0.4

@export_group("Adhérence")
## [D] Glisse de 0,75 par image, interprétée comme un amortissement latéral.
@export_range(0.5, 40.0, 0.1, "suffix:/s") var grip: float = 17.0
## [E]
@export_range(0.0, 40.0, 0.1, "suffix:/s") var air_grip: float = 1.5
## [E] Part de la vitesse latérale rendue en vitesse avant (1 = virage sans perte).
@export_range(0.0, 1.0, 0.01) var turn_speed_retention: float = 0.55
@export_range(0.0, 1.0, 0.01) var drift_speed_retention: float = 0.97

@export_group("Dérapage")
## [D] Vitesses relatives minimales pour amorcer puis maintenir le dérapage.
@export_range(0.0, 1.0, 0.01) var drift_min_speed_ratio: float = 0.55
@export_range(0.0, 1.0, 0.01) var drift_keep_speed_ratio: float = 0.5
## [E] Impulsion du saut.
@export_range(0.0, 12.0, 0.1, "suffix:m/s") var hop_speed: float = 4.4
## [E] Braquage minimal pour choisir le sens.
@export_range(0.05, 1.0, 0.01) var drift_steer_threshold: float = 0.25
## [E] Délai toléré après l'appui pour choisir un sens.
@export_range(0.1, 1.0, 0.01, "suffix:s") var drift_direction_window: float = 0.5
@export_range(0.02, 1.0, 0.01, "suffix:s") var drift_engage_time: float = 0.22
@export_range(0.02, 1.0, 0.01, "suffix:s") var drift_recover_time: float = 0.25
## [E] Vitesse de lacet : contre-braquage / neutre / vers l'intérieur.
@export_range(0.0, 180.0, 1.0, "suffix:°/s") var drift_rate_wide: float = 16.0
@export_range(0.0, 180.0, 1.0, "suffix:°/s") var drift_rate_neutral: float = 40.0
@export_range(0.0, 180.0, 1.0, "suffix:°/s") var drift_rate_tight: float = 72.0
## [E] Angle entre le châssis et la trajectoire, mêmes positions du stick.
@export_range(0.0, 80.0, 1.0, "suffix:°") var drift_angle_wide: float = 10.0
@export_range(0.0, 80.0, 1.0, "suffix:°") var drift_angle_neutral: float = 17.0
@export_range(0.0, 80.0, 1.0, "suffix:°") var drift_angle_tight: float = 24.0
@export_range(1.0, 30.0, 0.1, "suffix:/s") var drift_angle_response: float = 9.0
## [E]
@export_range(0.5, 40.0, 0.1, "suffix:/s") var drift_grip: float = 8.0
## [E] À la sortie, part de l'angle de glisse qui réoriente la trajectoire.
@export_range(0.0, 1.0, 0.01) var drift_exit_alignment: float = 0.35

@export_group("Mini-turbo")
## [D] 2 unités par image à 60 Hz, 5 si le stick est tenu vers l'intérieur.
@export var charge_rate_slow: float = 120.0
@export var charge_rate_fast: float = 300.0
## [D] La référence exige une valeur « légèrement supérieure » à 0,5 ; valeur exacte inconnue.
@export_range(0.0, 1.0, 0.01) var charge_fast_threshold: float = 0.55
## [D] Seuils de charge bleu, orange, violet.
@export var charge_thresholds: PackedFloat32Array = [256.0, 542.0, 828.0]
@export var mini_turbos: Array[BoostSpec] = []
@export var trick_boost: BoostSpec

@export_group("Air et sol")
## [E]
@export_range(1.0, 100.0, 0.5, "suffix:m/s²") var gravity: float = 34.0
@export_range(1.0, 100.0, 1.0, "suffix:m/s") var max_fall_speed: float = 45.0
## Hauteur jusqu'à laquelle un kart déjà au sol reste collé à la piste.
@export_range(0.05, 0.6, 0.01, "suffix:m") var ground_snap: float = 0.3
@export_range(1.0, 60.0, 0.5, "suffix:/s") var ground_snap_response: float = 25.0
@export_range(1.0, 60.0, 0.5, "suffix:/s") var ground_align_response: float = 18.0
@export_range(0.1, 20.0, 0.1, "suffix:/s") var air_align_response: float = 2.5
@export_range(0.1, 20.0, 0.1, "suffix:/s") var gravity_response: float = 8.0
## Pente maximale roulable hors antigravité.
@export_range(10.0, 89.0, 1.0, "suffix:°") var max_slope: float = 55.0
## [E] Délai pour déclencher une figure après avoir quitté un tremplin.
@export_range(0.05, 1.0, 0.01, "suffix:s") var trick_window: float = 0.35

@export_group("Vol plané")
## [D] Vitesse aérienne relative (8,05 contre 7,75).
@export_range(0.5, 1.5, 0.01) var glide_speed_ratio: float = 1.04
## [E] Vitesse perdue en cabrant, gagnée en piquant.
@export_range(0.0, 0.5, 0.01) var glide_pitch_speed: float = 0.12
## [E] Vitesse de descente : piqué, neutre, cabré.
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var glide_sink_dive: float = 13.0
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var glide_sink: float = 5.0
@export_range(0.0, 40.0, 0.1, "suffix:m/s") var glide_sink_climb: float = 2.8
@export_range(0.1, 20.0, 0.1, "suffix:/s") var glide_vertical_response: float = 1.8
## [E]
@export_range(5.0, 180.0, 1.0, "suffix:°/s") var glide_steer_rate: float = 42.0
@export_range(0.0, 40.0, 0.1, "suffix:/s") var glide_grip: float = 3.5

@export_group("Sous l'eau")
## [D] La vitesse maximale est la même que sur route ; direction et dérapage diffèrent.
@export_range(0.1, 1.5, 0.01) var water_speed_ratio: float = 1.0
@export_range(0.1, 2.0, 0.01) var water_steer_factor: float = 1.18
@export_range(0.1, 2.0, 0.01) var water_drift_factor: float = 0.89
## [E] Accélérations et freinages amortis, adhérence et gravité réduites : le kart flotte. En dérapage l'adhérence baisse moins, sinon il s'ouvre jusqu'au mur.
@export_range(0.1, 1.5, 0.01) var water_response_factor: float = 0.75
@export_range(0.1, 1.5, 0.01) var water_grip_factor: float = 0.36
@export_range(0.1, 1.5, 0.01) var water_drift_grip_factor: float = 0.78
@export_range(0.1, 1.5, 0.01) var water_gravity_factor: float = 0.4
## [E] Inertie : le kart met environ 1 / cette valeur (s) à prendre la rotation demandée, et autant à la perdre.
@export_range(1.0, 60.0, 0.1, "suffix:/s") var water_steer_response: float = 6.0

@export_group("Collisions")
## [M] Touché par un objet : arrêt net, immobilité 1,5 s (90 images), puis reprise de zéro. [E] Répit.
@export_range(0.1, 3.0, 0.05, "suffix:s") var hit_spin_time: float = 1.5
@export_range(0.0, 1.0, 0.01) var hit_speed_kept: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var hit_immunity: float = 1.8
## [E] Masse relative : le plus lourd est moins repoussé.
@export_range(0.2, 5.0, 0.05) var weight: float = 1.0
## [E] Échelle du kart et de son pilote ; ne change que l'aspect et le contact entre karts.
@export_range(0.7, 1.3, 0.01) var size: float = 1.0
## [E]
@export_range(0.0, 1.0, 0.01) var wall_restitution: float = 0.35
@export_range(0.0, 1.0, 0.01) var wall_speed_loss: float = 0.55
@export_range(0.0, 30.0, 0.5, "suffix:/s") var wall_align_response: float = 10.0
## Part frontale de l'impact au-delà de laquelle le dérapage est annulé.
@export_range(0.0, 1.0, 0.01) var wall_drift_cancel: float = 0.45
@export_range(0.0, 1.0, 0.01, "suffix:s") var wall_slide_time: float = 0.18
## [E] Contre un mur, gaz tenus, le kart braque comme s'il roulait à cette vitesse : il peut se dégager.
@export_range(0.0, 15.0, 0.1, "suffix:m/s") var wall_escape_speed: float = 5.0


## Vitesse de lacet maximale (rad/s, signée comme la vitesse) en conduite normale.
func steer_rate(speed: float) -> float:
	var ratio := clampf(absf(speed) / max_speed, 0.0, 1.0)
	var limit := deg_to_rad(lerpf(steer_rate_low, steer_rate_high, ratio))
	return clampf(speed / min_turn_radius, -limit, limit)


## Vitesse longitudinale après `delta`. Fonction pure : aucune dépendance à la scène.
func next_speed(speed: float, throttle: float, brake: float, surface_factor: float, boost: BoostSpec, delta: float) -> float:
	var factor := surface_factor
	if boost:
		factor = boost.speed_multiplier * (1.0 if boost.ignores_offroad else surface_factor)
		throttle = 1.0
	var target := max_speed * factor

	if brake > 0.0:
		if speed > 0.0:
			return maxf(speed - brake_deceleration * brake * (0.6 if throttle > 0.0 else 1.0) * delta, 0.0)
		if throttle <= 0.0:
			return KartMath.damp(speed, -reverse_speed * brake * surface_factor, 2.5, delta)
	if speed > target:
		# Vise la vitesse demandée, pas le maximum : sinon relâcher les gaz n'aurait aucun effet.
		return KartMath.damp(speed, target * throttle, offroad_response if factor < 0.9 else overspeed_response, delta)
	if throttle > 0.0 and target * throttle > speed:
		var goal := target * throttle
		var gain := (goal * acceleration_overshoot - speed) * KartMath.damp_weight(
				boost.acceleration_response if boost else acceleration_response, delta)
		if not boost:
			gain = minf(gain, acceleration_limit * delta)
		return minf(speed + gain, goal)
	var coasting := move_toward(KartMath.damp(speed, 0.0, rolling_resistance, delta), 0.0, 1.5 * delta)
	return maxf(coasting, minf(speed, target * throttle)) # Sans osciller à accélérateur partiel.
