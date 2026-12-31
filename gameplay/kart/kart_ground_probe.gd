class_name KartGroundProbe
extends Node3D
## Cinq rayons sous le kart : hauteur, normale moyenne et surface de contact.

const RAY_ABOVE := 0.7
const RAY_BELOW := 0.6

@export var half_width: float = 0.55
@export var half_length: float = 0.75

var hit: bool = false
## Hauteur moyenne de l'origine du kart au-dessus du sol (négative si enfoncé).
var height: float = 0.0
var normal: Vector3 = Vector3.UP
var surface: TrackSurface = null
## Surface sous chaque roue (avant gauche, avant droite, arrière gauche, arrière droite), ou null.
var wheels: Array[TrackSurface] = [null, null, null, null]

## Points de départ des rayons ; le central est le premier : il désigne la surface de contact.
var _starts: PackedVector3Array = []
## Une seule requête, réutilisée pour tous les rayons.
var _query := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_query.collision_mask = KartController.LAYER_TRACK
	for offset: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_starts.append(Vector3(offset.x * half_width, RAY_ABOVE, offset.y * half_length))


func sample() -> void:
	var frame := global_transform
	var up := frame.basis.y
	var space := get_world_3d().direct_space_state
	var count := 0
	var total_height := 0.0
	var total_normal := Vector3.ZERO
	surface = null
	for i: int in _starts.size():
		var from := frame * _starts[i]
		_query.from = from
		_query.to = from - up * (RAY_ABOVE + RAY_BELOW)
		var found := space.intersect_ray(_query)
		if found.is_empty():
			if i > 0:
				wheels[i - 1] = null
			continue
		var touched := found.collider as TrackSurface
		if i > 0:
			wheels[i - 1] = touched
		count += 1
		total_height += (from - (found.position as Vector3)).dot(up) - RAY_ABOVE
		total_normal += found.normal as Vector3
		if surface == null:
			surface = touched
	hit = count >= 3 and total_normal.length() > 0.1
	if hit:
		height = total_height / count
		normal = total_normal.normalized()
