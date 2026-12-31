class_name SwarmTrail
extends MultiMeshInstance3D
## Pièces semées en continu derrière un kart ou un objet. On ne fait que les lancer : la matière calcule leur vie depuis leur naissance.
## Les plus anciennes sont remplacées. Les places sont celles du monde.

## Demi-côté du volume affiché autour de la dernière pièce (m).
const REACH := 16.0

var _clock: float = 0.0
var _next: int = 0
## Fin de vie de la dernière pièce.
var _until: float = 0.0
var _due: float = 0.0
## Images pendant lesquelles il se montre, vide, pour que la première pièce ne fige rien.
var _warming: int = 3


func _init(count: int, shape: Mesh, matter: Material) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = shape
	multimesh.instance_count = count
	material_override = matter
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_empty()


func animate(delta: float) -> void:
	_clock += delta
	_warming = maxi(_warming - 1, 0)
	visible = _clock < _until or _warming > 0
	if visible:
		set_instance_shader_parameter(&"now", _clock)


## Nombre de pièces à lancer pendant `delta` pour en semer `rate` par seconde.
func due(rate: float, delta: float) -> int:
	_due += rate * delta
	var count := floori(_due)
	_due -= count
	return count


func clear() -> void:
	_until = 0.0
	_empty()


func _empty() -> void:
	for i: int in multimesh.instance_count: # Durée infime, née il y a longtemps : rien à voir.
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(-99.0, 0.01, 0.0, -99.0))


func _put(place: Transform3D, color: Color, custom: Color, life: float) -> void:
	multimesh.set_instance_transform(_next, place)
	multimesh.set_instance_color(_next, color.srgb_to_linear())
	multimesh.set_instance_custom_data(_next, custom)
	custom_aabb = AABB(place.origin - Vector3.ONE * REACH, Vector3.ONE * REACH * 2.0)
	_until = maxf(_until, _clock + life)
	_next = (_next + 1) % multimesh.instance_count
