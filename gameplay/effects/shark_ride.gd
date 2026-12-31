class_name SharkRide
extends Node3D
## Le Requin, enfant d'ItemAura : il jaillit de la route comme de l'eau, avale le kart, porte le pilote dans sa bouée, nage en ondulant,
## happe les karts qu'il rattrape, puis replonge devant celui qu'il rend. Lit ItemController sans le modifier.

## Il jaillit pendant RISE, le kart disparaît à GULP, le pilote grimpe jusqu'à CLIMB (s). Il replonge en DIVE.
const RISE := 0.34
const GULP := 0.17
const CLIMB := 0.42
const DIVE := 0.6
const HINGE := Vector3(0, 0.45, -0.72)
## Milieu de la bouée, où se placent les hanches du pilote.
const SEAT := Vector3(0, 1.13, 0.28)
## Bout des fusées.
const NOZZLE := Vector3(0.66, 0.6, 1.3)
## Il ouvre la gueule devant un kart à cette distance (m).
const HUNGER := 13.0
## Il saute par-dessus l'eau de temps en temps (s, m).
const LEAP_EVERY := 2.1
const LEAP_TIME := 0.62
const LEAP := 0.55
const FOAM: Array[Color] = [Color(0.4, 0.75, 1.0), Color(0.75, 0.92, 1.0), Color(1.0, 1.0, 1.0)]

static var _skin: ShaderMaterial

## Le kart est caché dans son ventre.
var swallowed: bool = false
## Montée du pilote sur son dos, de 0 à 1.
var climb: float = 0.0

var _kart: KartController
var _items: ItemController
var _body := Node3D.new()
var _flesh: MeshInstance3D
var _jaw := Node3D.new()
var _jets: Array[ExhaustJet] = []
var _spray := SprayTrail.new(150)
var _foam := PuffTrail.new(80)
var _wake := WaterTrail.new()
var _riding: bool = false
var _age: float = 0.0
var _dive: float = 1.0
var _stroke: float = randf() * TAU
var _turn: float = 0.0
var _gape: float = 0.0
var _snap: float = 0.0
var _aloft: bool = false
var _plunged: bool = false
var _warming: int = 3


func _init(kart: KartController, items: ItemController) -> void:
	_kart = kart
	_items = items
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model := ItemModels.instance(&"shark")
	_flesh = model.get_child(0) as MeshInstance3D
	if _skin == null: # La matière des modèles sculptés, avec l'ondulation en plus : les autres n'en paient pas le prix.
		_skin = (_flesh.material_override as ShaderMaterial).duplicate() as ShaderMaterial
		_skin.shader = Shader.new()
		_skin.shader.code = KartSculpt.SHADER.code.replace("shader_type spatial;", "shader_type spatial;\n#define SWIM")
	_flesh.material_override = _skin
	_flesh.custom_aabb = AABB(Vector3(-2, -0.5, -2.8), Vector3(4, 2.8, 6))
	var jaw := ItemModels.instance(&"shark_jaw")
	jaw.position = -HINGE
	_jaw.position = HINGE
	_jaw.add_child(jaw)
	_body.add_child(model)
	_body.add_child(_jaw)
	for side: float in [-1.0, 1.0]:
		_jets.append(ExhaustJet.new(NOZZLE * Vector3(side, 1, 1), 0.2))
		_body.add_child(_jets[-1])
	add_child(_body)
	add_child(_spray)
	add_child(_foam)
	add_child(_wake)


func _ready() -> void:
	_kart.item_hit.connect(func(_victim: KartController) -> void:
		if _riding:
			_snap = 1.0)
	_kart.teleported.connect(func() -> void: # Tombé ou déplacé : il ne replonge pas là où le kart réapparaît.
		_riding = false
		_dive = 1.0)


## Place du pilote dans le repère de KartVisuals ; `hips` : ses hanches dans celui du kart.
func seat(hips: Vector3) -> Transform3D:
	var perch := _body.transform * Transform3D(Basis.IDENTITY, SEAT - hips)
	return Transform3D.IDENTITY.interpolate_with(perch, climb)


func animate(delta: float) -> void:
	var riding := _items.shark > 0.0
	if riding and not _riding:
		_age = 0.0
		_dive = 0.0
		_snap = 0.0
		_splash(1.25, 0.0)
	elif _riding and not riding:
		_dive = 0.0
		_aloft = false
		_plunged = false
	_riding = riding
	_age += delta
	if not riding:
		_dive = minf(_dive + delta / DIVE, 1.0)
	_warming = maxi(_warming - 1, 0)
	var shown := riding or _dive < 1.0
	_body.visible = shown or _warming > 0
	swallowed = riding and _age > GULP
	climb = smoothstep(GULP * 0.6, CLIMB, _age) if riding else 0.0
	for jet: ExhaustJet in _jets:
		if riding and _age > RISE:
			jet.blow(Explosion.FIRE, 1.35)
		else:
			jet.feed(null)
		jet.animate(delta, 0.0)
	if shown:
		_swim(delta)
	elif _body.visible:
		_body.scale = Vector3.ONE * 0.001
	_spray.animate(delta)
	_foam.animate(delta)
	_wake.update(_kart.get_global_transform_interpolated().translated_local(Vector3(0, 0.06, 1.4)), riding and _age > RISE and not _aloft, delta)


func _swim(delta: float) -> void:
	_stroke += delta * 15.0
	_turn = KartMath.damp(_turn, clampf(_kart.command.steer if _kart.command_source is PlayerInput else 0.0, -1.0, 1.0), 6.0, delta)
	_snap = move_toward(_snap, 0.0, delta / 0.35)
	var place := Vector3(0, -0.06 + 0.04 * sin(_stroke * 0.5), 0)
	var turn := Vector3(0.03 * sin(_stroke * 0.5 + 1.0), 0.05 * sin(_stroke) - 0.16 * _turn, 0.05 * sin(_stroke * 0.5) - 0.2 * _turn)
	var gape := 0.1 + 0.05 * sin(_stroke * 0.7)
	if _riding:
		# Il jaillit de dessous, gueule grande ouverte, et la referme sur le kart.
		var up := smoothstep(0.0, RISE, _age)
		place += Vector3(0, -1.9 * (1.0 - up) + 0.45 * sin(PI * clampf((_age - 0.14) / 0.5, 0.0, 1.0)), 1.4 * (1.0 - up))
		turn.x += 0.75 * (1.0 - smoothstep(0.08, 0.5, _age)) * (1.0 if _age < 0.5 else 0.0)
		gape += 0.75 * (1.0 - smoothstep(GULP * 0.6, GULP * 1.7, _age))
		var beat := fposmod(_age - 1.0, LEAP_EVERY) / LEAP_TIME if _age > 1.0 and _items.shark > LEAP_TIME else 1.0
		var flying := beat < 1.0
		if flying:
			place.y += LEAP * sin(PI * beat)
			turn.x += 0.3 * cos(PI * beat)
		if flying != _aloft:
			_aloft = flying
			_splash(0.6 if flying else 0.8, -0.4)
		gape = maxf(gape, 0.62 * _hunger())
		gape *= 1.0 - smoothstep(0.4, 1.0, _snap)
		turn.x += 0.14 * gape # La tête se lève avec la gueule.
		place.z -= 0.5 * sin(PI * _snap)
		_froth(delta)
	else:
		# Il rend le kart d'un bond en avant et disparaît sous la route.
		var t := _dive
		place += Vector3(0, 1.1 * sin(PI * minf(t * 1.25, 1.0)) - 3.2 * smoothstep(0.55, 1.0, t), -8.5 * t)
		turn.x += lerpf(0.35, -1.0, smoothstep(0.05, 0.8, t))
		if t > 0.72 and not _plunged:
			_plunged = true
			_splash(1.2, -8.5 * t - 2.6)
		gape = 0.5 * (1.0 - smoothstep(0.1, 0.4, t))
	_gape = KartMath.damp(_gape, gape, 28.0, delta)
	_jaw.rotation.x = -_gape
	_body.transform = Transform3D(Basis.from_euler(turn), place)
	var strength := 0.055 if _riding else 0.075
	_flesh.set_instance_shader_parameter(&"swim", Vector4(fposmod(_stroke, TAU * 2.0), strength, 0.05 * _turn, 0.35))
	for i: int in _jets.size(): # Les fusées suivent le flanc qui ondule.
		var back := NOZZLE.z + 0.5
		_jets[i].position.x = NOZZLE.x * (i * 2 - 1) + (strength * sin(back * 1.7 - _stroke) + 0.05 * _turn) * back * back


## Envie de mordre : 1 quand un kart est à portée de gueule, droit devant.
func _hunger() -> float:
	var result := 0.0
	for node: Node in get_tree().get_nodes_in_group("karts"):
		var other := node as KartController
		if other == _kart or not other.is_vulnerable():
			continue
		var gap := other.global_position - _kart.global_position
		if gap.dot(_kart.forward()) > 0.0 and absf(gap.dot(_kart.global_basis.x)) < 4.5:
			result = maxf(result, smoothstep(HUNGER, HUNGER * 0.45, gap.length()))
	return result


## Écume et gouttes de part et d'autre du ventre, là où il fend la route.
func _froth(delta: float) -> void:
	if _aloft or _age < RISE * 0.6:
		return
	var frame := _kart.get_global_transform_interpolated()
	var up := _kart.up()
	for i: int in _spray.due(150.0, delta):
		var side := 1.0 if randf() < 0.5 else -1.0
		var own := Vector3(side * randf_range(1.4, 5.2), randf_range(1.6, 5.0), randf_range(-2.0, 2.0))
		_spray.throw(frame * Vector3(side * 0.75, 0.12, randf_range(-1.3, 0.2)), up, frame.basis * own + _kart.velocity * 0.86, randf_range(0.05, 0.13), 0.12, FOAM[randi() % FOAM.size()])
	for i: int in _foam.due(105.0, delta):
		var side := 1.0 if randf() < 0.5 else -1.0
		var life := randf_range(0.35, 0.6)
		_foam.puff(frame * Vector3(side * randf_range(0.55, 0.85), 0.08, randf_range(-1.9, 0.4)), up, (frame.basis * Vector3(side * 1.6, 0.7, 0.0) + _kart.velocity * 0.16) * life, randf_range(0.16, 0.38), life, Color(1.25, 1.35, 1.4))


func _splash(size: float, along: float) -> void:
	if not is_inside_tree():
		return
	var frame := _kart.get_global_transform_interpolated()
	Explosion.burst(_kart.get_parent(), Explosion.Style.SPLASH, frame * Vector3(0, 0.1, along), _kart.up(), size, _kart.velocity)
