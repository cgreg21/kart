extends TestCase
## Raccourcis : praticables, comptés dans la progression, rentables avec une Turbine seulement.


## Temps pour aller de 50 échantillons avant l'entrée à 40 après la sortie.
func _crossing(race: Race, shortcut: RibbonBuilder.Cut, by_path: bool, turbine: bool) -> float:
	var racer := race.viewed
	var kart := racer.kart
	kart.teleport(race.builder.samples[shortcut.first - 50])
	kart.velocity = kart.forward() * kart.stats.max_speed
	racer.tracker.jump_to(shortcut.first - 50)
	racer.ai.use_shortcuts = by_path
	racer.ai.detour = shortcut if by_path else null
	kart.items.held.clear()
	if turbine:
		kart.items.held.append(ItemCatalog.Kind.TURBINE)
	racer.ai._item_delay = 0.0
	var respawns := racer.respawns
	var steps := 0
	var on_path := 0
	var goal := (shortcut.last + 40) % race.builder.samples.size()
	while absi(racer.tracker.index - goal) > 3 and steps < 120 * 25:
		await ticks(1)
		steps += 1
		if kart.surface() and kart.surface().surface_name == "raccourci":
			on_path += 1
	check(steps < 120 * 25, "trajet terminé")
	check(racer.respawns == respawns, "aucune réapparition")
	check((on_path > 60) == by_path, "chemin emprunté : %d pas" % on_path)
	return steps / 120.0


func test_shortcuts_pay_only_with_a_turbine() -> void:
	for track: int in TrackCatalog.BUILDERS.size():
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = track
		race.kart_count = 1
		race.with_player = false
		race.laps = 99
		race.random_seed = 1
		add_child(race)
		race.manager.skill = Difficulty.level(Difficulty.Level.HARD) # Plein gaz.
		race.viewed.ai.skill.seeks_boxes = false # Un détour vers une boîte fausserait la mesure.
		while race.manager.state != RaceManager.State.RACING:
			await ticks(1)
		for shortcut: RibbonBuilder.Cut in race.builder.shortcuts:
			var road := await _crossing(race, shortcut, false, false)
			var path := await _crossing(race, shortcut, true, false)
			var road_turbine := await _crossing(race, shortcut, false, true)
			var path_turbine := await _crossing(race, shortcut, true, true)
			print("       %s, %s : route %.2f s, chemin %.2f s ; avec Turbine %.2f et %.2f s" % [
				TrackCatalog.NAMES[track], shortcut.path.segments[0].name, road, path, road_turbine, path_turbine])
			check(path > road, "sans Turbine, le chemin ne doit rien rapporter")
			check(path_turbine < road_turbine - 0.15, "avec une Turbine, il doit rapporter")
		race.free()
