extends TestCase
## Multijoueur local : commandes séparées, salon, écran partagé, fin de course à plusieurs.


func _button(device: int, index: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _axis(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(device: int, index: JoyButton) -> void:
	for pressed: bool in [true, false]:
		_button(device, index, pressed)
		await get_tree().process_frame


func _type(code: Key) -> void:
	for pressed: bool in [true, false]:
		_key(code, pressed)
		await get_tree().process_frame


func _pad(device: int) -> PlayerInput:
	var input := PlayerInput.new()
	input.device = device
	add_child(input)
	return input


func _sample(input: PlayerInput) -> KartCommand:
	var command := KartCommand.new()
	for i: int in 120:
		input.fill(command, 1.0 / 120.0)
	return command


func _race(players: int, karts: int = 4) -> Race:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.kart_count = karts
	race.laps = 1
	var seats: Array[Seat] = []
	for i: int in players:
		seats.append(Seat.new(i, i))
	race.seats = seats
	add_child(race)
	return race


func test_each_player_has_its_own_controls() -> void:
	var inputs: Array[PlayerInput] = [_pad(PlayerInput.KEYBOARD), _pad(0), _pad(1)]
	_button(0, JOY_BUTTON_A, true)
	_axis(1, JOY_AXIS_LEFT_X, -1.0)
	_axis(1, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_key(KEY_D, true)
	var commands := inputs.map(_sample)
	check(commands[1].throttle == 1.0 and commands[0].throttle == 0.0 and commands[2].throttle == 0.0, "seule la manette 1 accélère")
	check(commands[2].drift and not commands[0].drift and not commands[1].drift, "seule la manette 2 dérape, à la gâchette")
	check(commands[2].steer < -0.9 and commands[1].steer == 0.0 and commands[0].steer > 0.9,
			"directions séparées : %.2f, %.2f, %.2f" % [commands[0].steer, commands[1].steer, commands[2].steer])
	_button(0, JOY_BUTTON_A, false)
	_axis(1, JOY_AXIS_LEFT_X, 0.0)
	_axis(1, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_key(KEY_D, false)
	check(inputs.map(_sample).all(func(c: KartCommand) -> bool: return c.steer == 0.0 and c.throttle == 0.0 and not c.drift), "tout relâché")


func test_areas_fill_the_screen() -> void:
	for count: int in [2, 3, 4]:
		var areas := Seat.areas(count)
		var total := 0.0
		for i: int in count:
			total += areas[i].get_area()
			for j: int in i:
				check(not areas[i].intersects(areas[j]), "%d joueurs : vues %d et %d séparées" % [count, i, j])
		check_near(total, 0.75 if count == 3 else 1.0, 0.001, "%d joueurs : surface" % count)


func test_every_player_has_a_view() -> void:
	for count: int in [2, 3, 4]:
		var race := _race(count, 5)
		await ticks(4)
		check(race.manager.humans.size() == count and race.manager.racers.size() == 5, "%d joueurs sur 5 karts" % count)
		check(race.split.rigs.size() == count and get_tree().root.disable_3d, "%d vues, plus de 3D plein écran" % count)
		for i: int in count:
			var human := race.manager.humans[i]
			check(race.split.rigs[i].kart == human.kart, "la vue %d suit son joueur" % i)
			check(race.split.rigs[i].get_world_3d() == race.get_world_3d(), "même monde")
			check(human.model == i and human.color == Race.COLORS[i], "kart et couleur du joueur %d" % i)
			check((human.kart.command_source as PlayerInput).device == i, "commande du joueur %d" % i)
			check(race.manager.racers[5 - count + i] == human, "les joueurs partent derrière l'IA")
		var panels := race.find_children("*", "SpeedWidget", true, false)
		check(panels.size() == count, "un compteur par joueur")
		for widget: HudWidget in race.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is HudWidget):
			check(widget.get_viewport_rect().grow(1.0).encloses(widget.get_global_rect()), "élément dans l'écran : %s" % widget.get_global_rect())
		await seconds(0.3)
		race.free()
		check(not get_tree().root.disable_3d and Graphics.views == 1, "la 3D plein écran revient")


## Un branchement oublié sur la fenêtre plante la version exportée au changement de résolution suivant.
func test_closed_race_lets_go_of_the_window() -> void:
	var resized := get_tree().root.size_changed
	var before := resized.get_connections().size()
	for count: int in [2, 3, 4]:
		var race := _race(count, count)
		await ticks(4)
		race.free()
		check(resized.get_connections().size() == before, "%d joueurs : %d branchements oubliés" % [count, resized.get_connections().size() - before])


func test_race_ends_when_everyone_is_home() -> void:
	var race := _race(2, 3)
	while race.manager.state == RaceManager.State.COUNTDOWN:
		await ticks(1)
	var first := race.manager.humans[1]
	var second := race.manager.humans[0]
	first.tracker.lap = 1
	await ticks(2)
	check(first.has_finished() and race.manager.state == RaceManager.State.RACING, "le premier arrivé attend l'autre")
	check(first.kart.command_source == first.ai and second.kart.command_source is PlayerInput, "l'IA ne prend que son kart")
	await seconds(0.2)
	second.tracker.lap = 1
	await ticks(2)
	check(race.manager.state == RaceManager.State.FINISHED and first.rank == 1 and second.rank == 2, "arrivée des deux")
	check(not race._can_restart(), "le temps de lire")
	await seconds(2.7)
	check(race._can_restart(), "puis on peut recommencer")
	race.free()


func test_respawn_only_moves_the_one_who_asks() -> void:
	var race := _race(2, 2)
	while race.manager.state == RaceManager.State.COUNTDOWN:
		await ticks(1)
	await ticks(5)
	_button(1, JOY_BUTTON_BACK, true)
	_button(1, JOY_BUTTON_BACK, false)
	await ticks(3)
	check(race.manager.humans[0].respawns == 0 and race.manager.humans[1].respawns == 1, "réapparitions : %d et %d" % [race.manager.humans[0].respawns, race.manager.humans[1].respawns])
	race.free()


func test_lobby() -> void:
	GameSettings.path = "user://test/lobby_%d.cfg" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(GameSettings.path.get_base_dir())
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	Race.party.clear()
	MainMenu._greeted = true
	var menu := (load("res://ui/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child(menu)
	await ticks(3)
	await _type(KEY_DOWN)
	await _type(KEY_ENTER)
	check(menu.screen == MainMenu.Screen.LOBBY and menu._lobby.seats.is_empty(), "salon vide : %d" % menu.screen)
	await _type(KEY_ENTER)
	await _tap(3, JOY_BUTTON_A)
	check(menu._lobby.seats.size() == 2, "clavier et manette entrés")
	await _tap(3, JOY_BUTTON_DPAD_RIGHT)
	_axis(3, JOY_AXIS_LEFT_X, 0.9)
	_axis(3, JOY_AXIS_LEFT_X, 1.0)
	_axis(3, JOY_AXIS_LEFT_X, 0.0)
	check(menu._lobby.seats[1].model == 3 and menu._lobby.seats[0].model == 0, "deux crans, pour un seul joueur : %d" % menu._lobby.seats[1].model)
	await _type(KEY_ENTER)
	await _type(KEY_ENTER)
	check(menu.screen == MainMenu.Screen.LOBBY, "on attend tout le monde")
	await _tap(3, JOY_BUTTON_A)
	await _tap(3, JOY_BUTTON_B)
	check(menu._lobby.seats.size() == 2 and not menu._lobby.is_complete(), "B annule d'abord son choix")
	await _tap(3, JOY_BUTTON_A)
	await _tap(3, JOY_BUTTON_A)
	check(menu.screen == MainMenu.Screen.MODE and not menu._pages[MainMenu.Screen.MODE].tiles[2].visible, "épreuve, sans contre-la-montre : %d" % menu.screen)
	await _type(KEY_RIGHT)
	await _type(KEY_ENTER)
	check(menu.screen == MainMenu.Screen.ENGINE, "cylindrée : %d" % menu.screen)
	await _type(KEY_ENTER)
	check(menu.screen == MainMenu.Screen.TRACK, "circuit : %d" % menu.screen)
	await _type(KEY_ENTER)
	for i: int in 10:
		await get_tree().process_frame
	var race := get_tree().current_scene as Race
	check(race != null and race.is_split() and race.manager.humans[1].model == 3, "course à deux ouverte")
	menu.free()
	if race:
		get_tree().current_scene = null
		race.free()
	Race.party.clear()
	Race.chosen_track = -1
	Race.chosen_engine = EngineClass.Level.CC150
	Race.chosen_difficulty = Difficulty.Level.NORMAL
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	DirAccess.remove_absolute(GameSettings.path)


func test_grand_prix_together() -> void:
	GrandPrix.current = null
	var race := (load("res://gameplay/race/grand_prix.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.seats = [Seat.new(0, 1), Seat.new(1, 2)] as Array[Seat]
	add_child(race)
	await ticks(4)
	check(race.close_round(), "manche suivante")
	check(race.cup.total("Joueur 1") > 0 and race.cup.total("Joueur 2") > 0, "chaque joueur marque ses points")
	race.free()
	GrandPrix.current = null
