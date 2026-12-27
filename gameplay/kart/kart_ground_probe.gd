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

var _rays: Array[RayCast3D] = []


func _ready() -> void:
	# Le rayon central est le premier : il désigne la surface de contact.
	for offset: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var ray := RayCast3D.new()
		ray.position = Vector3(offset.x * half_width, RAY_ABOVE, offset.y * half_length)
		ray.target_position = Vector3.DOWN * (RAY_ABOVE + RAY_BELOW)
		ray.collision_mask = KartController.LAYER_TRACK
		ray.enabled = false
		add_child(ray)
		_rays.append(ray)


func sample() -> void:
	var up := global_basis.y
	var count := 0
	var total_height := 0.0
	var total_normal := Vector3.ZERO
	surface = null
	for ray: RayCast3D in _rays:
		ray.force_raycast_update()
		if not ray.is_colliding():
			continue
		count += 1
		total_height += (ray.global_position - ray.get_collision_point()).dot(up) - RAY_ABOVE
		total_normal += ray.get_collision_normal()
		if surface == null:
			surface = ray.get_collider() as TrackSurface
	hit = count >= 3 and total_normal.length() > 0.1
	if hit:
		height = total_height / count
		normal = total_normal.normalized()
