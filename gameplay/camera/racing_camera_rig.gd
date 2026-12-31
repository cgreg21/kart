class_name RacingCameraRig
extends Node3D
## Caméra de poursuite indépendante du kart. Lit l'état du kart, n'écrit jamais dessus.
## Chaque grandeur (cap, verticale, retard, FOV…) possède son propre amortissement.

@export var kart: KartController
@export var settings: CameraSettings
## Environnement appliqué quand l'œil de la caméra est sous l'eau.
@export var underwater: Environment

## Part de la taille d'un gros kart rattrapée par le recul de la caméra : il reste plus imposant qu'un petit.
const BIG_KART := 0.6
## Recul derrière l'œil (m) à partir duquel plus rien d'un kart ne dépasse dans l'image.
const BEHIND := 3.0
## Distance (m) à partir de laquelle l'habillage d'un kart change une image sur deux, et rythme derrière les caméras.
const FAR := 60.0
const UNSEEN_RHYTHM := 4

## Nombre de joueurs qui se partagent l'écran.
var shared: int = 1

var camera: Camera3D
## 0 à 1 : intensité de l'effet de boost.
var boost_amount: float = 0.0

## L'œil de la caméra est sous l'eau.
var submerged: bool = false

var _direction: Vector3 = Vector3.FORWARD
var _up: Vector3 = Vector3.UP
var _last_position: Vector3
var _vertical_lag: float = 0.0
var _side_offset: float = 0.0
var _roll: float = 0.0
var _clearance: float = INF
var _glide: float = 0.0
var _rescue: float = 0.0


## Caméras de course en service, une par joueur.
static var _active: Array[RacingCameraRig] = []


## Carré de la distance entre `node` et la caméra la plus proche : à plusieurs, un kart loin de l'un peut être
## près de l'autre. Négatif sans caméra.
static func nearest_squared(node: Node3D) -> float:
	var at := node.global_position
	var best := -1.0
	for rig: RacingCameraRig in _active:
		var distance := rig.global_position.distance_squared_to(at)
		if best < 0.0 or distance < best:
			best = distance
	if best < 0.0 and node.is_inside_tree(): # Menu : une caméra ordinaire.
		var camera := node.get_viewport().get_camera_3d()
		if camera:
			best = camera.global_position.distance_squared_to(at)
	return best


## Vrai si aucune caméra de course ne peut voir `node`, un kart ou plus petit : il est derrière chacune d'elles.
static func behind_all(node: Node3D) -> bool:
	var at := node.global_position
	for rig: RacingCameraRig in _active:
		var eye := rig.camera.global_transform
		if (at - eye.origin).dot(eye.basis.z) < BEHIND:
			return false
	return not _active.is_empty()


## Images entre deux mises à jour de l'habillage d'un kart : aucune n'est sautée de près, et il en faut peu là où personne ne regarde.
static func rhythm(node: Node3D) -> int:
	if _active.is_empty():
		return 1
	if behind_all(node):
		return UNSEEN_RHYTHM
	return 2 if nearest_squared(node) > FAR * FAR else 1


func _enter_tree() -> void:
	_active.append(self)


func _exit_tree() -> void:
	_active.erase(self)


func _ready() -> void:
	# Le rig calcule lui-même sa position à chaque image, à partir du kart interpolé.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	camera = Camera3D.new()
	camera.near = 0.1
	camera.far = 1500.0
	add_child(camera)
	camera.make_current()
	add_to_group("camera_rigs")
	Graphics.apply_camera(self)
	if shared < 3: # Au-delà, les vues sont trop petites pour que le filé se remarque.
		var blur := SpeedBlur.new()
		blur.rig = self
		add_child(blur)
	kart.teleported.connect(snap)
	snap()


func _process(delta: float) -> void:
	step(delta, kart.get_global_transform_interpolated(), _looks_back())


func _looks_back() -> bool:
	if shared == 1:
		return Input.is_action_pressed("look_back")
	var input := kart.command_source as PlayerInput # Null une fois l'arrivée franchie.
	return input != null and input.looks_back()


## Place immédiatement la caméra derrière le kart, sans transition.
func snap() -> void:
	_direction = kart.forward()
	_up = kart.up()
	_last_position = kart.global_position
	_vertical_lag = 0.0
	_side_offset = 0.0
	_roll = 0.0
	_clearance = INF
	boost_amount = 0.0
	_glide = 0.0
	_rescue = 0.0
	step(0.0, kart.global_transform, false)


func step(delta: float, target: Transform3D, look_back: bool) -> void:
	_update_orientation(delta, target)
	_update_vertical(delta, target.origin)
	_update_effects(delta)

	var view := -_direction if look_back else _direction
	var side := view.cross(_up).normalized()
	var anchor := target.origin + _up * _vertical_lag
	var pivot := anchor + _up * (settings.look_height + settings.rescue_look * _rescue)
	var room := 1.0 + maxf(kart.stats.size * kart.items.bulk() - 1.0, 0.0) * BIG_KART # Un gros kart ne doit pas cacher la route.
	var distance := settings.distance * room + settings.boost_distance * boost_amount + settings.glide_distance * _glide + settings.rescue_distance * _rescue
	var height := settings.height * room + settings.glide_height * _glide + settings.rescue_height * _rescue
	var wanted := anchor - view * distance + _up * height
	var eye := _avoid_obstacles(delta, pivot, wanted)
	var offset := -_side_offset if look_back else _side_offset
	var focus := pivot + view * settings.look_ahead + side * offset

	global_transform = Transform3D(Basis.looking_at(focus - eye, _up.rotated(view, _roll)), eye)
	submerged = WaterZone.contains(get_world_3d(), eye)
	camera.environment = underwater if submerged else null
	var speed_ratio := clampf(kart.forward_speed / kart.stats.max_speed, 0.0, 1.0)
	camera.fov = settings.fov + (settings.narrow_fov if shared == 2 else 0.0) + settings.speed_fov * speed_ratio * speed_ratio + settings.boost_fov * boost_amount


func _update_orientation(delta: float, target: Transform3D) -> void:
	var previous_up := _up
	# Le balancement au bout du câble ne doit pas faire tanguer la vue.
	var up_response := settings.up_response * (0.2 if kart.carried else 1.0)
	_up = KartMath.damp_direction(_up, target.basis.y.normalized(), up_response, delta, _direction)
	# Transporte le cap avec la verticale : indispensable dans les boucles.
	_direction = _rotate_with(previous_up, _up, _direction).slide(_up).normalized()

	var travel := kart.velocity.slide(_up)
	var course := -target.basis.z
	# À l'arrêt, en marche arrière ou après un rebond, la vitesse n'indique plus un cap utile.
	var trust := smoothstep(2.0, 8.0, travel.dot(course))
	var wanted := course.lerp(travel.normalized(), trust) if travel.length() > 0.5 else course
	wanted = wanted.lerp(kart.chassis_forward(), settings.chassis_influence).slide(_up)
	if wanted.length() > 0.1:
		_direction = KartMath.damp_direction(_direction, wanted.normalized(), settings.yaw_response, delta, _up)


## Le mouvement vertical local est absorbé puis résorbé : la caméra ne sautille pas.
func _update_vertical(delta: float, kart_position: Vector3) -> void:
	_vertical_lag -= (kart_position - _last_position).dot(_up)
	_last_position = kart_position
	var response := settings.ground_vertical_response if kart.grounded else settings.air_vertical_response
	_vertical_lag = KartMath.damp(_vertical_lag, 0.0, response, delta)
	_vertical_lag = clampf(_vertical_lag, -settings.max_vertical_lag, settings.max_vertical_lag)


func _update_effects(delta: float) -> void:
	var boosting := kart.boost.is_active()
	# Un mini-turbo recule la vue deux fois moins qu'un gros boost.
	var strength := clampf((kart.boost.current.speed_multiplier - 1.0) / 0.2, 0.5, 1.0) if boosting else 0.0
	boost_amount = KartMath.damp(boost_amount, strength,
			settings.boost_attack if boosting else settings.boost_release, delta)
	_glide = KartMath.damp(_glide, 1.0 if kart.glide.active else 0.0, settings.glide_response, delta)
	_rescue = KartMath.damp(_rescue, 1.0 if kart.carried else 0.0, settings.rescue_response, delta)
	var drifting := kart.drift.is_drifting()
	var side := kart.command.steer * settings.steer_anticipation
	var roll := 0.0
	if drifting:
		side = kart.drift.direction * settings.drift_anticipation
		roll = kart.drift.direction * deg_to_rad(settings.drift_roll)
	_side_offset = KartMath.damp(_side_offset, side, settings.anticipation_response, delta)
	_roll = KartMath.damp(_roll, roll, settings.anticipation_response, delta)


## Se rapproche aussitôt devant un obstacle, puis s'éloigne progressivement.
func _avoid_obstacles(delta: float, pivot: Vector3, wanted: Vector3) -> Vector3:
	var ray := wanted - pivot
	var full := ray.length()
	var query := PhysicsRayQueryParameters3D.create(pivot, wanted + ray.normalized() * settings.obstacle_margin,
			KartController.LAYER_TRACK | KartController.LAYER_WALLS)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var free := maxf(pivot.distance_to(hit.position) - settings.obstacle_margin, 0.4) if hit else full
	free = maxf(free, minf(settings.rescue_clearance * _rescue, full)) # Porté, il frôle murs et tabliers : pas de gros plan.
	_clearance = free if free < _clearance else KartMath.damp(_clearance, free, settings.obstacle_release, delta)
	return pivot + ray.normalized() * minf(_clearance, full)


static func _rotate_with(from: Vector3, to: Vector3, vector: Vector3) -> Vector3:
	var axis := from.cross(to)
	return vector if axis.length() < 0.000001 else vector.rotated(axis.normalized(), from.angle_to(to))
