class_name ItemModels
## Modèles des objets en piste, sculptés (assets/karts/objet_*) ou procéduraux. Avant vers -Z ; meshes et matières partagés par tous les exemplaires.

## Modèles sculptés : nom, et pose du modèle, haut de 1 m et posé au sol.
const SCULPTED: Dictionary[StringName, String] = {&"box": "objet_caisse", &"hornet": "objet_frelon", &"turbine": "objet_fusee",
	&"bomb": "objet_petard", &"magnet": "objet_aimant", &"cloud": "objet_nuage", &"ghost": "objet_revenant",
	&"boomerang": "objet_boomerang", &"spring": "objet_ressort", &"squid": "objet_poulpe", &"mimic_jaw": "objet_piege_bas", &"mimic_lid": "objet_piege_haut",
	&"potion": "objet_potion", &"tornado": "objet_tornade_corps", &"swap": "objet_echange",
	&"shark": "objet_requin", &"shark_jaw": "objet_requin_machoire", &"anvil": "objet_enclume", &"chicks": "objet_poussins",
	&"chili": "objet_piment", &"snowball": "objet_boule_neige", &"hourglass": "objet_sablier"}

static var _material: StandardMaterial3D
static var _meshes: Dictionary[StringName, Mesh] = {}
static var _skins: Dictionary[StringName, ShaderMaterial] = {}


## `model` : clé de SCULPTED, &"puck" ou &"jelly".
static func instance(model: StringName) -> Node3D:
	if model in SCULPTED:
		return _sculpted(model)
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


static func _sculpted(model: StringName) -> Node3D:
	if model not in _meshes:
		var source := KartSculpt.instance(SCULPTED[model], Color.WHITE)
		_meshes[model] = source.mesh
		_skins[model] = source.material_override
		_skins[model].set_shader_parameter("glow", 0.0 if model == &"snowball" else 0.14) # Lisibles même dans l'ombre ou sous l'eau.
		source.free()
	var part := MeshInstance3D.new()
	part.mesh = _meshes[model]
	part.material_override = _skins[model]
	match model:
		&"box": part.transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3(0, -0.625, 0))
		&"hornet": part.position.y = -0.38
		&"bomb": part.position.y = -ItemBomb.RADIUS
		&"snowball": part.position.y = -0.5 # Elle tourne sur son centre.
		&"boomerang": part.transform = Transform3D(Basis.from_scale(Vector3(1, 0.7, 1)), Vector3(0, -0.09, 0.0)) # Aplati ; il tourne autour de son coude.
		&"magnet": part.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.3, 0))
		&"turbine": part.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * 0.8, Vector3(0, 0, 0.4)) # Couchée, le nez vers l'avant.
	var result := Node3D.new()
	result.add_child(part)
	return result


static func _build(model: StringName) -> Mesh:
	var parts := PartMesh.new()
	parts.finish = PartMesh.Finish.PAINT
	match model:
		&"puck": _puck(parts)
		_: _jelly(parts)
	return PartMesh.with_lods(parts.commit())


static func _puck(parts: PartMesh) -> void:
	var color := ItemCatalog.COLORS[ItemCatalog.Kind.PUCK]
	parts.lathe([Vector2(-0.16, 0.0), Vector2(-0.16, 0.42), Vector2(-0.1, 0.54), Vector2(0.06, 0.54), Vector2(0.14, 0.44), Vector2(0.14, 0.36), Vector2(0.06, 0.32), Vector2(0.06, 0.0)], color, Vector3.ZERO, SceneryModels.STAND, 18)
	parts.torus(0.54, 0.045, Color(0.97, 1.0, 0.95), Vector3(0, -0.02, 0), SceneryModels.STAND, 18)
	for i: int in 3: # Ailettes : la rotation se voit.
		var angle := TAU * i / 3.0
		parts.box(Vector3(0.1, 0.1, 0.3), Vector3(cos(angle), 0, -sin(angle)) * 0.17 + Vector3.UP * 0.09, Color(0.97, 1.0, 0.95), Vector3(0, angle + PI / 2.0, 0))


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
