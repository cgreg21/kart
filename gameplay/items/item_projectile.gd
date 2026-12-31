class_name ItemProjectile
extends Node3D
## Palet (droit, rebondit sur les murs) ou Frelon (suit le tracé puis fond sur sa cible).

const SPEED := 46.0
const LIFETIME := 9.0
const MAX_BOUNCES := 5
const HIT_RADIUS := 1.6
const HOVER := 0.5
const FALL := 34.0
## Distance à laquelle le Frelon quitte le tracé pour viser directement.
const LOCK_RANGE := 20.0
## Le lanceur n'est pas touché juste après le tir.
const OWNER_GRACE := 0.5

var _owner: KartController
var _target: KartController
var _track: RibbonBuilder
var _index: int = 0
var _velocity: Vector3
var _up: Vector3
var _age: float = 0.0
var _bounces: int = 0


func setup(shooter: KartController, target: KartController, tracker: RouteTracker, backwards: bool) -> void:
	_owner = shooter
	if target and tracker:
		_target = target
		_track = tracker.builder
		_index = tracker.index
	_up = shooter.up()
	var direction := -shooter.forward() if backwards else shooter.forward()
	_velocity = direction * SPEED
	position = shooter.global_position + direction * 2.2 + _up * HOVER


func is_hornet() -> bool:
	return _target != null


func _ready() -> void:
	add_to_group("items")
	var visual := ItemModels.instance(&"hornet" if _target else &"puck")
	if not _target: # Le Palet tourne sur lui-même.
		visual.create_tween().set_loops().tween_property(visual, "rotation:y", TAU, 0.5).from(0.0)
	add_child(visual)
	add_child(_hum())
	_face_velocity()
	reset_physics_interpolation()


## Bourdonnement qui prévient de l'arrivée, plus aigu pour le Frelon.
func _hum() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = SoundBank.loop(&"hum")
	player.bus = &"Effects"
	player.pitch_scale = 1.5 if _target else 0.8
	player.volume_db = -6.0
	player.unit_size = 5.0
	player.max_distance = KartAudio.HEARING
	player.autoplay = true
	return player


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME or global_position.y < -25.0:
		queue_free()
		return
	if _target:
		_follow_track(delta)
		_target.audio.warn(global_position.distance_to(_target.global_position))
	else:
		_glide_on_ground(delta)
	_face_velocity()
	_check_hits()


func _follow_track(delta: float) -> void:
	var goal := _target.global_position + _target.up() * HOVER
	if global_position.distance_to(goal) > LOCK_RANGE:
		for i: int in 8: # Avance jusqu'au premier point assez éloigné.
			if global_position.distance_to(_track.samples[_index].origin) > 6.0:
				break
			_index = (_index + 1) % _track.samples.size()
		goal = _track.samples[_index] * Vector3(0, HOVER, 0)
		_up = _track.samples[_index].basis.y
	global_position = global_position.move_toward(goal, SPEED * delta)
	if not global_position.is_equal_approx(goal):
		_velocity = global_position.direction_to(goal) * SPEED


func _glide_on_ground(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var motion := _velocity * delta
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position, global_position + motion + _velocity.normalized() * 0.5, KartController.LAYER_WALLS))
	if wall:
		_bounces += 1
		if _bounces > MAX_BOUNCES:
			_explode(0.6)
			return
		_velocity = _velocity.bounce((wall.normal as Vector3).slide(_up).normalized())
		motion = _velocity * delta
	global_position += motion
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position + _up, global_position - _up * 1.2, KartController.LAYER_TRACK))
	if ground:
		_up = ground.normal
		global_position = ground.position + _up * HOVER
		_velocity = KartMath.redirect_on_plane(_velocity, _up)
	else:
		_velocity += Vector3.DOWN * FALL * delta


func _check_hits() -> void:
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if (kart == _owner and _age < OWNER_GRACE) or kart.items.ghost > 0.0:
			continue
		if kart.global_position.distance_to(global_position) < HIT_RADIUS:
			kart.take_hit(_owner)
			_explode()
			return
	for node: Node in get_tree().get_nodes_in_group("traps"):
		if (node as Node3D).global_position.distance_to(global_position) < HIT_RADIUS:
			if node is ItemBomb:
				(node as ItemBomb).explode()
			node.queue_free()
			_explode()
			return


func _explode(size: float = 1.0) -> void:
	Explosion.burst(get_parent(), Explosion.Style.HORNET if is_hornet() else Explosion.Style.PUCK, global_position, _up, size)
	queue_free()


func _face_velocity() -> void:
	var ahead := _velocity.normalized()
	if absf(ahead.dot(_up)) < 0.99:
		basis = Basis.looking_at(ahead, _up)
