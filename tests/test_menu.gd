extends TestCase
## Menus : chaque chemin mène à la bonne scène, réglages gardés, pause utilisable.


func _press(action: String) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _presses(actions: Array[String]) -> void:
	for action: String in actions:
		await _press(action)


## Vrai bouton de manette, à travers l'InputMap.
func _button(index: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _menu() -> MainMenu:
	GameSettings.path = "user://test/settings_%d.cfg" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(GameSettings.path.get_base_dir())
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	MainMenu._greeted = true # L'écran titre a son propre test.
	var menu := (load("res://ui/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await ticks(3)
	return menu


## Scène ouverte par le menu, à la place de la scène courante.
func _opened() -> Node:
	for i: int in 10:
		await get_tree().process_frame
	return get_tree().current_scene


func _close(scene: Node, menu: MainMenu) -> void:
	menu.free()
	if scene:
		get_tree().current_scene = null
		scene.free()
	Race.chosen_track = -1
	Race.chosen_kart = 0
	Race.chosen_engine = EngineClass.Level.CC150
	Race.chosen_difficulty = Difficulty.Level.NORMAL
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	DirAccess.remove_absolute(GameSettings.path)


func test_race_with_chosen_kart_and_track() -> void:
	var menu: MainMenu = await _menu()
	await _presses(["ui_accept", "ui_right", "ui_accept"])
	check(menu.screen == MainMenu.Screen.ENGINE, "écran de la cylindrée : %d" % menu.screen)
	await _presses(["ui_right", "ui_right", "ui_accept", "ui_right", "ui_right", "ui_accept"])
	check(menu.screen == MainMenu.Screen.TRACK, "écran du circuit : %d" % menu.screen)
	await _presses(["ui_down", "ui_accept"])
	var race := await _opened() as Race
	check(race != null and not race.time_trial and not race.grand_prix, "course ouverte")
	if race:
		check(race.track == 1, "circuit choisi : %d" % race.track)
		check(race.viewed.model == 2, "kart choisi : %d" % race.viewed.model)
		check(Race.chosen_engine == EngineClass.Level.CC200 and Race.chosen_difficulty == Difficulty.Level.HARD, "200cc, adversaires difficiles")
		for racer: Racer in race.manager.racers:
			check_near(racer.kart.stats.max_speed, KartCatalog.stats(racer.model).max_speed * EngineClass.RATIOS[EngineClass.Level.CC200], 0.01, "vitesse de %s" % racer.name)
	GameSettings.load_file()
	check(GameSettings.values.kart == 2 and GameSettings.values.track == 1, "choix enregistrés")
	_close(race, menu)


func test_gamepad_confirms_and_goes_back() -> void:
	var menu: MainMenu = await _menu()
	var path: Array[MainMenu.Screen] = [MainMenu.Screen.TITLE, MainMenu.Screen.HOME, MainMenu.Screen.MODE, MainMenu.Screen.ENGINE, MainMenu.Screen.KART, MainMenu.Screen.CUP]
	await _button(JOY_BUTTON_B)
	for i: int in path.size():
		check(menu.screen == path[i], "A avance : %d au lieu de %d" % [menu.screen, path[i]])
		if i < path.size() - 1:
			await _button(JOY_BUTTON_A)
	check(menu.on_gamepad, "l'aide montre les boutons de la manette")
	for i: int in range(path.size() - 2, -1, -1):
		await _button(JOY_BUTTON_B)
		check(menu.screen == path[i], "B revient : %d au lieu de %d" % [menu.screen, path[i]])
	_close(null, menu)


func test_grand_prix_asks_for_a_cup() -> void:
	var menu: MainMenu = await _menu()
	await _presses(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	check(menu.screen == MainMenu.Screen.CUP, "écran de la coupe : %d" % menu.screen)
	await _presses(["ui_cancel", "ui_accept", "ui_right", "ui_accept"])
	var race := await _opened() as Race
	check(race != null and race.grand_prix and race.track == TrackCatalog.CUPS[1][0], "Grand Prix ouvert sur la deuxième coupe")
	GrandPrix.chosen_cup = 0
	_close(race, menu)
	GrandPrix.current = null


func test_time_trial() -> void:
	var menu: MainMenu = await _menu()
	await _presses(["ui_accept", "ui_left", "ui_accept"])
	check(menu.screen == MainMenu.Screen.ENGINE and not menu._rivals.visible, "seul en piste : pas d'adversaires à régler")
	await _presses(["ui_left", "ui_accept", "ui_accept", "ui_accept"])
	var race := await _opened() as Race
	check(race != null and race.time_trial, "contre-la-montre ouvert")
	if race:
		check(race.ghost_path == "user://ghosts/circuit_one_50cc.ghost", "un record par cylindrée : %s" % race.ghost_path)
	_close(race, menu)


func test_going_back() -> void:
	var menu: MainMenu = await _menu()
	await _presses(["ui_accept", "ui_cancel", "ui_up", "ui_right"])
	await _press("ui_accept")
	check(menu.screen == MainMenu.Screen.OPTIONS, "le haut de l'accueil rejoint le bas : %d" % menu.screen)
	await _presses(["ui_left", "ui_left", "ui_cancel"])
	check(menu.screen == MainMenu.Screen.HOME, "des options à l'accueil")
	check(GameSettings.values.volume == 8, "volume réglé : %d" % GameSettings.values.volume)
	check_near(AudioServer.get_bus_volume_linear(0), 0.64, 0.01, "volume appliqué")
	_close(null, menu)
	GameSettings.apply_volumes()


func test_rivals_follow_the_engine_unless_told_otherwise() -> void:
	var menu: MainMenu = await _menu()
	var engines := menu._pages[MainMenu.Screen.ENGINE]
	await _presses(["ui_accept", "ui_accept"])
	for i: int in EngineClass.NAMES.size(): # De chaque cylindrée, on atteint le réglage des adversaires.
		engines.tiles[i].grab_focus()
		await _press("ui_down")
		check(menu.get_viewport().gui_get_focus_owner() == menu._rivals, "réglage des adversaires sous %s" % EngineClass.NAMES[i])
	await _press("ui_right")
	check(GameSettings.values.rivals == 1, "adversaires imposés : %d" % GameSettings.values.rivals)
	check(EngineClass.rivals(EngineClass.Level.CC200, 1) == Difficulty.Level.EASY, "200cc contre des adversaires faciles")
	check(EngineClass.rivals(EngineClass.Level.CC50, 0) == Difficulty.Level.EASY and EngineClass.rivals(EngineClass.Level.CC150, 0) == Difficulty.Level.HARD, "ils suivent la cylindrée")
	_close(null, menu)


func test_unreadable_settings() -> void:
	GameSettings.path = "user://test/bad_%d.cfg" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(GameSettings.path.get_base_dir())
	var file := FileAccess.open(GameSettings.path, FileAccess.WRITE)
	file.store_string("[settings]\nkart=99\nvolume=\"fort\"\ntrack=-4\n")
	file.close()
	GameSettings.load_file()
	check(GameSettings.values.kart == KartCatalog.NAMES.size() - 1, "kart ramené dans la liste")
	check(GameSettings.values.volume == GameSettings.VOLUME_STEPS and GameSettings.values.track == 0, "valeurs par défaut")
	DirAccess.remove_absolute(GameSettings.path)
	GameSettings.values = GameSettings.DEFAULTS.duplicate()


func test_pause_in_race() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.kart_count = 2
	add_child(race)
	await ticks(10)
	var pause := race.find_children("*", "PauseMenu", true, false)[0] as PauseMenu
	await _press("pause")
	check(get_tree().paused and pause.visible, "en pause")
	await _presses(["ui_down", "ui_down", "ui_accept"])
	var options := pause.find_children("*", "OptionsMenu", true, false)[0] as OptionsMenu
	check(options.visible, "options ouvertes")
	await _press("pause")
	check(get_tree().paused and not options.visible, "Échap revient d'abord à la liste")
	await _press("ui_cancel")
	check(not get_tree().paused and not pause.visible, "reprise")
	get_tree().paused = false
	race.free()
