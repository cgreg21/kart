extends TestCase
## Adversaires : niveaux de difficulté, boîtes visées, pièges évités, kart perdu replacé.


## Un kart seul, lancé en ligne droite sur le premier circuit.
func _solo(skill: Difficulty) -> Racer:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.kart_count = 2 # Le joueur reste sur la grille.
	race.random_seed = 1
	add_child(race)
	race.manager.skill = skill
	var racer := race.manager.racers[0]
	racer.ai.skill = skill
	racer.ai.lane = 1.0
	await seconds(4.5)
	return racer


func _count_hits(racer: Racer) -> Array[int]:
	var hits: Array[int] = [0]
	racer.kart.spun_out.connect(func() -> void: hits[0] += 1)
	return hits


func test_levels_get_harder() -> void:
	var levels: Array = Difficulty.Level.values().map(func(index: int) -> Difficulty: return Difficulty.level(index as Difficulty.Level))
	check(levels.size() == Difficulty.NAMES.size(), "un nom par niveau")
	for i: int in range(1, levels.size()):
		var easier: Difficulty = levels[i - 1]
		var harder: Difficulty = levels[i]
		check(harder.pace.x > easier.pace.x and harder.pace.y > easier.pace.y, "rythme")
		check(harder.vigilance > easier.vigilance, "vigilance")
		check(harder.pace.y <= 1.0, "jamais plus vite que la physique du joueur")


func test_traps_are_avoided_only_when_seen() -> void:
	for vigilance: float in [1.0, 0.0]:
		var skill := Difficulty.level(Difficulty.Level.NORMAL)
		skill.vigilance = vigilance
		skill.seeks_boxes = false
		var racer := await _solo(skill)
		var hits := _count_hits(racer)
		var samples := racer.tracker.builder.samples
		var trap := ItemTrap.new()
		trap.transform = samples[racer.tracker.distance_ahead(racer.tracker.index, 42.0)].translated_local(Vector3(1.0, 0, 0))
		racer.kart.get_parent().add_child(trap)
		await seconds(4.0) # Un choc immobilise 1,5 s.
		check(hits[0] == (0 if vigilance == 1.0 else 1), "vigilance %.0f : %d choc" % [vigilance, hits[0]])
		check(racer.respawns == 0 and racer.kart.forward_speed > 10.0, "le kart continue")
		racer.kart.get_parent().free()


func test_boxes_are_sought() -> void:
	var skill := Difficulty.level(Difficulty.Level.NORMAL)
	var racer := await _solo(skill)
	var box := ItemBox.new()
	box.transform = racer.tracker.builder.samples[racer.tracker.distance_ahead(racer.tracker.index, 42.0)].translated_local(Vector3(4.5, 0, 0))
	racer.kart.get_parent().add_child(box)
	await ticks(2)
	check_near(racer.ai._choose_line(), 4.5, 0.4, "vise la boîte")
	racer.kart.items.held.assign([ItemCatalog.Kind.BUBBLE, ItemCatalog.Kind.BUBBLE])
	check_near(racer.ai._choose_line(), 1.0, 0.01, "les mains pleines, garde sa voie")
	racer.kart.items.held.clear()
	var trap := ItemTrap.new()
	trap.transform = box.transform
	racer.kart.get_parent().add_child(trap)
	racer.ai.skill.vigilance = 1.0
	await ticks(1)
	check(absf(racer.ai._choose_line() - 4.5) > AIController.TRAP_MARGIN - 0.5, "un piège sur la boîte passe avant elle")
	racer.kart.get_parent().free()


func test_lost_kart_is_put_back() -> void:
	var racer := await _solo(Difficulty.level(Difficulty.Level.NORMAL))
	var source := ScriptedSource.new()
	racer.kart.add_child(source)
	racer.kart.command_source = source
	source.command.throttle = 0.5
	var wrong_way := racer.tracker.builder.samples[racer.tracker.index + 60].rotated_local(Vector3.UP, PI)
	racer.kart.teleport(wrong_way)
	await seconds(RaceManager.IDLE_TIME - 1.0)
	check(racer.respawns == 0 and racer.kart.forward_speed > 5.0, "roule à contresens")
	await seconds(1.5)
	check(racer.respawns >= 1, "replacé après %.0f s sans avancer" % RaceManager.IDLE_TIME)
	racer.kart.get_parent().free()
