class_name ItemSnowball
extends Node3D
## Boule de neige : dévale la route à contresens, grossit en roulant et renverse les poursuivants. Elle éclate après trois karts.

const SPEED := 20.0
const LIFETIME := 9.0
## Rayon au départ et au plus gros, et temps pour y arriver (s).
const SIZES := Vector2(0.45, 2.1)
const GROWTH_TIME := 3.5
## Part du kart qui dépasse de son centre (m).
const KART_REACH := 0.9
const STRENGTH := 3
## Elle dévie un peu vers qui arrive en face, assez peu pour s'esquiver (m/s).
const DRIFT_SPEED := 2.6
const DRIFT_RANGE := 30.0

var _owner: KartController
var _guide: RouteGuide
var _way: Vector3
var _side: float = 0.0
var _age: float = 0.0
var _hits: Dictionary[KartController, bool] = {}
var _ball: Node3D
var _powder := PuffTrail.new(48)


static func roll(kart: KartController, tracker: RouteTracker) -> void:
	var snowball := ItemSnowball.new()
	snowball._owner = kart
	snowball._way = -kart.forward()
	var place := kart.global_position - kart.forward() * 2.6
	snowball.transform = Transform3D(kart.global_basis.orthonormalized(), place)
	if tracker:
		var road := tracker.nearest()
		snowball._side = road.basis.x.dot(place - road.origin)
		snowball._guide = RouteGuide.new(kart, tracker, place - road.basis.x * snowball._side, -1)
	kart.get_parent().add_child(snowball)
	SunShade.dress_late(snowball)


func _ready() -> void:
	add_to_group("items")
	add_to_group("traps") # L'IA l'évite, un Palet la brise.
	_ball = ItemModels.instance(&"snowball")
	_ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ball)
	add_child(_powder)
	var rumble := AudioStreamPlayer3D.new()
	rumble.stream = SoundBank.loop(&"hum")
	rumble.bus = &"Effects"
	rumble.pitch_scale = 0.4
	rumble.unit_size = 8.0
	rumble.max_distance = KartAudio.HEARING
	rumble.autoplay = true
	add_child(rumble)
	_pose()
	reset_physics_interpolation()


func radius() -> float:
	return lerpf(SIZES.x, SIZES.y, minf(_age / GROWTH_TIME, 1.0)) * smoothstep(LIFETIME, LIFETIME - 0.4, _age)


func _process(delta: float) -> void:
	var up := global_basis.y
	for i: int in _powder.due(60.0, delta):
		var side := global_basis.x * randf_range(-1.0, 1.0)
		_powder.puff(global_position + side * radius() * 0.7 + up * 0.15, up, side * 0.9 + up * randf_range(0.1, 0.7), radius() * randf_range(0.35, 0.65), 0.8, Color(0.94, 0.97, 1.0))
	_powder.animate(delta)
	_pose()
	_ball.rotate_x(SPEED / maxf(radius(), 0.3) * 0.7 * delta) # Un peu ralentie : son visage se lit au passage.


func _pose() -> void:
	var size := radius()
	_ball.position.y = size * 0.94
	_ball.scale = Vector3.ONE * maxf(size, 0.01) * 2.0


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME or _hits.size() >= STRENGTH:
		Explosion.burst(get_parent(), Explosion.Style.SNOW, global_position + global_basis.y * radius(), global_basis.y, 1.7)
		queue_free()
		return
	_advance(delta)
	var reach := radius() + KART_REACH
	var center := global_position + global_basis.y * radius()
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart == _owner or kart in _hits or not kart.is_vulnerable() or kart.global_position.distance_to(center) > reach:
			continue
		_hits[kart] = true
		kart.take_hit(_owner)
		Explosion.burst(get_parent(), Explosion.Style.SNOW, kart.global_position + kart.up() * 0.4, kart.up(), 0.7)


func _advance(delta: float) -> void:
	if _guide == null: # Hors circuit : tout droit.
		global_position += _way * SPEED * delta
		return
	_guide.advance(SPEED * delta)
	var road := _guide.goal
	var wanted := _side
	var closest := DRIFT_RANGE
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		var gap := kart.global_position - _guide.center
		if kart != _owner and kart not in _hits and gap.length() < closest and gap.dot(road.basis.z) > 0.0:
			closest = gap.length()
			wanted = clampf(gap.dot(road.basis.x), -6.0, 6.0)
	_side = move_toward(_side, wanted, DRIFT_SPEED * delta)
	global_basis = global_basis.slerp(road.basis.orthonormalized(), 1.0 - exp(-8.0 * delta)).orthonormalized()
	global_position = _guide.center + road.basis.x * _side
