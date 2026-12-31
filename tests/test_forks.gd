extends TestCase
## Autres routes : praticables d'un bout à l'autre, comptées dans la progression, aussi rapides que le tracé, sans rien au-dessus.
## tools/test.sh lance ce fichier une fois par circuit, en parallèle (variable CIRCUIT).

## Écart de temps toléré entre deux routes (s) : le choix se fait au goût, pas au chronomètre.
const BALANCE := 1.0
## Hauteur libre sous une route qui en croise une autre (m).
const CLEARANCE := 5.0


## Temps entre l'entrée et la sortie de l'embranchement, par une route ou par l'autre.
func _crossing(race: Race, fork: RibbonBuilder.Cut, by_fork: bool) -> float:
	var racer := race.viewed
	var kart := racer.kart
	var count := race.builder.samples.size()
	var from := posmod(fork.first - 30, count)
	kart.teleport(race.builder.samples[from])
	kart.velocity = kart.forward() * kart.stats.max_speed
	racer.tracker.jump_to(from)
	racer.ai.reset()
	racer.ai.detour = fork if by_fork else null
	var respawns := racer.respawns
	var steps := 0
	var on_fork := 0
	var last_index := from
	var worst := 0
	while posmod(racer.tracker.index - from + 10, count) < fork.last - fork.first + 60 and steps < 120 * 40:
		await ticks(1)
		steps += 1
		on_fork += 1 if racer.tracker.route == fork else 0
		worst = maxi(worst, absi(posmod(racer.tracker.index - last_index + count / 2, count) - count / 2))
		last_index = racer.tracker.index
	var label := "%s, %s" % [fork.path.segments[0].name, "autre route" if by_fork else "tracé"]
	check(steps < 120 * 40, "%s : trajet terminé, arrêt à %s" % [label, racer.tracker.segment_name()])
	check(racer.respawns == respawns, "%s : %d réapparitions, vers %d sur %d" % [label, racer.respawns - respawns, racer.tracker.route_index, fork.path.samples.size()])
	check((on_fork > 200) == by_fork, "%s : %d pas sur l'autre route" % [label, on_fork])
	check(worst < 45, "%s : la progression saute de %d échantillons" % [label, worst])
	return steps / 120.0


func test_forks_are_as_fast_as_the_road() -> void:
	for index: int in circuits():
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = index
		race.kart_count = 1
		race.with_player = false
		race.laps = 99
		race.random_seed = 1
		add_child(race)
		for child: Node in race.get_children():
			if child is ItemBox or child is TrackHazard:
				child.queue_free()
		race.manager.skill = Difficulty.level(Difficulty.Level.HARD)
		while race.manager.state != RaceManager.State.RACING:
			await ticks(1)
		race.viewed.ai.use_forks = false
		race.viewed.ai.use_shortcuts = false
		race.viewed.ai.lane = 0.0
		check(not race.builder.forks.is_empty(), "%s : au moins une autre route" % TrackCatalog.NAMES[index])
		for fork: RibbonBuilder.Cut in race.builder.forks:
			var road := await _crossing(race, fork, false)
			var other := await _crossing(race, fork, true)
			print("       %s, %s : tracé %.2f s, autre route %.2f s" % [TrackCatalog.NAMES[index], fork.path.segments[0].name, road, other])
			check(absf(road - other) < BALANCE, "%s : %.2f s d'écart" % [fork.path.segments[0].name, other - road])
		race.free()


## Deux routes qui se croisent laissent passer un kart entre elles, sauf là où elles se séparent et se rejoignent.
func test_crossings_leave_headroom() -> void:
	for index: int in circuits():
		var track := TrackCatalog.lay_out(index)
		for fork: RibbonBuilder.Cut in track.forks:
			for i: int in range(0, fork.path.samples.size(), 2):
				var here := fork.path.samples[i].origin
				for segment: RibbonBuilder.Segment in track.segments:
					for k: int in range(segment.first, segment.last + 1, 2):
						var gap := absf(track.samples[k].origin.y - here.y)
						var apart := Vector2(track.samples[k].origin.x - here.x, track.samples[k].origin.z - here.z).length()
						if gap > 1.0 and gap < CLEARANCE and track.samples[k].basis.y.y > 0.7:
							check(apart > segment.style.width / 2.0, "%s : %s passe à %.1f m de %s" % [TrackCatalog.NAMES[index], fork.path.segments[0].name, gap, segment.name])


## Une autre route en antigravité ne l'allume pas là où elle recouvre le tracé.
func test_joints_stay_ordinary() -> void:
	for index: int in circuits():
		var track := TrackCatalog.lay_out(index)
		for fork: RibbonBuilder.Cut in track.forks:
			var segment := fork.path.segments[0]
			var ends: Array[int] = [fork.first, fork.last]
			if not segment.style.antigravity or ends.any(func(i: int) -> bool: return track._segment_of(i).style.antigravity):
				continue
			var half := segment.style.width / 2.0
			var laps := fork.path._laps(segment, -half, half, track)
			check(laps.x > 0 and laps.y > 0, "%s : raccords ordinaires, %s rangées" % [segment.name, laps])
			check(laps.x + laps.y < fork.path.samples.size() - 10, "%s : l'antigravité garde sa place" % segment.name)


## En course, les adversaires se partagent entre les routes.
func test_rivals_use_both_roads() -> void:
	for index: int in circuits():
		var track := TrackCatalog.lay_out(index)
		var ai := AIController.new()
		ai.tracker = RouteTracker.new(track)
		ai.use_forks = true
		ai.use_shortcuts = false
		ai.kart = KartController.new()
		ai.kart.items = ItemController.new()
		for fork: RibbonBuilder.Cut in track.forks:
			var taken := 0
			for attempt: int in 60:
				ai.reset()
				ai.tracker.jump_to(posmod(fork.first - 30, track.samples.size()))
				ai._update_detour()
				taken += 1 if ai.detour == fork else 0
			check(taken > 10 and taken < 50, "%s : prise %d fois sur 60" % [fork.path.segments[0].name, taken])
		ai.kart.items.free()
		ai.kart.free()
