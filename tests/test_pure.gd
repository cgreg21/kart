extends TestCase
## Fonctions pures et machines à états, sans moteur physique.

const TICK := 1.0 / 120.0


func _stats() -> KartStats:
	return load("res://resources/kart_stats/default.tres")


func test_damping_is_framerate_independent() -> void:
	var results: Array[float] = []
	for fps: int in [30, 60, 120]:
		var value := 0.0
		for i: int in fps:
			value = KartMath.damp(value, 1.0, 3.0, 1.0 / fps)
		results.append(value)
	check_near(results[0], results[2], 0.0001, "30 contre 120 FPS")
	check_near(results[1], 1.0 - exp(-3.0), 0.0001, "valeur analytique")


func test_damp_direction_handles_half_turn() -> void:
	var up := Vector3.UP
	for i: int in 240:
		up = KartMath.damp_direction(up, Vector3.DOWN, 6.0, TICK, Vector3.FORWARD)
		check(up.is_finite() and absf(up.length() - 1.0) < 0.001, "direction invalide")
	check_near(up.y, -1.0, 0.01, "retournement complet")


func test_stick_response() -> void:
	check(KartMath.stick_response(0.1, 0.12, 1.25) == 0.0, "zone morte")
	check_near(KartMath.stick_response(-1.0, 0.12, 1.25), -1.0, 0.0001, "pleine course")
	check(KartMath.stick_response(0.5, 0.12, 2.0) < 0.5, "courbe progressive")


func test_acceleration_curve() -> void:
	var stats := _stats()
	var speed := 0.0
	var previous_gain := INF
	var time_to_full := 0.0
	while speed < stats.max_speed * 0.99 and time_to_full < 20.0:
		var next := stats.next_speed(speed, 1.0, 0.0, 1.0, null, TICK)
		check(next - speed <= previous_gain + 0.0001, "l'accélération doit décroître avec la vitesse")
		previous_gain = next - speed
		speed = next
		time_to_full += TICK
	check(time_to_full > 2.0 and time_to_full < 5.0, "0 à 99 %% en %.2f s" % time_to_full)
	print("       0 à 99 %% : %.2f s" % time_to_full)


func test_brake_then_reverse() -> void:
	var stats := _stats()
	var speed := stats.max_speed
	for i: int in 360:
		speed = stats.next_speed(speed, 0.0, 1.0, 1.0, null, TICK)
	check_near(speed, -stats.reverse_speed, 0.2, "marche arrière")


func test_boosts_never_stack() -> void:
	var boost := BoostController.new()
	add_child(boost)
	var weak := load("res://resources/boosts/ultra_mini_turbo.tres") as BoostSpec
	var strong := load("res://resources/boosts/pad.tres") as BoostSpec
	boost.trigger(weak)
	boost.trigger(strong)
	boost.trigger(strong)
	check_near(boost.speed_multiplier(), strong.speed_multiplier, 0.0001, "le plus rapide l'emporte")
	check_near(boost.remaining(), strong.duration, 0.0001, "la durée ne s'additionne pas")
	boost.step(strong.duration + 0.01)
	check(boost.current == weak, "le boost long reprend la main")
	boost.step(weak.duration)
	check(not boost.is_active(), "fin des boosts")


func _drift(stats: KartStats) -> DriftController:
	var drift := DriftController.new()
	drift.stats = stats
	add_child(drift)
	return drift


func test_drift_phases_and_release() -> void:
	var drift := _drift(_stats())
	var released: Array[int] = []
	drift.drift_released.connect(func(level: int) -> void: released.append(level))
	drift.step(TICK, 1.0, true, true, 1.0)
	check(drift.state == DriftController.State.HOP, "saut")
	for i: int in 20:
		drift.step(TICK, 1.0, true, false, 1.0)
	drift.step(TICK, 1.0, true, true, 1.0)
	check(drift.state == DriftController.State.ENGAGE and drift.direction == 1, "engagement à droite")
	for i: int in 120:
		drift.step(TICK, 1.0, true, true, 1.0)
	check(drift.state == DriftController.State.DRIFT and drift.level == 1, "dérapage bleu après 1 s")
	# Contre-braquage : le sens est verrouillé et le kart tourne encore du même côté.
	drift.step(TICK, -1.0, true, true, 1.0)
	check(drift.direction == 1 and drift.yaw_rate(-1.0, 0.0) > 0.0, "contre-braquage")
	drift.step(TICK, 1.0, false, true, 1.0)
	check(drift.state == DriftController.State.RECOVER and released == [1], "sortie avec boost bleu")
	for i: int in 60:
		drift.step(TICK, 0.0, false, true, 1.0)
	check(drift.state == DriftController.State.NORMAL and drift.charge == 0.0, "retour à la normale")


func test_drift_requires_speed_and_direction() -> void:
	var stats := _stats()
	for case: Array in [[1.0, 0.5], [0.0, 1.0]]:
		var drift := _drift(stats)
		for i: int in 120:
			drift.step(TICK, case[0], true, i == 0 or i > 20, case[1])
		check(not drift.is_drifting(), "pas de dérapage pour direction %.1f, vitesse %.1f" % case)


func test_drift_cancelled_when_slow_gives_nothing() -> void:
	var drift := _drift(_stats())
	var released: Array[int] = []
	drift.drift_released.connect(func(level: int) -> void: released.append(level))
	for i: int in 200:
		drift.step(TICK, 1.0, true, i == 0 or i > 20, 1.0)
	drift.step(TICK, 1.0, true, true, 0.4)
	drift.step(TICK, 1.0, false, true, 0.4)
	check(not drift.is_drifting() and released.is_empty(), "aucun boost après annulation")


func test_charge_depends_on_stick() -> void:
	var stats := _stats()
	var times: Array[float] = []
	for steer: float in [1.0, 0.3]:
		var drift := _drift(stats)
		var time := 0.0
		for i: int in 1200:
			drift.step(TICK, steer, true, i == 0 or i > 20, 1.0)
			if drift.is_drifting():
				time += TICK
			if drift.level == 3:
				break
		times.append(time)
	check_near(times[0], stats.charge_thresholds[2] / stats.charge_rate_fast, 0.03, "violet, stick à l'intérieur")
	check_near(times[1], stats.charge_thresholds[2] / stats.charge_rate_slow, 0.03, "violet, stick neutre")


func test_render_scale_caps_3d_height() -> void:
	var script := load("res://core/render_scale.gd") as GDScript
	check_near(script.scale_for(720), 1.0, 0.0001, "fenêtre 720p")
	check_near(script.scale_for(1920) * 1920.0, 900.0, 0.01, "plein écran plafonné")


## Défaut relevé en course : après un boost, relâcher les gaz laissait le kart à sa vitesse maximale.
func test_releasing_throttle_after_boost_slows_down() -> void:
	var stats := _stats()
	for case: Array in [[0.0, 0.0], [0.9, stats.max_speed * 0.9], [1.0, stats.max_speed]]:
		var speed := stats.max_speed * 1.3
		for i: int in 120 * 8:
			speed = stats.next_speed(speed, case[0], 0.0, 1.0, null, TICK)
		check_near(speed, case[1], 0.1, "accélérateur à %.1f" % case[0])
