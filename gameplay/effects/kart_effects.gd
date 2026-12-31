class_name KartEffects
extends Node3D
## Effets d'un kart : fumée, poussière, herbe et sable projetés, traces de pneus, étincelles, flammes,
## gerbes et sillage dans l'eau, filets d'air de l'aspiration.
## Lit le KartController sans le modifier. Enfant de KartVisuals, donc orienté avec la glisse.

## Au-delà de cette distance de la caméra, ni fumée ni poussière.
const SMOKE_RANGE := 80.0
const MARK_STEP := 0.7
## Bouffées gardées par kart, et semées par seconde : pneus qui glissent, herbe, sable. Moitié moins au-delà de FAR (m).
const PUFFS := 52
const SKID_PUFFS := 56.0
const GRASS_PUFFS := 34.0
const DUST_PUFFS := 72.0
const FAR := 16.0
## Chute à partir de laquelle l'atterrissage soulève un anneau de poussière (m/s).
const HARD_LANDING := 5.0
## En dessous, freiner n'arrache pas de gomme (m/s).
const SKID_SPEED := 6.0
## Ornière laissée en roulant sur un sol meuble.
const RUT := 0.3
const SMOKE := Color(0.95, 0.95, 0.98)
const LANDING := Color(0.86, 0.83, 0.78)
const RUBBER := Color(0.03, 0.03, 0.035)
const SCRATCH := Color(0.85, 0.95, 1.0)
## Vitesse à partir de laquelle un sol meuble vole sous les roues (m/s).
const LOOSE_SPEED := 3.0
## Le kart est entièrement immergé quand ce point l'est (m au-dessus du sol).
const HEAD := 1.5

var _kart: KartController
## Temps (s) et images passés depuis la dernière mise à jour (RacingCameraRig.rhythm).
var _waited: float = 0.0
var _skipped: int = 0
var _wheels: Array[Vector3] = []
var _tyre_width: float
## Échelle du kart : les traces, posées sur la route, ne suivent pas celle des visuels.
var _size: float
var _sparks: DriftSparks
var _jets: Array[ExhaustJet] = []
var _puffs: PuffTrail
## Éclats jetés par une figure, dans une couleur différente à chaque fois.
var _stars: CPUParticles3D
var _bubbles: CPUParticles3D
## Nuage d'air entraîné par le kart qui plonge.
var _plunge: CPUParticles3D
var _was_immersed: bool = false
var _wake: WaterTrail
var _spray: CPUParticles3D
var _debris: CPUParticles3D
var _wind := Slipstream.new()
var _hover: CPUParticles3D
var _blade := QuadMesh.new()
var _grain := QuadMesh.new()
## Les quatre roues, dans l'ordre de KartGroundProbe.wheels.
var _all_wheels: PackedVector3Array = []
var _was_in_water: bool = false
var _marks: SkidMarks
## Dernier point tracé par chaque roue arrière qui marque le sol.
var _contacts: Dictionary[int, Vector3] = {}
var _spin: float = 0.0


func _init(kart: KartController, body: KartBody, chassis: Node3D, size: float) -> void:
	_kart = kart
	_size = size
	_tyre_width = body.rear[3] * size
	_wheels = [Vector3(-body.rear[0], 0, body.rear[1]), Vector3(body.rear[0], 0, body.rear[1])]
	_all_wheels = [Vector3(-body.front[0], 0, body.front[1]), Vector3(body.front[0], 0, body.front[1]), _wheels[0], _wheels[1]]
	_sparks = DriftSparks.new(_wheels)
	add_child(_sparks)
	for exhaust: Vector3 in body.exhausts:
		_jets.append(ExhaustJet.new(exhaust, 0.27 / pow(body.exhausts.size(), 0.25)))
		chassis.add_child(_jets[-1])
	_puffs = PuffTrail.new(PUFFS)
	add_child(_puffs)
	_stars = Puffs.emitter(Puffs.glow_material(), 26, 0.55, 0.3, 0.1, Puffs.gradient(
			[0.0, 0.4, 1.0], [Color(1.7, 1.7, 1.7), Color(1.3, 1.3, 1.3, 0.9), Color(1, 1, 1, 0)]))
	_stars.one_shot = true
	_stars.local_coords = true # Ils accompagnent le saut.
	_stars.explosiveness = 0.6
	_stars.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_stars.emission_sphere_radius = 0.6
	_stars.position.y = 0.6
	_stars.spread = 180.0
	_stars.initial_velocity_min = 2.0
	_stars.initial_velocity_max = 6.0
	add_child(_stars)
	_build_water()
	_debris = Puffs.emitter(Puffs.solid_material(), 90, 0.7, 1.0, 0.6, Puffs.gradient([0.0, 1.0], [Color.WHITE, Color.WHITE]))
	_debris.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	_debris.color_initial_ramp = Puffs.gradient([0.0, 1.0], [Color(0.7, 0.7, 0.7), Color(1.25, 1.25, 1.25)])
	_debris.direction = Vector3(0, 1, 0.55)
	_debris.spread = 32.0
	_debris.initial_velocity_min = 2.5
	_debris.initial_velocity_max = 6.5
	_debris.angular_velocity_min = -500.0
	_debris.angular_velocity_max = 500.0
	add_child(_debris)
	for mesh: QuadMesh in [_blade, _grain]:
		mesh.material = Puffs.solid_material()
	_blade.size = Vector2(0.055, 0.24)
	_grain.size = Vector2(0.07, 0.055)
	add_child(_wind)
	_build_hover([body.front[2], body.front[2], body.rear[2], body.rear[2]])


func _ready() -> void:
	if not _kart.is_node_ready():
		await _kart.ready
	_kart.drift.charge_level_changed.connect(_sparks.set_level)
	_kart.boost.boost_started.connect(_on_boost_started)
	_kart.boost.boost_ended.connect(_feed_jets)
	_kart.spun_out.connect(func() -> void: _spin = _kart.stats.hit_spin_time)
	_kart.trick_performed.connect(func() -> void:
		_stars.color = Color.from_hsv(randf(), 0.65, 1.0)
		_stars.restart())
	_kart.teleported.connect(_on_teleported)
	_kart.landed.connect(_on_landed)


func _process(delta: float) -> void:
	_waited += delta
	_skipped += 1
	if _skipped < RacingCameraRig.rhythm(_kart):
		return
	delta = _waited
	_waited = 0.0
	_skipped = 0
	var distance := RacingCameraRig.nearest_squared(self)
	var near := distance >= 0.0 and distance < SMOKE_RANGE * SMOKE_RANGE
	_sparks.animate(delta, near and _kart.drift.is_drifting() and _kart.grounded, _kart.velocity, sqrt(maxf(distance, 0.0)))
	for jet: ExhaustJet in _jets:
		jet.animate(delta, _kart.yaw_rate)
	_update_ground(near, delta * (0.5 if distance > FAR * FAR else 1.0))
	_puffs.animate(delta)
	_update_water(near, delta)
	var boosted := _kart.boost.is_active() and _kart.boost.current.kind == BoostSpec.Kind.SLIPSTREAM
	_wind.animate(delta, _kart.draft if near else 0.0, boosted and near)
	_hover.emitting = near and _kart.gravity.antigravity and _kart.grounded


## Fumée sur sol dur ; poussière et débris sous les seules roues qui touchent un sol meuble.
func _update_ground(near: bool, delta: float) -> void:
	var active := near and _kart.grounded and not _kart.in_water()
	var points: PackedVector3Array = []
	var ground: TrackSurface = null
	if active and absf(_kart.forward_speed) > LOOSE_SPEED:
		for i: int in _all_wheels.size():
			if _is_loose(i):
				points.append(_all_wheels[i])
				ground = _kart.probe.wheels[i]
	_debris.emitting = ground != null
	if ground == null:
		if active and skid() > 0.0:
			for i: int in _puffs.due(SKID_PUFFS, delta):
				_puff_from(_wheels[randi() % _wheels.size()], 0.42, 0.6, SMOKE)
		return
	if points != _debris.emission_points:
		_debris.emission_points = points
	var grassy := ground.blades.a > 0.0
	for i: int in _puffs.due(GRASS_PUFFS if grassy else DUST_PUFFS, delta):
		_puff_from(points[randi() % points.size()], 0.34 if grassy else 0.6, 0.5 if grassy else 0.8, ground.dust.lightened(0.3))
	_debris.mesh = _blade if grassy else _grain
	_debris.color = ground.blades if grassy else ground.dust.lightened(0.25)
	_debris.gravity = -_kart.up() * 14.0


## Une bouffée part d'une roue, vers l'arrière et l'extérieur. Elle garde un peu de l'élan du kart : sans lui, la caméra la dépasserait aussitôt.
func _puff_from(wheel: Vector3, radius: float, life: float, color: Color) -> void:
	var frame := global_basis.orthonormalized()
	var way := frame * Vector3(signf(wheel.x) * randf_range(0.1, 0.9), randf_range(0.15, 0.6), randf_range(0.3, 1.2)) + _kart.velocity * life * 0.4
	_puffs.puff(global_transform * (wheel + Vector3(0, 0.1, 0.15)), frame.y, way, radius * randf_range(0.65, 1.15), life * randf_range(0.75, 1.1), color)


func _on_landed(impact_speed: float) -> void:
	if impact_speed < HARD_LANDING or not _near_camera() or _kart.in_water():
		return
	var frame := global_basis.orthonormalized()
	var ground := _kart.probe.wheels[2]
	var color := ground.dust.lightened(0.3) if ground and ground.is_loose() else LANDING
	var force := clampf(impact_speed / 14.0, 0.45, 1.0)
	for i: int in 16:
		var way := frame * Vector3(cos(TAU * i / 16.0), 0.08, sin(TAU * i / 16.0))
		_puffs.puff(global_position + way * 0.7 + frame.y * 0.12, frame.y, way * 1.9 * force + _kart.velocity * 0.22, 0.55 * force * randf_range(0.8, 1.2), 0.55, color)


## Gerbe quand le kart traverse la surface, bulles et sillage une fois entièrement immergé.
func _update_water(near: bool, delta: float) -> void:
	var wet := _kart.in_water()
	var immersed := wet and near and WaterZone.contains(get_world_3d(), _kart.global_position + _kart.up() * HEAD)
	var moving := absf(_kart.forward_speed) > LOOSE_SPEED
	_bubbles.emitting = immersed
	if immersed and not _was_immersed and moving:
		_plunge.restart()
	_was_immersed = immersed
	_wake.update(_kart.get_global_transform_interpolated().translated_local(Vector3(0, 0.35, 1.2)), immersed and moving, delta)
	_spray.emitting = near and moving and (wet and not immersed or wet != _was_in_water)
	_was_in_water = wet


func _is_loose(wheel: int) -> bool:
	var ground := _kart.probe.wheels[wheel]
	return ground != null and ground.is_loose()


func _physics_process(delta: float) -> void:
	_spin = maxf(_spin - delta, 0.0)
	if not _kart.grounded or _kart.in_water():
		_contacts.clear()
		return
	var frame := _kart.global_transform * Transform3D(Basis(Vector3.UP, -_kart.drift.slip_angle), Vector3.ZERO)
	for i: int in _wheels.size():
		var ground := _kart.probe.wheels[i + 2]
		var strength := maxf(skid(), RUT if _is_loose(i + 2) else 0.0)
		if strength <= 0.0:
			_contacts.erase(i)
			continue
		var point := frame * (_wheels[i] * _size)
		if i not in _contacts:
			_contacts[i] = point
		elif point.distance_to(_contacts[i]) >= MARK_STEP:
			if _marks == null:
				_marks = SkidMarks.shared_by(_kart.get_parent())
			_marks.add(_contacts[i], point, _kart.up(), _tyre_width, Color(_mark_color(ground), strength))
			_contacts[i] = point


## Force avec laquelle les pneus arrière glissent, de 0 à 1.
func skid() -> float:
	if _spin > 0.0 or _kart.drift.is_drifting():
		return 0.42
	if _kart.forward_speed > SKID_SPEED and _kart.command.brake > 0.3:
		return _kart.command.brake * 0.55
	return 0.0


## Terre retournée, glace rayée ou gomme laissée sur le bitume.
func _mark_color(ground: TrackSurface) -> Color:
	if ground == null:
		return RUBBER
	if ground.is_loose():
		return ground.dust.darkened(0.6)
	return SCRATCH if ground.grip_factor < 0.5 else RUBBER


func _near_camera() -> bool:
	var distance := RacingCameraRig.nearest_squared(self)
	return distance >= 0.0 and distance < SMOKE_RANGE * SMOKE_RANGE


func _on_boost_started(spec: BoostSpec) -> void:
	_feed_jets()
	if _near_camera():
		var frame := global_basis.orthonormalized()
		for i: int in 10:
			var way := frame * Vector3(randf_range(-0.9, 0.9), randf_range(0.0, 0.7), randf_range(0.5, 1.6))
			_puffs.puff(global_transform * Vector3(0, 0.35, 1.1), frame.y, way + _kart.velocity * 0.2, randf_range(0.3, 0.55), 0.5, spec.color.lerp(Color.WHITE, 0.65))


func _feed_jets() -> void:
	for jet: ExhaustJet in _jets:
		jet.feed(_kart.boost.current)


func _on_teleported() -> void:
	_spin = 0.0
	_contacts.clear()
	_wake.clear()
	_sparks.clear()
	_puffs.clear()
	for jet: ExhaustJet in _jets:
		jet.snuff()


func _build_water() -> void:
	_bubbles = Puffs.emitter(Puffs.bubble_material(), 64, 1.3, 0.2, 1.3, Puffs.gradient(
			[0.0, 0.7, 1.0], [Color(0.9, 1, 1, 0.9), Color(0.9, 1, 1, 0.7), Color(0.9, 1, 1, 0)]))
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bubbles.emission_box_extents = Vector3(0.6, 0.25, 0.3)
	_bubbles.position = Vector3(0, 0.6, 1.0)
	_bubbles.direction = Vector3.UP
	_bubbles.spread = 50.0
	_bubbles.initial_velocity_min = 0.4
	_bubbles.initial_velocity_max = 1.4
	_bubbles.scale_amount_min = 0.25
	_bubbles.scale_amount_max = 1.4
	_bubbles.gravity = Vector3.UP * 1.6
	add_child(_bubbles)
	_plunge = Puffs.emitter(Puffs.bubble_material(), 44, 1.4, 0.24, 1.2, Puffs.gradient(
			[0.0, 0.6, 1.0], [Color(0.95, 1, 1, 0.95), Color(0.9, 1, 1, 0.7), Color(0.9, 1, 1, 0)]))
	_plunge.one_shot = true
	_plunge.explosiveness = 0.75
	_plunge.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_plunge.emission_box_extents = Vector3(1.0, 0.6, 1.3)
	_plunge.position = Vector3(0, 0.8, 0)
	_plunge.direction = Vector3.UP
	_plunge.spread = 80.0
	_plunge.initial_velocity_min = 0.6
	_plunge.initial_velocity_max = 3.2
	_plunge.damping_min = 1.0
	_plunge.damping_max = 2.0
	_plunge.scale_amount_min = 0.2
	_plunge.scale_amount_max = 1.15
	_plunge.gravity = Vector3.UP * 2.2
	add_child(_plunge)
	_wake = WaterTrail.new()
	add_child(_wake)
	_spray = Puffs.emitter(Puffs.smoke_material(), 60, 0.7, 0.4, 2.2, Puffs.gradient(
			[0.0, 0.5, 1.0], [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]))
	_spray.color = Color(0.92, 1.0, 1.0)
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(0.9, 0.1, 0.9)
	_spray.position.y = 0.5
	_spray.direction = Vector3.UP
	_spray.spread = 48.0
	_spray.initial_velocity_min = 3.0
	_spray.initial_velocity_max = 7.0
	_spray.gravity = Vector3.DOWN * 14.0
	add_child(_spray)


## Antigravité : des étincelles montent en couronne autour des roues repliées, puis filent vers l'arrière.
func _build_hover(radii: Array[float]) -> void:
	_hover = Puffs.emitter(Puffs.glow_material(), 44, 0.5, 0.13, 0.1, Puffs.gradient(
			[0.0, 0.5, 1.0], [Color(1.8, 1.8, 1.8), Color(1.2, 1.2, 1.2, 0.9), Color(1, 1, 1, 0)]))
	_hover.color_initial_ramp = Puffs.gradient([0.0, 0.55, 1.0], [KartVisuals.HOVER, Color(0.75, 0.95, 1.0), Color(0.62, 0.35, 1.0)])
	_hover.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var crown: PackedVector3Array = []
	for i: int in _all_wheels.size():
		for k: int in 10:
			var angle := TAU * k / 10.0
			crown.append(_all_wheels[i] + Vector3(cos(angle), 0.0, sin(angle)) * radii[i] * 1.1)
	_hover.emission_points = crown
	_hover.position.y = 0.06
	_hover.direction = Vector3(0, 0.7, 1)
	_hover.spread = 18.0
	_hover.initial_velocity_min = 1.0
	_hover.initial_velocity_max = 3.6
	_hover.local_coords = true
	add_child(_hover)
