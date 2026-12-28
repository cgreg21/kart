class_name Scenery
extends RefCounted
## Place le décor sans collision hors de la piste (modèles : SceneryModels), un MultiMesh par modèle et par zone.

const GROUND := RibbonBuilder.GROUND
## Côté (m) des carrés qui regroupent les exemplaires : ce qui est hors champ n'est pas dessiné.
const CELL := 130.0

var _parent: Node3D
var _builder: RibbonBuilder
var _random := RandomNumberGenerator.new()
## Points à éviter, vus de dessus : tracé, raccourcis, décors déjà posés.
var _occupied: PackedVector2Array = []
var _bounds: Rect2
## Largeur de plage de l'île ; 0 : pas de rivage.
var _beach: float = 0.0
var _material := ShaderMaterial.new()


func _init(parent: Node3D, builder: RibbonBuilder) -> void:
	_parent = parent
	_builder = builder
	_material.shader = preload("res://tracks/scenery.gdshader")
	_material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	_random.seed = 7 # Même décor à chaque course.
	_occupy(builder.samples)
	_bounds = Rect2(_occupied[0], Vector2.ZERO)
	for point: Vector2 in _occupied:
		_bounds = _bounds.expand(point)
	for shortcut: RibbonBuilder.Cut in builder.shortcuts:
		_occupy(shortcut.path.samples)


func parent() -> Node3D:
	return _parent


## Un modèle unique, à une place exacte.
func single(mesh: Mesh, place: Transform3D) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material
	instance.transform = place
	_parent.add_child(instance)


## Relief posé hors de la piste : le reste du décor l'évite.
func landform(mesh: Mesh, at: Vector2, size: float, radius: float, yaw: float = 0.0) -> void:
	single(mesh, _standing(at, yaw, size))
	for x: int in range(-5, 6):
		for z: int in range(-5, 6):
			if Vector2(x, z).length() <= 5.0:
				_occupied.append(at + Vector2(x, z) * radius / 5.0)


## Bosquets : `count` groupes de `size` exemplaires dans un rayon de `radius` mètres.
func groves(mesh: Mesh, count: int, size: int, radius: float, clearance: float = 20.0, around: float = 70.0) -> void:
	var area := _bounds.grow(around)
	var places: Array[Transform3D] = []
	for group: int in count:
		var center := Vector2(_random.randf_range(area.position.x, area.end.x), _random.randf_range(area.position.y, area.end.y))
		for i: int in size:
			var at := center + Vector2.from_angle(_random.randf() * TAU) * radius * sqrt(_random.randf())
			if _is_free(at, clearance):
				places.append(_standing(at, _random.randf() * TAU, _random.randf_range(0.7, 1.3)))
	plant(mesh, places, false) # Trop loin de la route pour que leur ombre compte.


## Petits éléments le long de tout le tracé, des deux côtés, entre `near` et `far` mètres de l'axe.
func border(mesh: Mesh, spacing: float, near: float, far: float, visible_to: float = 0.0) -> void:
	var places: Array[Transform3D] = []
	var step := maxi(roundi(spacing / RibbonBuilder.STEP), 1)
	for i: int in range(_random.randi_range(0, step), _builder.samples.size(), step):
		for side: float in [-1.0, 1.0]:
			var sample := _builder.samples[i]
			var right := Vector2(sample.basis.x.x, sample.basis.x.z).normalized()
			var at := Vector2(sample.origin.x, sample.origin.z) + right * side * _random.randf_range(near, far)
			if _is_free(at, near - 0.6):
				places.append(_standing(at, _random.randf() * TAU, _random.randf_range(0.7, 1.35)))
	plant(mesh, places, false, visible_to)


## Alignement régulier d'un bout à l'autre d'une section : clôture, arbres, panneaux.
func line(mesh: Mesh, section: String, side: float, spacing: float, from: float = 0.0, to: float = 1.0) -> void:
	var length := absf(_builder.distances[_builder.index_at(section, to)] - _builder.distances[_builder.index_at(section, from)])
	var places: Array[float] = []
	var count := maxi(floori(length / spacing), 1)
	for i: int in count:
		places.append(lerpf(from, to, (i + 0.5) / count))
	along(mesh, section, side, places)


## Garde libre une bande de `reach` mètres de chaque côté d'une section.
func reserve(section: String, reach: float) -> void:
	var segment := _builder.segment_named(section)
	for i: int in range(segment.first, segment.last + 1, 4):
		for side: float in [-reach, reach]:
			var at := _builder.samples[i] * Vector3(side, 0, 0)
			_occupied.append(Vector2(at.x, at.z))


## Piliers sous les parties en hauteur, sauf au-dessus d'une autre portion de piste ou sur un pont.
func supports(bridges: Array[String] = []) -> void:
	var places: Array[Transform3D] = []
	for i: int in range(0, _builder.samples.size(), 14):
		var sample := _builder.samples[i]
		if sample.origin.y < 2.5 or sample.basis.y.y < 0.95 or _section_at(i) in bridges:
			continue
		var clear := _builder.samples.all(func(other: Transform3D) -> bool:
			return other.origin.y > sample.origin.y - 3.0 or Vector2(other.origin.x - sample.origin.x, other.origin.z - sample.origin.z).length() > 13.0)
		if clear:
			var height := sample.origin.y - 0.25 - GROUND
			places.append(Transform3D(Basis(Vector3.UP, sample.basis.get_euler().y) * Basis.from_scale(Vector3(1, height, 1)), Vector3(sample.origin.x, GROUND, sample.origin.z)))
	plant(SceneryModels.pylon(), places)


## Moulins dont les ailes tournent.
func windmills(section: String, side: float, places: Array[float]) -> void:
	along(SceneryModels.windmill(), section, side, places)
	var sails := SceneryModels.windmill_sails()
	for i: int in places.size():
		var rotor := MeshInstance3D.new()
		rotor.mesh = sails
		rotor.material_override = _material
		var axis := Node3D.new()
		axis.transform = _facing(section, side, places[i]).translated_local(Vector3(0, 11.4, -3.3))
		axis.add_child(rotor)
		_parent.add_child(axis)
		rotor.create_tween().set_loops().tween_property(rotor, "rotation:z", TAU, 11.0 + i * 2.0).from(0.0)


## Exemplaires tournés vers la piste, le long d'une section. `side` en mètres depuis l'axe, positif à droite.
func along(mesh: Mesh, section: String, side: float, places: Array[float], height: float = 0.0) -> void:
	var transforms: Array[Transform3D] = []
	for place: float in places:
		var facing := _facing(section, side, place)
		facing.origin.y += height
		transforms.append(facing)
		_occupied.append(Vector2(facing.origin.x, facing.origin.z))
	plant(mesh, transforms)


## Exemplaires en cercle autour du circuit : horizon, îles, ballons.
func around(mesh: Mesh, count: int, distance: float, height: float = 0.0, scales: Vector2 = Vector2(0.7, 1.4), base: float = 0.0) -> void:
	var center := _bounds.get_center()
	var radius := _bounds.size.length() / 2.0 + distance
	var transforms: Array[Transform3D] = []
	for i: int in count:
		var angle := TAU * (i + _random.randf_range(-0.3, 0.3)) / count
		var place := _standing(center + Vector2.from_angle(angle) * radius * _random.randf_range(0.9, 1.25), _random.randf() * TAU, _random.randf_range(scales.x, scales.y))
		place.origin.y += base + height * _random.randf_range(0.6, 1.2)
		transforms.append(place)
	plant(mesh, transforms, false)


## Prairie jusqu'à l'horizon.
func meadow() -> void:
	_plane(_builder.ground_material(_builder.offroad_color), -0.7)


## Île au contour irrégulier, lagon et pleine mer. `margin` : plage (m) au-delà du tracé ; `beach` : couleur du rivage.
func island(margin: float, beach: Color = _builder.offroad_color) -> void:
	_beach = margin
	var sand := _builder.ground_material(beach)
	sand.set_shader_parameter("wet_below", -1.35)
	_builder.blend_shore(sand, GROUND - 0.2)
	_disc(margin, 0.9, GROUND + 0.02, _builder.ground_material(_builder.offroad_color))
	_ring_mesh(margin, [Vector2(0.9, GROUND + 0.02), Vector2(0.96, -0.9), Vector2(1.03, -2.4)], sand)
	_ring_mesh(margin, [Vector2(0.97, -1.3), Vector2(1.12, -1.3), Vector2(1.45, -1.3)], _sea_material())
	_plane(_sea_material(), -1.42)


## Point du rivage dans une direction, tourné vers le large.
func shore(mesh: Mesh, margin: float, angles: Array[float]) -> void:
	var transforms: Array[Transform3D] = []
	for degrees: float in angles:
		var angle := deg_to_rad(degrees)
		var out := Vector2.from_angle(angle)
		var at := _bounds.get_center() + out * _shore_radius(angle, margin) * 0.93
		transforms.append(Transform3D(Basis.looking_at(Vector3(out.x, 0, out.y)), Vector3(at.x, GROUND - 0.6, at.y)))
	plant(mesh, transforms)


func _shore_radius(angle: float, margin: float) -> float:
	var half := _bounds.size / 2.0
	var ellipse := (half.x * half.y * 2.0) / Vector2(half.y * cos(angle), half.x * sin(angle)).length() / sqrt(2.0)
	return ellipse + margin * (1.0 + 0.16 * sin(angle * 3.0 + 1.0) + 0.1 * sin(angle * 7.0) + 0.06 * sin(angle * 11.0 + 2.0))


## Intérieur de l'île, percé là où la piste s'enfonce.
func _disc(margin: float, part: float, height: float, material: Material) -> void:
	const SIDES := 96
	var center := _bounds.get_center()
	var shape: PackedVector2Array = []
	for j: int in SIDES:
		var angle := TAU * j / SIDES
		shape.append(center + Vector2.from_angle(angle) * _shore_radius(angle, margin) * part)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for piece: Rect2 in _builder.carve(_bounds.grow(margin * 3.0)):
		var corners: PackedVector2Array = [piece.position, Vector2(piece.end.x, piece.position.y), piece.end, Vector2(piece.position.x, piece.end.y)]
		for part_shape: PackedVector2Array in Geometry2D.intersect_polygons(shape, corners):
			var indices := Geometry2D.triangulate_polygon(part_shape)
			if not indices.is_empty() and not _faces_up(part_shape, indices):
				indices.reverse()
			for index: int in indices:
				tool.add_vertex(Vector3(part_shape[index].x, height, part_shape[index].y))
	_add_flat(tool.commit(), material, Vector3.ZERO)


## Godot affiche les triangles horaires ; (x, z) vu de dessus garde le sens de (x, y) à l'écran.
func _faces_up(points: PackedVector2Array, indices: PackedInt32Array) -> bool:
	var a := points[indices[0]]
	return (points[indices[1]] - a).cross(points[indices[2]] - a) > 0.0


## Anneaux concentriques suivant le rivage. `profile` : (fraction du rayon, altitude).
func _ring_mesh(margin: float, profile: Array[Vector2], material: Material) -> void:
	const SIDES := 96
	var center := _bounds.get_center()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in profile.size():
		for j: int in SIDES + 1:
			var angle := TAU * j / SIDES
			var at := center + Vector2.from_angle(angle) * _shore_radius(angle, margin) * profile[k].x
			tool.set_normal(Vector3.UP)
			tool.set_uv2(Vector2(inverse_lerp(profile[0].x, profile[-1].x, profile[k].x), 0))
			tool.add_vertex(Vector3(at.x, profile[k].y, at.y))
	for k: int in profile.size() - 1:
		for j: int in SIDES:
			var a := k * (SIDES + 1) + j
			var b := a + SIDES + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	_add_flat(tool.commit(), material, Vector3.ZERO)


func _sea_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/sea.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	return material


func _plane(material: Material, height: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Rect2 in _builder.carve(Rect2(_bounds.get_center(), Vector2.ZERO).grow(2500.0)):
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			var at := piece.position + piece.size * corner
			tool.set_normal(Vector3.UP)
			tool.set_uv2(Vector2.ONE)
			tool.add_vertex(Vector3(at.x, height, at.y))
	_add_flat(tool.commit(), material, Vector3.ZERO)


func _add_flat(mesh: Mesh, material: Material, at: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	_parent.add_child(instance)


## Panneaux fléchés derrière le rail extérieur d'un virage. `turn` : +1 à droite, -1 à gauche.
func turn_signs(section: String, turn: float) -> void:
	along(SceneryModels.chevron(turn, Color(0.85, 0.12, 0.1), Color.WHITE), section, -turn * 14.5, [0.25, 0.4, 0.55, 0.7])


## Grande pancarte en bois dans le coin entre la route et chaque raccourci, face au pilote.
func shortcut_signs() -> void:
	for shortcut: RibbonBuilder.Cut in _builder.shortcuts:
		var path := shortcut.path.samples
		var on_path := path[path.size() / 4]
		var on_road := _builder.samples[shortcut.main_index(path.size() / 4)] * Vector3(shortcut.side * 13.0, 0, 0)
		var origin := on_path.origin.lerp(on_road, 0.5)
		origin.y = GROUND
		var facing := Basis.looking_at(_builder.samples[shortcut.first].basis.z).scaled(Vector3.ONE * 1.5)
		plant(SceneryModels.chevron(shortcut.side, Color(0.45, 0.28, 0.13), Color(1.0, 0.85, 0.3)), [Transform3D(facing, origin)])


func _facing(section: String, side: float, place: float) -> Transform3D:
	var sample := _builder.at(section, place)
	var right := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
	var origin := sample.origin + right * side
	origin.y = GROUND
	return Transform3D(Basis.looking_at(-right * signf(side)), origin)


func _occupy(samples: Array[Transform3D]) -> void:
	for i: int in range(0, samples.size(), 4):
		_occupied.append(Vector2(samples[i].origin.x, samples[i].origin.z))


func _is_free(at: Vector2, clearance: float) -> bool:
	var from_center := at - _bounds.get_center()
	if _beach > 0.0 and from_center.length() > _shore_radius(from_center.angle(), _beach) * 0.88:
		return false
	for hole: Rect2 in _builder.trenches + _builder.lakes:
		if hole.grow(3.0).has_point(at):
			return false
	for point: Vector2 in _occupied:
		if point.distance_squared_to(at) < clearance * clearance:
			return false
	return true


func _section_at(index: int) -> String:
	for segment: RibbonBuilder.Segment in _builder.segments:
		if index <= segment.last:
			return segment.name
	return ""


func _standing(at: Vector2, yaw: float, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(at.x, GROUND, at.y))


## `visible_to` : distance (m) au-delà de laquelle les petits éléments disparaissent ; 0 = toujours visibles.
func plant(mesh: Mesh, places: Array[Transform3D], shadows: bool = true, visible_to: float = 0.0) -> void:
	var cells: Dictionary[Vector2i, Array] = {}
	for place: Transform3D in places:
		var cell := Vector2i((Vector2(place.origin.x, place.origin.z) / CELL).floor())
		cells.get_or_add(cell, []).append(place)
	for cell: Vector2i in cells:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = mesh
		multimesh.instance_count = cells[cell].size()
		for i: int in multimesh.instance_count:
			multimesh.set_instance_transform(i, cells[cell][i])
			var tint := _random.randf_range(0.9, 1.05)
			multimesh.set_instance_color(i, Color(tint * _random.randf_range(0.97, 1.03), tint, tint * _random.randf_range(0.94, 1.03)))
		var instance := MultiMeshInstance3D.new()
		instance.set_meta(&"places", cells[cell]) # Sans affichage, un MultiMesh ne retient pas ses positions (tests).
		instance.multimesh = multimesh
		instance.material_override = _material
		instance.visibility_range_end = visible_to
		if not shadows:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parent.add_child(instance)
