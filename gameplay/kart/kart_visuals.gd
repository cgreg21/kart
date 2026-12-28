class_name KartVisuals
extends Node3D
## Kart provisoire en primitives. Purement cosmétique : lit le KartController, ne le modifie pas.
## Un modèle GLB remplacera les meshes en réutilisant les mêmes points d'ancrage.

const LEVEL_COLORS: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.2, 0.55, 1.0), Color(1.0, 0.5, 0.05), Color(0.75, 0.2, 1.0)]
const WHEEL_RADIUS := 0.27

@export var body_color: Color = Color(0.9, 0.16, 0.14)
@export var suit_color: Color = Color(0.13, 0.42, 0.75)
@export_range(0.0, 30.0, 0.5, "suffix:°") var lean_angle: float = 7.0
@export_range(0.0, 0.3, 0.01, "suffix:m") var suspension_travel: float = 0.12

## Aspect fantôme : matière transparente, sans ombre. À régler avant l'ajout à la scène.
var translucent: bool = false

var _kart: KartController
var _paint := StandardMaterial3D.new()
var _chassis: Node3D
var _wheels: Array[Node3D] = []
var _sparks: Array[CPUParticles3D] = []
var _flames: Array[CPUParticles3D] = []
var _spin: float = 0.0
var _suspension: float = 0.0
var _suspension_speed: float = 0.0
var _lean: float = 0.0
var _wheel_fold: float = 0.0
var _trick: float = 0.0
var _wing: Node3D
var _wing_open: float = 0.0
var _glide_pitch: float = 0.0
var _shield: MeshInstance3D
var _spin_out: float = 0.0
var _wave: MeshInstance3D
var _wave_time: float = 0.0
var _bubbles: CPUParticles3D
## Groupe mobile -> mesh en construction.
var _parts: Dictionary[Node3D, SurfaceTool] = {}


func _ready() -> void:
	_kart = get_parent() as KartController
	# Le corps parent est interpolé ; les décalages locaux sont recalculés à chaque image.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build()
	_commit_parts()
	if not _kart.is_node_ready():
		await _kart.ready
	_kart.landed.connect(func(speed: float) -> void: _suspension_speed -= minf(speed, 14.0) * 0.16)
	_kart.trick_performed.connect(func() -> void: _trick = 1.0)
	_kart.drift.charge_level_changed.connect(_on_level_changed)
	_kart.boost.boost_started.connect(_on_boost_started)
	_kart.boost.boost_ended.connect(_set_flames.bind(false))
	_kart.spun_out.connect(func() -> void: _spin_out = 1.0)
	_kart.items.shield_changed.connect(func(active: bool) -> void: _shield.visible = active)
	_kart.items.used.connect(func(kind: ItemCatalog.Kind) -> void:
		if kind == ItemCatalog.Kind.WAVE:
			_wave_time = 1.0)
	_kart.teleported.connect(_on_teleported)


func _process(delta: float) -> void:
	var drift := _kart.drift
	_spin_out = move_toward(_spin_out, 0.0, delta / _kart.stats.hit_spin_time)
	rotation.y = -drift.slip_angle + smoothstep(0.0, 1.0, _spin_out) * TAU * 2.0
	_wave_time = move_toward(_wave_time, 0.0, delta / 0.4)
	_wave.visible = _wave_time > 0.0
	_wave.scale = Vector3.ONE * lerpf(ItemController.WAVE_RADIUS, 0.5, _wave_time)

	# Suspension : ressort amorti intégré par petits pas pour rester stable à bas FPS.
	var steps := maxi(ceili(delta * 120.0), 1)
	for i: int in steps:
		_suspension_speed += (-_suspension * 260.0 - _suspension_speed * 16.0) * delta / steps
		_suspension += _suspension_speed * delta / steps
	_suspension = clampf(_suspension, -suspension_travel, suspension_travel)

	_trick = move_toward(_trick, 0.0, delta / 0.45)
	_lean = KartMath.damp(_lean, _kart.yaw_rate / 1.4, 10.0, delta)
	_chassis.position.y = _suspension
	_chassis.rotation = Vector3(
			clampf(_kart.acceleration * 0.0012, -0.06, 0.06),
			smoothstep(0.0, 1.0, _trick) * TAU,
			_lean * deg_to_rad(lean_angle))

	var gliding := _kart.glide.active
	_wing_open = KartMath.damp(_wing_open, 1.0 if gliding else 0.0, 12.0, delta)
	_wing.visible = _wing_open > 0.02
	_wing.scale = Vector3(maxf(_wing_open, 0.01), 1.0, lerpf(0.4, 1.0, _wing_open))
	_glide_pitch = KartMath.damp(_glide_pitch, _kart.command.pitch if gliding else 0.0, 6.0, delta)
	_chassis.rotation.x += deg_to_rad(14.0) * _glide_pitch
	_chassis.rotation.z -= _kart.command.steer * _wing_open * deg_to_rad(16.0)
	_bubbles.emitting = _kart.in_water()

	_wheel_fold = KartMath.damp(_wheel_fold, 1.0 if _kart.gravity.antigravity else 0.0, 9.0, delta)
	_spin = wrapf(_spin - _kart.forward_speed / WHEEL_RADIUS * delta, 0.0, TAU)
	var steer := -_kart.command.steer * 0.45
	for i: int in _wheels.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var steering := Basis(Vector3.UP, steer if i < 2 else 0.0)
		var fold := Basis(Vector3.BACK, side * _wheel_fold * PI / 2.0)
		_wheels[i].basis = steering * fold * Basis(Vector3.RIGHT, _spin)

	for spark: CPUParticles3D in _sparks:
		spark.emitting = drift.is_drifting() and _kart.grounded


func set_opacity(alpha: float) -> void:
	_paint.albedo_color.a = alpha


func _on_level_changed(level: int) -> void:
	for spark: CPUParticles3D in _sparks:
		(spark.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = LEVEL_COLORS[level]
		spark.scale_amount_max = 1.0 + level * 0.5
		spark.initial_velocity_max = 4.0 + level * 1.5


func _on_boost_started(spec: BoostSpec) -> void:
	for flame: CPUParticles3D in _flames:
		(flame.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = spec.color
	_set_flames(true)


func _set_flames(active: bool) -> void:
	for flame: CPUParticles3D in _flames:
		flame.emitting = active


func _on_teleported() -> void:
	_suspension = 0.0
	_suspension_speed = 0.0
	_lean = 0.0
	_trick = 0.0
	for particles: CPUParticles3D in _sparks + _flames:
		particles.restart()
		particles.emitting = false


func _build() -> void:
	_chassis = Node3D.new()
	add_child(_chassis)
	var paint := body_color
	var dark := Color(0.09, 0.09, 0.11)
	var cream := Color(0.96, 0.92, 0.82)
	_box(_chassis, Vector3(0.78, 0.2, 1.5), Vector3(0, 0.3, 0.05), dark)
	_box(_chassis, Vector3(0.62, 0.24, 0.75), Vector3(0, 0.4, -0.62), paint, deg_to_rad(-9.0))
	_box(_chassis, Vector3(1.02, 0.09, 0.26), Vector3(0, 0.27, -1.02), cream)
	for side: float in [-1.0, 1.0]:
		_box(_chassis, Vector3(0.2, 0.26, 0.72), Vector3(side * 0.5, 0.37, 0.12), paint)
	_box(_chassis, Vector3(0.7, 0.52, 0.16), Vector3(0, 0.62, 0.5), dark, deg_to_rad(14.0))
	_box(_chassis, Vector3(1.0, 0.06, 0.3), Vector3(0, 0.86, 0.86), paint, deg_to_rad(-8.0))
	for side: float in [-1.0, 1.0]:
		_box(_chassis, Vector3(0.05, 0.34, 0.12), Vector3(side * 0.36, 0.68, 0.84), dark)

	# Pilote abstrait.
	var suit := CapsuleMesh.new()
	suit.radius = 0.24
	suit.height = 0.72
	_mesh(_chassis, suit, Vector3(0, 0.74, 0.18), suit_color)
	var helmet := SphereMesh.new()
	helmet.radius = 0.27
	helmet.height = 0.52
	_mesh(_chassis, helmet, Vector3(0, 1.22, 0.14), cream)
	_box(_chassis, Vector3(0.4, 0.15, 0.16), Vector3(0, 1.23, -0.06), dark)

	for z: float in [-0.7, 0.66]:
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * 0.62, WHEEL_RADIUS, z)
			add_child(pivot)
			_wheels.append(pivot)
			var tyre := CylinderMesh.new()
			tyre.top_radius = WHEEL_RADIUS
			tyre.bottom_radius = WHEEL_RADIUS
			tyre.height = 0.26
			tyre.radial_segments = 20
			_mesh(pivot, tyre, Vector3.ZERO, dark, Vector3(0, 0, PI / 2.0))
			_box(pivot, Vector3(0.28, 0.09, 0.36), Vector3.ZERO, cream) # Rend la rotation visible.

	_wing = Node3D.new()
	_wing.position = Vector3(0, 1.75, 0.3)
	_chassis.add_child(_wing)
	for side: float in [-1.0, 1.0]:
		_box(_wing, Vector3(1.5, 0.05, 0.85), Vector3(side * 0.75, 0, 0), paint if side < 0.0 else cream)
		_box(_wing, Vector3(0.05, 0.95, 0.05), Vector3(side * 0.3, -0.5, 0.2), dark)
	_shield = _translucent_sphere(1.5, ItemCatalog.COLORS[ItemCatalog.Kind.BUBBLE], 0.3)
	_wave = _translucent_sphere(1.0, ItemCatalog.COLORS[ItemCatalog.Kind.WAVE], 0.35)
	_bubbles = _particles(self, Vector3(0, 0.7, 0.9), Vector3(0, 1, 0.6), 0.07, 24, 2.5, 0.8)
	(_bubbles.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(0.8, 0.95, 1.0)
	_bubbles.spread = 40.0

	for side: float in [-1.0, 1.0]:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.08
		pipe.bottom_radius = 0.06
		pipe.height = 0.34
		_mesh(_chassis, pipe, Vector3(side * 0.24, 0.46, 0.88), dark, Vector3(PI / 2.0, 0, 0))
		_flames.append(_particles(_chassis, Vector3(side * 0.24, 0.46, 1.08), Vector3(0, 0.05, 1), 0.16, 26, 6.0, 0.16))
		_sparks.append(_particles(self, Vector3(side * 0.62, 0.08, 0.86), Vector3(side * 0.5, 0.75, 1), 0.07, 22, 4.0, 0.3))


func _translucent_sphere(radius: float, color: Color, alpha: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var instance := TrackProps.visual(mesh, Color(color, alpha))
	var material := instance.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position.y = 0.6
	instance.visible = false
	add_child(instance)
	return instance


func _particles(parent: Node3D, at: Vector3, direction: Vector3, size: float, amount: int, speed: float, life: float) -> CPUParticles3D:
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = LEVEL_COLORS[0]
	mesh.material = material
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	var particles := CPUParticles3D.new()
	particles.mesh = mesh
	particles.position = at
	particles.direction = direction
	particles.spread = 18.0
	particles.amount = amount
	particles.lifetime = life
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector3.ZERO
	particles.scale_amount_curve = shrink
	particles.local_coords = true
	particles.emitting = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	return particles


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color, pitch: float = 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(parent, mesh, at, color, Vector3(pitch, 0, 0))


## Ajoute une primitive colorée au mesh unique de `parent`.
func _mesh(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> void:
	if parent not in _parts:
		_parts[parent] = SurfaceTool.new()
	var arrays := mesh.get_mesh_arrays()
	var colors := PackedColorArray()
	colors.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	colors.fill(color)
	arrays[Mesh.ARRAY_COLOR] = colors
	var colored := ArrayMesh.new()
	colored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_parts[parent].append_from(colored, 0, Transform3D(Basis.from_euler(turn), at))


## Un seul appel de rendu par groupe mobile : indispensable avec douze karts.
func _commit_parts() -> void:
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.5
	if translucent:
		_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_paint.emission_enabled = true # Les parties sombres resteraient invisibles sur le bitume.
		_paint.emission = Color(0.2, 0.45, 0.75)
	for parent: Node3D in _parts:
		var instance := MeshInstance3D.new()
		instance.mesh = _parts[parent].commit()
		instance.material_override = _paint
		if translucent:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
	_parts.clear()
