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


## Le relief de l'Oasis n'a pas de collision : il ne doit jamais dépasser de la chaussée.
func test_sand_stays_under_the_road() -> void:
	var track := Oasis.lay_out()
	for ribbon: RibbonBuilder in track.ribbons():
		for segment: RibbonBuilder.Segment in ribbon.segments:
			var edge := segment.style.width / 2.0 + segment.style.shoulder
			for i: int in range(segment.first, segment.last + 1):
				for side: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					var at := ribbon.samples[i] * Vector3(side * edge, 0, 0)
					var over := OasisRelief.height(Vector2(at.x, at.z)) - at.y
					check(over < -0.02, "%s : sable %.2f m au-dessus de la route" % [segment.name, over])
