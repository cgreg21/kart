class_name WaterTrail
extends MeshInstance3D
## Sillage d'un kart immergé : un ruban d'écume qui s'élargit et s'efface derrière lui.

const POINTS := 36
## Distance entre deux points du ruban (m).
const STEP := 0.8
const LIFE := 1.3
## Largeur au départ, puis gagnée par seconde (m).
const WIDTH := Vector2(1.5, 1.9)

## Du plus récent au plus ancien : place, côté, heure de pose, distance parcourue.
var _places: Array[Vector3] = []
var _sides: Array[Vector3] = []
var _times: Array[float] = []
var _lengths: Array[float] = []
var _clock: float = 0.0
var _ribbon := ImmediateMesh.new()


func _init() -> void:
	mesh = _ribbon
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://gameplay/effects/water_trail.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material_override = material


func _ready() -> void:
	global_transform = Transform3D.IDENTITY # Les points sont en coordonnées du monde.


## Le premier point suit `at` ; les suivants restent où ils ont été posés.
func update(at: Transform3D, active: bool, delta: float) -> void:
	_clock += delta
	if active:
		if _places.size() < 2 or _places[0].distance_to(_places[1]) >= STEP:
			_push(at)
		_lengths[0] = _lengths[1] + at.origin.distance_to(_places[1]) if _places.size() > 1 else 0.0
		_places[0] = at.origin
		_sides[0] = at.basis.x.normalized()
		_times[0] = _clock
	while not _times.is_empty() and (_clock - _times[-1] > LIFE or _times.size() > POINTS):
		for list: Array in [_places, _sides, _times, _lengths]:
			list.pop_back()
	_draw()


func clear() -> void:
	for list: Array in [_places, _sides, _times, _lengths]:
		list.clear()
	_ribbon.clear_surfaces()


func _push(at: Transform3D) -> void:
	_places.push_front(at.origin)
	_sides.push_front(at.basis.x)
	_times.push_front(_clock)
	_lengths.push_front(_lengths[0] if not _lengths.is_empty() else 0.0)


func _draw() -> void:
	_ribbon.clear_surfaces()
	if _places.size() < 3:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in _places.size():
		var age := _clock - _times[i]
		var half := (WIDTH.x + WIDTH.y * age) / 2.0
		for side: float in [-1.0, 1.0]:
			_ribbon.surface_set_uv(Vector2(side, _lengths[i]))
			_ribbon.surface_set_uv2(Vector2(age / LIFE, 0))
			_ribbon.surface_add_vertex(_places[i] + _sides[i] * side * half)
	_ribbon.surface_end()
