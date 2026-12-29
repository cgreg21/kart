extends TestCase
## Vol plané et conduite sous l'eau.


func _glide(pitch: float, steer: float = 0.0) -> KartController:
	var kart := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 30, 0)))
	controls(kart).throttle = 1.0
	controls(kart).pitch = pitch
	controls(kart).steer = steer
	kart.velocity = kart.forward() * kart.stats.max_speed
	kart.glide.arm()
	await ticks(3)
	check(kart.glide.active, "planeur déployé")
	return kart


func test_glide_pitch_controls_descent() -> void:
	add_floor()
	var distances: Array[float] = []
	for pitch: float in [-1.0, 0.0, 1.0]:
		var kart: KartController = await _glide(pitch)
		var impact: Array[float] = []
		kart.landed.connect(func(speed: float) -> void: impact.append(speed))
		var time := 0.0
		while not kart.grounded and time < 20.0:
			await ticks(1)
			time += 1.0 / 120.0
		distances.append(-kart.global_position.z)
		print("       vol depuis 30 m, assiette %+.0f : %.1f s, %.0f m, impact %.1f m/s" % [pitch, time, distances[-1], impact[0]])
		check(not kart.glide.active, "planeur replié au sol")
		check(impact[0] < 14.0, "atterrissage maîtrisé")
		kart.queue_free()
	check(distances[0] < distances[1] and distances[1] < distances[2], "cabrer allonge le vol, piquer le raccourcit")


func test_glide_steers() -> void:
	add_floor()
	var kart: KartController = await _glide(0.0, 1.0)
	await seconds(1.5)
	check(kart.global_position.x > 8.0, "virage à droite en vol : %.1f m" % kart.global_position.x)


func test_no_glide_without_pad() -> void:
	add_floor()
	var kart := add_kart(Transform3D(Basis.IDENTITY, Vector3(0, 20, 0)))
	await seconds(0.5)
	check(not kart.glide.active and kart.velocity.y < -12.0, "chute normale")


func test_water_profile() -> void:
	add_floor()
	var zone := WaterZone.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 20, 100)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	zone.add_child(collision)
	zone.position.z = -70.0
	add_child(zone)
	var kart: KartController = await add_fast_kart()
	check(not kart.in_water(), "sec au départ")
	await seconds(1.0)
	check(kart.in_water(), "dans l'eau")
	controls(kart).drift = true
	var air := 0.0
	await ticks(3)
	while not kart.grounded and air < 2.0:
		await ticks(1)
		air += 1.0 / 120.0
	controls(kart).drift = false
	check(air > 0.35, "saut plus long sous l'eau : %.2f s" % air)
	check(kart.forward_speed > kart.stats.max_speed * 0.95, "vitesse maximale conservée")
	await seconds(4.0)
	check(not kart.in_water(), "ressort de l'eau")


func test_kart_floats_when_steering_under_water() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var turning: Array[Array] = []
	for wet: int in [0, 1]:
		kart.teleport(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
		kart.water_zones = wet
		controls(kart).steer = 0.0
		await ticks(20)
		kart.velocity = kart.forward() * kart.stats.max_speed
		await ticks(10)
		controls(kart).steer = 1.0
		await ticks(12)
		var early := absf(kart.yaw_rate)
		await seconds(1.2)
		var full := absf(kart.yaw_rate)
		var slide := absf(kart.lateral_speed)
		controls(kart).steer = 0.0
		await ticks(12)
		turning.append([early / full, absf(kart.yaw_rate) / full, slide])
	kart.water_zones = 0
	check(turning[0][0] > 0.8 and turning[0][1] < 0.2, "sur route, le kart répond tout de suite : %s" % [turning[0]])
	check(turning[1][0] < 0.65 and turning[1][1] > 0.35, "sous l'eau, il tarde à tourner puis continue sur sa lancée : %s" % [turning[1]])
	check(turning[1][2] > turning[0][2] * 1.8, "et glisse vers l'extérieur : %.1f contre %.1f m/s" % [turning[1][2], turning[0][2]])


func test_old_recordings_still_load() -> void:
	var command := KartCommand.new()
	command.from_array([1.0, 0.0, 0.5, 1.0])
	check(command.pitch == 0.0 and command.drift, "enregistrement sans assiette")


## Sur le circuit : le planeur s'ouvre, la réception se fait avant le virage, l'eau est traversée.
func test_lab_glide_then_water() -> void:
	var lab := (load("res://tracks/physics_lab/physics_lab.tscn") as PackedScene).instantiate() as PhysicsLab
	add_child(lab)
	for i: int in lab.builder.segments.size():
		if lab.builder.segments[i].name == "Vol plané":
			lab.go_to_section(i)
	lab.set_autopilot(true)
	var landing: Array[String] = []
	lab.kart.glide.folded.connect(func() -> void: landing.append(lab.tracker.segment_name()))
	var swam := false
	var tinted := false
	for i: int in 120 * 25:
		await ticks(1)
		swam = swam or lab.kart.in_water()
		tinted = tinted or lab.camera_rig.camera.environment != null
		if swam and not lab.kart.in_water():
			break
	check(landing == (["Réception"] as Array[String]), "atterrissages : %s" % [landing])
	check(swam and not lab.kart.in_water(), "aquarium traversé")
	await ticks(40) # La caméra sort de l'eau quelques mètres après le kart.
	check(tinted and lab.camera_rig.camera.environment == null, "ambiance sous-marine puis normale")
