class_name WaterSheet
## Nappe d'eau découpée en mailles assez fines pour que la houle la soulève (waves.gdshaderinc).
## UV2.y : part de la houle, nulle sur les bords, où deux nappes et la berge se touchent.

## Côté (m) d'une maille : le tiers de la plus courte vague qui déforme le maillage.
const CELL := 3.0


## `areas` : morceaux sans recouvrement ; les mailles sont calées sur le monde, donc communes à deux morceaux voisins.
## `weight` : part de la houle en un point (x, z).
static func build(areas: Array[Rect2], height: float, weight: Callable, cell: float = CELL) -> ArrayMesh:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var shares: PackedVector2Array = []
	var indices: PackedInt32Array = []
	for area: Rect2 in areas:
		var columns := _cuts(area.position.x, area.end.x, cell)
		var rows := _cuts(area.position.y, area.end.y, cell)
		var base := points.size()
		for z: float in rows:
			for x: float in columns:
				points.append(Vector3(x, height, z))
				normals.append(Vector3.UP)
				shares.append(Vector2(1.0, weight.call(Vector2(x, z))))
		var wide := columns.size()
		for j: int in rows.size() - 1:
			for i: int in wide - 1:
				var a := base + j * wide + i
				indices.append_array([a, a + 1, a + wide, a + wide, a + 1, a + wide + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = shares
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = mesh.get_aabb().grow(1.5)
	return mesh


## Part de la houle à l'intérieur de bassins : elle meurt en `shore` mètres.
static func inside(basins: Array[Rect2], shore: float) -> Callable:
	return func(at: Vector2) -> float:
		var best := 0.0
		for basin: Rect2 in basins:
			best = maxf(best, minf(minf(at.x - basin.position.x, basin.end.x - at.x), minf(at.y - basin.position.y, basin.end.y - at.y)))
		return smoothstep(0.0, shore, best)


static func _cuts(from: float, to: float, cell: float) -> PackedFloat32Array:
	var cuts: PackedFloat32Array = [from]
	var next := (floorf(from / cell) + 1.0) * cell
	while next < to - 0.01:
		if next > from + 0.01:
			cuts.append(next)
		next += cell
	cuts.append(to)
	return cuts
