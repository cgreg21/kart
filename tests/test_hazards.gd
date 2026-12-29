extends TestCase
## Dangers animés et grandes pièces de décor : lisibles, évitables, jamais en travers de la route sans qu'on puisse passer.

const LANE := 1.6


func _built(index: int) -> Array:
	var scene := Node3D.new()
	add_child(scene)
	return [scene, TrackCatalog.build(index, scene, false)]


func _road_at(track: RibbonBuilder, at: Vector3) -> Transform3D:
	var best := track.samples[0]
	for sample: Transform3D in track.samples:
		if sample.origin.distance_squared_to(at) < best.origin.distance_squared_to(at):
			best = sample
	return best


## Chaque danger frappe parfois, laisse toujours une file libre ou un temps mort, et s'arrête à la route.
func test_hazards_leave_a_way_through() -> void:
	for index: int in circuits():
		var built := _built(index)
		var track: RibbonBuilder = built[1]
		var count := 0
		for node: Node in (built[0] as Node).get_children():
			var hazard := node as TrackHazard
			if not hazard:
				continue
			count += 1
			var label := "%s, danger %d" % [TrackCatalog.NAMES[index], count]
			var road := _road_at(track, hazard.global_transform * hazard.danger[0].get_center())
			var half := 7.5
			var hits := 0
			var open := 0
			const STEPS := 60
			for step: int in STEPS:
				hazard._time = hazard.period * step / STEPS
				hazard._model.transform = hazard.pose(hazard._time)
				var free := false
				for lane: int in 9:
					var at := road * Vector3(lerpf(-half, half, lane / 8.0), TrackHazard.CONTACT, 0)
					var struck := hazard.strikes(at)
					hits += int(struck)
					free = free or not struck
				open += int(free)
			check(hits > 0, "%s : il atteint la route" % label)
			check(open >= STEPS * 0.45, "%s : passage libre %d fois sur %d" % [label, open, STEPS])
			check(not hazard.strikes(road * Vector3(0, 0.35, 25)), "%s : rien ne frappe 25 m plus loin" % label)
		if index >= 2:
			check(count > 0, "%s : au moins un danger lié au lieu" % TrackCatalog.NAMES[index])
		(built[0] as Node).free()


## Un kart touché dérape puis repart.
func test_hazard_hits_a_kart() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.track = 3
	race.kart_count = 1
	race.with_player = false
	add_child(race)
	var hazard: TrackHazard = race.get_children().filter(func(node: Node) -> bool: return node is TrackHazard)[0]
	while race.manager.state != RaceManager.State.RACING:
		await ticks(1)
	var kart := race.viewed.kart
	race.viewed.ai.set_physics_process(false)
	var hits := [0]
	kart.spun_out.connect(func() -> void: hits[0] += 1)
	for step: int in 720:
		if step % 60 == 0:
			kart.teleport(_road_at(race.builder, hazard.global_position))
			kart.velocity = Vector3.ZERO
		await ticks(1)
	check(hits[0] > 0, "la pierre roulante fait déraper le kart")
	race.free()


## Les grandes pièces, posées contre ou sous la route, ne l'encombrent pas : aucun sommet dans le gabarit de passage.
func test_set_pieces_clear_the_road() -> void:
	for index: int in circuits():
		var built := _built(index)
		var track: RibbonBuilder = built[1]
		for node: Node in get_tree().get_nodes_in_group("set_pieces"):
			var piece := node as MeshInstance3D
			if piece.mesh.get_aabb().size.y < 0.4: # Rails et peintures à plat.
				continue
			var worst := 0
			var where := ""
			for surface: int in piece.mesh.get_surface_count():
				for vertex: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					var at := piece.global_transform * vertex
					for ribbon: RibbonBuilder in track.ribbons():
						if ribbon.passes_near(at - Vector3.UP * 2.0, at.y - 0.8, -0.3):
							worst += 1
							where = "%s (%.0f, %.1f, %.0f)" % [ribbon.segments[0].name, at.x, at.y, at.z]
			check(worst == 0, "%s : pièce de %s : %d sommets sur la route, %s" % [TrackCatalog.NAMES[index], piece.mesh.get_aabb().size.snappedf(1.0), worst, where])
		(built[0] as Node).free()
