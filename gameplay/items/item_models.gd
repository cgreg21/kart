class_name ItemModels
## Modèles procéduraux des objets en piste. Avant vers -Z ; meshes et matière partagés par tous les exemplaires.

static var _material: StandardMaterial3D
static var _meshes: Dictionary[StringName, Mesh] = {}


## `model` : &"box", &"puck", &"hornet" ou &"jelly".
static func instance(model: StringName) -> MeshInstance3D:
	if _material == null:
		_material = PartMesh.material(true)
		_material.emission_texture = null # Légère lueur : lisibles même dans l'ombre ou sous l'eau.
		_material.emission = Color(0.16, 0.16, 0.16)
	if model not in _meshes:
		_meshes[model] = _build(model)
	var result := MeshInstance3D.new()
	result.mesh = _meshes[model]
	result.material_override = _material
	return result


static func _build(model: StringName) -> Mesh:
	var parts := PartMesh.new()
	parts.finish = PartMesh.Finish.PAINT
	match model:
		&"box": _box(parts)
		&"puck": _puck(parts)
		&"hornet": _hornet(parts)
		_: _jelly(parts)
	return PartMesh.with_lods(parts.commit())


## Cage arrondie bicolore autour d'une étoile, posée sur un coin.
static func _box(parts: PartMesh) -> void:
	var h := 0.58
	var tones: Array[Color] = [Color(0.1, 0.75, 0.95), Color(1.0, 0.45, 0.2), Color(0.65, 0.35, 0.95)]
	for axis: int in 3:
		for u: float in [-h, h]:
			for v: float in [-h, h]:
				var from := Vector3.ZERO
				from[axis] = -h
				from[(axis + 1) % 3] = u
				from[(axis + 2) % 3] = v
				var to := from
				to[axis] = h
				parts.tube([from, to] as Array[Vector3], 0.085, tones[axis], 6, 1)
	for x: float in [-h, h]:
		for y: float in [-h, h]:
			for z: float in [-h, h]:
				parts.sphere(0.15, 0.3, Vector3(x, y, z), Color(1.0, 0.97, 0.9), 8)
	for i: int in 5: # Étoile à cinq branches, en relief des deux côtés.
		var angle := TAU * i / 5.0
		parts.cylinder(0.17, 0.0, 0.34, Vector3(sin(angle) * 0.3, cos(angle) * 0.3, 0), Color(1.0, 0.84, 0.2), Vector3(0, 0, -angle), 5)
	parts.sphere(0.24, 0.36, Vector3.ZERO, Color(1.0, 0.84, 0.2), 10)


static func _puck(parts: PartMesh) -> void:
	var color := ItemCatalog.COLORS[ItemCatalog.Kind.PUCK]
	parts.lathe([Vector2(-0.16, 0.0), Vector2(-0.16, 0.42), Vector2(-0.1, 0.54), Vector2(0.06, 0.54), Vector2(0.14, 0.44), Vector2(0.14, 0.36), Vector2(0.06, 0.32), Vector2(0.06, 0.0)], color, Vector3.ZERO, SceneryModels.STAND, 18)
	parts.torus(0.54, 0.045, Color(0.97, 1.0, 0.95), Vector3(0, -0.02, 0), SceneryModels.STAND, 18)
	for i: int in 3: # Ailettes : la rotation se voit.
		var angle := TAU * i / 3.0
		parts.box(Vector3(0.1, 0.1, 0.3), Vector3(cos(angle), 0, -sin(angle)) * 0.17 + Vector3.UP * 0.09, Color(0.97, 1.0, 0.95), Vector3(0, angle + PI / 2.0, 0))


static func _hornet(parts: PartMesh) -> void:
	var gold := ItemCatalog.COLORS[ItemCatalog.Kind.HORNET]
	var dark := Color(0.12, 0.09, 0.08)
	parts.loft([[-0.12, 0.0, 0.18, 0.18], [0.05, 0.0, 0.29, 0.28], [0.3, 0.0, 0.27, 0.26], [0.55, -0.03, 0.12, 0.12]], gold, Vector3.ZERO, Vector3.ZERO, 2.2, 12)
	for z: float in [0.1, 0.32]:
		parts.torus(0.27 if z < 0.2 else 0.245, 0.045, dark, Vector3(0, 0, z), Vector3(0, PI / 2.0, 0), 14)
	parts.cylinder(0.08, 0.0, 0.3, Vector3(0, -0.04, 0.68), dark, Vector3(PI / 2.0, 0, 0), 7)
	parts.sphere(0.24, 0.46, Vector3(0, 0.05, -0.26), gold.lightened(0.15), 12)
	for side: float in [-1.0, 1.0]:
		parts.sphere(0.1, 0.2, Vector3(side * 0.13, 0.13, -0.42), dark, 8)
		parts.sphere(0.035, 0.07, Vector3(side * 0.12, 0.18, -0.505), Color.WHITE, 6)
		parts.tube([Vector3(side * 0.06, 0.25, -0.3), Vector3(side * 0.12, 0.45, -0.4), Vector3(side * 0.2, 0.5, -0.52)] as Array[Vector3], 0.018, dark, 5, 2)
		parts.loft([[0.0, 0.0, 0.05, 0.02], [0.3, 0.05, 0.17, 0.02], [0.62, 0.1, 0.12, 0.015], [0.72, 0.12, 0.03, 0.01]], Color(0.85, 0.95, 1.0), Vector3(side * 0.1, 0.22, 0.05), Vector3(-0.35, side * 1.15, 0), 2.0, 8)


## Méduse gluante : dôme brillant, yeux ronds et coulures.
static func _jelly(parts: PartMesh) -> void:
	var color := ItemCatalog.COLORS[ItemCatalog.Kind.JELLY]
	parts.shade = 0.35
	parts.lathe([Vector2(0.0, 0.0), Vector2(0.02, 0.86), Vector2(0.12, 0.84), Vector2(0.24, 0.66), Vector2(0.5, 0.58), Vector2(0.72, 0.38), Vector2(0.8, 0.0)], color, Vector3.ZERO, SceneryModels.STAND, 16)
	for i: int in 7:
		var angle := TAU * i / 7.0
		parts.sphere(0.2, 0.2, Vector3(cos(angle) * 0.82, 0.06, sin(angle) * 0.82), color, 8)
	parts.shade = 0.0
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]: # Regarde devant et derrière.
			parts.sphere(0.13, 0.26, Vector3(side * 0.2, 0.5, front * 0.47), Color.WHITE, 9)
			parts.sphere(0.065, 0.13, Vector3(side * 0.2, 0.5, front * 0.58), Color(0.1, 0.05, 0.15), 7)
	parts.sphere(0.1, 0.12, Vector3(-0.22, 0.7, 0.12), Color(0.95, 0.85, 1.0), 7)
