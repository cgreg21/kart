class_name ItemBomb
extends Node3D
## Pétard : lancé en cloche, il rebondit, roule et explose au contact d'un kart ou au bout de sa mèche. Son souffle n'épargne personne.

const FUSE := 2.0
const BLAST_RADIUS := 6.5
const TOUCH_RADIUS := 1.7
const OWNER_GRACE := 0.7
## Élan ajouté à celui du kart, vers l'avant et vers le haut (m/s) ; derrière, il tombe presque sur place.
const THROW := Vector2(23.0, 9.5)
const DROP := Vector2(-7.0, 5.0)
const FALL := 28.0
const BOUNCE := 0.42
const ROLL_DRAG := 1.6
const RADIUS := 0.45

var _owner: KartController
var _velocity: Vector3
var _up: Vector3
var _age: float = 0.0
var _rolled: float = 0.0
var _visual: Node3D
var _model: Node3D
var _spark: CPUParticles3D


static func throw(kart: KartController, backwards: bool) -> void:
	var bomb := ItemBomb.new()
	bomb._owner = kart
	bomb._up = kart.up()
	var push := DROP if backwards else THROW
	bomb._velocity = kart.forward() * push.x + kart.up() * push.y + (Vector3.ZERO if backwards else kart.velocity.slide(kart.up()))
	var place := kart.global_position + kart.up() * 1.4 + kart.forward() * (-2.0 if backwards else 1.6)
	bomb.transform = Transform3D(kart.global_basis.orthonormalized(), place)
	kart.get_parent().add_child(bomb)
	SunShade.dress_late(bomb)


func _ready() -> void:
	add_to_group("items")
	add_to_group("traps") # L'IA l'évite, un Palet le fait sauter.
	_visual = Node3D.new()
	add_child(_visual)
	_model = ItemModels.instance(&"bomb")
	_visual.add_child(_model)
	_spark = Puffs.emitter(Puffs.glow_material(), 14, 0.28, 0.3, 0.1, Puffs.gradient(
			[0.0, 0.4, 1.0], [Color(2, 1.9, 1.4), Color(1.6, 0.9, 0.2), Color(1, 0.3, 0.05, 0)]))
	_spark.local_coords = true
	_spark.position = Vector3(0.21, 1.02 - RADIUS, 0)
	_spark.direction = Vector3.UP
	_spark.spread = 70.0
	_spark.initial_velocity_min = 1.0
	_spark.initial_velocity_max = 3.0
	_spark.emitting = true
	_model.add_child(_spark)
	var hiss := AudioStreamPlayer3D.new()
	hiss.stream = SoundBank.loop(&"sparks")
	hiss.bus = &"Effects"
	hiss.pitch_scale = 1.3
	hiss.unit_size = 5.0
	hiss.max_distance = KartAudio.HEARING
	hiss.autoplay = true
	add_child(hiss)
	reset_physics_interpolation()


## Il enfle de plus en plus vite avant d'éclater.
func _process(delta: float) -> void:
	var left := clampf(1.0 - _age / FUSE, 0.0, 1.0)
	var beat := absf(sin(pow(1.0 - left, 2.2) * 26.0))
	_visual.scale = Vector3.ONE * (1.0 + 0.16 * beat * (1.0 - left) + 0.25 * smoothstep(0.12, 0.0, left))
	_rolled += _velocity.length() * delta
	# Il culbute en l'air, puis se dandine, le visage toujours visible.
	_model.rotation = Vector3(-0.35 * sin(_rolled * 0.9), 0.0, 0.3 * sin(_rolled * 1.3))


func _physics_process(delta: float) -> void:
	_age += delta
	if global_position.y < -25.0:
		queue_free()
		return
	_move(delta)
	if _age >= FUSE or _touched():
		explode()


func _move(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	_velocity += Vector3.DOWN * FALL * delta if _up.y > 0.3 else -_up * FALL * delta # En antigravité, il reste collé à sa route.
	var motion := _velocity * delta
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + motion + _velocity.normalized() * RADIUS, KartController.LAYER_WALLS))
	if wall:
		_velocity = _velocity.bounce(wall.normal) * 0.6
		motion = _velocity * delta
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position + _up * 0.6, global_position + motion - _up * RADIUS, KartController.LAYER_TRACK))
	global_position += motion
	if ground:
		_up = ground.normal
		global_position = ground.position + _up * RADIUS
		var into := _velocity.dot(_up)
		if into < 0.0:
			_velocity -= _up * into * (1.0 + (BOUNCE if into < -3.0 else 0.0))
		_velocity *= exp(-ROLL_DRAG * delta)
	basis = KartMath.align_up(basis, _up).orthonormalized()


func _touched() -> bool:
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if (kart == _owner and _age < OWNER_GRACE) or kart.items.ghost > 0.0:
			continue
		if kart.global_position.distance_to(global_position) < TOUCH_RADIUS:
			return true
	return false


## Aussi appelé par le Palet ou le Frelon qui le percute.
func explode() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	Explosion.burst(get_parent(), Explosion.Style.BOMB, global_position, _up)
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart.global_position.distance_to(global_position) < BLAST_RADIUS:
			kart.take_hit(_owner)
	for node: Node in get_tree().get_nodes_in_group("items"):
		if node != self and (node as Node3D).global_position.distance_to(global_position) < BLAST_RADIUS:
			if node is ItemBomb:
				(node as ItemBomb).explode()
			else:
				node.queue_free()
