extends TestCase
## Chaque variante de calibration doit rester jouable.


func _lab() -> PhysicsLab:
	var lab := (load("res://tracks/physics_lab/physics_lab.tscn") as PackedScene).instantiate() as PhysicsLab
	add_child(lab)
	return lab


func test_variants_apply_and_restore() -> void:
	var lab := _lab()
	await ticks(5)
	var panel := lab.calibration
	var speed := lab.kart.stats.max_speed
	for theme: String in CalibrationPanel.VARIANTS:
		var variants: Dictionary = CalibrationPanel.VARIANTS[theme]
		for step: int in variants.size():
			panel.cycle(theme)
			var expected: Dictionary = variants[panel.current(theme)]
			for property: String in expected:
				for target: Resource in panel.targets(property):
					var leaf := property.get_slice(".", property.get_slice_count(".") - 1)
					check(leaf in target, "propriété inconnue : " + property)
					check_near(target.get(leaf), expected[property], 0.0001, property)
	panel.cycle("vitesse")
	panel.cycle("boost")
	var boost := lab.kart.stats.mini_turbos[2]
	check(lab.kart.stats.max_speed != speed and boost.speed_multiplier > 1.11, "variantes actives")
	lab.free()
	check(boost.speed_multiplier < 1.101, "boosts rendus à la fermeture")


func _lap(choices: Dictionary) -> void:
	var lab := _lab()
	for theme: String in choices:
		while lab.calibration.current(theme) != choices[theme]:
			lab.calibration.cycle(theme)
	lab.set_autopilot(true)
	var respawns := [0]
	lab.kart.teleported.connect(func() -> void: respawns[0] += 1)
	await drive_one_lap(lab)
	print("       tour %s : %.2f s, réapparitions : %d" % [choices, lab.tracker.last_lap_time, respawns[0]])
	check(respawns[0] == 0, "réapparition avec %s" % choices)
	lab.free()


## Le cas extrême suffit à borner les réglages intermédiaires : plus vite et boosts maximaux.
func test_lap_at_fastest_settings() -> void:
	await _lap({"vitesse": "très rapide", "boost": "explosif", "accélération": "vive"})


func test_lap_at_slowest_settings() -> void:
	await _lap({"accélération": "lente"})


## Enchaîner des mini-turbos alternés ne doit jamais battre la simple ligne droite.
func test_snaking_is_not_an_exploit() -> void:
	add_floor()
	for multiplier: float in [1.10, 1.15, 1.22]:
		var straight: KartController = await add_fast_kart()
		var snake: KartController = await add_fast_kart()
		snake.stats = snake.stats.duplicate()
		snake.drift.stats = snake.stats
		var spec := snake.stats.mini_turbos[0].duplicate() as BoostSpec
		spec.speed_multiplier = multiplier
		snake.stats.mini_turbos = [spec, spec, spec] as Array[BoostSpec]
		var command := controls(snake)
		var side := 1.0
		var start := snake.global_position.z
		var straight_start := straight.global_position.z
		for cycle: int in 8:
			command.drift = true
			command.steer = side
			while not snake.drift.is_drifting():
				await ticks(1)
			while snake.drift.level < 1:
				await ticks(1)
			command.drift = false
			for i: int in 60:
				command.steer = clampf(snake.forward().x * -3.0, -1.0, 1.0)
				await ticks(1)
			side = -side
		var ratio := (start - snake.global_position.z) / (straight_start - straight.global_position.z)
		print("       zigzag / ligne droite, boost x%.2f : %.2f" % [multiplier, ratio])
		check(ratio < 1.0, "ratio %.2f avec x%.2f" % [ratio, multiplier])
		straight.queue_free()
		snake.queue_free()
		await ticks(2)
