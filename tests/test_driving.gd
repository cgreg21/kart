extends TestCase
## Comportement du kart dans le moteur physique, sur sol plat.


func test_reaches_max_speed_and_stays_on_ground() -> void:
	add_floor()
	var kart := add_kart()
	controls(kart).throttle = 1.0
	await seconds(6.0)
	check_near(kart.forward_speed, kart.stats.max_speed, 0.1, "vitesse maximale")
	check_near(kart.global_position.y, 0.0, 0.02, "hauteur")
	check_near(kart.global_position.x, 0.0, 0.01, "ligne droite")
	check(kart.grounded, "au sol")


func test_cannot_turn_on_the_spot() -> void:
	add_floor()
	var kart := add_kart()
	controls(kart).steer = 1.0
	await seconds(1.0)
	check_near(kart.forward().angle_to(Vector3.FORWARD), 0.0, 0.01, "cap à l'arrêt")


func test_steering_direction_and_radius() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	controls(kart).steer = 1.0
	await seconds(1.0)
	check(kart.forward().x > 0.3, "stick à droite = virage à droite")
	var radius := kart.velocity.length() / absf(kart.yaw_rate)
	print("       virage normal : rayon %.1f m, vitesse %.1f m/s" % [radius, kart.forward_speed])
	check(radius > 25.0 and radius < 50.0, "rayon %.1f m" % radius)
	check(kart.forward_speed > kart.stats.max_speed * 0.88, "perte de vitesse limitée")


func test_drift_tightens_turn_and_keeps_speed() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var command := controls(kart)
	command.steer = 1.0
	command.drift = true
	await seconds(0.12)
	check(not kart.grounded, "saut d'initiation")
	await seconds(1.1)
	check(kart.drift.state == DriftController.State.DRIFT, "dérapage maintenu")
	check(kart.drift.level >= 1, "charge bleue")
	var radius := kart.velocity.length() / absf(kart.yaw_rate)
	var slide := kart.velocity.signed_angle_to(kart.chassis_forward(), Vector3.DOWN)
	print("       dérapage serré : rayon %.1f m, vitesse %.1f m/s, glisse %.0f°" % [radius, kart.forward_speed, rad_to_deg(slide)])
	check(radius < 25.0, "rayon %.1f m" % radius)
	check(slide > deg_to_rad(20.0), "nez à l'intérieur du virage")
	check(kart.forward_speed > kart.stats.max_speed * 0.85, "vitesse conservée")
	command.drift = false
	command.steer = 0.0
	await seconds(0.3)
	check(kart.boost.is_active(), "mini-turbo au relâchement")
	check(kart.forward_speed > kart.stats.max_speed * 1.03, "boost effectif : %.1f m/s" % kart.forward_speed)
	await seconds(0.5)
	check(absf(kart.drift.slip_angle) < 0.02 and absf(kart.lateral_speed) < 0.3, "adhérence rétablie")


func test_braking_does_not_cancel_drift_at_once() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var command := controls(kart)
	command.steer = 1.0
	command.drift = true
	await seconds(0.7)
	command.brake = 1.0
	await seconds(0.3)
	check(kart.drift.is_drifting(), "freinage pendant le dérapage")
	await seconds(1.5)
	check(not kart.drift.is_drifting(), "annulation sous la vitesse minimale")


func test_wall_frontal_and_glancing() -> void:
	add_floor()
	add_wall(Vector3(0, 2, -30))
	var kart: KartController = await add_fast_kart()
	await seconds(1.5)
	check(kart.global_position.z > -29.6, "ne traverse pas le mur")
	check(kart.forward_speed < 12.0, "choc frontal ralentit")
	kart.queue_free()

	add_wall(Vector3(300, 2, 0), 80.0) # Mur presque parallèle à la trajectoire.
	var glancing: KartController = await add_fast_kart()
	glancing.teleport(Transform3D(Basis.IDENTITY, Vector3(297, 0, 100)))
	controls(glancing).throttle = 1.0
	await ticks(3)
	glancing.velocity = Vector3.FORWARD * glancing.stats.max_speed
	var slowest := INF
	for i: int in 420:
		await ticks(1)
		slowest = minf(slowest, glancing.velocity.length())
	check(slowest > glancing.stats.max_speed * 0.7, "choc rasant : minimum %.1f m/s" % slowest)


## Repliées en antigravité, les roues débordent davantage : le kart s'arrête plus loin du mur.
func test_wheels_stay_inside_walls() -> void:
	var gaps: Array[float] = []
	for floating: bool in [false, true]:
		var ground := add_floor(floating)
		add_wall(Vector3(6, 2, 0), 90.0)
		var kart: KartController = await add_fast_kart()
		controls(kart).steer = 0.3
		await seconds(1.5)
		gaps.append(5.5 - kart.global_position.x)
		kart.queue_free()
		ground.queue_free()
		await ticks(2)
	check(gaps[0] > 0.7 and gaps[0] < 1.3, "roues droites : centre à %.2f m du mur" % gaps[0])
	check(gaps[1] > gaps[0] + 0.1 and gaps[1] < 1.6, "roues repliées : %.2f m" % gaps[1])


func test_wall_empties_drift_charge() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	controls(kart).steer = 1.0
	controls(kart).drift = true
	await seconds(1.2)
	check(kart.drift.level >= 1, "charge bleue")
	kart._hit_wall(-kart.velocity.normalized().rotated(kart.up(), 1.35), 1.0 / 120.0) # Choc rasant.
	check(kart.drift.is_drifting() and kart.drift.level == 0 and kart.drift.charge == 0.0, "le dérapage continue, la charge repart de zéro")
	controls(kart).drift = false
	await ticks(5)
	check(not kart.boost.is_active(), "aucun mini-turbo")


func test_ice_slides_more() -> void:
	var slides: Array[float] = []
	for grip: float in [1.0, 0.3]:
		var ground := add_floor()
		ground.grip_factor = grip
		var kart: KartController = await add_fast_kart()
		controls(kart).steer = 1.0
		await seconds(0.8)
		slides.append(absf(kart.lateral_speed))
		kart.queue_free()
		ground.queue_free()
		await ticks(2)
	check(slides[1] > slides[0] * 1.8, "glisse bitume %.2f, glace %.2f m/s" % slides)


func test_offroad_slows_down() -> void:
	add_floor().speed_factor = 0.5
	var kart: KartController = await add_fast_kart()
	await seconds(2.0)
	check_near(kart.forward_speed, kart.stats.max_speed * 0.5, 0.5, "vitesse hors-piste")


func test_antigravity_ceiling_and_wall() -> void:
	for up: Vector3 in [Vector3.DOWN, Vector3.RIGHT]:
		var frame := Transform3D(Basis(Vector3.BACK, Vector3.UP.signed_angle_to(up, Vector3.BACK)), up * -50.0)
		var ground := add_floor(true, frame, Vector3(80, 2, 600))
		var kart := add_kart(frame)
		controls(kart).throttle = 1.0
		await seconds(3.0)
		check(kart.grounded and kart.gravity.antigravity, "collé à la surface %s" % up)
		check(kart.up().dot(up) > 0.99, "orientation %s" % up)
		check(kart.forward_speed > 20.0, "vitesse %s : %.1f" % [up, kart.forward_speed])
		controls(kart).drift = true
		await seconds(0.1)
		check(not kart.grounded, "saut sur %s" % up)
		await seconds(0.6)
		check(kart.grounded, "retombe vers la surface %s" % up)
		kart.queue_free()
		ground.queue_free()
		await ticks(2)


func test_ordinary_wall_is_not_drivable() -> void:
	var frame := Transform3D(Basis(Vector3.BACK, deg_to_rad(80.0)), Vector3.ZERO)
	add_floor(false, frame, Vector3(80, 2, 600))
	var kart := add_kart(frame)
	await seconds(1.0)
	check(not kart.grounded and kart.global_position.y < -3.0, "le kart doit tomber")


## Cas relevé en jeu : nez contre un mur, direction et gaz tenus, le kart restait coincé 4 s.
func test_escapes_when_facing_a_wall() -> void:
	add_floor()
	add_wall(Vector3(0, 2, -2.0))
	for side: float in [-1.0, 1.0]:
		var kart := add_kart()
		controls(kart).throttle = 1.0
		await seconds(1.0)
		check(kart.forward_speed < 2.0, "bloqué face au mur")
		controls(kart).steer = side
		var time := 0.0
		while kart.velocity.length() < 8.0 and time < 6.0:
			await ticks(1)
			time += 1.0 / 120.0
		print("       dégagement du mur : %.2f s" % time)
		check(time < 2.0, "dégagement en %.2f s" % time)
		check(signf(kart.velocity.x) == side, "dégagement du côté demandé")
		kart.queue_free()
		await ticks(2)
