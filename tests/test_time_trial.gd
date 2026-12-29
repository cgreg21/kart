extends TestCase
## Contre-la-montre : chronos, enregistrement et relecture du fantôme.

## Un fichier par processus : plusieurs suites peuvent tourner en même temps.
var _path := "user://test/time_trial_%d.ghost" % OS.get_process_id()


func _trial(throttle: float = 1.0) -> Race:
	var race := (load("res://gameplay/race/time_trial.tscn") as PackedScene).instantiate() as Race
	race.laps = 1
	race.random_seed = 1
	race.ghost_path = _path
	add_child(race)
	race.viewed.ai.pace = throttle
	race.viewed.kart.command_source = race.viewed.ai
	return race


## Roule jusqu'à l'arrivée ; retourne la position du joueur à chaque pas de course.
func _drive(race: Race) -> PackedVector3Array:
	var path: PackedVector3Array = []
	while not race.viewed.has_finished() and path.size() < lap_limit(race.builder):
		await ticks(1)
		if race.manager.state == RaceManager.State.RACING:
			path.append(race.viewed.kart.global_position)
	await ticks(2)
	check(race.viewed.has_finished(), "arrivée atteinte")
	return path


func test_record_then_ghost() -> void:
	DirAccess.remove_absolute(_path)
	var first := _trial()
	check(first.trial.best == null, "pas de fantôme au premier essai")
	check(first.viewed.kart.items.held.size() == TimeTrial.TURBINES, "trois turbines au départ")
	check(not first.get_children().any(func(n: Node) -> bool: return n is ItemBox), "pas de boîtes")
	var path := await _drive(first)
	var time := first.trial.run.time
	check(first.trial.new_record and FileAccess.file_exists(_path), "premier temps enregistré")
	check_near(first.trial.run.lap_times[0], time, 0.02, "un seul tour : même temps")
	print("       tour : %.2f s, %.0f Ko" % [time, FileAccess.get_file_as_bytes(_path).size() / 1024.0])
	first.free()

	# Relecture seule : l'écart avec le trajet réel reste faible partout, boucle et vol compris.
	var ghost := GhostRecording.load_from(_path, CircuitOne.lay_out().distances[-1], 1)
	check(ghost != null, "fantôme relu")
	var puppet := add_kart()
	puppet.set_physics_process(false)
	var worst := 0.0
	for tick: int in path.size():
		if ghost.apply(puppet, tick):
			worst = maxf(worst, puppet.global_position.distance_to(path[tick]))
	check(worst < 0.6, "écart maximal du fantôme : %.2f m" % worst)
	print("       écart maximal du fantôme : %.2f m" % worst)
	check(GhostRecording.load_from(_path, 10.0, 1) == null, "autre circuit refusé")
	check(GhostRecording.load_from(_path, ghost.track_length, 3) == null, "autre nombre de tours refusé")
	puppet.free()

	# Deuxième essai plus lent : le fantôme gagne et le record reste.
	var second := _trial(0.8)
	check(second.trial.best != null, "fantôme présent")
	check(get_tree().get_nodes_in_group("karts").size() == 1, "le fantôme n'est pas une cible")
	await _drive(second)
	check(not second.trial.new_record and second.trial.gap > 0.5, "retard : %.2f s" % second.trial.gap)
	var kept := GhostRecording.load_from(_path, ghost.track_length, 1)
	check(kept != null and is_equal_approx(kept.time, time), "record conservé")
	DirAccess.remove_absolute(_path)


func test_unreadable_ghost_is_ignored() -> void:
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var bad := _path + ".bad"
	var file := FileAccess.open(bad, FileAccess.WRITE)
	file.store_var("rien")
	file.close()
	check(GhostRecording.load_from(bad, 100.0, 3) == null, "contenu inattendu refusé")
	check(GhostRecording.load_from(_path + ".absent", 100.0, 3) == null, "fichier absent")
	DirAccess.remove_absolute(bad)
