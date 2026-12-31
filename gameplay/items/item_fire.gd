class_name ItemFire
extends Node3D
## Traînée du Piment : tant que son auteur crache le feu, la route s'embrase derrière lui. Qui traverse les flammes se brûle : tête-à-queue et
## bond sur place. La route reste ensuite noircie et rougeoyante un moment, sans danger.

const COUNT := 24
const SPACING := 3.2
const RADIUS := 1.5
const THICKNESS := 1.6
const LIFETIME := 4.5
const FADE_TIME := 0.8
## Élan vers le haut d'un kart qui se brûle (m/s).
const HOT_HOP := 4.5
## Flammes par foyer, et largeur de la route brûlée (m, de l'axe au bord).
const TONGUES := 5
const SCORCH := 1.9
## Refroidissement de la route (s).
const COOLING := 5.0

var _owner: KartController
## Foyers allumés : place et âge.
var _places: Array[Transform3D] = []
var _ages: PackedFloat32Array = []
var _last := Vector3.INF
var _burnt: Dictionary[KartController, bool] = {}
var _clock: float = 0.0
var _flames := MultiMesh.new()
var _fire := ShaderMaterial.new()
var _soot := ShaderMaterial.new()
var _road: GroundTrail
var _embers: CPUParticles3D
var _smoke: CPUParticles3D
## Volutes de feu qui se détachent, et lumière posée sur le foyer le plus proche de la caméra.
var _wisps: CPUParticles3D
var _lamp: OmniLight3D
## Carré de la distance entre la caméra et le foyer le plus proche.
var _gap: float = INF


static func trail(kart: KartController) -> void:
	var fire := ItemFire.new()
	fire._owner = kart
	kart.get_parent().add_child(fire)


func _init() -> void:
	_fire.shader = preload("res://gameplay/effects/fire.gdshader")
	_soot.shader = preload("res://gameplay/effects/scorch.gdshader")
	for material: ShaderMaterial in [_fire, _soot]:
		material.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
	_soot.set_shader_parameter(&"cracks", preload("res://gameplay/effects/cracks.tres"))
	_soot.set_shader_parameter(&"half_width", SCORCH)
	_soot.set_shader_parameter(&"burning", LIFETIME)
	_soot.set_shader_parameter(&"cooling", COOLING)
	_soot.render_priority = -1 # Sous l'ombre des karts.
	_flames.transform_format = MultiMesh.TRANSFORM_3D
	_flames.use_custom_data = true
	_flames.mesh = _tongue()
	_flames.instance_count = COUNT * TONGUES
	_flames.visible_instance_count = 0


func _ready() -> void:
	add_to_group("items")
	add_to_group("fires")
	add_child(_blaze())
	_road = GroundTrail.new(SCORCH, _soot)
	add_child(_road)
	_embers = Puffs.emitter(Puffs.glow_material(), 46, 1.0, 0.13, 0.2, Puffs.gradient(
			[0.0, 0.35, 1.0], [Color(1.8, 1.5, 0.7), Color(1.6, 0.6, 0.12), Color(0.9, 0.12, 0.03, 0)]))
	_embers.initial_velocity_max = 3.2
	_embers.spread = 40.0
	_embers.tangential_accel_min = -5.0
	_embers.tangential_accel_max = 5.0
	_smoke = Puffs.emitter(Puffs.smoke_material(), 34, 1.7, 0.85, 2.8, Puffs.gradient( # Éclairée par en dessous, puis grise.
			[0.0, 0.12, 0.3, 1.0], [Color(0.85, 0.3, 0.08, 0), Color(0.5, 0.2, 0.1, 0.4), Color(0.17, 0.14, 0.14, 0.5), Color(0.34, 0.32, 0.32, 0)]))
	_smoke.initial_velocity_max = 2.8
	_smoke.spread = 22.0
	_wisps = Puffs.emitter(Puffs.smoke_material(), 40, 0.55, 0.42, 0.3, Puffs.gradient(
			[0.0, 0.2, 0.55, 1.0], [Color(1.3, 0.8, 0.2, 0), Color(1.25, 0.62, 0.08, 0.8), Color(1.1, 0.36, 0.04, 0.6), Color(0.6, 0.12, 0.02, 0)]))
	_wisps.initial_velocity_max = 3.6
	_wisps.spread = 16.0
	_wisps.angular_velocity_max = 160.0
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.5, 0.16)
	_lamp.omni_range = 7.5
	_lamp.omni_attenuation = 1.3
	_lamp.light_specular = 0.3
	_lamp.light_energy = 0.0
	_lamp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp)
	for particles: CPUParticles3D in [_embers, _smoke, _wisps]:
		particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		particles.initial_velocity_min = 1.2
		particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(particles)


## Pièces à montrer une fois pendant le chargement, pour que le premier Piment ne fige pas l'image.
static func samples() -> Array[GeometryInstance3D]:
	var fire := ItemFire.new()
	fire._place_tongues(Transform3D.IDENTITY)
	var road := GroundTrail.new(SCORCH, fire._soot)
	road.lay(Vector3.ZERO, Vector3.UP, Vector3.RIGHT, 0.0)
	road.lay(Vector3(0, 0, -2), Vector3.UP, Vector3.RIGHT, 0.0)
	road.top_level = false
	var result: Array[GeometryInstance3D] = [fire._blaze(), road]
	fire.free()
	return result


func _blaze() -> MultiMeshInstance3D:
	var blaze := MultiMeshInstance3D.new()
	blaze.multimesh = _flames
	blaze.material_override = _fire
	blaze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blaze.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return blaze


func _process(_delta: float) -> void:
	_fire.set_shader_parameter(&"now", _clock)
	_soot.set_shader_parameter(&"now", _clock)
	_shine()


## Un seul feu porte une lampe, le plus proche de la caméra : trois lampes coûtaient 1,7 ms par image.
func _shine() -> void:
	var camera := get_viewport().get_camera_3d()
	var nearest := -1
	var best := 30.0 * 30.0 # Plus loin, elle ne se verrait pas.
	for i: int in _places.size():
		if camera and _ages[i] < LIFETIME - 0.4:
			var distance := camera.global_position.distance_squared_to(_places[i].origin)
			if distance < best:
				best = distance
				nearest = i
	_gap = best if nearest >= 0 else INF
	_lamp.visible = nearest >= 0 and get_tree().get_nodes_in_group("fires").all(func(other: ItemFire) -> bool: return other == self or other._gap > _gap)
	if _lamp.visible:
		_lamp.global_position = _places[nearest] * Vector3(0, 1.1, 0)
		_lamp.light_energy = 4.5 * (0.85 + 0.1 * sin(_clock * 17.0) + 0.08 * sin(_clock * 27.0)) * smoothstep(LIFETIME - 0.4, LIFETIME - 1.4, _ages[nearest])


func _physics_process(delta: float) -> void:
	_clock += delta
	for i: int in _ages.size():
		_ages[i] += delta
	var laying := is_instance_valid(_owner) and _owner.items.spicy > 0.0 and _places.size() < COUNT
	if laying:
		_light()
	elif _ages.is_empty() or _ages[-1] > LIFETIME + COOLING:
		queue_free()
		return
	elif _ages[-1] > LIFETIME and is_in_group("items"): # Il ne reste que la trace.
		remove_from_group("items")
	_feed_particles()
	if not is_in_group("items"):
		return
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart == _owner or kart in _burnt or not kart.is_vulnerable() or not _touches(kart):
			continue
		_burnt[kart] = true
		if kart.take_hit(_owner):
			kart.toss(HOT_HOP)
			kart.items.singed = ItemController.SINGE_TIME
			Explosion.burst(get_parent(), Explosion.Style.CHILI, kart.global_position + kart.up() * 0.3, kart.up())


func _light() -> void:
	var from := _owner.global_position - _owner.forward() * 1.8
	if _owner.items.tracker and _owner.items.tracker.nears_gap(): # Brûlé dans l'élan d'un saut, un kart tomberait dans le vide.
		return
	var due := not _last.is_finite() or from.distance_to(_last) >= SPACING
	if _owner.carried or not _owner.grounded or not due and not _road.wants(from):
		return
	var up := _owner.up()
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, from - up * 2.0, KartController.LAYER_TRACK))
	if hit.is_empty():
		return
	if _road.wants(hit.position):
		_road.lay(hit.position, hit.normal, _owner.global_basis.x, _clock)
	if not due:
		return
	_last = from
	_places.append(Transform3D(KartMath.align_up(_owner.global_basis, hit.normal).orthonormalized(), hit.position))
	_ages.append(0.0)
	_place_tongues(_places[-1])


## Un foyer : une grande flamme au milieu, de plus petites jusqu'aux bords et vers le foyer suivant.
func _place_tongues(place: Transform3D) -> void:
	var first := _flames.visible_instance_count
	for i: int in TONGUES:
		var across := (float(i) / (TONGUES - 1) * 2.0 - 1.0) * RADIUS * 0.8 + randf_range(-0.15, 0.15)
		var along := (float((i * 2) % TONGUES) / TONGUES - 0.4) * SPACING + randf_range(-0.2, 0.2)
		var tall := lerpf(2.3, 1.1, absf(across) / RADIUS) * randf_range(0.8, 1.2)
		var wide := tall * 0.32 + 0.3
		var at := place * Transform3D(Basis(Vector3.UP, randf() * TAU).scaled_local(Vector3(wide, tall, wide)), Vector3(across, -0.02, along))
		_flames.set_instance_transform(first + i, at)
		_flames.set_instance_custom_data(first + i, Color(_clock + randf() * 0.12, randf(), LIFETIME - randf() * 0.35, 0.0))
	_flames.visible_instance_count = first + TONGUES


## Braises et fumée montent des foyers encore vifs.
func _feed_particles() -> void:
	var points: PackedVector3Array = []
	for i: int in _places.size():
		if _ages[i] < LIFETIME - 0.3:
			for side: float in [-0.8, 0.0, 0.8]:
				points.append(_places[i] * Vector3(side, 0.35, 0.0))
	for particles: CPUParticles3D in [_embers, _smoke, _wisps]:
		particles.emitting = not points.is_empty()
		if points.size() != particles.emission_points.size() and points:
			particles.emission_points = points
			particles.direction = _places[-1].basis.y
			particles.gravity = _places[-1].basis.y * 1.6


## Goutte de feu haute de 1 m : le coeur d'abord, puis l'enveloppe qui le recouvre.
static func _tongue() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for layer: Array in [[6, 5, 0.58, 0.7, 1.0], [9, 7, 1.0, 1.0, 0.0]]: # Pans, étages, largeur, hauteur, coeur.
		var sides: int = layer[0]
		var floors: int = layer[1]
		for floor_index: int in floors + 1:
			var y := float(floor_index) / floors
			for side: int in sides + 1:
				var angle := TAU * side / sides
				var out := Vector3(cos(angle), 0, sin(angle))
				tool.set_uv(Vector2(float(side) / sides, y))
				tool.set_color(Color(layer[4], 0, 0))
				tool.set_normal((out + Vector3.UP * lerpf(-0.25, 0.75, y)).normalized())
				tool.add_vertex(out * _girth(y) * layer[2] + Vector3.UP * y * layer[3])
		for floor_index: int in floors:
			for side: int in sides:
				var a := base + floor_index * (sides + 1) + side
				var b := a + sides + 1
				for index: int in [a, a + 1, b, b, a + 1, b + 1]:
					tool.add_index(index)
		base += (floors + 1) * (sides + 1)
	return tool.commit()


static func _girth(y: float) -> float:
	return (0.5 + 1.5 * y) * pow(1.0 - y, 1.25) # Ventrue au quart de sa hauteur.


func _touches(kart: KartController) -> bool:
	for i: int in _places.size():
		var gap := kart.global_position - _places[i].origin
		if _ages[i] > 0.15 and _ages[i] < LIFETIME - FADE_TIME * 0.5 and gap.length_squared() < RADIUS * RADIUS and absf(gap.dot(kart.up())) < THICKNESS:
			return true
	return false
