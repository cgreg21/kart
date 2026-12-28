extends TestCase
## Tests de bout en bout sur le Physics Lab.


func _lab() -> PhysicsLab:
	var lab := (load("res://tracks/physics_lab/physics_lab.tscn") as PackedScene).instantiate() as PhysicsLab
	add_child(lab)
	return lab


## Le pilote auto boucle un tour complet : murs, plafond, boucle, sauts, glace.
func test_full_lap() -> void:
	var lab := _lab()
	lab.set_autopilot(true)
	var respawns := [0]
	lab.kart.teleported.connect(func() -> void: respawns[0] += 1)
	var levels := {}
	lab.kart.drift.drift_released.connect(func(level: int) -> void: levels[level] = levels.get(level, 0) + 1)
	await drive_one_lap(lab)
	print("       tour : %.2f s, réapparitions : %d, dérapages par niveau : %s" % [lab.tracker.last_lap_time, respawns[0], levels])
	check(respawns[0] == 0, "%d réapparition(s)" % respawns[0])


func test_recording_replays_identically() -> void:
	var lab := _lab()
	await ticks(5)
	lab.set_autopilot(true)
	lab.recorder.start_recording()
	await seconds(14.0)
	lab.recorder.stop_recording()
	var original := lab.recorder.rows().duplicate(true)
	lab.recorder.replay_last()
	while lab.recorder.replaying:
		await ticks(1)
	var replayed := lab.recorder.rows()
	check(absi(replayed.size() - original.size()) <= 1, "durées %d / %d" % [original.size(), replayed.size()])
	var column := TelemetryRecorder.COLUMNS.find("pos_x")
	var worst := 0.0
	for i: int in mini(original.size(), replayed.size()):
		for axis: int in 3:
			worst = maxf(worst, absf(original[i][column + axis] - replayed[i][column + axis]))
	print("       écart maximal de relecture : %.6f m" % worst)
	check(worst < 0.001, "écart %.4f m" % worst)
	for suffix: String in [".json", ".csv", "_replay.csv"]:
		check(FileAccess.file_exists(lab.recorder.last_file + suffix), "fichier " + suffix)
		DirAccess.remove_absolute(lab.recorder.last_file + suffix)


func test_respawn_after_fall() -> void:
	var lab := _lab()
	await ticks(5)
	lab.kart.global_position = Vector3(0, -40, 0)
	await ticks(60)
	check(lab.kart.grounded and lab.kart.global_position.y > -1.0, "replacé sur la piste")


func test_every_section_is_a_valid_start() -> void:
	var lab := _lab()
	await ticks(5)
	for i: int in lab.builder.segments.size():
		lab.go_to_section(i)
		await ticks(30)
		check(lab.kart.grounded, "kart non posé : " + lab.builder.segments[i].name)


## Le tracé avance toujours et la jonction de deux sections ne casse pas l'orientation.
func test_track_is_continuous() -> void:
	var lab := _lab()
	var samples := lab.builder.samples
	for i: int in samples.size():
		var next := samples[(i + 1) % samples.size()]
		var gap := samples[i].origin.distance_to(next.origin)
		check(gap < 17.0, "trou de %.1f m à l'échantillon %d" % [gap, i])
		if gap > 0.1 and gap < 2.0:
			var ahead := (next.origin - samples[i].origin).normalized()
			check(ahead.dot(-samples[i].basis.z) > 0.9, "repli du tracé à l'échantillon %d" % i)


## Les bords de la route ne passent jamais sous le terrain.
func test_road_edges_above_ground() -> void:
	var lab := _lab()
	for segment: RibbonBuilder.Segment in lab.builder.segments:
		var edge := segment.style.width / 2.0 + segment.style.shoulder
		for i: int in range(segment.first, segment.last + 1):
			for side: float in [-edge, edge]:
				var height := (lab.builder.samples[i] * Vector3(side, 0, 0)).y
				if height < -0.2:
					check(false, "%s : bord à %.1f m" % [segment.name, height])
					return


func test_pause_can_be_lifted() -> void:
	var lab := _lab()
	for expected: bool in [true, false]:
		for pressed: bool in [true, false]:
			var event := InputEventAction.new()
			event.action = "pause"
			event.pressed = pressed
			Input.parse_input_event(event)
			await get_tree().process_frame
			await get_tree().process_frame
		check(get_tree().paused == expected, "pause attendue : %s" % expected)
	get_tree().paused = false
	lab.queue_free()


## Appuyer sur dérapage au bord du tremplin donne un boost à l'atterrissage, sinon rien.
func test_trick_boost() -> void:
	for press: bool in [true, false]:
		var lab := _lab()
		await ticks(5)
		var kart := lab.kart
		var source := ScriptedSource.new()
		lab.add_child(source)
		kart.command_source = source
		for i: int in lab.builder.segments.size():
			if lab.builder.segments[i].name == "Tremplin":
				lab.go_to_section(i)
		source.command.throttle = 1.0
		var kinds: Array[int] = []
		kart.boost.boost_started.connect(func(spec: BoostSpec) -> void: kinds.append(spec.kind))
		var flew := false
		for i: int in 600:
			await ticks(1)
			var airborne := not kart.grounded and kart.air_time > 0.05 and kart.surface() != null and kart.surface().trick_ramp
			flew = flew or airborne
			source.command.drift = press and airborne
		check(flew, "le tremplin fait décoller")
		check(kinds == ([BoostSpec.Kind.TRICK] as Array[int] if press else [] as Array[int]), "appui %s : boosts %s" % [press, kinds])
		lab.queue_free()
		await ticks(2)


## Chaque variante modifie une propriété existante, puis tout revient à l'état initial.
func test_calibration_variants() -> void:
	var lab := _lab()
	await ticks(5)
	var stats := lab.kart.stats
	var hop := stats.hop_speed
	for theme: String in CalibrationPanel.VARIANTS:
		var target: Resource = lab.camera_rig.settings if theme == "caméra" else stats
		var variants: Dictionary = CalibrationPanel.VARIANTS[theme]
		for step: int in variants.size():
			lab.calibration.cycle(theme)
			var expected: Dictionary = variants[lab.calibration.current(theme)]
			for property: String in expected:
				check(property in target, "propriété inconnue : " + property)
				check_near(target.get(property), expected[property], 0.0001, property)
	check(stats.hop_speed == hop, "cycle complet")
	lab.calibration.cycle("saut")
	lab.free()
	check(stats.hop_speed == hop, "valeurs rendues à la fermeture")
