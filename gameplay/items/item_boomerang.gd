class_name ItemBoomerang
extends Node3D
## Boomerang : file au ras de la route, renverse tous ceux qu'il croise, à l'aller comme au retour, puis revient dans la main de son lanceur.

const OUT_TIME := 0.9
const LIFETIME := 5.0
## Vitesses ajoutées à celle du lanceur (m/s), pour l'aller et le retour.
const THROW_SPEED := 27.0
const RETURN_SPEED := 30.0
const HIT_RADIUS := 1.9
const CATCH_RADIUS := 2.2
const HOVER := 0.75
const SPIN := 17.0

var _owner: KartController
## Lancers qui resteront une fois rattrapé.
var _left: int
var _velocity: Vector3
var _up: Vector3
var _age: float = 0.0
var _returning: bool = false
var _visual: Node3D


static func throw(kart: KartController, left: int, backwards: bool) -> void:
	var boomerang := ItemBoomerang.new()
	boomerang._owner = kart
	boomerang._left = left
	boomerang._up = kart.up()
	var way := -kart.forward() if backwards else kart.forward()
	boomerang._velocity = way * (THROW_SPEED + (0.0 if backwards else maxf(kart.forward_speed, 10.0)))
	boomerang.position = kart.global_position + way * 2.0 + kart.up() * HOVER
	kart.items.flying += 1
	kart.get_parent().add_child(boomerang)
	SunShade.dress_late(boomerang)


func _ready() -> void:
	add_to_group("items")
	_visual = ItemModels.instance(&"boomerang")
	_visual.scale = Vector3.ONE * 1.75
	add_child(_visual)
	var trail := Puffs.emitter(Puffs.glow_material(), 16, 0.3, 0.34, 0.1, Puffs.gradient(
			[0.0, 1.0], [Color(1.0, 0.75, 0.3, 0.7), Color(1.0, 0.45, 0.1, 0)]))
	add_child(trail)
	trail.emitting = true
	var hum := AudioStreamPlayer3D.new()
	hum.stream = SoundBank.loop(&"hum")
	hum.bus = &"Effects"
	hum.pitch_scale = 1.15
	hum.volume_db = -6.0
	hum.unit_size = 5.0
	hum.max_distance = KartAudio.HEARING
	hum.autoplay = true
	add_child(hum)
	reset_physics_interpolation()


## Rattrapé, perdu ou soufflé par une Onde : l'emplacement gardé pour lui se libère.
func _exit_tree() -> void:
	if is_instance_valid(_owner):
		_owner.items.flying = maxi(_owner.items.flying - 1, 0)


func _process(delta: float) -> void:
	_visual.rotation = Vector3(0.0, _visual.rotation.y + SPIN * delta, 0.22 * sin(_age * 9.0))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME or not is_instance_valid(_owner):
		queue_free()
		return
	if _returning:
		_come_back(delta)
	else:
		_fly_out(delta)
		_returning = _returning or _age > OUT_TIME
	basis = KartMath.align_up(basis, _up).orthonormalized()
	_check_hits()


func _fly_out(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var motion := _velocity * delta
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + motion * 1.5, KartController.LAYER_WALLS)):
		_returning = true
		return
	global_position += motion
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position + _up, global_position - _up * 1.6, KartController.LAYER_TRACK))
	if ground:
		_up = ground.normal
		global_position = ground.position + _up * HOVER
		_velocity = KartMath.redirect_on_plane(_velocity, _up)


## Il rentre en arc de cercle, sans se soucier du décor.
func _come_back(delta: float) -> void:
	var goal := _owner.global_position + _owner.up() * HOVER
	var gap := global_position.distance_to(goal)
	if gap < CATCH_RADIUS:
		_owner.items.catch_boomerang(_left)
		queue_free()
		return
	_up = _owner.up()
	goal += _owner.global_basis.x * minf(maxf(gap - 4.0, 0.0) * 0.3, 4.0)
	global_position = global_position.move_toward(goal, (_owner.velocity.length() + RETURN_SPEED) * delta)


func _check_hits() -> void:
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart != _owner and kart.is_vulnerable() and kart.global_position.distance_to(global_position) < HIT_RADIUS:
			if kart.take_hit(_owner):
				Explosion.burst(get_parent(), Explosion.Style.BOOMERANG, global_position, _up)
	for node: Node in get_tree().get_nodes_in_group("traps"):
		if (node as Node3D).global_position.distance_to(global_position) < HIT_RADIUS:
			if node is ItemBomb:
				(node as ItemBomb).explode()
			else:
				Explosion.shatter(node as Node3D, _up)
				node.queue_free()
