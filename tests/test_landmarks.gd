extends TestCase
## Lacs, plongées, ponts et tunnels : la route reste dégagée et praticable.


func test_carving_leaves_exactly_the_hole() -> void:
	var track := RibbonBuilder.new(Vector3.ZERO)
	var area := Rect2(0, 0, 100, 50)
	track.trenches = [Rect2(20, 10, 30, 10), Rect2(40, 5, 10, 40)]
	var pieces := track.carve(area)
	var total := 0.0
	for i: int in pieces.size():
		total += pieces[i].get_area()
		for hole: Rect2 in track.trenches:
			check(not pieces[i].intersection(hole).has_area(), "le trou reste vide")
		for j: int in i:
			check(not pieces[i].intersection(pieces[j]).has_area(), "aucun recouvrement")
	check_near(total, 5000.0 - 300.0 - 400.0 + 100.0, 0.1, "surface restante")


## Rien ne dépasse de la chaussée, d'un bout à l'autre des deux circuits.
func test_nothing_covers_the_road() -> void:
	for index: int in TrackCatalog.BUILDERS.size():
		var parent := Node3D.new()
		add_child(parent)
		var track := TrackCatalog.build(index, parent, false)
		await ticks(2)
		var space := parent.get_world_3d().direct_space_state
		var blocked := 0
		for sample: Transform3D in track.samples:
			for side: float in [-6.0, 0.0, 6.0]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(sample * Vector3(side, 1.2, 0), sample * Vector3(side, -0.5, 0), KartController.LAYER_TRACK))
				if hit and (sample.affine_inverse() * (hit.position as Vector3)).y > 0.12 and (hit.collider as TrackSurface).surface_name != "tremplin":
					blocked += 1
		check(blocked == 0, "%s : %d points recouverts" % [TrackCatalog.NAMES[index], blocked])
		parent.free()
		await ticks(1)


## Un kart de l'IA traverse la plongée et en ressort, sans réapparition.
func test_underwater_sections() -> void:
	for index: int in TrackCatalog.BUILDERS.size():
		var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
		race.track = index
		race.kart_count = 1
		race.with_player = false
		race.random_seed = 1
		add_child(race)
		while race.manager.state != RaceManager.State.RACING:
			await ticks(1)
		var section: String = ["Sous le lac", "Plongée"][index]
		var from := race.builder.index_at(section, 0.0)
		race.viewed.tracker.jump_to(from)
		race.viewed.kart.teleport(race.builder.samples[from].translated_local(Vector3.UP * 0.1))
		var wet := 0
		var steps := 0
		while race.viewed.tracker.index < race.builder.index_at(section, 1.0) - 2 and steps < 120 * 15:
			await ticks(1)
			steps += 1
			wet += 1 if race.viewed.kart.in_water() else 0
		check(wet > 120, "%s : %.1f s sous l'eau" % [section, wet / 120.0])
		check(not race.viewed.kart.in_water() and race.viewed.respawns == 0, "%s : ressort de l'eau" % section)
		race.free()


func test_funnel_guides_back_to_the_road() -> void:
	var track := RibbonBuilder.new(Vector3.ZERO)
	var road := RibbonBuilder.Style.new()
	var narrow := RibbonBuilder.Style.new()
	narrow.shoulder = 0.0
	track.straight("Large", road, 120.0)
	track.straight("Étroit", narrow, 120.0)
	var parent := Node3D.new()
	add_child(parent)
	track.build(parent)
	var kart := add_kart(Transform3D(Basis.IDENTITY, Vector3(9.0, 0.1, -20.0)))
	controls(kart).throttle = 1.0
	await seconds(9.0)
	check(kart.global_position.z < -130.0, "le kart passe le rétrécissement : z %.0f" % kart.global_position.z)
	check(absf(kart.global_position.x) < 7.5, "et reste sur la route : x %.1f" % kart.global_position.x)
