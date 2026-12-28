extends TestCase
## Course : départ, classement, tours, réapparition et contacts.


func _race(with_player: bool, kart_count: int = 12, laps: int = 1) -> Race:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.with_player = with_player
	race.kart_count = kart_count
	race.laps = laps
	race.random_seed = 1
	add_child(race)
	return race


func test_start_grades() -> void:
	for case: Array in [[0.0, RaceManager.StartGrade.NONE], [0.5, RaceManager.StartGrade.GOOD],
			[1.8, RaceManager.StartGrade.PERFECT], [2.5, RaceManager.StartGrade.STALL]]:
		check(RaceManager.start_grade(case[0]) == case[1], "appui de %.1f s" % case[0])


func test_circuit_is_continuous() -> void:
	var track := CircuitOne.lay_out()
	for i: int in track.samples.size():
		var next := track.samples[(i + 1) % track.samples.size()]
		var gap := track.samples[i].origin.distance_to(next.origin)
		check(gap < 17.0, "trou de %.1f m à l'échantillon %d" % [gap, i])
		if gap > 0.1 and gap < 2.5:
			check((next.origin - track.samples[i].origin).normalized().dot(-track.samples[i].basis.z) > 0.9, "repli à %d" % i)
	print("       circuit : %.0f m" % track.distances[-1])


func test_grid_waits_for_the_signal() -> void:
	var race := _race(true)
	var player := race.manager.player()
	var source := ScriptedSource.new()
	race.add_child(source)
	player.kart.command_source = source
	source.command.throttle = 1.0
	await seconds(1.0)
	check(player.kart.velocity.length() < 0.5 and player.kart.grounded, "immobile sur la grille")
	check(player.rank == 12, "le joueur part dernier")
	source.command.throttle = 0.0
	await seconds(1.3)
	source.command.throttle = 1.0 # 1,7 s avant le départ.
	while race.manager.state == RaceManager.State.COUNTDOWN:
		await ticks(1)
	await ticks(2)
	check(player.kart.boost.is_active() and player.kart.boost.current.speed_multiplier > 1.15, "départ parfait")
	await seconds(1.0)
	check(player.kart.forward_speed > 20.0, "lancé : %.1f m/s" % player.kart.forward_speed)


func test_full_race_with_twelve_karts() -> void:
	var race := _race(false)
	var began := Time.get_ticks_msec()
	var limit := 0
	while race.manager.racers.any(func(r: Racer) -> bool: return not r.has_finished()) and limit < 120 * 110:
		await ticks(1)
		limit += 1
	var times: Array[float] = []
	var respawns := 0
	var ranks := {}
	for racer: Racer in race.manager.racers:
		check(racer.has_finished(), "%s n'a pas fini : %s" % [racer.name, racer.tracker.segment_name()])
		times.append(racer.finish_time)
		respawns += racer.respawns
		ranks[racer.rank] = racer.finish_time
	print("       12 karts, 1 tour : %.1f à %.1f s, réapparitions : %d, calcul %.1f ms par pas" % [
		times.min(), times.max(), respawns, float(Time.get_ticks_msec() - began) / limit])
	check(ranks.size() == 12, "places uniques")
	for place: int in range(2, 13):
		check(ranks.get(place, 0.0) >= ranks.get(place - 1, INF), "classement conforme aux temps, place %d" % place)
	check(respawns <= 2, "%d réapparitions" % respawns)


func _pair(antigravity: bool, gap: Vector3) -> Array[KartController]:
	add_floor(antigravity)
	var karts: Array[KartController] = [await add_fast_kart(), await add_fast_kart()]
	karts[1].global_position = karts[0].global_position + gap
	karts[1].velocity = karts[0].velocity
	var contacts := KartContacts.new()
	contacts.karts = karts
	add_child(contacts)
	return karts


func test_side_bump_respects_weight() -> void:
	var karts := await _pair(false, Vector3(1.0, 0, 0))
	karts[1].stats = karts[1].stats.duplicate()
	karts[1].stats.weight = 3.0
	var origin := [karts[0].global_position.x, karts[1].global_position.x]
	await seconds(0.5)
	var moved_light: float = origin[0] - karts[0].global_position.x
	var moved_heavy: float = karts[1].global_position.x - origin[1]
	check(moved_light > 0.1 and moved_heavy > 0.0, "les karts s'écartent")
	check(moved_light > moved_heavy * 1.8, "léger %.2f m, lourd %.2f m" % [moved_light, moved_heavy])
	check(not karts[0].boost.is_active(), "pas de boost au sol")


func test_antigravity_bump_boosts_both() -> void:
	var karts := await _pair(true, Vector3(1.0, 0, 0))
	await seconds(0.1)
	check(karts[0].boost.is_active() and karts[1].boost.is_active(), "boost de collision antigravité")


func test_slipstream() -> void:
	var karts := await _pair(false, Vector3(0, 0, -8.0))
	await seconds(1.0)
	check(not karts[0].boost.is_active(), "pas encore aspiré")
	await seconds(0.6)
	check(karts[0].boost.is_active() and not karts[1].boost.is_active(), "aspiration du seul suiveur")


func test_player_finish_ends_the_race() -> void:
	var race := _race(true)
	for child: Node in race.get_children():
		if child is ItemBox: # On mesure ici le rythme de l'IA, pas la chance aux objets.
			child.queue_free()
	var player := race.manager.player()
	player.kart.command_source = player.ai
	var limit := 0
	while race.manager.state != RaceManager.State.FINISHED and limit < 120 * 90:
		await ticks(1)
		limit += 1
	check(player.has_finished() and player.finish_time > 40.0, "temps du joueur : %.1f s" % player.finish_time)
	var best := INF
	for racer: Racer in race.manager.racers:
		if racer.has_finished():
			best = minf(best, racer.finish_time)
	print("       joueur sans départ accéléré : %de sur 12, à %.1f s du premier" % [player.rank, player.finish_time - best])
	check(player.finish_time - best < 5.0, "le peloton de tête reste à portée")
	check(player.kart.command_source == player.ai, "l'IA prend le relais")
	check(not race._can_restart(), "pas de redémarrage accidentel")
	await seconds(2.6)
	check(race._can_restart(), "redémarrage possible ensuite")
