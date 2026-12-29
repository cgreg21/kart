extends TestCase
## Validation d'un circuit : une vraie course à douze karts, avec objets, chocs, dangers et autres routes.
## tools/test.sh lance ce fichier une fois par circuit, en parallèle (variable CIRCUIT).

## Réapparitions tolérées pour douze karts : un objet peut pousser quelqu'un dans le vide, le tracé ne doit piéger personne.
const FALLS := 4


func test_full_race() -> void:
	for index: int in circuits():
		var label := TrackCatalog.NAMES[index]
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = index
		race.kart_count = 12
		race.with_player = false
		race.laps = 1
		race.random_seed = 3
		add_child(race)
		var items := [0]
		var spins: Dictionary[String, int] = {}
		var falls: Dictionary[String, int] = {}
		var forks: Dictionary[String, Dictionary] = {}
		var known: Dictionary[Racer, int] = {}
		for racer: Racer in race.manager.racers:
			racer.kart.spun_out.connect(func() -> void: spins[racer.tracker.segment_name()] = spins.get(racer.tracker.segment_name(), 0) + 1)
			racer.kart.items.used.connect(func(_kind: ItemCatalog.Kind) -> void: items[0] += 1)
			known[racer] = 0
		var steps := 0
		var last_seen: Dictionary[Racer, String] = {}
		while race.manager.racers.any(func(r: Racer) -> bool: return not r.has_finished()) and steps < 120 * 150:
			await ticks(1)
			steps += 1
			for racer: Racer in race.manager.racers:
				if racer.respawns > known[racer]:
					known[racer] = racer.respawns
					falls[last_seen[racer]] = falls.get(last_seen[racer], 0) + 1
				elif racer.kart.grounded:
					last_seen[racer] = racer.tracker.segment_name()
				if racer.tracker.route:
					(forks.get_or_add(racer.tracker.route.path.segments[0].name, {}) as Dictionary)[racer] = true
		var times: Array[float] = []
		var total := 0
		for racer: Racer in race.manager.racers:
			check(racer.has_finished(), "%s : %s n'a pas fini, arrêté à %s" % [label, racer.name, racer.tracker.segment_name()])
			times.append(racer.finish_time)
			total += racer.respawns
		var taken: PackedStringArray = []
		for fork: String in forks:
			taken.append("%s %d" % [fork, forks[fork].size()])
		print("       %s : %.1f à %.1f s, %d objets lancés, autres routes %s, têtes-à-queue %s, chutes %s" % [label, times.min(), times.max(), items[0], ", ".join(taken), spins, falls])
		check(items[0] >= 12, "%s : %d objets lancés" % [label, items[0]])
		check(total <= FALLS, "%s : %d réapparitions, %s" % [label, total, falls])
		check(times.max() < times.min() + 30.0, "%s : le dernier finit à %.1f s du premier" % [label, times.max() - times.min()])
		race.free()
