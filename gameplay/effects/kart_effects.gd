class_name KartEffects
extends Node3D
## Effets d'un kart : fumée et poussière, traces de pneus, étincelles, flammes, bulles.
## Lit le KartController sans le modifier. Enfant de KartVisuals, donc orienté avec la glisse.

## Au-delà de cette distance de la caméra, ni fumée ni poussière.
const SMOKE_RANGE := 80.0
const MARK_STEP := 0.7
## En dessous, freiner n'arrache pas de gomme (m/s).
const SKID_SPEED := 6.0
const SMOKE := Color(0.95, 0.95, 0.98)
const RUBBER := Color(0.03, 0.03, 0.035)
const SCRATCH := Color(0.85, 0.95, 1.0)

var _kart: KartController
var _wheels: Array[Vector3] = []
var _tyre_width: float
var _sparks: Array[CPUParticles3D] = []
var _flames: Array[CPUParticles3D] = []
var _smoke: CPUParticles3D
var _boost_puff: CPUParticles3D
var _bubbles: CPUParticles3D
var _marks: SkidMarks
## Dernier point tracé par chaque roue arrière ; vide quand elles ne marquent pas.
var _contacts: Array[Vector3] = []
var _spin: float = 0.0


func _init(kart: KartController, body: KartBody, chassis: Node3D) -> void:
	_kart = kart
	_tyre_width = body.rear[3]
	_wheels = [Vector3(-body.rear[0], 0, body.rear[1]), Vector3(body.rear[0], 0, body.rear[1])]
	for wheel: Vector3 in _wheels:
		var side := signf(wheel.x)
		_sparks.append(_jet(self, wheel + Vector3(0, 0.1, 0.2), Vector3(side * 0.5, 0.75, 1), 0.34, 26, 5.0, 0.32))
	for exhaust: Vector3 in body.exhausts:
		_flames.append(_jet(chassis, exhaust + Vector3(0, 0, 0.15), Vector3(0, 0.05, 1), 0.62, 34, 8.0, 0.2))
	_smoke = Puffs.emitter(Puffs.smoke_material(), 44, 0.8, 0.5, 2.6, Puffs.gradient(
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
	_bubbles = _jet(self, Vector3(0, 0.7, 0.9), Vector3(0, 1, 0.6), 0.22, 24, 2.5, 0.8)
	_bubbles.color = Color(0.8, 0.95, 1.0)
	_bubbles.spread = 40.0


func _ready() -> void:
	if not _kart.is_node_ready():
		await _kart.ready
	_kart.drift.charge_level_changed.connect(_on_level_changed)
	_kart.boost.boost_started.connect(_on_boost_started)
	_kart.boost.boost_ended.connect(_set_flames.bind(false))
	_kart.spun_out.connect(func() -> void: _spin = _kart.stats.hit_spin_time)
	_kart.teleported.connect(_on_teleported)
	_on_level_changed(0)


func _process(_delta: float) -> void:
	for spark: CPUParticles3D in _sparks:
		spark.emitting = _kart.drift.is_drifting() and _kart.grounded
	_bubbles.emitting = _kart.in_water()
	var ground := _kart.surface()
	var dusty := ground != null and ground.is_loose() and absf(_kart.forward_speed) > SKID_SPEED
	_smoke.emitting = _kart.grounded and not _kart.in_water() and (dusty or skid() > 0.0) and _near_camera()
	_smoke.color = ground.dust.lightened(0.35) if dusty else SMOKE


func _physics_process(delta: float) -> void:
	_spin = maxf(_spin - delta, 0.0)
	var strength := skid()
	if strength <= 0.0 or not _kart.grounded or _kart.in_water():
		_contacts.clear()
		return
	var frame := _kart.global_transform * Transform3D(Basis(Vector3.UP, -_kart.drift.slip_angle), Vector3.ZERO)
	var points: Array[Vector3] = []
	for wheel: Vector3 in _wheels:
		points.append(frame * wheel)
	if _contacts.is_empty():
		_contacts = points
		return
	if points[0].distance_to(_contacts[0]) < MARK_STEP:
		return
	if _marks == null:
		_marks = SkidMarks.shared_by(_kart.get_parent())
	for i: int in points.size():
		_marks.add(_contacts[i], points[i], _kart.up(), _tyre_width, Color(_mark_color(), strength))
	_contacts = points


## Force avec laquelle les pneus arrière glissent, de 0 à 1.
func skid() -> float:
	if _spin > 0.0 or _kart.drift.is_drifting():
		return 0.42
	if _kart.forward_speed > SKID_SPEED and _kart.command.brake > 0.3:
		return _kart.command.brake * 0.55
	return 0.0


## Terre retournée, glace rayée ou gomme laissée sur le bitume.
func _mark_color() -> Color:
	var ground := _kart.surface()
	if ground == null:
		return RUBBER
	if ground.is_loose():
		return ground.dust.darkened(0.6)
	return SCRATCH if ground.grip_factor < 0.5 else RUBBER


func _near_camera() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(global_position) < SMOKE_RANGE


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
	for particles: CPUParticles3D in _sparks + _flames:
		particles.restart()
		particles.emitting = false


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
