class_name ItemMimic
extends Node3D
## Caisse piégée : de loin, une boîte à objet qui tourne ; de près, une gueule qui s'ouvre. Elle renverse sa victime et lui croque un objet.

const LIFETIME := 45.0
const RADIUS := 1.6
const ARM_TIME := 0.6
## Distances (m) où elle se réveille et où sa gueule est grande ouverte.
const WAKE := Vector2(15.0, 6.0)
const GAPE := 1.0
const SIZE := 1.15
## Hauteur de la charnière, en haut de la mâchoire.
const HINGE := Vector3(0, 0.46, -0.5)

var _owner: KartController
var _age: float = 0.0
var _awake: float = 0.0
var _prey: KartController
var _body: Node3D
var _lid: Node3D


static func drop(kart: KartController) -> void:
	var mimic := ItemMimic.new()
	mimic._owner = kart
	mimic.transform = ItemTrap.place_behind(kart, 3.0)
	kart.get_parent().add_child(mimic)
	SunShade.dress_late(mimic)


func _ready() -> void:
	add_to_group("items")
	add_to_group("traps")
	_body = Node3D.new()
	_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body.scale = Vector3.ONE * SIZE
	add_child(_body)
	_body.add_child(ItemModels.instance(&"mimic_jaw"))
	_lid = Node3D.new()
	_lid.position = HINGE
	_body.add_child(_lid)
	var top := ItemModels.instance(&"mimic_lid")
	top.position = Vector3(0, 0, -HINGE.z)
	_lid.add_child(top)
	reset_physics_interpolation()


func _process(delta: float) -> void:
	var asleep := 1.0 - _awake
	if _awake > 0.05 and is_instance_valid(_prey): # Elle se tourne vers sa proie.
		var way := global_basis.inverse() * (_prey.global_position - global_position)
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(way.x, way.z), 1.0 - exp(-10.0 * delta))
	else:
		_body.rotation.y += 1.8 * delta
	_body.position.y = asleep * (0.4 + 0.12 * sin(_age * 2.4)) + _awake * 0.12 * absf(sin(_age * 9.0))
	_lid.rotation.x = -GAPE * _awake * (0.8 + 0.2 * sin(_age * 13.0))
	_body.scale = Vector3.ONE * SIZE * minf(_age * 5.0 + 0.1, 1.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		queue_free()
		return
	if _age < ARM_TIME:
		return
	_prey = null
	var gap := INF
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		var distance := kart.global_position.distance_to(global_position)
		# Un kart qui l'a dépassée ne la réveille plus.
		if kart.items.ghost > 0.0 or distance >= gap or (distance > 4.0 and kart.velocity.dot(global_position - kart.global_position) <= 0.0):
			continue
		gap = distance
		_prey = kart
	_awake = move_toward(_awake, smoothstep(WAKE.x, WAKE.y, gap) if _prey else 0.0, delta * 6.0)
	if _prey and gap < RADIUS:
		_bite(_prey)


func _bite(kart: KartController) -> void:
	if kart.take_hit(_owner):
		kart.items.lose_item()
	Explosion.burst(get_parent(), Explosion.Style.MIMIC, global_position + global_basis.y * 0.6, global_basis.y)
	queue_free()
