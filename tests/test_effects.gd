extends TestCase
## Effets visuels : traces, fumée, flammes, explosions. Ils ne doivent rien changer à la conduite.


func _effects(kart: KartController) -> KartEffects:
	return kart.find_children("*", "KartEffects", true, false)[0]


func _marks() -> SkidMarks:
	var found := find_children("*", "SkidMarks", true, false)
	return found[0] if found else null


func test_braking_leaves_marks() -> void:
	add_floor()
	var kart := add_kart()
	controls(kart).throttle = 1.0
	await ticks(240)
	check(_marks() == null, "aucune trace en ligne droite")
	controls(kart).throttle = 0.0
	controls(kart).brake = 1.0
	await ticks(30)
	check(_marks() != null and _marks().multimesh.visible_instance_count >= 4, "le freinage marque la piste")
	check(_effects(kart)._smoke.emitting or get_viewport().get_camera_3d() == null, "et fume")
	await ticks(240)
	check(_effects(kart).skid() == 0.0, "rien à l'arrêt ni en marche arrière")


func test_drift_leaves_two_lines() -> void:
	add_floor()
	var kart := add_kart()
	controls(kart).throttle = 1.0
	await ticks(240)
	controls(kart).steer = 1.0
	controls(kart).drift = true
	await ticks(120)
	check(kart.drift.is_drifting(), "le kart dérape")
	var count := _marks().multimesh.visible_instance_count
	check(count >= 10 and count % 2 == 0, "deux roues arrière marquent (%d)" % count)


func test_marks_are_recycled() -> void:
	var marks := SkidMarks.shared_by(self)
	check(SkidMarks.shared_by(self) == marks, "un seul nœud pour tous les karts")
	for i: int in SkidMarks.CAPACITY + 10:
		marks.add(Vector3(0, 0, -i), Vector3(0, 0, -i - 1), Vector3.UP, 0.2, Color.BLACK)
	check(marks.multimesh.visible_instance_count == SkidMarks.CAPACITY, "la réserve reste bornée")
	check(marks._next == 10, "les plus anciennes sont remplacées")


func test_boost_lights_flames() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(10)
	kart.boost.trigger(ItemController.TURBINE)
	check(_effects(kart)._flames.all(func(flame: CPUParticles3D) -> bool: return flame.emitting), "flammes au départ du boost")
	kart.boost.reset()
	check(not _effects(kart)._flames.any(func(flame: CPUParticles3D) -> bool: return flame.emitting), "éteintes à la fin")


func test_explosion_cleans_up() -> void:
	Explosion.blast(self, Vector3.ZERO, Vector3.UP)
	Explosion.pop(self, Vector3.ONE, Vector3.RIGHT, Color.RED)
	check(find_children("*", "Explosion", true, false).size() == 2, "deux effets créés")
	await ticks(roundi(Explosion.LIFE * 120.0) + 60)
	check(find_children("*", "Explosion", true, false).is_empty(), "puis supprimés")


func test_loose_ground_raises_dust() -> void:
	var road := TrackSurface.new()
	check(not road.is_loose(), "bitume : sol dur")
	road.free()
	var builder := RibbonBuilder.new(Vector3.ZERO)
	check(builder.dust_color().a == 1.0, "le terrain a une couleur de poussière")
