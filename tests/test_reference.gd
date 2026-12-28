extends TestCase
## Durées relevées sur vidéo (docs/REFERENCE_MK8DX.md), en images à 60 Hz.


func test_hit_stops_the_kart() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	controls(kart).throttle = 1.0
	kart.take_hit()
	await ticks(2)
	check(kart.velocity.length() < 0.5, "arrêt net : %.1f m/s" % kart.velocity.length())
	var still := 1
	while kart.velocity.length() < 0.5 and still < 300:
		await ticks(2)
		still += 1
	check_near(still, 90.0, 3.0, "images à l'arrêt")


func test_wing_opens_after_the_ramp() -> void:
	add_floor()
	var kart := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 30, 0)))
	kart.velocity = kart.forward() * kart.stats.max_speed
	kart.glide.arm()
	var frames := 0
	while not kart.glide.is_open() and frames < 120:
		await ticks(2)
		frames += 1
	check_near(frames, 33.5, 2.0, "images avant l'ouverture")


func test_bump_keeps_speed() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var before := kart.forward_speed
	kart.bump(kart.global_basis.x * KartContacts.MIN_BUMP_SPEED, null)
	await ticks(20)
	check(kart.forward_speed > before * 0.95, "vitesse gardée : %.1f sur %.1f m/s" % [kart.forward_speed, before])
