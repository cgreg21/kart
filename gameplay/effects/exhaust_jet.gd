class_name ExhaustJet
extends MeshInstance3D
## Jet de feu d'un pot d'échappement pendant un boost. Il part d'un coup, plus long que sa taille, tient, puis rentre dans le pot.

## Durée de l'allumage et de l'extinction (s).
const RISE := 0.05
const FALL := 0.16
## Longueur (m) du boost le plus faible et du plus fort, ou du plus long : les trois mini-turbos vont à la même vitesse.
const SHORT := 0.75
const LONG := 1.45

static var _material: ShaderMaterial
static var _shape: ArrayMesh

var lit: bool = false

var _clock: float = 0.0
var _age: float = 0.0
var _power: float = 0.0
var _phase: float = randf()
var _tint := Color.WHITE
var _length: float = 1.0
var _width: float
var _sway: float = 0.0
## Images pendant lesquelles il se montre, minuscule, pour que le premier boost ne fige rien.
var _warming: int = 3


func _init(at: Vector3, width: float) -> void:
	position = at
	_width = width
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://gameplay/effects/exhaust_jet.gdshader")
		_material.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
		_shape = _build_shape()
	mesh = _shape
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1.5, -1.5, -0.2), Vector3(3, 3, 6))


## `boost` : null pour l'éteindre.
func feed(boost: BoostSpec) -> void:
	if boost == null:
		lit = false
		return
	if _age > 0.3 or boost.color != _tint: # Une bande maintient le boost à chaque pas : un seul départ.
		_age = 0.0
	blow(boost.color, lerpf(SHORT, LONG, clampf(maxf((boost.speed_multiplier - 1.1) / 0.25, (boost.duration - 0.5) / 2.0), 0.0, 1.0)))


## Souffle de la couleur et de la longueur (m) voulues, jusqu'à feed(null).
func blow(tint: Color, length: float) -> void:
	if not lit:
		_age = 0.0
	lit = true
	_tint = tint
	_length = length


## `turn` : vitesse de lacet du kart (rad/s) ; la pointe traîne vers l'extérieur.
func animate(delta: float, turn: float) -> void:
	_clock += delta
	_age += delta
	_power = move_toward(_power, 1.0 if lit else 0.0, delta / (RISE if lit else FALL))
	_sway = KartMath.damp(_sway, clampf(turn * 0.12, -0.35, 0.35), 8.0, delta)
	_warming = maxi(_warming - 1, 0)
	visible = _power > 0.0 or _warming > 0
	if not visible:
		return
	var kick := 1.0 + 0.9 * exp(-_age * 8.0) if lit else 1.0
	set_instance_shader_parameter(&"state", Vector4(_clock, maxf(_power, 0.001), _phase, _length * kick))
	set_instance_shader_parameter(&"tint", _tint)
	set_instance_shader_parameter(&"shape", Vector2(_width * lerpf(1.0, kick, 0.6), _sway * _length))


func snuff() -> void:
	lit = false
	_power = 0.0
	visible = false


## Fuseau le long de Z, long et large de 1 : le coeur, puis l'enveloppe.
static func _build_shape() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for layer: Array in [[8, 6, 0.55, 0.62, 1.0], [12, 9, 1.0, 1.0, 0.0]]: # Pans, anneaux, largeur, longueur, coeur.
		var sides: int = layer[0]
		var rings: int = layer[1]
		for ring: int in rings + 1:
			var y := float(ring) / rings
			var girth := (0.55 + 1.3 * y) * pow(1.0 - y, 0.9)
			for side: int in sides + 1:
				var angle := TAU * side / sides
				var out := Vector3(cos(angle), sin(angle), 0)
				tool.set_uv(Vector2(float(side) / sides, y))
				tool.set_color(Color(layer[4], 0, 0))
				tool.set_normal((out + Vector3.BACK * lerpf(-0.2, 1.1, y)).normalized())
				tool.add_vertex(out * girth * layer[2] + Vector3.BACK * y * layer[3])
		for ring: int in rings:
			for side: int in sides:
				var a := base + ring * (sides + 1) + side
				var b := a + sides + 1
				for index: int in [a, b, a + 1, b, b + 1, a + 1]:
					tool.add_index(index)
		base += (rings + 1) * (sides + 1)
	return tool.commit()
