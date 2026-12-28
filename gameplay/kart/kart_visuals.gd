class_name KartVisuals
extends Node3D
## Kart procédural. Purement cosmétique : lit le KartController, ne le modifie pas. Particules et traces : KartEffects.
## Un modèle GLB remplacera les meshes en réutilisant les mêmes points d'ancrage.

const LEVEL_COLORS: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.2, 0.55, 1.0), Color(1.0, 0.5, 0.05), Color(0.75, 0.2, 1.0)]

## Mesurés sur vidéo : culbute de 32 images, aile presque verticale en virage soutenu.
const TUMBLE_TIME := 0.55
const GLIDE_BANK := deg_to_rad(65.0)

## Indice dans KartCatalog. À régler avant l'ajout à la scène.
@export var model: int = 0
@export var body_color: Color = Color(0.9, 0.16, 0.14)
@export var suit_color: Color = Color(0.13, 0.42, 0.75)
@export_range(0.0, 30.0, 0.5, "suffix:°") var lean_angle: float = 7.0
@export_range(0.0, 0.3, 0.01, "suffix:m") var suspension_travel: float = 0.12

## Aspect fantôme : matière transparente, sans ombre. À régler avant l'ajout à la scène.
var translucent: bool = false

var _kart: KartController
var _paint := PartMesh.material(true)
var _chassis: Node3D
var _wheels: Array[Node3D] = []
var _wheel_radii: Array[float] = []
## Distance roulée : chaque roue tourne selon son rayon.
var _rolled: float = 0.0
var _suspension: float = 0.0
var _suspension_speed: float = 0.0
var _lean: float = 0.0
var _wheel_fold: float = 0.0
var _trick: float = 0.0
var _wing: Node3D
var _wing_open: float = 0.0
var _glide_pitch: float = 0.0
var _glide_bank: float = 0.0
var _shield: MeshInstance3D
var _contact: MeshInstance3D
var _spin_out: float = 0.0
var _wave: MeshInstance3D
var _wave_time: float = 0.0
## Groupe mobile -> mesh en construction.
var _parts: Dictionary[Node3D, PartMesh] = {}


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
	_kart.spun_out.connect(func() -> void: _spin_out = 1.0)
	_kart.items.shield_changed.connect(func(active: bool) -> void: _shield.visible = active)
	_kart.items.used.connect(func(kind: ItemCatalog.Kind) -> void:
		if kind == ItemCatalog.Kind.WAVE:
			_wave_time = 1.0)
	_kart.teleported.connect(_on_teleported)


func _process(delta: float) -> void:
	var drift := _kart.drift
	_spin_out = move_toward(_spin_out, 0.0, delta / _kart.stats.hit_spin_time)
	_place(-drift.slip_angle)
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

	var gliding := _kart.glide.is_open()
	_wing_open = KartMath.damp(_wing_open, 1.0 if gliding else 0.0, 12.0, delta)
	_wing.visible = _wing_open > 0.02
	_wing.scale = Vector3(maxf(_wing_open, 0.01), 1.0, lerpf(0.4, 1.0, _wing_open))
	_glide_pitch = KartMath.damp(_glide_pitch, _kart.command.pitch if gliding else 0.0, 6.0, delta)
	_chassis.rotation.x += deg_to_rad(14.0) * _glide_pitch
	_glide_bank = KartMath.damp(_glide_bank, _kart.command.steer if gliding else 0.0, 2.5, delta)
	_chassis.rotation.z -= _glide_bank * GLIDE_BANK
	_contact.visible = _kart.grounded and not translucent

	_wheel_fold = KartMath.damp(_wheel_fold, 1.0 if _kart.gravity.antigravity else 0.0, 9.0, delta)
	_rolled += _kart.forward_speed * delta
	var steer := -_kart.command.steer * 0.45
	for i: int in _wheels.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var steering := Basis(Vector3.UP, steer if i < 2 else 0.0)
		var fold := Basis(Vector3.BACK, side * _wheel_fold * PI / 2.0)
		_wheels[i].basis = steering * fold * Basis(Vector3.RIGHT, -fmod(_rolled / _wheel_radii[i], TAU))


## Angle de glisse et, touché par un objet, une culbute : le kart retombe puis reste immobile.
func _place(yaw: float) -> void:
	var t := clampf((1.0 - _spin_out) * _kart.stats.hit_spin_time / TUMBLE_TIME, 0.0, 1.0)
	var flipping := _spin_out > 0.0 and t < 1.0
	var center := Vector3(0, 0.6, 0)
	var turn := Basis(Vector3.RIGHT, smoothstep(0.0, 1.0, t) * TAU if flipping else 0.0)
	basis = Basis(Vector3.UP, yaw) * turn
	position = center - basis * center + Vector3.UP * (sin(t * PI) * 1.3 if flipping else 0.0)


func set_opacity(alpha: float) -> void:
	_paint.albedo_color.a = alpha


func _on_teleported() -> void:
	_suspension = 0.0
	_suspension_speed = 0.0
	_lean = 0.0
	_trick = 0.0


func _build() -> void:
	_chassis = Node3D.new()
	add_child(_chassis)
	_parts[_chassis] = PartMesh.new()
	var body := KartBody.build(model, _parts[_chassis], body_color, suit_color)
	for axle: Array[float] in [body.front, body.rear]:
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * axle[0], axle[2], axle[1])
			add_child(pivot)
			_wheels.append(pivot)
			_wheel_radii.append(axle[2])
			_parts[pivot] = PartMesh.new()
			KartBody.build_wheel(model, _parts[pivot], axle[2], axle[3], body_color)

	_wing = Node3D.new()
	_wing.position = Vector3(0, 1.75, 0.3)
	_chassis.add_child(_wing)
	_parts[_wing] = PartMesh.new()
	KartBody.build_glider(_parts[_wing], body_color)
	_contact = _contact_shadow()
	_shield = _translucent_sphere(1.5, ItemCatalog.COLORS[ItemCatalog.Kind.BUBBLE], 0.3)
	_wave = _translucent_sphere(1.0, ItemCatalog.COLORS[ItemCatalog.Kind.WAVE], 0.35)
	if not translucent:
		add_child(KartEffects.new(_kart, body, _chassis))


## Ombre douce sous le châssis, là où la lumière du ciel n'entre pas : le kart est posé, il ne flotte pas.
func _contact_shadow() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.3, 3.0)
	var instance := TrackProps.visual(plane, Color.WHITE)
	var material := instance.material_override as StandardMaterial3D
	material.albedo_texture = Puffs.radial([0.0, 0.45, 1.0], [Color(0.02, 0.02, 0.05, 0.8), Color(0.02, 0.02, 0.05, 0.6), Color(0.02, 0.02, 0.05, 0.0)])
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position.y = 0.03
	add_child(instance)
	return instance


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


## Un seul appel de rendu par groupe mobile : indispensable avec douze karts.
func _commit_parts() -> void:
	if translucent:
		_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_paint.emission_texture = null # Lueur unie : les parties sombres resteraient invisibles sur le bitume.
		_paint.emission = Color(0.2, 0.45, 0.75)
	for parent: Node3D in _parts:
		var instance := MeshInstance3D.new()
		instance.mesh = _parts[parent].commit()
		instance.material_override = _paint
		if translucent:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
	_parts.clear()
