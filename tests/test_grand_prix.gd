extends TestCase
## Circuits du catalogue et enchaînement du Grand Prix.


func _race(track: int, grand_prix: bool) -> Race:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.track = track
	race.grand_prix = grand_prix
	race.with_player = grand_prix
	race.laps = 1
	race.random_seed = 1
	add_child(race)
	return race


func test_circuits_are_continuous() -> void:
	for index: int in TrackCatalog.BUILDERS.size():
		var track := TrackCatalog.lay_out(index)
		var label := TrackCatalog.NAMES[index]
		for i: int in track.samples.size():
			var next := track.samples[(i + 1) % track.samples.size()]
			var gap := track.samples[i].origin.distance_to(next.origin)
			if i in track.holes: # Tremplin, vol plané ou marche : test_every_kart_laps_the_circuit vérifie qu'on retombe sur la route.
				check_near(gap, track.holes[i], 0.1, "%s : vide à l'échantillon %d" % [label, i])
				continue
			check(gap < 2.5, "%s : trou de %.1f m à l'échantillon %d" % [label, gap, i])
			if gap > 0.1:
				check((next.origin - track.samples[i].origin).normalized().dot(-track.samples[i].basis.z) > 0.9, "%s : repli à %d" % [label, i])
		print("       %s : %.0f m" % [label, track.distances[-1]])


func test_second_circuit_with_twelve_karts() -> void:
	var race := _race(1, false)
	var limit := 0
	while race.manager.racers.any(func(r: Racer) -> bool: return not r.has_finished()) and limit < 120 * 110:
		await ticks(1)
		limit += 1
	var times: Array[float] = []
	var respawns := 0
	for racer: Racer in race.manager.racers:
		check(racer.has_finished(), "%s n'a pas fini : %s" % [racer.name, racer.tracker.segment_name()])
		times.append(racer.finish_time)
		respawns += racer.respawns
	print("       Lagune, 1 tour : %.1f à %.1f s, réapparitions : %d" % [times.min(), times.max(), respawns])
	check(respawns <= 2, "%d réapparitions" % respawns)


func test_points_and_ties() -> void:
	var prix := GrandPrix.new()
	prix.finish_round(["A", "B", "C"] as Array[String])
	prix.finish_round(["B", "A", "C"] as Array[String])
	check(prix.total("A") == 27 and prix.total("B") == 27 and prix.total("C") == 20, "barème")
	check(prix.standings() == (["B", "A", "C"] as Array[String]), "égalité départagée par la dernière arrivée")


func test_every_circuit_belongs_to_one_cup() -> void:
	var tracks: Array = []
	for cup: Array in TrackCatalog.CUPS:
		tracks.append_array(cup)
	tracks.sort()
	check(tracks == range(TrackCatalog.NAMES.size()), "circuits des coupes : %s" % [tracks])
	check(TrackCatalog.CUP_NAMES.size() == TrackCatalog.CUPS.size(), "chaque coupe a un nom")


func test_rounds_follow_each_other() -> void:
	GrandPrix.current = null
	GrandPrix.chosen_cup = 3
	var tracks := TrackCatalog.CUPS[3]
	var first := _race(0, true)
	check(first.track == tracks[0] and first.manager.player().rank == 12, "première manche : départ dernier")
	await ticks(5)
	first.manager.player().rank = 3
	first.manager.racers[2].rank = 12
	check(first.close_round(), "manche suivante")
	first.free()
	var second := _race(0, true)
	check(second.track == tracks[1], "deuxième circuit de la coupe")
	check(second.manager.player().rank == 3, "grille selon l'arrivée précédente : %d" % second.manager.player().rank)
	check(second.viewed.is_player, "la caméra suit le joueur")
	second.cup.round_index = tracks.size() - 1
	check(not second.close_round() and second.gp_over, "classement final")
	check(GrandPrix.current.total("Joueur") == 20, "points cumulés : %d" % GrandPrix.current.total("Joueur"))
	check(second.close_round() and GrandPrix.current == null, "nouveau Grand Prix")
	GrandPrix.chosen_cup = 0
