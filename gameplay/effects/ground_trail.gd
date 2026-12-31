class_name GroundTrail
extends MeshInstance3D
## Ruban continu posé sur la route derrière un kart : sol brûlé du Piment, verglas du Givre. La matière fait le reste, d'après
## UV (écart à l'axe et distance parcourue, m) et UV2 (distance au bout le plus proche, m ; instant de la pose, s).

## Écart entre deux rangées (m), et au-delà duquel le ruban s'interrompt : saut, réapparition.
const STEP := 1.1
const BREAK := 3.0
const LIFT := 0.02

var _half: float
## Par rangée : bord gauche, axe, bord droit, normale, en travers.
var _rows: Array[PackedVector3Array] = []
var _births: PackedFloat32Array = []
var _along: PackedFloat32Array = []
## Première rangée de chaque tronçon.
var _starts: PackedInt32Array = []


func _init(half_width: float, material: Material) -> void:
	_half = half_width
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true


## Le ruban a-t-il assez avancé pour une nouvelle rangée ?
func wants(point: Vector3) -> bool:
	return _rows.is_empty() or _rows[-1][1].distance_squared_to(point) > STEP * STEP


## `across` : vers la droite du kart.
func lay(point: Vector3, normal: Vector3, across: Vector3, now: float) -> void:
	var side := across.slide(normal).normalized()
	var row: PackedVector3Array = [_edge(point, normal, -side), point + normal * LIFT, _edge(point, normal, side), normal, side]
	var gap := _rows[-1][1].distance_to(row[1]) if _rows else INF
	if gap > BREAK or _rows[-1][3].dot(normal) < 0.6:
		_starts.append(_rows.size())
		gap = 0.0
	_along.append((_along[-1] if _along else 0.0) + gap)
	_rows.append(row)
	_births.append(now)
	_rebuild()


## Le bord épouse une route bombée ou relevée ; au-delà d'une marche, il prolonge le plan.
func _edge(point: Vector3, normal: Vector3, side: Vector3) -> Vector3:
	var at := point + side * _half
	if is_inside_tree():
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + normal * 0.5, at - normal * 0.5, KartController.LAYER_TRACK))
		if hit:
			at = hit.position
	return at + normal * LIFT


func _rebuild() -> void:
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var tangents: PackedFloat32Array = []
	var uvs: PackedVector2Array = []
	var ages: PackedVector2Array = []
	var indices: PackedInt32Array = []
	for s: int in _starts.size():
		var first := _starts[s]
		var last := (_starts[s + 1] if s + 1 < _starts.size() else _rows.size()) - 1
		for i: int in range(first, last + 1):
			var row := _rows[i]
			var end := minf(_along[i] - _along[first], _along[last] - _along[i])
			for column: int in 3:
				vertices.append(row[column])
				normals.append(row[3])
				tangents.append_array([row[4].x, row[4].y, row[4].z, 1.0])
				uvs.append(Vector2((column - 1) * _half, _along[i]))
				ages.append(Vector2(end, _births[i]))
			if i < last:
				for column: int in 2:
					var a := i * 3 + column
					indices.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])
	if indices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = ages
	arrays[Mesh.ARRAY_INDEX] = indices
	var ribbon := ArrayMesh.new()
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = ribbon
