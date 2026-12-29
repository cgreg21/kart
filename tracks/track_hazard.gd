class_name TrackHazard
extends Node3D
## Danger animé d'un circuit : il suit un cycle régulier, lisible de loin, et fait déraper les karts qu'il touche.
## Un passage libre reste toujours ouvert à côté ou entre deux coups.

enum Motion {
	DROP, ## Reste en l'air, tremble, s'abat, remonte. `reach` : hauteur levée (m).
	SWING, ## Balancier accroché à l'origine du modèle. `reach` : angle maximal (degrés).
	CROSS, ## Va et vient en travers de la route. `reach` : écart de chaque côté (m).
	PASS, ## Traverse toujours dans le même sens, puis attend. `reach` : distance de chaque côté (m).
	SPIN, ## Tourne sur place.
	ROLL, ## Roule d'un bord à l'autre. `reach` : écart de chaque côté (m) ; la première zone de danger donne le rayon.
	JET, ## Jaillit du sol puis retombe. `reach` : hauteur du jet (m).
}

## Rayon d'un kart, ajouté aux zones de danger (m).
const KART := 0.8
const CONTACT := 0.35
## Cycle d'un pilon : instants où il tremble, tombe, touche le sol, se relève et finit de remonter.
const DROP_TIMES: Array[float] = [0.46, 0.58, 0.63, 0.75, 1.0]
## Cycle d'un jet : il bouillonne, jaillit, retombe.
const JET_TIMES: Array[float] = [0.5, 0.62, 0.9, 1.0]

var motion: Motion
var period: float
var reach: float
var phase: float
## Volumes dangereux, dans le repère du modèle.
var danger: Array[AABB]

var _model: MeshInstance3D
var _time: float = 0.0
var _thud: AudioStreamPlayer3D
var _landed := false
## Point que l'IA contourne, dans le groupe "hazards" tant qu'il est dangereux.
var _mark := Node3D.new()


func _init(model: MeshInstance3D, kind: Motion, seconds: float, amplitude: float, boxes: Array[AABB], start: float = 0.0) -> void:
	_model = model
	motion = kind
	period = seconds
	reach = amplitude
	danger = boxes
	phase = start
	add_child(model)
	add_child(_mark)
	if kind == Motion.DROP or kind == Motion.JET:
		_thud = AudioStreamPlayer3D.new()
		_thud.stream = SoundBank.sound(&"land" if kind == Motion.DROP else &"splash")
		_thud.bus = &"Effects"
		_thud.pitch_scale = 0.55
		_thud.unit_size = 9.0
		_thud.max_distance = 60.0
		add_child(_thud)
	_model.transform = pose(0.0)
	if kind == Motion.DROP or kind == Motion.JET:
		add_child(_warning(boxes[0]))


## Marque peinte sur la route, là où le danger frappe.
static func _warning(box: AABB) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(box.size.x, box.size.z) + Vector2.ONE * 0.6
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(1.0, 0.25, 0.05, 0.38)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.emission_enabled = true
	paint.emission = Color(1.0, 0.2, 0.05)
	paint.emission_energy_multiplier = 0.35
	plane.material = paint
	mark.mesh = plane
	mark.position = Vector3(box.get_center().x, 0.07, box.get_center().z)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mark


## Place du modèle à un instant donné (s).
func pose(time: float) -> Transform3D:
	var t := fposmod(time / period + phase, 1.0)
	match motion:
		Motion.DROP:
			var height := reach
			if t > DROP_TIMES[0] and t <= DROP_TIMES[1]:
				height += sin(t * 260.0) * 0.12
			elif t > DROP_TIMES[1] and t <= DROP_TIMES[2]:
				height *= 1.0 - pow(inverse_lerp(DROP_TIMES[1], DROP_TIMES[2], t), 2.0)
			elif t > DROP_TIMES[2] and t <= DROP_TIMES[3]:
				height = 0.0
			elif t > DROP_TIMES[3]:
				height *= smoothstep(DROP_TIMES[3], DROP_TIMES[4], t)
			return Transform3D(Basis.IDENTITY, Vector3(0, height, 0))
		Motion.SWING:
			return Transform3D(Basis(Vector3.BACK, deg_to_rad(reach) * sin(TAU * t)), Vector3.ZERO)
		Motion.CROSS:
			var heading := 1.0 if cos(TAU * t) > 0.0 else -1.0
			return Transform3D(Basis.from_scale(Vector3(heading, 1, 1)), Vector3(sin(TAU * t) * reach, 0, 0))
		Motion.ROLL:
			var away := sin(TAU * t) * reach
			return Transform3D(Basis(Vector3.BACK, -away / (danger[0].size.y / 2.0)), Vector3(away, 0, 0))
		Motion.PASS:
			return Transform3D(Basis.IDENTITY, Vector3(lerpf(-reach, reach, minf(t / 0.6, 1.0)), 0, 0))
		Motion.SPIN:
			return Transform3D(Basis(Vector3.UP, TAU * t), Vector3.ZERO)
	var level := 0.04 + 0.05 * absf(sin(t * 90.0)) if t < JET_TIMES[0] else 0.12 + 0.08 * absf(sin(t * 130.0))
	if t > JET_TIMES[1]:
		level = smoothstep(JET_TIMES[1], JET_TIMES[1] + 0.05, t) * (1.0 - smoothstep(JET_TIMES[2], JET_TIMES[3], t)) + 0.04
	return Transform3D(Basis.from_scale(Vector3(1, maxf(level, 0.02), 1)), Vector3.ZERO)


## Vrai quand le danger touche ou va toucher la route : l'IA l'évite alors.
func threatens() -> bool:
	var t := fposmod(_time / period + phase, 1.0)
	match motion:
		Motion.DROP:
			return t > DROP_TIMES[0] - 0.12 and t < DROP_TIMES[3] + 0.08
		Motion.JET:
			return t > JET_TIMES[0] and t < JET_TIMES[2] + 0.04
		Motion.PASS:
			return t < 0.6
	return true


## Un point du monde est-il dans une zone de danger ?
func strikes(at: Vector3) -> bool:
	if motion == Motion.JET and (fposmod(_time / period + phase, 1.0) < JET_TIMES[1] or fposmod(_time / period + phase, 1.0) > JET_TIMES[2]):
		return false
	var here := Transform3D(Basis.IDENTITY, _model.position) if motion == Motion.ROLL else _model.transform
	var local := (global_transform * here).affine_inverse() * at
	return danger.any(func(box: AABB) -> bool: return box.grow(KART).has_point(local))


func _ready() -> void:
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_time += delta
	_model.transform = pose(_time)
	var threat := threatens()
	if threat != _mark.is_in_group("hazards"):
		if threat:
			_mark.add_to_group("hazards")
		else:
			_mark.remove_from_group("hazards")
	_mark.position = _model.transform * danger[0].get_center() * Vector3(1, 0, 1)
	if _thud:
		var t := fposmod(_time / period + phase, 1.0)
		var down := t > DROP_TIMES[2] if motion == Motion.DROP else t > JET_TIMES[1]
		if down and not _landed:
			_thud.play()
		_landed = down
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		if kart.global_position.distance_squared_to(global_position) < 2500.0 and strikes(kart.global_position + kart.up() * CONTACT):
			kart.take_hit()
