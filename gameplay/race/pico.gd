class_name Pico
extends Node3D
## Pico, le macareux secouriste : accroche au treuil un kart sorti du circuit, le porte jusqu'à la route et l'y dépose.
## Il vient aussi, panneau en main, devant un joueur à contresens (warn, dismiss).
## Le kart ne conduit pas pendant un sauvetage (KartController.carried). L'origine du nœud est la sortie du câble.

enum Step { AWAY, CATCH, CARRY, LOWER, LEAVE, WARN, PART }

## Le kart retouche la route.
signal delivered

## De l'appel à la dépose (s). La prise et le vol sont vifs ; tout le reste du temps va à la descente, de plus en plus lente.
const TOTAL_TIME := 2.0
const CATCH_TIME := 0.3
const LEAVE_TIME := 1.7
## Où il se tient pour saluer, depuis le point de dépose.
const BYE := Vector3(2.6, -1.2, -9.0)
## Trajet porté : vitesse moyenne (m/s) et durées limites (s).
const CARRY_SPEED := 60.0
const CARRY_TIME := Vector2(0.3, 0.55)
## Hauteur dont le treuil descend le kart, et passage au-dessus du plus haut des deux points.
const DROP := 1.6
const ARCH := 2.0
## Sur une route penchée ou renversée (boucle), à moins de cette distance, le kart garde la verticale de la route.
const NEAR := 12.0
## Câble enroulé et déroulé à l'arrivée ; anneau du crochet au-dessus du kart.
const SHORT := 0.45
const LONG := 3.6
const RING := 2.4
## Élan gardé par le kart au moment de la prise (m/s) : le câble le retient, il ne le fige pas.
const CATCH_SPEED := 18.0
const CATCH_BRAKE := 10.0
## Balancement du kart : raideur, amortissement, prise au vent.
const SWAY := Vector3(38.0, 6.0, 0.38)
const MAX_SWAY := 0.3
## Points d'accroche des sangles sur le kart.
const STRAPS: Array[Vector3] = [Vector3(-0.5, 0.5, -0.75), Vector3(0.5, 0.5, -0.75), Vector3(-0.5, 0.5, 0.75), Vector3(0.5, 0.5, 0.75)]
## Anneau du crochet dans le modèle.
const EYE := Vector3(0, 0.59, -0.578)
const HOOK_DEPTH := 0.4
## Tailles de Pico et de son crochet, rapportées à leur modèle.
const SIZE := 0.68
const HOOK_SIZE := 0.8

## Contresens : place devant le kart, d'où il arrive, taille (le panneau doit se lire), et durées d'arrivée et de départ.
const WARN_PLACE := Vector3(0.0, 2.35, -3.4)
const WARN_FROM := Vector3(5.5, 5.0, -5.0)
const WARN_SIZE := 0.95
const WARN_IN := 0.9
const PART_TIME := 1.2
## Il vole de lui-même : le cap du kart (en avertissant, puis en partant), sa vitesse et sa place sont rattrapés sans hâte (par s),
## sans jamais s'en écarter de plus de FLY_SLACK m ni descendre sous FLY_FLOOR.
const WARN_TURN := Vector2(2.6, 5.0)
const FLY := 2.8
const FLY_SLACK := 1.7
const FLY_FLOOR := 1.8
## Ses mouvements : un huit couché (m, rad/s), et un bond vers le joueur à chaque cri.
const DANCE := Vector3(0.85, 0.28, 0.35)
const DANCE_PACE := 2.1
const HOP := Vector3(0.0, 0.35, 0.65)
const WARN_CALL := 2.0
## Penché de son vol, exagéré pour se voir : vitesse et accélération propres.
const FLY_LEAN := Vector2(12.0, 6.0)

var step: Step = Step.AWAY

var _kart: KartController
var _time: float = 0.0
var _carry_time: float = 1.0
var _lower_time: float = 1.0
## Kart à la prise, sa vitesse alors, et sa place sur la route.
var _from: Transform3D
var _speed: Vector3
var _to: Transform3D
## Le trajet passe par-dessus les bords de la route ; faux dans une boucle.
var _arched: bool = true
var _last_position: Vector3
var _last_velocity: Vector3
## Balancement, en radians autour des axes X et Z du kart, et sa vitesse.
var _sway: Vector2
var _sway_speed: Vector2

## Repère du kart à contresens, adouci, et temps avant le prochain rappel.
var _beside: Basis
## Vol libre : sa place, la vitesse qu'il a rattrapée, et son mouvement propre.
var _perch: Vector3
var _glide: Vector3
var _drift: Vector3
var _next_call: float = 0.0

var _stand := Node3D.new()
var _figure := PicoFigure.new()
var _hook := Node3D.new()
var _cable: MeshInstance3D
var _straps: Array[MeshInstance3D] = []
## Câble déroulé, maintenant et au pas précédent.
var _length: float = SHORT
var _last_length: float = SHORT
var _pull: Vector3
var _rotors := AudioStreamPlayer3D.new()
var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	process_physics_priority = 15 # Après le kart et la course.
	add_child(_stand)
	_stand.add_child(_figure)
	add_child(_hook)
	var hook := KartSculpt.instance("pico", Color.WHITE, "pico_crochet")
	hook.position = -EYE * HOOK_SIZE
	hook.scale = Vector3.ONE * HOOK_SIZE
	_hook.add_child(hook)
	_cable = _rope(0.022, Color(0.62, 0.64, 0.68))
	for i: int in STRAPS.size():
		_straps.append(_rope(0.03, Color(0.98, 0.62, 0.1)))
	for player: AudioStreamPlayer3D in [_rotors, _voice]:
		player.bus = &"Effects"
		player.unit_size = 6.0
		player.max_distance = KartAudio.HEARING
		add_child(player)
	_rotors.stream = SoundBank.loop(&"hum")
	_rotors.pitch_scale = 0.62
	_rotors.volume_db = -9.0
	_leave_scene()


func is_free() -> bool:
	return step == Step.AWAY


## Vient chercher `kart` et le pose à `place`, sur la route.
func rescue(kart: KartController, place: Transform3D) -> void:
	_kart = kart
	_speed = kart.velocity.limit_length(CATCH_SPEED)
	_arched = place.basis.y.y > 0.6 or kart.global_position.distance_to(place.origin) > NEAR
	_from = Transform3D(_upright(kart.global_basis, place.basis) if _arched else place.basis.orthonormalized(), kart.global_position)
	_to = place.translated_local(Vector3.UP * 0.1).orthonormalized()
	kart.carry()
	_carry_time = clampf(_caught().distance_to(_to.origin) / CARRY_SPEED, CARRY_TIME.x, CARRY_TIME.y)
	_lower_time = TOTAL_TIME - CATCH_TIME - _carry_time
	_last_position = _from.origin
	_last_velocity = _speed
	_sway = Vector2.ZERO
	_sway_speed = Vector2.ZERO
	_enter_scene(Step.CATCH, SIZE)


## Se poste devant `kart`, qui roule à contresens, jusqu'à dismiss().
func warn(kart: KartController) -> void:
	_kart = kart
	_beside = kart.global_basis.orthonormalized()
	_next_call = WARN_IN
	_perch = kart.global_position + _beside * (WARN_PLACE + WARN_FROM)
	_glide = kart.velocity
	_drift = Vector3.ZERO
	_last_position = _perch
	_last_velocity = Vector3.ZERO
	_pull = Vector3.ZERO
	_enter_scene(Step.WARN, WARN_SIZE)


## Le joueur a compris : Pico range son panneau, salue et s'en va.
func dismiss() -> void:
	if step == Step.WARN:
		_next(Step.PART)


func _enter_scene(first: Step, size: float) -> void:
	_next(first)
	_stand.scale = Vector3.ONE * size
	_hook.visible = first != Step.WARN
	_cable.visible = first != Step.WARN
	for strap: MeshInstance3D in _straps:
		strap.visible = false
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	_rotors.play()
	_move(0.0)
	_last_length = _length
	_act(0.0)
	_figure.reset()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_time += delta
	_move(delta)
	_act(delta)


func _move(delta: float) -> void:
	match step:
		Step.CATCH:
			var t := _time / CATCH_TIME
			_carry(Transform3D(_from.basis, _from.origin + _speed * (1.0 - exp(-CATCH_BRAKE * _time)) / CATCH_BRAKE), delta)
			var down := smoothstep(0.0, 0.6, t)
			# Le crochet descend jusqu'au kart, puis le treuil tire.
			var ring := lerpf(LONG + 2.5, _ring(), down)
			_hang(lerpf(LONG, SHORT, smoothstep(0.65, 1.0, t)) if down >= 1.0 else lerpf(SHORT, LONG, down), ring, down >= 1.0)
			if t >= 1.0:
				_next(Step.CARRY)
				_say(&"ready")
		Step.CARRY:
			var t := smoothstep(0.0, 1.0, _time / _carry_time)
			var start := _caught()
			var goal := _to.translated_local(Vector3.UP * DROP).origin
			var at := start.lerp(goal, t)
			var top := maxf(start.y, goal.y) + ARCH
			if _arched:
				at.y = lerpf(lerpf(start.y, top, t), lerpf(top, goal.y, t), t) # Monte d'abord, redescend sur la route.
			_carry(Transform3D(_from.basis.slerp(_to.basis, t), at), delta)
			_hang(SHORT, _ring(), true)
			if _time >= _carry_time:
				_next(Step.LOWER)
		Step.LOWER:
			var t := 1.0 - pow(1.0 - minf(_time / _lower_time, 1.0), 1.8) # Freine jusqu'au sol.
			_carry(_to.translated_local(Vector3.UP * DROP * (1.0 - t)), delta)
			_hang(SHORT + DROP * t, _ring(), true)
			if _time >= _lower_time:
				_kart.release(_to)
				_say(&"pop")
				_next(Step.LEAVE)
				delivered.emit()
		Step.LEAVE:
			var t := _time / LEAVE_TIME
			var out := smoothstep(0.0, 0.45, t) # Il s'écarte devant le kart, bien en vue, salue, puis file vers le haut.
			var away := maxf(t - 0.55, 0.0) / 0.45
			var goal := _to * (Vector3.UP * (_ring() + SHORT + DROP) + BYE * out + Vector3(0.0, 14.0, -4.0) * away * away)
			_last_velocity = (goal - global_position) / delta if delta > 0.0 else Vector3.ZERO
			global_transform = Transform3D(_facing(_to.basis), goal)
			_reel(lerpf(SHORT + DROP, SHORT, minf(t * 2.5, 1.0)), Vector3.ZERO, false)
			if t >= 1.0:
				_leave_scene()
		Step.WARN:
			var away := 1.0 - smoothstep(0.0, 1.0, _time / WARN_IN)
			# Il plonge, passe un peu sous sa place et remonte.
			_follow(WARN_PLACE + WARN_FROM * Vector3(away, away * away * 1.3 - away * 0.3, away), WARN_TURN.x, delta)
			_next_call -= delta
			if _next_call <= 0.0:
				_next_call = WARN_CALL
				_say(&"alert", 0.75)
		Step.PART:
			var t := _time / PART_TIME
			_follow(WARN_PLACE + Vector3(3.0, 9.0, -3.0) * pow(maxf(t - 0.3, 0.0) / 0.7, 2.0), WARN_TURN.y, delta)
			if t >= 1.0:
				_leave_scene()


## Vole vers `place`, dans le repère du kart, tourné vers le joueur. Il a son élan : il déborde dans les virages, se laisse rattraper
## aux accélérations et ne ressent ni les bosses ni les chocs.
func _follow(place: Vector3, turn: float, delta: float) -> void:
	var here := _kart.global_position
	_beside = _beside.slerp(_kart.global_basis.orthonormalized(), KartMath.damp_weight(turn, delta)).orthonormalized()
	_glide = _glide.lerp(_kart.velocity, KartMath.damp_weight(FLY, delta))
	var goal := here + _beside * place
	_perch = goal + ((_perch + _glide * delta).lerp(goal, KartMath.damp_weight(FLY, delta)) - goal).limit_length(FLY_SLACK)
	var at := _perch + _beside * _dance()
	at += _kart.global_basis.y * maxf(FLY_FLOOR - (at - here).dot(_kart.global_basis.y), 0.0)
	var away := (at - here).slide(_beside.y)
	var frame := Basis.looking_at(away, _beside.y) if away.length() > 0.5 else _beside
	global_transform = Transform3D(_facing(frame), at)
	if delta > 0.0:
		var drift := ((at - _last_position) / delta - _glide).limit_length(8.0)
		var before := _drift
		_drift = _drift.lerp(drift, KartMath.damp_weight(10.0, delta))
		_pull = ((_drift - before) / delta).limit_length(6.0) * FLY_LEAN.y
		_last_velocity = _drift * FLY_LEAN.x
	_last_position = at


## Écart à sa place : il se balance en huit, et bondit vers le joueur quand il crie.
func _dance() -> Vector3:
	var beat := _time * DANCE_PACE
	var since := WARN_CALL - _next_call
	var hop := sin(PI * clampf(since / 0.55, 0.0, 1.0)) if step == Step.WARN and _time > WARN_IN else 0.0
	var share := smoothstep(0.3, 1.0, _time / WARN_IN) if step == Step.WARN else 1.0 - smoothstep(0.0, 0.5, _time / PART_TIME)
	return Vector3(DANCE.x * sin(beat), DANCE.y * sin(beat * 2.0), DANCE.z * sin(beat * 0.7)) * share + HOP * hop


## Ce que fait Pico : il regarde le kart en treuillant, force en vol, puis salue et s'en va en pirouette.
func _act(delta: float) -> void:
	var inward := global_basis.inverse()
	_figure.velocity = inward * _last_velocity
	_figure.pull = inward * _pull if step != Step.LEAVE else Vector3.ZERO
	_figure.reeling = (_length - _last_length) / delta if delta > 0.0 else 0.0
	_last_length = _length
	_figure.waving = 1.0 if step in [Step.LEAVE, Step.PART] else 0.0
	_figure.sign_up = 1.0 if step == Step.WARN else 0.0
	_figure.spin = 0.0
	match step:
		Step.CATCH, Step.LOWER:
			_figure.gaze = Vector2(-0.38, 0.0)
			_figure.effort = 0.6 if _time > CATCH_TIME * 0.6 else 0.0
			_figure.calling = 0.0
		Step.CARRY:
			_figure.gaze = Vector2(-0.05, 0.45 * sin(_time * 9.0)) # Il surveille le trajet.
			_figure.effort = 1.0
			_figure.calling = 0.6
		Step.LEAVE:
			_figure.gaze = Vector2(-0.12, 0.0)
			_figure.effort = 0.0
			_figure.calling = 1.0
			_figure.spin = smoothstep(0.6, 1.0, _time / LEAVE_TIME)
		Step.WARN:
			_figure.gaze = Vector2(-0.10, 0.32 * sin(_time * 8.0)) # Il fait non de la tête.
			_figure.effort = 0.0
			_figure.calling = 1.0 if WARN_CALL - _next_call < 0.9 else 0.0
			_figure.spin = 1.0 - smoothstep(0.0, 1.0, _time / WARN_IN) # Il arrive en pirouette.
		Step.PART:
			_figure.gaze = Vector2(-0.05, 0.0)
			_figure.effort = 0.0
			_figure.calling = 1.0
			_figure.spin = smoothstep(0.55, 1.0, _time / PART_TIME)


## Hauteur de l'anneau du crochet au-dessus du kart, selon sa taille.
func _ring() -> float:
	return RING * _kart.stats.size


## Place le kart, balancé autour du crochet par ses accélérations.
func _carry(target: Transform3D, delta: float) -> void:
	if delta > 0.0:
		var velocity := (target.origin - _last_position) / delta
		_pull = ((velocity - _last_velocity) / delta).limit_length(40.0)
		var pull := target.basis.inverse() * _pull
		_last_velocity = velocity
		var wanted := Vector2(pull.z, -pull.x) * SWAY.z
		_sway_speed += (wanted - _sway * SWAY.x - _sway_speed * SWAY.y) * delta
		_sway = (_sway + _sway_speed * delta).limit_length(MAX_SWAY)
	_last_position = target.origin
	var share := 1.0
	if step == Step.LOWER: # Il se pose à plat.
		share = 1.0 - smoothstep(0.0, 0.8, _time / _lower_time)
	elif step == Step.CATCH:
		share = smoothstep(0.5, 1.0, _time / CATCH_TIME)
	var pivot := Vector3.UP * _ring()
	var swing := Transform3D(Basis.from_euler(Vector3(_sway.x, 0, _sway.y) * share), Vector3.ZERO)
	_kart.carry_to(target * Transform3D(Basis.IDENTITY, pivot) * swing * Transform3D(Basis.IDENTITY, -pivot))
	global_transform = target


## Pico au bout de `length` m de câble, l'anneau du crochet à `ring` m au-dessus du kart. Il fait face à la caméra.
func _hang(length: float, ring: float, tied: bool) -> void:
	var frame := global_transform
	global_transform = Transform3D(_facing(frame.basis), frame * Vector3(0, ring + length, 0))
	_reel(length, _kart.global_basis.y if tied else Vector3.ZERO, tied)


func _reel(length: float, up: Vector3, tied: bool) -> void:
	_length = length
	var ring := Vector3.DOWN * length
	_stretch(_cable, Vector3.UP * 0.07, ring) # Rentre un peu dans le treuil, que le corps balance.
	_hook.transform = Transform3D(Basis.IDENTITY, ring)
	if up != Vector3.ZERO:
		_hook.basis = KartMath.align_up(Basis.IDENTITY, global_basis.inverse() * up)
	for i: int in _straps.size():
		if tied:
			_stretch(_straps[i], _hook.transform * (Vector3.DOWN * HOOK_DEPTH), to_local(_kart.global_transform * (STRAPS[i] * _kart.stats.size)))
			if not _straps[i].visible: # Sinon elle glisserait depuis sa place du sauvetage précédent.
				_straps[i].reset_physics_interpolation()
		_straps[i].visible = tied


## Étire une corde d'un mètre entre deux points, dans le repère de Pico.
func _stretch(rope: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var basis_ := KartMath.align_up(Basis.IDENTITY, way.normalized()) if way.normalized().y > -0.999 else Basis(Vector3.RIGHT, PI)
	rope.transform = Transform3D(basis_ * Basis.from_scale(Vector3(1, maxf(way.length(), 0.01), 1)), (from + to) * 0.5)


## Position du kart quand le câble l'a arrêté.
func _caught() -> Vector3:
	return _from.origin + _speed * (1.0 - exp(-CATCH_BRAKE * CATCH_TIME)) / CATCH_BRAKE


func _next(to: Step) -> void:
	step = to
	_time = 0.0


func _leave_scene() -> void:
	step = Step.AWAY
	visible = false
	_rotors.stop()
	process_mode = Node.PROCESS_MODE_DISABLED


func _say(title: StringName, pitch: float = 1.0) -> void:
	_voice.stream = SoundBank.sound(title)
	_voice.volume_db = SoundBank.SHOTS[title]
	_voice.pitch_scale = SoundBank.pitch(title) * pitch
	_voice.play()


static func _facing(frame: Basis) -> Basis:
	return frame * Basis(Vector3.UP, PI)


## Kart remis d'aplomb, dans son cap ; à défaut (nez en l'air), dans celui de la route.
static func _upright(from: Basis, road: Basis) -> Basis:
	var ahead := (-from.z).slide(Vector3.UP)
	if ahead.length() < 0.2:
		ahead = (-road.z).slide(Vector3.UP)
	return Basis.looking_at(ahead.normalized()) if ahead.length() > 0.01 else Basis.IDENTITY


func _rope(radius: float, color: Color) -> MeshInstance3D:
	var rope := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 0
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	mesh.material = material
	rope.mesh = mesh
	add_child(rope)
	return rope

