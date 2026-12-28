extends TestCase
## Les six karts : écarts documentés, conduite sûre sur chaque circuit, équilibre.


func test_levels_and_ranges() -> void:
	check(is_equal_approx(KartCatalog.ratio(10.0, 1.0, 2.0, 3.0), 1.0), "niveau 10 : réglage de base")
	check_near(KartCatalog.ratio(1.0, 7.525, 7.75, 8.0), 0.971, 0.001, "vitesse au niveau 1")
	check_near(KartCatalog.ratio(20.0, 7.525, 7.75, 8.0), 1.032, 0.001, "vitesse au niveau 20")
	var base := KartCatalog.stats(0)
	for model: int in range(1, KartCatalog.NAMES.size()):
		var stats := KartCatalog.stats(model)
		check(stats != base and stats.mini_turbos[0] != base.mini_turbos[0], "réglages indépendants")
		check(is_equal_approx(stats.gravity, base.gravity), "le reste est commun")
	check(KartCatalog.stats(2).acceleration_response > base.acceleration_response * 1.3, "Puce démarre vite")
	check(KartCatalog.stats(3).weight > KartCatalog.stats(2).weight * 4.0, "Mastoc bouscule Puce")
	check(is_equal_approx(base.charge_thresholds[0], 256.0), "les réglages de base sont intacts")


## Un tour lancé en pilotage automatique, sans objet, par kart et par circuit.
func test_every_kart_laps_both_circuits() -> void:
	for track: int in TrackCatalog.BUILDERS.size():
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = track
		race.kart_count = KartCatalog.NAMES.size()
		race.with_player = false
		race.laps = 2
		race.random_seed = 1
		add_child(race)
		for child: Node in race.get_children():
			if child is ItemBox:
				child.queue_free()
		race.manager.contacts.karts = [] as Array[KartController] # Chacun roule pour soi.
		for racer: Racer in race.manager.racers:
			racer.ai.lane = 0.0
		var limit := 0
		while race.manager.racers.any(func(r: Racer) -> bool: return not r.has_finished()) and limit < 120 * 190:
			await ticks(1)
			limit += 1
		var times: Array[float] = []
		var texts: PackedStringArray = []
		for racer: Racer in race.manager.racers:
			check(racer.has_finished() and racer.respawns == 0, "%s : tour propre" % KartCatalog.NAMES[racer.model])
			times.append(racer.finish_time)
			texts.append("%s %.1f" % [KartCatalog.NAMES[racer.model], racer.finish_time])
		print("       %s, 2 tours : %s" % [TrackCatalog.NAMES[track], ", ".join(texts)])
		# Seul en piste, la vitesse domine ; en course, chocs et relances rééquilibrent (docs/ROADMAP.md).
		check(times.max() < times.min() * 1.04, "écart de %.1f %%" % (100.0 * (times.max() / times.min() - 1.0)))
		race.free()
