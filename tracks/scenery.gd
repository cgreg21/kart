class_name Scenery
extends RefCounted
## Décor sans collision, posé hors de la piste. Chaque modèle devient un seul MultiMesh.

const GROUND := -0.35
const CROWD: Array[Color] = [Color(0.9, 0.2, 0.2), Color(0.2, 0.45, 0.9), Color(0.98, 0.8, 0.2), Color(0.95, 0.95, 0.95), Color(0.25, 0.7, 0.35), Color(0.9, 0.5, 0.75)]

var _parent: Node3D
var _builder: RibbonBuilder
var _random := RandomNumberGenerator.new()
## Points à éviter, vus de dessus : tracé, raccourcis, décors déjà posés.
var _occupied: PackedVector2Array = []
var _bounds: Rect2
var _material := PartMesh.material()


func _init(parent: Node3D, builder: RibbonBuilder) -> void:
	_parent = parent
	_builder = builder
	_random.seed = 7 # Même décor à chaque course.
	_occupy(builder.samples)
	_bounds = Rect2(_occupied[0], Vector2.ZERO)
	for point: Vector2 in _occupied:
		_bounds = _bounds.expand(point)
	for shortcut: RibbonBuilder.Cut in builder.shortcuts:
		_occupy(shortcut.path.samples)


## Exemplaires répartis au hasard à plus de `clearance` mètres de l'axe de la piste.
func scatter(mesh: Mesh, count: int, clearance: float = 19.0, around: float = 60.0) -> void:
	var area := _bounds.grow(around)
	var places: Array[Transform3D] = []
	for attempt: int in count * 4:
		if places.size() == count:
			break
		var at := Vector2(_random.randf_range(area.position.x, area.end.x), _random.randf_range(area.position.y, area.end.y))
		if _is_free(at, clearance):
			places.append(_standing(at, _random.randf() * TAU, _random.randf_range(0.75, 1.3)))
	_plant(mesh, places)


## Exemplaires tournés vers la piste, le long d'une section. `side` en mètres depuis l'axe, positif à droite.
func along(mesh: Mesh, section: String, side: float, places: Array[float], height: float = 0.0) -> void:
	var transforms: Array[Transform3D] = []
	for place: float in places:
		var sample := _builder.at(section, place)
		var right := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
		var origin := sample.origin + right * side
		origin.y = GROUND + height
		transforms.append(Transform3D(Basis.looking_at(-right * signf(side)), origin))
		_occupied.append(Vector2(origin.x, origin.z))
	_plant(mesh, transforms)


## Exemplaires en cercle autour du circuit : horizon, îles, ballons.
func around(mesh: Mesh, count: int, distance: float, height: float = 0.0, scales: Vector2 = Vector2(0.7, 1.4)) -> void:
	var center := _bounds.get_center()
	var radius := _bounds.size.length() / 2.0 + distance
	var transforms: Array[Transform3D] = []
	for i: int in count:
		var angle := TAU * (i + _random.randf_range(-0.3, 0.3)) / count
		var place := _standing(center + Vector2.from_angle(angle) * radius * _random.randf_range(0.9, 1.25), _random.randf() * TAU, _random.randf_range(scales.x, scales.y))
		place.origin.y += height * _random.randf_range(0.6, 1.2)
		transforms.append(place)
	_plant(mesh, transforms, false)


## Étendue plate jusqu'à l'horizon : prairie ou mer.
func horizon(color: Color, height: float, roughness: float = 0.9) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(3000, 3000)
	var plane := TrackProps.visual(mesh, color)
	(plane.material_override as StandardMaterial3D).roughness = roughness
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var center := _bounds.get_center()
	plane.position = Vector3(center.x, height, center.y)
	_parent.add_child(plane)


## Panneaux fléchés derrière le rail extérieur d'un virage. `turn` : +1 à droite, -1 à gauche.
func turn_signs(section: String, turn: float) -> void:
	along(chevron(turn, Color(0.85, 0.12, 0.1), Color.WHITE), section, -turn * 14.5, [0.25, 0.4, 0.55, 0.7])


## Grande pancarte en bois dans le coin entre la route et chaque raccourci, face au pilote.
func shortcut_signs() -> void:
	for shortcut: RibbonBuilder.Cut in _builder.shortcuts:
		var path := shortcut.path.samples
		var on_path := path[path.size() / 4]
		var on_road := _builder.samples[shortcut.main_index(path.size() / 4)] * Vector3(shortcut.side * 13.0, 0, 0)
		var origin := on_path.origin.lerp(on_road, 0.5)
		origin.y = GROUND
		var facing := Basis.looking_at(_builder.samples[shortcut.first].basis.z).scaled(Vector3.ONE * 1.5)
		_plant(chevron(shortcut.side, Color(0.45, 0.28, 0.13), Color(1.0, 0.85, 0.3)), [Transform3D(facing, origin)])


func _occupy(samples: Array[Transform3D]) -> void:
	for i: int in range(0, samples.size(), 4):
		_occupied.append(Vector2(samples[i].origin.x, samples[i].origin.z))


func _is_free(at: Vector2, clearance: float) -> bool:
	for point: Vector2 in _occupied:
		if point.distance_squared_to(at) < clearance * clearance:
			return false
	return true


func _standing(at: Vector2, yaw: float, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(at.x, GROUND, at.y))


func _plant(mesh: Mesh, places: Array[Transform3D], shadows: bool = true) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	for i: int in places.size():
		multimesh.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = _material
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(instance)


# Modèles provisoires. Avant vers -Z, origine au sol.

static func pine() -> Mesh:
	var green := Color(0.13, 0.36, 0.2)
	return PartMesh.new().cylinder(0.35, 0.25, 2.0, Vector3(0, 1, 0), Color(0.36, 0.24, 0.15)) \
			.cylinder(2.4, 0.9, 2.6, Vector3(0, 3.1, 0), green).cylinder(1.9, 0.5, 2.4, Vector3(0, 5.2, 0), green.lightened(0.07)) \
			.cylinder(1.3, 0.0, 2.6, Vector3(0, 7.4, 0), green.lightened(0.14)).commit()


static func round_tree() -> Mesh:
	return PartMesh.new().cylinder(0.4, 0.28, 2.8, Vector3(0, 1.4, 0), Color(0.42, 0.29, 0.18)) \
			.sphere(2.3, 3.8, Vector3(0, 4.4, 0), Color(0.33, 0.58, 0.22)).sphere(1.5, 2.6, Vector3(1.4, 3.6, 0.6), Color(0.4, 0.65, 0.26)).commit()


static func palm() -> Mesh:
	var parts := PartMesh.new()
	for i: int in 4: # Tronc légèrement penché.
		parts.cylinder(0.32 - i * 0.04, 0.28 - i * 0.04, 1.9, Vector3(i * i * 0.13, 0.9 + i * 1.75, 0), Color(0.55, 0.42, 0.27), Vector3(0, 0, -0.07 * i))
	for i: int in 7:
		var yaw := TAU * i / 7.0
		var out := Vector3(cos(yaw), 0, -sin(yaw))
		parts.box(Vector3(2.2, 0.08, 0.6), Vector3(1.17, 7.05, 0) + out * 1.0, Color(0.25, 0.62, 0.25), Vector3(0, yaw, -0.1))
		parts.box(Vector3(1.8, 0.08, 0.45), Vector3(1.17, 6.5, 0) + out * 2.7, Color(0.2, 0.54, 0.22), Vector3(0, yaw, -0.65))
	return parts.commit()


static func rock(color: Color) -> Mesh:
	return PartMesh.new().sphere(1.5, 2.0, Vector3(0, 0.5, 0), color, 6).sphere(0.9, 1.3, Vector3(1.4, 0.3, 0.5), color.darkened(0.12), 5).commit()


static func hill(color: Color) -> Mesh:
	return PartMesh.new().cylinder(150, 30, 85, Vector3(0, 40, 0), color, Vector3.ZERO, 9) \
			.cylinder(95, 12, 60, Vector3(110, 28, 25), color.lightened(0.08), Vector3.ZERO, 8).commit()


static func grandstand() -> Mesh:
	var parts := PartMesh.new()
	for row: int in 4:
		parts.box(Vector3(22, 0.9 * (row + 1), 1.6), Vector3(0, 0.45 * (row + 1), row * 1.6), Color(0.72, 0.74, 0.8))
		for seat: int in 14:
			var color := CROWD[(seat * 5 + row * 3) % CROWD.size()]
			parts.box(Vector3(0.6, 0.8, 0.5), Vector3(-10.0 + seat * 1.54, 0.9 * (row + 1) + 0.4, row * 1.6), color)
			parts.box(Vector3(0.36, 0.36, 0.36), Vector3(-10.0 + seat * 1.54, 0.9 * (row + 1) + 1.0, row * 1.6), Color(0.93, 0.75, 0.6))
	parts.box(Vector3(23, 0.25, 8), Vector3(0, 7.4, 2.4), Color(0.85, 0.2, 0.2), Vector3(0.1, 0, 0))
	for x: float in [-11.0, 11.0]:
		parts.box(Vector3(0.35, 7.4, 0.35), Vector3(x, 3.7, 5.6), Color(0.4, 0.42, 0.48))
	return parts.commit()


static func flag(color: Color) -> Mesh:
	return PartMesh.new().cylinder(0.09, 0.07, 6.5, Vector3(0, 3.25, 0), Color(0.85, 0.87, 0.9), Vector3.ZERO, 5) \
			.box(Vector3(1.1, 3.4, 0.06), Vector3(0.6, 4.6, 0), color).box(Vector3(1.1, 0.5, 0.07), Vector3(0.6, 4.6, 0), Color.WHITE).commit()


static func tyres() -> Mesh:
	var parts := PartMesh.new()
	for x: int in 3:
		for y: int in 3:
			parts.cylinder(0.5, 0.5, 0.42, Vector3(x * 1.05 - 1.05, 0.22 + y * 0.44, 0), Color(0.12, 0.12, 0.14) if y != 1 else Color(0.9, 0.9, 0.9), Vector3.ZERO, 9)
	return parts.commit()


static func balloon() -> Mesh:
	return PartMesh.new().sphere(8, 17, Vector3(0, 16, 0), Color(0.95, 0.45, 0.15), 12).cylinder(8.08, 8.08, 2.4, Vector3(0, 16, 0), Color(1.0, 0.92, 0.75), Vector3.ZERO, 12) \
			.box(Vector3(2.4, 1.8, 2.4), Vector3(0, 3.4, 0), Color(0.5, 0.33, 0.18)).commit()


static func windmill() -> Mesh:
	var parts := PartMesh.new().cylinder(3.2, 2.0, 11, Vector3(0, 5.5, 0), Color(0.95, 0.92, 0.85), Vector3.ZERO, 8) \
			.cylinder(2.4, 0.0, 2.6, Vector3(0, 12.2, 0), Color(0.7, 0.25, 0.18), Vector3.ZERO, 8)
	for i: int in 4:
		var angle := PI / 4.0 + i * PI / 2.0
		parts.box(Vector3(1.3, 7.0, 0.12), Vector3(-sin(angle) * 3.9, 10.5 + cos(angle) * 3.9, -2.7), Color(0.85, 0.8, 0.7), Vector3(0, 0, angle))
	return parts.commit()


static func parasol() -> Mesh:
	return PartMesh.new().cylinder(0.08, 0.08, 2.8, Vector3(0, 1.4, 0), Color.WHITE, Vector3.ZERO, 5).cylinder(1.9, 0.0, 0.9, Vector3(0, 2.9, 0), Color(0.95, 0.3, 0.3), Vector3.ZERO, 8) \
			.box(Vector3(0.9, 0.12, 2.0), Vector3(1.6, 0.35, 0), Color(0.3, 0.7, 0.9)).commit()


static func hut() -> Mesh:
	return PartMesh.new().box(Vector3(5, 3, 4), Vector3(0, 2.0, 0), Color(0.72, 0.52, 0.32)).box(Vector3(1.8, 1.4, 0.1), Vector3(0, 2.3, -2.03), Color(0.15, 0.12, 0.1)) \
			.cylinder(4.6, 0.3, 2.6, Vector3(0, 4.8, 0), Color(0.85, 0.72, 0.4), Vector3(0, PI / 4.0, 0), 4).commit()


static func lighthouse() -> Mesh:
	var parts := PartMesh.new()
	for i: int in 5:
		parts.cylinder(3.0 - i * 0.3, 2.7 - i * 0.3, 5, Vector3(0, 2.5 + i * 5, 0), Color(0.9, 0.2, 0.18) if i % 2 == 0 else Color.WHITE, Vector3.ZERO, 12)
	return parts.cylinder(1.3, 1.3, 2.4, Vector3(0, 26.2, 0), Color(1.0, 0.95, 0.6), Vector3.ZERO, 8).cylinder(2.0, 0.0, 1.8, Vector3(0, 28.3, 0), Color(0.3, 0.32, 0.38), Vector3.ZERO, 8).commit()


static func sailboat() -> Mesh:
	var sail := PrismMesh.new()
	sail.size = Vector3(5, 9, 0.12)
	sail.left_to_right = 0.0
	return PartMesh.new().box(Vector3(8, 1.6, 2.6), Vector3(0, 0.2, 0), Color(0.95, 0.95, 0.97)).box(Vector3(8.1, 0.4, 2.7), Vector3(0, 0.8, 0), Color(0.15, 0.35, 0.75)) \
			.cylinder(0.12, 0.1, 11, Vector3(-0.3, 6, 0), Color(0.5, 0.4, 0.3), Vector3.ZERO, 5).add(sail, Vector3(2.4, 6.4, 0), Color.WHITE).commit()


## Flèche horizontale lue face au panneau ; `direction` : +1 vers la droite du pilote.
static func chevron(direction: float, back: Color, arrow: Color) -> Mesh:
	var parts := PartMesh.new().box(Vector3(2.6, 1.6, 0.12), Vector3(0, 2.0, 0), back).box(Vector3(0.14, 1.4, 0.14), Vector3(0, 0.6, 0.1), Color(0.4, 0.4, 0.42))
	for y: float in [-1.0, 1.0]:
		# Vu depuis la piste (-Z), la droite du pilote est -X.
		parts.box(Vector3(1.1, 0.3, 0.1), Vector3(0, 2.0 + y * 0.33, -0.08), arrow, Vector3(0, 0, y * direction * 0.7))
	return parts.commit()
