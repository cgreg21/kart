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
