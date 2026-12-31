class_name ItemTornado
extends Node3D
## Tornade : remonte la route en serpentant, plus vite que les karts, et projette en l'air tous ceux qu'elle rattrape, sauf son lanceur.

const SPEED := 43.0
const LIFETIME := 7.0
const RADIUS := 2.8
## Serpentin : écart à l'axe de la route (m) et cadence (rad/s).
const SWAY := 3.6
const SWAY_RATE := 1.9
## Elle dévie vers un kart à cette distance (m), sans pouvoir le suivre à coup sûr (m/s).
const PULL_RANGE := 16.0
const PULL_SPEED := 6.5
## Élan vers le haut donné aux karts (m/s).
const TOSS := 10.0
const HEIGHT := 3.6

var _owner: KartController
var _guide: RouteGuide
var _up: Vector3
var _age: float = 0.0
## Écart actuel à l'axe de la route.
var _side: float = 0.0
var _caught: Dictionary[KartController, bool] = {}
var _wind := Whirlwind.new()
var _dust := PuffTrail.new(60)
var _was_at := Vector3.INF


static func release(kart: KartController, tracker: RouteTracker) -> void:
	var tornado := ItemTornado.new()
	tornado._owner = kart
	tornado._up = kart.up()
	var place := kart.global_position + kart.forward() * 5.0
	tornado.position = place
	if tracker: # Elle naît devant le kart, puis serpente autour de l'axe de la route.
		var road := tracker.nearest()
		tornado._side = road.basis.x.dot(place - road.origin)
		tornado._guide = RouteGuide.new(kart, tracker, place - road.basis.x * tornado._side)
	else:
		tornado.set_meta(&"way", kart.forward())
	kart.get_parent().add_child(tornado)
	SunShade.dress_late(tornado)


func _ready() -> void:
	add_to_group("items")
	add_child(_wind)
	add_child(_dust)
	var howl := AudioStreamPlayer3D.new()
	howl.stream = SoundBank.loop(&"hum")
	howl.bus = &"Effects"
	howl.pitch_scale = 0.55
	howl.unit_size = 9.0
	howl.max_distance = KartAudio.HEARING
	howl.autoplay = true
	add_child(howl)
	reset_physics_interpolation()


func _process(delta: float) -> void:
	var pace := (global_position - _was_at) / maxf(delta, 0.001) if _was_at.is_finite() else Vector3.ZERO
	_was_at = global_position
	for i: int in _dust.due(75.0, delta): # Il l'arrache au sol et l'emporte en tournant.
		var angle := randf() * TAU
		var out := basis * Vector3(cos(angle), 0, sin(angle))
		_dust.puff(global_position + out * 0.8 + _up * 0.15, _up, out * 1.1 + out.cross(_up) * 1.7 + _up * randf_range(0.1, 1.1) + pace * 0.45, randf_range(0.4, 0.75), 0.8, Color(0.84, 0.88, 0.95))
	_dust.animate(delta)
	var size := smoothstep(0.0, 0.35, _age) * smoothstep(LIFETIME, LIFETIME - 0.6, _age) + 0.01
	_wind.scale = Vector3(1.0 + 0.05 * sin(_age * 9.0), 1.0 + 0.04 * sin(_age * 13.0), 1.0 + 0.05 * cos(_age * 9.0)) * HEIGHT * size
	var gaze := 0.35 * sin(_age * 2.3) + (0.0 if fmod(_age, 3.0) > 1.5 else PI) # Il regarde ceux qui la suivent, puis devant.
	var drift := basis.inverse() * pace * -0.006
	_wind.animate(delta, gaze, Vector2(drift.x, drift.z).limit_length(0.3))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		queue_free()
		return
	_advance(delta)
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart == _owner or kart in _caught or kart.global_position.distance_to(global_position) > RADIUS or not kart.is_vulnerable():
			continue
		_caught[kart] = true
		if kart.take_hit(_owner):
			kart.toss(TOSS)


## D'un point du tracé au suivant, vides compris.
func _advance(delta: float) -> void:
	if _guide == null: # Hors circuit : tout droit.
		global_position += (get_meta(&"way") as Vector3) * SPEED * delta
		return
	_guide.advance(SPEED * delta)
	var goal := _guide.goal
	_up = _up.lerp(goal.basis.y, 1.0 - exp(-8.0 * delta)).normalized()
	basis = KartMath.align_up(basis, _up).orthonormalized()
	var wanted := SWAY * sin(_age * SWAY_RATE)
	var closest := PULL_RANGE
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		var gap := kart.global_position - _guide.center
		if kart != _owner and kart not in _caught and gap.length() < closest and gap.dot(goal.basis.z) < 0.0:
			closest = gap.length()
			wanted = clampf(gap.dot(goal.basis.x), -7.0, 7.0)
	_side = move_toward(_side, wanted, PULL_SPEED * delta)
	global_position = _guide.center + goal.basis.x * _side
