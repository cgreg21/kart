extends TestCase
## Pilote animé : mains sur le volant, force centrifuge, réactions. Rien de tout cela ne change la conduite.


func _driver(kart: KartController) -> KartDriver:
	return kart.find_children("*", "KartDriver", true, false)[0]


## Position d'un point fixé à un os, dans le repère du squelette.
func _point(driver: KartDriver, bone: KartDriver.Bone, rest: Vector3) -> Vector3:
	return driver.get_bone_global_pose(bone) * driver.get_bone_global_rest(bone).affine_inverse() * rest


func _hand(driver: KartDriver, side: int) -> Vector3:
	return _point(driver, KartDriver.Bone.LEFT if side < 0 else KartDriver.Bone.RIGHT, driver._joints[KartDriver.Bone.WHEEL] + KartDriver.GRIP * Vector3(side, 1, 1))


func _animate(driver: KartDriver, seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		driver.animate(1.0 / 60.0, 0.0)


func test_hands_follow_the_wheel() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(30)
	var driver := _driver(kart)
	for steer: float in [-1.0, 0.0, 1.0]:
		kart.command.steer = steer
		driver.animate(2.0, 0.0)
		for side: int in [-1, 1]:
			var grip := _point(driver, KartDriver.Bone.WHEEL, driver._joints[KartDriver.Bone.WHEEL] + KartDriver.GRIP * Vector3(side, 1, 1))
			check(_hand(driver, side).distance_to(grip) < 0.03, "volant %.0f, main %d : à %.3f m de la jante" % [steer, side, _hand(driver, side).distance_to(grip)])


## Volant modelé avec le kart : il tourne autour de sa propre colonne, sans quitter les mains.
func test_modelled_wheels_turn_in_hands() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(30)
	for model: int in [1, 4]:
		var body := KartBody.build(model, PartMesh.new(), Color.RED, Color.BLUE)
		var driver := KartDriver.new(kart, body, null)
		add_child(driver)
		var helm := driver.find_children("*", "BoneAttachment3D", true, false)[0].get_child(0) as MeshInstance3D
		var center := body.joints[KartDriver.Bone.WHEEL]
		check(helm.mesh.get_aabb().get_center().distance_to(center) < 0.06, "%s : volant centré sur sa colonne" % KartCatalog.NAMES[model])
		for steer: float in [-1.0, 1.0]:
			kart.command.steer = steer
			driver.animate(2.0, 0.0)
			await ticks(2)
			var axis := driver.get_bone_global_pose(KartDriver.Bone.WHEEL).basis * body.column.normalized()
			check(axis.is_equal_approx(body.column.normalized()), "%s : l'axe ne bouge pas" % KartCatalog.NAMES[model])
			check((helm.global_transform * center).distance_to(driver.global_transform * center) < 0.01, "%s : le volant reste en place" % KartCatalog.NAMES[model])
			for side: int in [-1, 1]:
				var grip := _point(driver, KartDriver.Bone.WHEEL, center + KartDriver.GRIP * Vector3(side, 1, 1))
				check(_hand(driver, side).distance_to(grip) < 0.03, "%s, volant %.0f, main %d : à %.3f m" % [KartCatalog.NAMES[model], steer, side, _hand(driver, side).distance_to(grip)])
		driver.queue_free()


func test_centrifugal_force_pushes_outwards() -> void:
	add_floor()
	var kart := add_kart()
	controls(kart).throttle = 1.0
	await ticks(240)
	var driver := _driver(kart)
	var head := driver._joints[KartDriver.Bone.GOGGLES]
	for steer: float in [-1.0, 1.0]:
		controls(kart).steer = steer
		await ticks(120)
		_animate(driver, 1.0)
		var offset := _point(driver, KartDriver.Bone.HEAD, head).x - head.x
		check(offset * steer < -0.04, "virage %.0f : tête poussée vers l'extérieur (%.2f m)" % [steer, offset])


func test_reactions() -> void:
	add_floor()
	var kart := add_kart()
	var victim := add_kart(Transform3D(Basis.IDENTITY, Vector3(4, 0, 0)))
	await ticks(30)
	var driver := _driver(kart)
	var resting := _hand(driver, 1).y
	victim.take_hit(kart)
	check(driver._raise_time > 0.0 and driver._pumping, "le lanceur se réjouit")
	check(_driver(victim)._dizzy > 0.0, "la victime est secouée")
	_animate(driver, 0.4)
	check(_hand(driver, 1).y > resting + 0.25, "bras levés")
	_animate(driver, 1.5)
	check(absf(_hand(driver, 1).y - resting) < 0.03, "puis mains sur le volant")
	victim.take_hit(victim)
	check(_driver(victim)._raise_time == 0.0, "pas de joie en se touchant soi-même")
	kart.bump(Vector3.ZERO, victim)
	_animate(driver, 0.3)
	check(driver._glance < -0.4, "regarde le kart qui l'a heurté, à droite")


func _open(driver: KartDriver, bone: KartDriver.Bone) -> float:
	return driver.get_bone_pose_position(bone).y - driver.get_bone_rest(bone).origin.y


func test_face_shows_feelings() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(30)
	var driver := _driver(kart)
	check(driver._face != null, "le premier pilote a un visage animé")
	_animate(driver, 0.5)
	var calm := _open(driver, KartDriver.Bone.JAW)
	driver.raise(KartDriver.LEFT_ARM, 1.0, true)
	_animate(driver, 0.5)
	check(_open(driver, KartDriver.Bone.JAW) < calm - 0.02, "joie : bouche grande ouverte")
	check(_open(driver, KartDriver.Bone.BROW_LEFT) > 0.008, "joie : sourcils levés")
	_animate(driver, 1.0)
	kart.water_zones = 1
	_animate(driver, 1.0)
	check(_open(driver, KartDriver.Bone.JAW) > KartFace.JAW_TRAVEL * 0.9, "sous l'eau : bouche fermée")
	kart.water_zones = 0
	var blinks := 0
	var closed := false
	for i: int in 600:
		driver.animate(1.0 / 60.0, 0.0)
		var now := driver.get_bone_pose_rotation(KartDriver.Bone.LIDS).get_angle() < KartFace.LIDS_OPEN * 0.5
		blinks += 1 if now and not closed else 0
		closed = now
	check(blinks >= 2 and blinks <= 9, "%d clignements en 10 s" % blinks)


func test_kart_floats_under_water() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(30)
	var visuals := kart.find_children("*", "KartVisuals", true, false)[0] as KartVisuals
	visuals.set_process(false)
	visuals._process(1.0 / 60.0)
	check(visuals.position.length() < 0.001, "posé sur la route à l'air libre")
	var before := kart.global_position
	kart.water_zones = 1
	var lowest := INF
	var highest := -INF
	var sunk := INF
	for i: int in 1200:
		visuals._process(1.0 / 60.0)
		if i < 120:
			continue
		lowest = minf(lowest, visuals.position.y)
		highest = maxf(highest, visuals.position.y)
		for wheel: Node3D in visuals._wheels:
			sunk = minf(sunk, (visuals.transform * Vector3(wheel.position.x, 0, wheel.position.z)).y)
	check(highest - lowest > 0.08 and highest < 0.3, "léger flottement : de %.2f à %.2f m" % [lowest, highest])
	check(sunk > 0.0, "aucune roue dans la route (%.2f m)" % sunk)
	check(kart.global_position == before, "la conduite n'en sait rien")
	kart.water_zones = 0
	for i: int in 120:
		visuals._process(1.0 / 60.0)
	check(visuals.position.length() < 0.001, "reposé en sortant")
