extends TestCase
## Décor : rien sur la chaussée ni sur les raccourcis, budget de triangles tenu.


## Distance horizontale d'un point à l'axe, limitée aux échantillons à portée de hauteur.
func _nearest(at: Vector3, samples: Array[Transform3D], step: int) -> float:
	var best := INF
	for i: int in range(0, samples.size(), step):
		var origin := samples[i].origin
		if origin.y < at.y + 12.0 and origin.y > at.y - 3.0:
			best = minf(best, Vector2(origin.x - at.x, origin.z - at.z).length_squared())
	return sqrt(best)


func test_scenery_stays_off_the_road() -> void:
	for index: int in TrackCatalog.BUILDERS.size():
		var parent := Node3D.new()
		add_child(parent)
		var track := TrackCatalog.build(index, parent, false)
		var pylon := SceneryModels.pylon().get_aabb().size
		var triangles := 0
		var count := 0
		for node: Node in parent.get_children():
			if node is not MultiMeshInstance3D:
				continue
			var multimesh := (node as MultiMeshInstance3D).multimesh
			var box := multimesh.mesh.get_aabb()
			triangles += multimesh.mesh.surface_get_array_index_len(0) / 3 * multimesh.instance_count
			count += multimesh.instance_count
			if box.size.is_equal_approx(pylon):
				continue # Les piliers sont sous la piste.
			for place: Transform3D in node.get_meta(&"places"):
				var reach := (box.size * place.basis.get_scale()).length() / 2.0
				if box.position.y * place.basis.get_scale().y + place.origin.y > 12.0 or _nearest(place.origin, track.samples, 4) > reach + 12.0:
					continue
				for x: float in [0.0, 0.5, 1.0]:
					for z: float in [0.0, 0.5, 1.0]:
						var corner := place * (box.position + box.size * Vector3(x, 0, z))
						var half := track.segments[0].style.width / 2.0
						check(_nearest(corner, track.samples, 1) > half + 1.0, "%s : décor sur la route, boîte %s en %s" % [TrackCatalog.NAMES[index], box.size, place.origin])
						for shortcut: RibbonBuilder.Cut in track.shortcuts:
							check(_nearest(corner, shortcut.path.samples, 1) > shortcut.path.segments[0].style.width / 2.0, "%s : décor sur un raccourci, boîte %s en %s" % [TrackCatalog.NAMES[index], box.size, place.origin])
		print("       %s : %d éléments de décor, %d triangles" % [TrackCatalog.NAMES[index], count, triangles])
		check(count > 500 and triangles < 900000, "budget de décor")
		parent.free()
