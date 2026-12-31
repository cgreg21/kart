class_name ItemIce
extends Node3D
## Givre : la route gèle derrière le kart. Qui roule sur le verglas patine, sans être arrêté. Il fond ensuite en une flaque sans effet.

const COUNT := 14
const SPACING := 3.4
const RADIUS := 2.0
const THICKNESS := 1.2
const LIFETIME := 11.0
const MELT_TIME := 1.2
## Séchage de la flaque (s).
const DRYING := 2.5
## Demi-largeur du ruban (m) : son bord irrégulier, dessiné par la matière, reste en deçà.
const SPREAD := 2.6
## Touffes de cristaux par plaque.
const CRYSTALS := 5

var _owner: KartController
## Plaques posées : place et âge.
var _places: Array[Transform3D] = []
var _ages: PackedFloat32Array = []
var _last := Vector3.INF
var _age: float = 0.0
var _sheet := ShaderMaterial.new()
var _facets := ShaderMaterial.new()
var _crystals := MultiMesh.new()
var _road: GroundTrail
var _mist: CPUParticles3D
var _glints: CPUParticles3D

static var _cluster: ArrayMesh


static func spread(kart: KartController) -> void:
	var ice := ItemIce.new()
	ice._owner = kart
	kart.get_parent().add_child(ice)


func _init() -> void:
	_sheet.shader = preload("res://gameplay/effects/ice_sheet.gdshader")
	_sheet.render_priority = -1 # Sous l'ombre des karts.
	_facets.shader = preload("res://gameplay/effects/ice_crystal.gdshader")
	_sheet.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
	_sheet.set_shader_parameter(&"cracks", preload("res://gameplay/effects/ice_cracks.tres"))
	_sheet.set_shader_parameter(&"half_width", SPREAD)
	_sheet.set_shader_parameter(&"lasting", LIFETIME)
	_sheet.set_shader_parameter(&"melting", MELT_TIME)
	_sheet.set_shader_parameter(&"drying", DRYING)
	if _cluster == null:
		_cluster = _grow_cluster()
	_crystals.transform_format = MultiMesh.TRANSFORM_3D
	_crystals.use_custom_data = true
	_crystals.mesh = _cluster
	_crystals.instance_count = COUNT * CRYSTALS
	_crystals.visible_instance_count = 0


func _ready() -> void:
	add_to_group("items")
	add_child(_garden())
	_road = GroundTrail.new(SPREAD, _sheet)
	add_child(_road)
	_mist = Puffs.emitter(Puffs.smoke_material(), 26, 2.2, 1.3, 2.0, Puffs.gradient(
			[0.0, 0.3, 1.0], [Color(0.85, 0.96, 1.0, 0), Color(0.88, 0.97, 1.0, 0.2), Color(0.95, 1.0, 1.0, 0)]))
	_mist.initial_velocity_max = 0.7
	_glints = Puffs.emitter(Puffs.glow_material(), 26, 0.8, 0.2, 0.1, Puffs.gradient(
			[0.0, 0.4, 1.0], [Color(1.2, 1.5, 1.6, 0), Color(1.3, 1.6, 1.7), Color(0.5, 0.8, 1.0, 0)]))
	_glints.initial_velocity_max = 0.5
	for particles: CPUParticles3D in [_mist, _glints]:
		particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		particles.spread = 70.0
		particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(particles)


## Pièces à montrer une fois pendant le chargement, pour que le premier Givre ne fige pas l'image.
static func samples() -> Array[GeometryInstance3D]:
	var ice := ItemIce.new()
	ice._place_crystals(Transform3D.IDENTITY)
	var road := GroundTrail.new(SPREAD, ice._sheet)
	road.lay(Vector3.ZERO, Vector3.UP, Vector3.RIGHT, 0.0)
	road.lay(Vector3(0, 0, -2), Vector3.UP, Vector3.RIGHT, 0.0)
	road.top_level = false
	var result: Array[GeometryInstance3D] = [ice._garden(), road]
	ice.free()
	return result


func _garden() -> MultiMeshInstance3D:
	var garden := MultiMeshInstance3D.new()
	garden.multimesh = _crystals
	garden.material_override = _facets
	garden.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	garden.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return garden


func _process(_delta: float) -> void:
	_sheet.set_shader_parameter(&"now", _age)
	_facets.set_shader_parameter(&"now", _age)


func _physics_process(delta: float) -> void:
	_age += delta
	for i: int in _ages.size():
		_ages[i] += delta
	if _places.size() < COUNT and _age < 4.0 and is_instance_valid(_owner):
		_lay()
	elif _ages.is_empty() or _ages[-1] > LIFETIME + DRYING:
		queue_free()
		return
	elif _ages[-1] > LIFETIME and is_in_group("items"): # Il ne reste que la flaque.
		remove_from_group("items")
	_feed_particles()
	if not is_in_group("items"):
		return
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart != _owner and kart.grounded and _under(kart):
			kart.items.slip()


func _lay() -> void:
	var from := _owner.global_position - _owner.forward() * 2.0
	var due := not _last.is_finite() or from.distance_to(_last) >= SPACING
	if _owner.carried or not _owner.grounded or not due and not _road.wants(from):
		return
	var up := _owner.up()
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, from - up * 2.0, KartController.LAYER_TRACK))
	if hit.is_empty():
		return
	if _road.wants(hit.position):
		_road.lay(hit.position, hit.normal, _owner.global_basis.x, _age)
	if not due:
		return
	_last = from
	_places.append(Transform3D(KartMath.align_up(_owner.global_basis, hit.normal).orthonormalized(), hit.position))
	_ages.append(0.0)
	_place_crystals(_places[-1])


## Les cristaux poussent aux bords : au milieu, ils auraient l'air d'un obstacle.
func _place_crystals(place: Transform3D) -> void:
	var first := _crystals.visible_instance_count
	for i: int in CRYSTALS:
		var side := -1.0 if i % 2 else 1.0
		var at := Vector3(side * randf_range(1.45, 2.0), 0.0, (float(i) / CRYSTALS - 0.5) * SPACING + randf_range(-0.3, 0.3))
		var turned := Basis(Vector3.BACK, -side * randf_range(0.1, 0.4)) * Basis(Vector3.UP, randf() * TAU) # Penchés vers le dehors.
		var size := randf_range(0.35, 0.95)
		_crystals.set_instance_transform(first + i, place * Transform3D(turned.scaled_local(Vector3.ONE * size), at))
		_crystals.set_instance_custom_data(first + i, Color(_age + randf_range(0.15, 0.5), randf(), LIFETIME - randf() * 0.6, 0.0))
	_crystals.visible_instance_count = first + CRYSTALS


func _feed_particles() -> void:
	var points: PackedVector3Array = []
	for i: int in _places.size():
		if _ages[i] < LIFETIME - MELT_TIME:
			for side: float in [-1.5, -0.5, 0.7, 1.6]:
				points.append(_places[i] * Vector3(side, 0.15, side * 0.8))
	for particles: CPUParticles3D in [_mist, _glints]:
		particles.emitting = not points.is_empty()
		if points.size() != particles.emission_points.size() and points:
			particles.emission_points = points
			particles.direction = _places[-1].basis.y


## Touffe de cristaux taillés : prismes à six pans, en pointe, de tailles et d'inclinaisons variées.
static func _grow_cluster() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for part: Array in [[Vector3(0, 0, 0), 0.0, 0.0, 0.17, 1.0], [Vector3(0.17, 0, 0.06), 0.42, 0.3, 0.12, 0.62],
			[Vector3(-0.15, 0, 0.1), 0.5, 2.4, 0.11, 0.55], [Vector3(0.02, 0, -0.17), 0.46, 4.3, 0.1, 0.46]]:
		var lean := Basis(Vector3(cos(part[2]), 0, -sin(part[2])).cross(Vector3.UP).normalized(), -part[1] as float)
		var stand := Transform3D(lean, part[0])
		var radius: float = part[3]
		var tall: float = part[4]
		var tip := stand * Vector3(radius * 0.25, tall, 0)
		for i: int in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			var low_a := stand * Vector3(cos(a) * radius * 0.8, -0.08, sin(a) * radius * 0.8)
			var low_b := stand * Vector3(cos(b) * radius * 0.8, -0.08, sin(b) * radius * 0.8)
			var high_a := stand * Vector3(cos(a) * radius, tall * (0.66 + 0.08 * sin(a)), sin(a) * radius)
			var high_b := stand * Vector3(cos(b) * radius, tall * (0.66 + 0.08 * sin(b)), sin(b) * radius)
			for corner: Vector3 in [low_a, low_b, high_a, high_a, low_b, high_b, high_a, high_b, tip]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _under(kart: KartController) -> bool:
	for i: int in _places.size():
		var gap := kart.global_position - _places[i].origin
		if _ages[i] < LIFETIME - MELT_TIME * 0.5 and gap.length_squared() < RADIUS * RADIUS and absf(gap.dot(kart.up())) < THICKNESS:
			return true
	return false
