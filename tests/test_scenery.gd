extends TestCase
## Herbe des bas-côtés. Le décor de chaque circuit est vérifié par test_circuits.


func test_grass_stays_on_the_verges() -> void:
	var track := TrackCatalog.lay_out(0)
	var grass := VergeGrass.new(track)
	var chunks := grass.get_child_count()
	print("       herbe : %d touffes, %d tronçons" % [grass.planted, chunks])
	check(grass.planted > 20000 and grass.planted < 100000, "densité : %d touffes" % grass.planted)
	for segment: RibbonBuilder.Segment in track.segments:
		var style := segment.style
		if style.shoulder <= 0.0 or style.antigravity:
			continue
		for i: int in range(segment.first, segment.last, 7):
			var plants: PackedFloat32Array = []
			grass._plant(plants, plants, style, i)
			for k: int in range(0, plants.size(), 12):
				var at := Vector3(plants[k + 3], plants[k + 7], plants[k + 11])
				# En courbe, la touffe est posée entre deux échantillons : 5 cm d'écart au plus.
				var x := absf((track.samples[i].affine_inverse() * at).x) - style.width / 2.0
				check(x > 0.03 and x < style.shoulder + 0.05, "%s : touffe à %.2f m du bord de la chaussée" % [segment.name, x])
				check(not track.on_shortcut(at), "touffe sur un raccourci")
	grass.free()
