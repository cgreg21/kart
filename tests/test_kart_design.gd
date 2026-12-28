extends TestCase
## Carrosseries : surfaces saines, encombrement et budget de triangles.


func _triangles(mesh: ArrayMesh) -> int:
	return mesh.surface_get_array_index_len(0) / 3


func _sculpt(name: String) -> ArrayMesh:
	var instance := KartSculpt.instance(name, Color.RED)
	var mesh := instance.mesh as ArrayMesh
	instance.free()
	return mesh


func test_surfaces_face_outwards() -> void:
	var ball := [[-1.0, 0.0, 0.1, 0.1], [-0.6, 0.0, 0.8, 0.8], [0.6, 0.0, 0.8, 0.8], [1.0, 0.0, 0.1, 0.1]]
	var shapes: Dictionary[String, PartMesh] = {
		"loft": PartMesh.new().loft(ball, Color.RED),
		"tube": PartMesh.new().tube([Vector3(0, 0, -1), Vector3(0, 0, 1)] as Array[Vector3], 0.3, Color.RED),
		"lathe": PartMesh.new().lathe([Vector2(-0.5, 0), Vector2(-0.5, 1), Vector2(0.5, 1), Vector2(0.5, 0)], Color.RED),
		"arch": PartMesh.new().arch(Vector3(0, -5, 0), 5.0, 1.0, 0.4, 85.0, 95.0, Color.RED),
	}
	for label: String in shapes:
		var arrays := shapes[label].commit().surface_get_arrays(0)
		var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		var inward := 0
		for i: int in range(0, indices.size(), 3):
			var a := vertices[indices[i]]
			var b := vertices[indices[i + 1]]
			var c := vertices[indices[i + 2]]
			var face := (c - a).cross(b - a) # Godot montre les faces en sens horaire.
			if face.dot(a + b + c) < 0.0 or face.dot(normals[indices[i]] + normals[indices[i + 1]] + normals[indices[i + 2]]) < 0.0:
				inward += 1
		check(indices.size() > 0 and inward == 0, "%s : %d faces à l'envers" % [label, inward])


func test_every_model_fits() -> void:
	for model: int in KartCatalog.NAMES.size():
		var label := KartCatalog.NAMES[model]
		var parts := PartMesh.new()
		var body := KartBody.build(model, parts, Color.RED, Color.BLUE)
		var mesh := _sculpt(body.sculpted_chassis) if body.sculpted_chassis else parts.commit()
		var crew := _sculpt(body.sculpted_driver) if body.sculpted_driver else body.crew.commit()
		var triangles := _triangles(mesh) + _triangles(crew)
		var bounds := mesh.get_aabb().merge(crew.get_aabb())
		for axle: Array[float] in [body.front, body.rear]:
			var wheel := PartMesh.new()
			KartBody.build_wheel(model, wheel, axle[2], axle[3], Color.RED)
			triangles += 2 * _triangles(_sculpt(body.sculpted_wheel) if body.sculpted_wheel else wheel.commit())
			check(axle[0] - axle[3] / 2.0 > 0.35, "%s : roues dégagées de l'axe" % label)
		check(triangles < (45000 if body.sculpted_chassis else 14500), "%s : %d triangles" % [label, triangles])
		check(bounds.position.y > 0.05, "%s : la caisse ne touche pas le sol (%.2f m)" % [label, bounds.position.y])
		check(bounds.size.x < 2.1 and bounds.size.z < 3.1 and bounds.end.y < 1.9, "%s : encombrement %s" % [label, bounds.size])
		check(not body.exhausts.is_empty(), "%s : échappement" % label)
		print("       %s : %d triangles, %.2f x %.2f x %.2f m" % [label, triangles, bounds.size.x, bounds.size.y, bounds.size.z])
