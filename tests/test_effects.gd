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
	check(_effects(kart)._puffs._next > 0 or get_viewport().get_camera_3d() == null, "et fume")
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
	check(_effects(kart)._jets.all(func(jet: ExhaustJet) -> bool: return jet.lit), "flammes au départ du boost")
	kart.boost.reset()
	check(not _effects(kart)._jets.any(func(jet: ExhaustJet) -> bool: return jet.lit), "éteintes à la fin")


func test_puffs_are_recycled() -> void:
	var puffs := PuffTrail.new(8)
	add_child(puffs)
	check(puffs.due(10.0, 0.25) == 2 and puffs.due(10.0, 0.05) == 1, "le reste est gardé pour l'image suivante")
	for i: int in 11:
		puffs.puff(Vector3(i, 0, 0), Vector3.UP, Vector3.BACK, 0.3, 0.5, Color.WHITE)
	check(puffs.multimesh.instance_count == 8 and puffs._next == 3, "les plus anciennes sont remplacées")
	puffs.animate(0.1)
	check(puffs.visible, "visible tant qu'une bouffée vit")
	for i: int in 4:
		puffs.animate(0.2)
	check(not puffs.visible, "caché ensuite")
	puffs.queue_free()


func test_drift_throws_sparks() -> void:
	add_floor()
	var kart := add_kart()
	await ticks(10)
	var sparks := _effects(kart)._sparks
	sparks.clear()
	sparks.animate(0.1, false, Vector3.ZERO, 5.0)
	check(sparks._next == 0, "aucune étincelle sans dérapage")
	sparks.animate(0.1, true, Vector3.ZERO, 5.0)
	check(sparks._next > 0, "elles jaillissent en dérapage")
	var before := sparks._next
	sparks.set_level(1)
	check(sparks._next == before + 2 * DriftSparks.BURST, "chaque cran de charge jette une gerbe")
	before = sparks._next
	sparks.set_level(0)
	check(sparks._next == before, "la charge perdue n'en jette pas")


func test_explosion_cleans_up() -> void:
	for style: Explosion.Style in Explosion.Style.values():
		Explosion.burst(self, style, Vector3.ONE * style, Vector3.UP)
	check(find_children("*", "Explosion", true, false).size() == Explosion.Style.size(), "un effet par genre")
	await ticks(roundi(Explosion.LONGEST * 120.0) + 60)
	check(find_children("*", "Explosion", true, false).is_empty(), "puis supprimés")


func test_loose_ground_raises_dust() -> void:
	var road := TrackSurface.new()
	check(not road.is_loose(), "bitume : sol dur")
	road.free()
	var builder := RibbonBuilder.new(Vector3.ZERO)
	check(builder.dust_color().a == 1.0, "le terrain a une couleur de poussière")


func _loose_ground(blades: Color, at: Transform3D = Transform3D.IDENTITY) -> void:
	var ground := add_floor(false, at)
	ground.dust = Color(0.8, 0.7, 0.5)
	ground.blades = blades


func test_only_wheels_on_grass_throw_it() -> void:
	add_floor(false, Transform3D(Basis.IDENTITY, Vector3(-2000, 0, 0)))
	_loose_ground(Color(0.3, 0.6, 0.2), Transform3D(Basis.IDENTITY, Vector3(2000, 0, 0)))
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var kart: KartController = await add_fast_kart()
	await ticks(4)
	var loose := kart.probe.wheels.map(func(ground: TrackSurface) -> bool: return ground != null and ground.is_loose())
	check(loose == [false, true, false, true], "roues droites dans l'herbe : %s" % [loose])
	_effects(kart)._process(0.01)
	check(_effects(kart)._debris.emitting and _effects(kart)._debris.emission_points.size() == 2, "deux roues projettent des brins")
	check(_effects(kart)._debris.mesh == _effects(kart)._blade, "de l'herbe, pas du sable")
	await ticks(60)
	check(_marks() != null and _marks().multimesh.visible_instance_count > 2, "ornière derrière la roue")


func test_diving_gear_and_trail() -> void:
	add_floor()
	var zone := WaterZone.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 20, 100)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	zone.add_child(collision)
	zone.position.z = -70.0
	add_child(zone)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3, -60)
	add_child(camera)
	camera.make_current()
	var kart: KartController = await add_fast_kart()
	var visuals := kart.get_node("Visuals") as KartVisuals
	check(not visuals._propeller.visible, "hélice rangée au sec")
	await seconds(1.6)
	for i: int in 30:
		visuals._process(1.0 / 60.0)
		_effects(kart)._process(1.0 / 60.0)
		await ticks(2)
	check(kart.in_water() and visuals._propeller.visible and visuals._dive > 0.9, "hélice et ailerons sortis")
	check(_effects(kart)._wake._places.size() > 5, "sillage derrière le kart")
	kart.teleport(Transform3D.IDENTITY)
	check(_effects(kart)._wake._places.is_empty(), "effacé à la réapparition")


func test_wheels_glow_in_antigravity() -> void:
	add_floor(true)
	var kart: KartController = await add_fast_kart()
	var visuals := kart.get_node("Visuals") as KartVisuals
	for i: int in 30:
		visuals._process(1.0 / 60.0)
	check(kart.gravity.antigravity and visuals._halos.all(func(halo: MeshInstance3D) -> bool: return halo.visible), "quatre halos allumés")
	check(visuals._field.visible and visuals._folds.min() > 0.9, "roues repliées, champ allumé : %s" % [visuals._folds])
	kart.gravity.antigravity = false
	for i: int in 90:
		visuals._process(1.0 / 60.0)
	check(not visuals._field.visible and visuals._folds.max() < 0.03, "roues redescendues, champ éteint : %s" % [visuals._folds])


## Posé sur la route, à peine décollé en antigravité.
func test_wheels_sit_on_the_road() -> void:
	add_floor(true)
	var kart: KartController = await add_fast_kart()
	var visuals := kart.get_node("Visuals") as KartVisuals
	for floating: bool in [false, true]:
		kart.gravity.antigravity = floating
		for i: int in 90:
			visuals._process(1.0 / 60.0)
		for i: int in 4:
			var half := visuals._wheel_radii[i] - visuals._wheel_drops[i] - KartVisuals.FOLDED_GAP
			var gap := visuals._wheels[i].position.y - (half if floating else visuals._wheel_radii[i]) + visuals._hover_lift()
			if floating:
				check(gap > 0.27 and gap < 0.4, "roue %d à %.3f m de la route" % [i, gap])
			else:
				check(absf(gap) < 0.03, "roue %d posée : %.3f m" % [i, gap])
	check(visuals._contact.visible, "ombre de contact")


func test_front_wheels_fold_first() -> void:
	add_floor(true)
	var kart: KartController = await add_fast_kart()
	var visuals := kart.get_node("Visuals") as KartVisuals
	kart.gravity.antigravity = false
	for i: int in 90:
		visuals._process(1.0 / 60.0)
	kart.gravity.antigravity = true
	for i: int in 4:
		visuals._process(1.0 / 60.0)
	check(visuals._folds[0] > 0.2 and visuals._folds[2] < 0.05, "l'avant se replie avant l'arrière : %s" % [visuals._folds])
	check(visuals._field._shock > 0.0, "onde de choc à l'entrée")
