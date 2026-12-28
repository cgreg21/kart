extends TestCase
## Relevé des grandeurs à calibrer. Les bornes larges évitent seulement une régression grossière ;
## les valeurs imprimées servent à la comparaison avec la référence.


func test_hop() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var start := kart.global_position
	controls(kart).drift = true
	var air := 0.0
	var top := 0.0
	await ticks(2)
	while not kart.grounded and air < 2.0:
		await ticks(1)
		air += 1.0 / 120.0
		top = maxf(top, kart.global_position.y)
	print("       saut : %.0f images à 60 Hz, hauteur %.2f m, distance %.1f m" % [air * 60.0, top, start.distance_to(kart.global_position)])
	check(air > 0.12 and air < 0.45, "durée %.2f s" % air)


func test_stopping() -> void:
	add_floor()
	for brake: float in [1.0, 0.0]:
		var kart: KartController = await add_fast_kart()
		var start := kart.global_position
		controls(kart).throttle = 0.0
		controls(kart).brake = brake
		var time := 0.0
		while kart.forward_speed > 0.5 and time < 10.0:
			await ticks(1)
			time += 1.0 / 120.0
		print("       arrêt %s : %.2f s, %.0f m" % ["freiné" if brake > 0.0 else "en roue libre", time, start.distance_to(kart.global_position)])
		check(time < 6.0, "arrêt en %.2f s" % time)
		kart.queue_free()
		await ticks(2)


func test_camera_framing() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var rig := RacingCameraRig.new()
	rig.kart = kart
	rig.settings = load("res://resources/camera/default.tres")
	add_child(rig)
	rig.set_process(false)
	var pad := load("res://resources/boosts/pad.tres") as BoostSpec
	for boosting: bool in [false, true]:
		for i: int in 120:
			if boosting:
				kart.boost.trigger(pad)
			await ticks(1)
			rig.step(1.0 / 120.0, kart.global_transform, false)
		var base := _screen_height(rig, kart.global_position)
		var head := _screen_height(rig, kart.global_position + Vector3.UP * 1.48)
		var horizon := _screen_height(rig, rig.global_position + Vector3.FORWARD * 10000.0)
		print("       cadrage %s : kart de %.0f à %.0f %% (taille %.0f %%), horizon %.0f %%, FOV %.0f°" % [
			"boost" if boosting else "normal", base * 100.0, head * 100.0, (head - base) * 100.0, horizon * 100.0, rig.camera.fov])
		check(base > 0.05 and head < 0.75, "kart dans le cadre")


## Hauteur à l'écran : 0 = bas, 1 = haut.
func _screen_height(rig: RacingCameraRig, point: Vector3) -> float:
	var local := rig.global_transform.affine_inverse() * point
	return 0.5 + 0.5 * local.y / (-local.z * tan(deg_to_rad(rig.camera.fov / 2.0)))


## Distance gagnée par chaque boost sur un kart resté à vitesse normale.
func test_boost_gain() -> void:
	add_floor()
	var stats := load("res://resources/kart_stats/default.tres") as KartStats
	for spec: BoostSpec in stats.mini_turbos + ([stats.trick_boost, load("res://resources/boosts/pad.tres")] as Array[BoostSpec]):
		var kart: KartController = await add_fast_kart()
		var start := kart.global_position
		kart.boost.trigger(spec)
		var top := 0.0
		for i: int in 600:
			await ticks(1)
			top = maxf(top, kart.forward_speed)
		var gain := start.distance_to(kart.global_position) - stats.max_speed * 5.0
		print("       boost %-10s %.2f s x%.2f : pointe %.1f m/s, gain %.1f m" % [
			BoostSpec.Kind.keys()[spec.kind], spec.duration, spec.speed_multiplier, top, gain])
		check(gain > 0.5 and gain < 30.0, "gain %.1f m" % gain)
		kart.queue_free()
		await ticks(2)
