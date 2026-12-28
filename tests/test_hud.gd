extends TestCase
## HUD de course : chaque écran se dessine sans erreur et reste dans le cadre.


func test_format_time() -> void:
	check(HudWidget.format_time(0.0) == "0:00.00", "zéro")
	check(HudWidget.format_time(83.456) == "1:23.46", "minutes et centièmes")
	check(HudWidget.format_time(59.999) == "1:00.00", "arrondi à la minute")
	check(HudWidget.format_time(-1.0) == "0:00.00", "jamais négatif")


func _widgets(race: Race) -> Array[HudWidget]:
	var found: Array[HudWidget] = []
	found.assign(race.find_children("*", "Control", true, false).filter(func(node: Node) -> bool: return node is HudWidget))
	return found


## tools/test.sh compte toute erreur de script, y compris dans _draw, comme un échec.
func test_every_state_draws() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.laps = 1
	add_child(race)
	await seconds(0.5)
	var widgets := _widgets(race)
	check(widgets.size() == 7, "sept éléments, %d trouvés" % widgets.size())
	var draws: Array[int] = [0]
	for widget: HudWidget in widgets:
		widget.draw.connect(func() -> void: draws[0] += 1)
		var screen := widget.get_viewport_rect().grow(1.0)
		check(screen.encloses(widget.get_global_rect()), "élément dans l'écran : %s" % widget.get_global_rect())
	await seconds(4.0)
	var items := race.viewed.kart.items
	for kind: ItemCatalog.Kind in ItemCatalog.Kind.values():
		items.held.clear()
		items.give(kind)
		items.shield = 4.0
		await seconds(0.1)
	await _finish(race)
	check(draws[0] > 0, "le HUD se dessine")
	race.free()


func test_grand_prix_tables_draw() -> void:
	GrandPrix.current = null
	var race := (load("res://gameplay/race/grand_prix.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	add_child(race)
	await seconds(0.3)
	await _finish(race)
	race.close_round()
	race.gp_over = true
	await seconds(0.5)
	# Le Grand Prix peut s'effacer avant la scène : le tableau doit y survivre.
	GrandPrix.current = null
	await seconds(0.1)
	check(race.cup.total(race.viewed.name) > 0, "classement final toujours lisible")
	race.free()


func test_time_trial_draws() -> void:
	var race := (load("res://gameplay/race/time_trial.tscn") as PackedScene).instantiate() as Race
	race.ghost_path = "user://test/hud_%d.ghost" % OS.get_process_id()
	add_child(race)
	await seconds(5.0)
	await _finish(race)
	race.free()


## Affiche l'arrivée sans rouler toute la course.
func _finish(race: Race) -> void:
	race.viewed.finish_time = 83.4
	race.manager.state = RaceManager.State.FINISHED
	await seconds(0.5)
	check(_widgets(race).any(func(widget: HudWidget) -> bool: return widget is ResultsWidget and widget.visible), "tableau affiché")
