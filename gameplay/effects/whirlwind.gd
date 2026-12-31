class_name Whirlwind
extends Node3D
## Corps de la Tornade, haut de 1 : un nuage en entonnoir au visage furieux, un voile de filets de vent, et ce qu'elle a arraché au passage.

const LEAVES: Array[Color] = [Color(0.36, 0.62, 0.2), Color(0.9, 0.6, 0.15), Color(0.55, 0.72, 0.25), Color(0.85, 0.35, 0.15)]
const WOOD: Array[Color] = [Color(0.62, 0.4, 0.2), Color(0.75, 0.53, 0.3)]
const STONES: Array[Color] = [Color(0.55, 0.52, 0.5), Color(0.7, 0.66, 0.6)]

static var _matter: ShaderMaterial
static var _shell: ArrayMesh

var _clock: float = randf() * 10.0
var _core := MeshInstance3D.new()
var _veil := MeshInstance3D.new()
var _litter: Array[Swirl] = []
var _lean := Vector2.ZERO


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model := ItemModels.instance(&"tornado")
	var sculpted := model.get_child(0) as MeshInstance3D
	if _matter == null:
		_matter = ShaderMaterial.new()
		_matter.shader = preload("res://gameplay/effects/whirlwind.gdshader")
		_matter.set_shader_parameter(&"noise", preload("res://tracks/noise.tres"))
		_matter.set_shader_parameter(&"couleur", (sculpted.material_override as ShaderMaterial).get_shader_parameter(&"couleur"))
		_shell = _build_shell()
	_core.mesh = sculpted.mesh
	_veil.mesh = _shell
	for part: MeshInstance3D in [_core, _veil]:
		part.material_override = _matter
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.custom_aabb = AABB(Vector3(-0.9, -0.1, -0.9), Vector3(1.8, 1.4, 1.8))
		add_child(part)
	_veil.sorting_offset = 0.5 # Par-dessus le corps, dont il partage le centre.
	sculpted.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY # Le nuage n'a pas d'ombre : le modèle la donne.
	add_child(model)
	for kind: Array in [[&"feather", 12, LEAVES, Vector2(0.1, 0.17), 9.0], [&"plank", 4, WOOD, Vector2(0.11, 0.17), 6.0], [&"stone", 7, STONES, Vector2(0.05, 0.09), 5.0]]:
		_litter.append(Swirl.new(Explosion.shape(kind[0]), kind[1], kind[2] as Array[Color], kind[3], 0.5, 0.95, 5.5, 0.32, kind[4], 0.12))
		add_child(_litter[-1])


## `gaze` : tour où regarde le visage (rad) ; `lean` : le sommet traîne derrière le pied, dans son repère.
func animate(delta: float, gaze: float, lean: Vector2) -> void:
	_clock += delta
	_lean = _lean.lerp(lean, 1.0 - exp(-4.0 * delta))
	_core.rotation.y = gaze
	_core.set_instance_shader_parameter(&"state", Vector4(_clock, 0.0, gaze, 0.0))
	_core.set_instance_shader_parameter(&"lean", _lean.rotated(gaze))
	_veil.set_instance_shader_parameter(&"state", Vector4(_clock, 1.0, gaze, 0.0))
	_veil.set_instance_shader_parameter(&"lean", _lean)
	for swirl: Swirl in _litter:
		swirl.animate(delta)


## Entonnoir ouvert, un peu plus large que le corps, qui s'évase au sommet.
static func _build_shell() -> ArrayMesh:
	const SIDES := 28
	const RINGS := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in RINGS + 1:
		var y := float(ring) / RINGS
		for side: int in SIDES + 1:
			var angle := TAU * side / SIDES
			var out := Vector3(sin(angle), 0, cos(angle))
			tool.set_normal((out - Vector3.UP * 0.45).normalized())
			tool.add_vertex(out * (0.14 + 0.44 * pow(y, 1.35)) + Vector3.UP * y * 1.06)
	for ring: int in RINGS:
		for side: int in SIDES:
			var a := ring * (SIDES + 1) + side
			var b := a + SIDES + 1
			for index: int in [a, b, a + 1, b, b + 1, a + 1]:
				tool.add_index(index)
	return tool.commit()
