class_name KartEffects
extends Node3D
## Effets d'un kart : fumée, poussière, herbe et sable projetés, traces de pneus, étincelles, flammes,
## gerbes et sillage dans l'eau, filets d'air de l'aspiration.
## Lit le KartController sans le modifier. Enfant de KartVisuals, donc orienté avec la glisse.

## Au-delà de cette distance de la caméra, ni fumée ni poussière.
const SMOKE_RANGE := 80.0
const MARK_STEP := 0.7
## En dessous, freiner n'arrache pas de gomme (m/s).
const SKID_SPEED := 6.0
## Ornière laissée en roulant sur un sol meuble.
const RUT := 0.3
const SMOKE := Color(0.95, 0.95, 0.98)
const RUBBER := Color(0.03, 0.03, 0.035)
const SCRATCH := Color(0.85, 0.95, 1.0)
## Vitesse à partir de laquelle un sol meuble vole sous les roues (m/s).
const LOOSE_SPEED := 3.0
## Le kart est entièrement immergé quand ce point l'est (m au-dessus du sol).
const HEAD := 1.5

var _kart: KartController
var _wheels: Array[Vector3] = []
var _tyre_width: float
var _sparks: Array[CPUParticles3D] = []
var _flames: Array[CPUParticles3D] = []
var _smoke: CPUParticles3D
var _boost_puff: CPUParticles3D
var _bubbles: CPUParticles3D
## Nuage d'air entraîné par le kart qui plonge.
var _plunge: CPUParticles3D
var _was_immersed: bool = false
var _wake: WaterTrail
var _spray: CPUParticles3D
var _debris: CPUParticles3D
var _wind: CPUParticles3D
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


func _init(kart: KartController, body: KartBody, chassis: Node3D) -> void:
	_kart = kart
	_tyre_width = body.rear[3]
	_wheels = [Vector3(-body.rear[0], 0, body.rear[1]), Vector3(body.rear[0], 0, body.rear[1])]
	_all_wheels = [Vector3(-body.front[0], 0, body.front[1]), Vector3(body.front[0], 0, body.front[1]), _wheels[0], _wheels[1]]
	for wheel: Vector3 in _wheels:
		var side := signf(wheel.x)
		_sparks.append(_jet(self, wheel + Vector3(0, 0.1, 0.2), Vector3(side * 0.5, 0.75, 1), 0.34, 26, 5.0, 0.32))
	for exhaust: Vector3 in body.exhausts:
		_flames.append(_jet(chassis, exhaust + Vector3(0, 0, 0.15), Vector3(0, 0.05, 1), 0.62, 34, 8.0, 0.2))
	_smoke = Puffs.emitter(Puffs.smoke_material(), 56, 0.8, 0.55, 2.8, Puffs.gradient(
			[0.0, 0.12, 0.5, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)]))
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	_smoke.emission_points = PackedVector3Array(_wheels)
	_smoke.position.y = 0.15
	_smoke.direction = Vector3(0, 0.8, 1)
	_smoke.spread = 35.0
	_smoke.initial_velocity_min = 0.8
	_smoke.initial_velocity_max = 2.4
	add_child(_smoke)
	_boost_puff = Puffs.emitter(Puffs.smoke_material(), 12, 0.6, 0.6, 2.6, Puffs.gradient(
			[0.0, 0.3, 1.0], [Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)]))
	_boost_puff.one_shot = true
	_boost_puff.explosiveness = 0.9
	_boost_puff.position = Vector3(0, 0.35, 1.1)
	_boost_puff.direction = Vector3(0, 0.3, 1)
	_boost_puff.spread = 70.0
	_boost_puff.initial_velocity_min = 2.0
	_boost_puff.initial_velocity_max = 5.0
	add_child(_boost_puff)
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
	_build_wind()
	_build_hover()


func _ready() -> void:
	if not _kart.is_node_ready():
		await _kart.ready
	_kart.drift.charge_level_changed.connect(_on_level_changed)
	_kart.boost.boost_started.connect(_on_boost_started)
	_kart.boost.boost_ended.connect(_set_flames.bind(false))
	_kart.spun_out.connect(func() -> void: _spin = _kart.stats.hit_spin_time)
	_kart.teleported.connect(_on_teleported)
	_on_level_changed(0)


func _process(delta: float) -> void:
	for spark: CPUParticles3D in _sparks:
		spark.emitting = _kart.drift.is_drifting() and _kart.grounded
	var near := _near_camera()
	_update_ground(near)
	_update_water(near, delta)
	var boosted := _kart.boost.is_active() and _kart.boost.current.kind == BoostSpec.Kind.SLIPSTREAM
	_wind.emitting = near and (boosted or _kart.draft > 0.15)
	_wind.color.a = 1.0 if boosted else _kart.draft * 0.8
	_hover.emitting = near and _kart.gravity.antigravity and _kart.grounded


## Fumée sur sol dur ; poussière et débris sous les seules roues qui touchent un sol meuble.
func _update_ground(near: bool) -> void:
	var active := near and _kart.grounded and not _kart.in_water()
	var points: PackedVector3Array = []
	var ground: TrackSurface = null
	if active and absf(_kart.forward_speed) > LOOSE_SPEED:
		for i: int in _all_wheels.size():
			if _is_loose(i):
				points.append(_all_wheels[i])
				ground = _kart.probe.wheels[i]
	_debris.emitting = ground != null
	_smoke.emitting = ground != null or active and skid() > 0.0
	if ground == null:
		points = PackedVector3Array(_wheels)
	if points != _smoke.emission_points:
		_smoke.emission_points = points
		_debris.emission_points = points
	if ground == null:
		_smoke.color = SMOKE
		return
	var grassy := ground.blades.a > 0.0
	_smoke.color = Color(ground.dust.lightened(0.4), 0.7 if grassy else 1.6)
	_debris.mesh = _blade if grassy else _grain
	_debris.color = ground.blades if grassy else ground.dust.lightened(0.25)
	_debris.gravity = -_kart.up() * 14.0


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
		var point := frame * _wheels[i]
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


func _on_level_changed(level: int) -> void:
	for spark: CPUParticles3D in _sparks:
		spark.color = KartVisuals.LEVEL_COLORS[level]
		spark.scale_amount_max = 1.2 + level * 0.4
		spark.initial_velocity_max = 5.0 + level * 1.5


func _on_boost_started(spec: BoostSpec) -> void:
	for flame: CPUParticles3D in _flames:
		flame.color = spec.color
	_set_flames(true)
	if _near_camera():
		_boost_puff.color = spec.color.lerp(Color.WHITE, 0.6)
		_boost_puff.restart()


func _set_flames(active: bool) -> void:
	for flame: CPUParticles3D in _flames:
		flame.emitting = active


func _on_teleported() -> void:
	_spin = 0.0
	_contacts.clear()
	_wake.clear()
	for particles: CPUParticles3D in _sparks + _flames:
		particles.restart()
		particles.emitting = false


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


## Filets d'air étirés dans le sens de la marche, en couronne autour du kart.
func _build_wind() -> void:
	var streak := BoxMesh.new()
	streak.size = Vector3(0.035, 0.035, 1.7)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	streak.material = material
	_wind = Puffs.emitter(material, 22, 0.32, 1.0, 1.0, Puffs.gradient(
			[0.0, 0.3, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)]))
	_wind.mesh = streak
	_wind.local_coords = true
	_wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_wind.emission_ring_axis = Vector3.BACK
	_wind.emission_ring_radius = 1.7
	_wind.emission_ring_inner_radius = 1.05
	_wind.emission_ring_height = 0.6
	_wind.position = Vector3(0, 0.8, -1.9)
	_wind.direction = Vector3.BACK
	_wind.spread = 2.0
	_wind.initial_velocity_min = 13.0
	_wind.initial_velocity_max = 18.0
	_wind.color = Color(0.9, 0.98, 1.0)
	add_child(_wind)


## Antigravité : des éclats bleus filent sous les quatre roues repliées.
func _build_hover() -> void:
	_hover = _jet(self, Vector3(0, 0.12, 0), Vector3(0, 0.05, 1), 0.2, 36, 7.0, 0.28)
	_hover.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	_hover.emission_points = _all_wheels
	_hover.color = KartVisuals.HOVER


## Jet lumineux attaché au kart, blanc au départ puis teinté par `color`.
func _jet(parent: Node3D, at: Vector3, direction: Vector3, size: float, amount: int, speed: float, life: float) -> CPUParticles3D:
	var particles := Puffs.emitter(Puffs.glow_material(), amount, life, size, 0.15, Puffs.gradient(
			[0.0, 0.7, 1.0], [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]))
	particles.position = at
	particles.direction = direction
	particles.spread = 16.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.local_coords = true
	parent.add_child(particles)
	return particles
