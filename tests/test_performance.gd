extends TestCase
## Optimisations : elles ne doivent rien changer d'autre que la vitesse.


func _reference_step(samples: Array[Transform3D], index: int, position: Vector3) -> int:
	var best := INF
	var found := index
	for away: int in range(-RouteTracker.SEARCH_BACK, RouteTracker.SEARCH_AHEAD + 1):
		var candidate := posmod(index + away, samples.size())
		var distance := position.distance_squared_to(samples[candidate].origin)
		if distance < best:
			best = distance
			found = candidate
	return found


## La recherche courte suit un kart lancé exactement comme la recherche complète, sur un tour entier.
func test_short_route_search_is_exact() -> void:
	for track: int in TrackCatalog.NAMES.size():
		var builder := TrackCatalog.lay_out(track)
		builder.shortcuts.clear()
		builder.forks.clear() # La recherche de référence ne connaît que le tracé.
		var tracker := RouteTracker.new(builder)
		var samples := builder.samples
		var expected := 0
		var wrong := 0
		var place := 0.0
		while place < samples.size() - 2:
			place += 0.35 / RibbonBuilder.STEP # 42 m/s à 120 Hz, turbo compris.
			var at := samples[int(place)].interpolate_with(samples[int(place) + 1], fmod(place, 1.0)) * Vector3(sin(place * 0.05) * 5.0, 0.3, 0)
			tracker.step(1.0 / 120.0, at)
			expected = _reference_step(samples, expected, at)
			wrong += 1 if tracker.index != expected else 0
		check(wrong == 0, "%s : %d écarts" % [TrackCatalog.NAMES[track], wrong])


func test_distance_ahead() -> void:
	var builder := TrackCatalog.lay_out(0)
	var tracker := RouteTracker.new(builder)
	var count := builder.samples.size()
	for start: int in [0, 100, count - 5]:
		for distance: float in [0.0, 8.0, 45.0]:
			var travelled := 0.0
			var expected := start
			while travelled < distance:
				var next := (expected + 1) % count
				travelled += maxf(builder.samples[expected].origin.distance_to(builder.samples[next].origin), 0.05)
				expected = next
			var found := tracker.distance_ahead(start, distance)
			check(absi(posmod(found - expected + count / 2, count) - count / 2) <= 1, "depuis %d, %.0f m : %d au lieu de %d" % [start, distance, found, expected])


func _lods(mesh: Mesh) -> Array:
	return RenderingServer.mesh_get_surface(mesh.get_rid(), 0).get("lods", [])


func test_scenery_has_levels_of_detail() -> void:
	var tree := SceneryModels.round_tree()
	var detailed := PartMesh.with_lods(tree)
	check(detailed.surface_get_array_index_len(0) == (tree as ArrayMesh).surface_get_array_index_len(0) or (tree as ArrayMesh).surface_get_array_index_len(0) == 0, "le modèle proche ne change pas")
	check(detailed.get_aabb().is_equal_approx(tree.get_aabb()), "même encombrement")
	check(not _lods(detailed).is_empty(), "versions simplifiées de l'arbre")
	check(_lods(VergeGrass._tuft()).size() == 2, "deux versions simplifiées de la touffe d'herbe")


func test_adaptive_resolution() -> void:
	var budget := 1000.0 / 60.0
	check(Graphics.adapt(1.0, 25.0, 20.0, budget) < 1.0, "baisse quand la carte graphique traîne")
	check(Graphics.adapt(1.0, 25.0, 4.0, budget) == 1.0, "rien à gagner si c'est le processeur")
	check(Graphics.adapt(Graphics.ADAPTIVE_LOWEST, 40.0, 38.0, budget) == Graphics.ADAPTIVE_LOWEST, "plancher")
	check(Graphics.adapt(0.8, budget, 5.0, budget) > 0.8, "remonte avec de la marge")
	check(Graphics.adapt(0.8, budget, 12.0, budget) == 0.8, "sinon ne bouge pas")
	check(Graphics.adapt(1.0, 23.0, 13.6, budget) < 1.0, "baisse aussi quand l'affichage, non mesuré, prend le reste")
	check(Graphics.adapt(1.0, 40.0, 30.0, budget) < Graphics.adapt(1.0, 25.0, 20.0, budget), "plus vite quand le retard est grand")
	check(Graphics.adapt(0.65, 40.0, 38.0, budget, 0.5) < 0.65, "plus bas quand l'image est très fine")
	Graphics.strained = false
	check(not Graphics.is_strained(0.8, 30.0, 25.0, budget, 0.5), "de la marge : le flou reste")
	check(Graphics.is_strained(0.5, 30.0, 25.0, budget, 0.5), "au plancher et en retard : le flou s'efface")
	check(not Graphics.is_strained(0.5, 30.0, 6.0, budget, 0.5), "pas si c'est le processeur")
	Graphics.strained = true
	check(Graphics.is_strained(0.5, 15.0, 9.0, budget, 0.5), "et ne clignote pas")
	Graphics.strained = false


func test_idle_hud_is_not_redrawn() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.kart_count = 2
	add_child(race)
	await seconds(1.0)
	var draws: Array[int] = [0]
	for kind: String in ["LapWidget", "ItemWidget", "RankWidget"]:
		(race.find_children("*", kind, true, false)[0] as HudWidget).draw.connect(func() -> void: draws[0] += 1)
	await seconds(1.0)
	check(draws[0] == 0, "sur la grille, rien ne change : %d dessins" % draws[0])
	race.free()
