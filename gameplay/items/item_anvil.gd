class_name ItemAnvil
extends Node3D
## Enclume : son ombre grandit sur le premier, elle vise, puis tombe. Elle vise là où il sera s'il ne change rien : un turbo ou un coup de frein l'esquive.

const HOVER_TIME := 1.7
## Durée de la chute, place déjà choisie.
const FALL_TIME := 0.42
const REST_TIME := 0.7
const HEIGHT := 6.0
const RADIUS := 3.0
const SIZE := 2.1

var _owner: KartController
var _target: KartController
var _age: float = 0.0
var _aim: Transform3D
var _fallen: bool = false
var _visual: Node3D
var _shadow: MeshInstance3D


static func drop(kart: KartController, target: KartController) -> void:
	var anvil := ItemAnvil.new()
	anvil._owner = kart
	anvil._target = target
	anvil._aim = target.global_transform.orthonormalized()
	anvil.transform = anvil._aim
	kart.get_parent().add_child(anvil)
	SunShade.dress_late(anvil)


func _ready() -> void:
	add_to_group("items")
	_visual = ItemModels.instance(&"anvil")
	_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_visual)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * RADIUS * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_texture = Puffs.radial([0.0, 0.72, 0.8, 0.95, 1.0], [Color(0, 0, 0, 0.75), Color(0, 0, 0, 0.6), Color(1.0, 0.25, 0.1, 0.95), Color(1.0, 0.3, 0.1, 0.9), Color(1, 0.3, 0.1, 0)])
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow = MeshInstance3D.new()
	_shadow.mesh = plane
	_shadow.material_override = material
	_shadow.position.y = 0.12
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_shadow)
	reset_physics_interpolation()


func _process(_delta: float) -> void:
	var drop := clampf((_age - HOVER_TIME) / FALL_TIME, 0.0, 1.0)
	var rest := maxf(_age - HOVER_TIME - FALL_TIME, 0.0)
	var shown := smoothstep(0.0, 0.25, _age) * smoothstep(REST_TIME, REST_TIME - 0.2, rest)
	var wobble := (1.0 - drop) * 0.16 * sin(_age * 11.0)
	var squash := 0.25 * exp(-rest * 9.0) * cos(rest * 30.0) if _fallen else 0.0
	_visual.position.y = HEIGHT * (1.0 - drop * drop)
	_visual.rotation = Vector3(0, 0.6, wobble)
	_visual.scale = Vector3(1.0 + squash, 1.0 - squash, 1.0 + squash) * SIZE * maxf(shown, 0.01)
	_shadow.scale = Vector3.ONE * lerpf(0.35, 1.0, clampf(_age / HOVER_TIME, 0.0, 1.0)) * maxf(shown, 0.01)
	_shadow.visible = not _fallen


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > HOVER_TIME + FALL_TIME + REST_TIME or not is_instance_valid(_target):
		queue_free()
		return
	if _age < HOVER_TIME: # Elle suit sa cible, en avance du temps de chute.
		_aim = _target.global_transform.orthonormalized()
		_aim.origin += _target.velocity * FALL_TIME
		var from := _aim.origin + _aim.basis.y * 1.5
		var road := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - _aim.basis.y * 8.0, KartController.LAYER_TRACK))
		if road:
			_aim = Transform3D(KartMath.align_up(_aim.basis, road.normal).orthonormalized(), road.position)
		global_transform = _aim if _age < 0.1 else global_transform.interpolate_with(_aim, 1.0 - exp(-14.0 * delta))
		_target.audio.warn(lerpf(60.0, 5.0, _age / HOVER_TIME))
	elif _age < HOVER_TIME + FALL_TIME:
		global_transform = global_transform.interpolate_with(_aim, 1.0 - exp(-20.0 * delta))
	elif not _fallen:
		_land()


func _land() -> void:
	_fallen = true
	Explosion.burst(get_parent(), Explosion.Style.ANVIL, global_position, global_basis.y)
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart.items.ghost <= 0.0 and kart.global_position.distance_to(global_position) < RADIUS and kart.take_hit(_owner):
			kart.items.flat = ItemController.FLAT_TIME
