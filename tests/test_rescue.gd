extends TestCase
## Pico : un kart sorti du circuit est accroché, porté et reposé sur la route, une seule fois et sans attendre longtemps.


func _race(karts: int) -> Race:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.kart_count = karts
	race.with_player = false
	race.random_seed = 1
	add_child(race)
	while race.manager.state != RaceManager.State.RACING:
		await ticks(1)
	await seconds(1.0)
	return race


## Durée jusqu'à la dépose, en secondes.
func _until_delivered(kart: KartController) -> float:
	var steps := 0
	while kart.carried and steps < 120 * 6:
		await ticks(1)
		steps += 1
	return steps / 120.0


func test_lost_kart_is_carried_back() -> void:
	var race := await _race(1)
	var racer := race.viewed
	var kart := racer.kart
	var cuts := [0]
	kart.teleport(kart.global_transform.translated_local(Vector3(30.0, 4.0, 0)))
	racer.tracker.step(0.0, kart.global_position)
	kart.teleported.connect(func() -> void: cuts[0] += 1)
	var left := racer.tracker._safe_index
	race.manager.respawn(racer)
	check(kart.carried and racer.respawns == 1, "accroché aussitôt")
	check(racer.tracker.index == posmod(left - RouteTracker.STEP_BACK, race.builder.samples.size()), "reposé en arrière : de %d à %d" % [left, racer.tracker.index])
	race.manager.respawn(racer)
	check(racer.respawns == 1, "une seconde demande ne compte pas")
	kart.take_hit()
	var place := racer.tracker.nearest()
	var last := kart.global_position
	var leap := 0.0
	var steps := 0
	while kart.carried and steps < 120 * 6:
		await ticks(1)
		steps += 1
		leap = maxf(leap, kart.global_position.distance_to(last))
		last = kart.global_position
	check_near(steps / 120.0, Pico.TOTAL_TIME, 0.1, "reposé en %.2f s" % (steps / 120.0))
	check(leap < 1.0, "porté sans saut : au plus %.2f m par pas" % leap)
	check(cuts[0] == 0, "sans coupure à l'image")
	check(kart.global_position.distance_to(place.origin) < 0.5, "à %.1f m du point de reprise" % kart.global_position.distance_to(place.origin))
	check(kart.up().dot(place.basis.y) > 0.99, "à plat sur la route")
	await seconds(Pico.LEAVE_TIME + 0.2)
	check(kart.grounded and kart.forward_speed > 10.0 and racer.respawns == 1, "repart : %.0f m/s" % kart.forward_speed)
	check(race.manager._picos.all(func(pico: Pico) -> bool: return pico.is_free() and not pico.visible), "Pico est reparti")
	race.free()


func test_each_kart_gets_its_own_rescue() -> void:
	var race := await _race(3)
	for racer: Racer in race.manager.racers:
		race.manager.respawn(racer)
	check(race.manager._picos.size() == 3, "%d secouristes" % race.manager._picos.size())
	for racer: Racer in race.manager.racers:
		check(await _until_delivered(racer.kart) < Pico.TOTAL_TIME + 0.1, "%s reposé" % racer.name)
	await seconds(Pico.LEAVE_TIME + 0.2)
	race.manager.respawn(race.manager.racers[0])
	check(race.manager._picos.size() == 3, "réutilisés")
	race.free()


## Tombé dans un vide, le kart repart avant, avec assez d'élan pour le franchir ; après un second échec, il repart de l'autre côté.
func test_gap_can_be_crossed_after_a_rescue() -> void:
	var race := await _race(1)
	var racer := race.viewed
	var samples := race.builder.samples
	var gaps := range(samples.size() - 1).filter(func(i: int) -> bool: return racer.tracker._is_gap(samples, i))
	check(not gaps.is_empty(), "des vides à franchir")
	for gap: int in gaps:
		var section := race.builder.segments.filter(func(s: RibbonBuilder.Segment) -> bool: return s.last >= gap)[0].name as String
		racer.kart.teleport(samples[gap])
		racer.tracker.jump_to(gap)
		racer.respawns = 0
		race.manager.respawn(racer)
		check(racer.tracker.index < gap, "%s : reposé avant le vide" % section)
		var steps := 0
		while racer.tracker.index <= gap + 10 and racer.respawns < 2 and steps < 120 * 15:
			await ticks(1)
			steps += 1
		check(racer.respawns == 1 and racer.tracker.index > gap + 10, "%s : vide franchi en %.1f s" % [section, steps / 120.0])
		print("       %s : vide franchi %.1f s après l'appel" % [section, steps / 120.0])
		racer.tracker.jump_to(gap)
		racer.tracker.step_back()
		racer.tracker._safe_index = gap
		racer.tracker.step_back()
		check(racer.tracker.index > gap, "%s : au second échec, de l'autre côté" % section)
	race.free()


## Tête en bas dans la boucle, le kart est reposé sur la route, pas sous elle.
func test_rescue_in_the_loop() -> void:
	var race := await _race(1)
	var racer := race.viewed
	var top := race.builder.index_at("Boucle", 0.5)
	racer.kart.teleport(race.builder.samples[top].translated_local(Vector3.UP * 0.1))
	racer.tracker.jump_to(top + RouteTracker.STEP_BACK) # Il recule jusqu'au sommet.
	race.manager.respawn(racer)
	await _until_delivered(racer.kart)
	check(racer.kart.up().y < -0.8, "tête en bas")
	await seconds(1.0)
	check(racer.kart.grounded and racer.respawns == 1, "repart sur la boucle")
	race.free()


## Joueur à contresens : Pico vient devant lui avec son panneau, le suit, puis s'en va dès que le kart est remis dans le bon sens.
func test_wrong_way_brings_the_sign() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.kart_count = 2
	race.random_seed = 1
	add_child(race)
	while race.manager.state != RaceManager.State.RACING:
		await ticks(1)
	var racer := race.manager.player()
	var kart := racer.kart
	var source := ScriptedSource.new()
	kart.add_child(source)
	kart.command_source = source
	source.command.throttle = 0.6
	await seconds(2.0)
	check(racer.guide == null, "personne dans le bon sens")
	var away := race.builder.index_at("Boulevard", 0.5) # Loin de l'adversaire, qui le percuterait de face.
	var here := race.builder.samples[away]
	kart.teleport(here.rotated_local(Vector3.UP, PI).translated_local(Vector3.UP * 0.1))
	racer.tracker.jump_to(away)
	await seconds(RaceManager.WRONG_WAY_TIME - 0.3)
	check(racer.guide == null, "pas d'alerte pour un simple tête-à-queue")
	await seconds(0.5) # Le délai part quand les roues touchent le sol.
	check(racer.guide != null, "Pico arrive après une seconde")
	await seconds(1.0)
	var guide := racer.guide
	check(guide != null and guide.visible and guide.step == Pico.Step.WARN, "Pico est venu")
	if guide:
		var place := kart.global_transform.affine_inverse() * guide.global_position
		check(place.z < -2.0 and absf(place.x) < 2.0 and place.y > 1.5, "devant le joueur : %s" % place)
		check(guide._figure.sign_up == 1.0 and not guide._hook.visible, "panneau en main")
	var box := AABB(kart.to_local(guide.global_position), Vector3.ZERO)
	for i: int in 20:
		await seconds(0.1)
		box = box.expand(kart.to_local(guide.global_position))
	check(box.size.x > 1.0 and box.size.y > 0.3 and box.size.length() < 4.0, "il vole de lui-même : %s" % box.size)
	check(not kart.carried and racer.respawns == 0 and kart.forward_speed > 5.0, "le joueur garde la main : porté %s, reprises %d, %.1f m/s" % [kart.carried, racer.respawns, kart.forward_speed])
	check(race.manager.racers.all(func(other: Racer) -> bool: return other.is_player or other.guide == null), "pas pour les adversaires")
	kart.teleport(race.builder.samples[racer.tracker.index].translated_local(Vector3.UP * 0.1))
	await seconds(0.2)
	check(racer.guide == null and guide.step == Pico.Step.PART, "il range son panneau")
	await seconds(Pico.PART_TIME)
	check(guide.is_free() and not guide.visible, "et s'en va")
	# Un sauvetage pendant l'avertissement : le même Pico pose son panneau et prend le crochet.
	kart.teleport(here.rotated_local(Vector3.UP, PI).translated_local(Vector3.UP * 0.1))
	racer.tracker.jump_to(away)
	await seconds(RaceManager.WRONG_WAY_TIME + 0.6)
	guide = racer.guide
	check(guide != null, "Pico est revenu")
	race.manager.respawn(racer)
	await seconds(0.4)
	check(kart.carried and racer.guide == null and guide._hook.visible and guide._figure.sign_up == 0.0, "il passe au sauvetage")
	check(race.manager._picos.filter(func(pico: Pico) -> bool: return not pico.is_free()).size() == 1, "un seul Pico à la fois")
	await seconds(Pico.TOTAL_TIME)
	check(not kart.carried and kart.forward().dot(-racer.tracker.nearest().basis.z) > 0.8, "et le remet dans le bon sens")
	race.free()
