class_name KartController
extends CharacterBody3D
## Contrôleur arcade. Le corps est orienté selon la trajectoire voulue (« course ») ;
## l'angle de glisse du châssis est porté par DriftController et appliqué par KartVisuals.
## La sphère de collision flotte au-dessus du sol : seuls les rayons gèrent le contact.

signal landed(impact_speed: float)
signal wall_hit(impact_speed: float)
signal trick_performed
signal teleported
signal bumped(other: KartController)
signal spun_out
## Un objet lancé par ce kart vient de toucher `victim`.
signal item_hit(victim: KartController)

const LAYER_TRACK := 1
const LAYER_WALLS := 2
const LAYER_KARTS := 4
const LAYER_WATER := 8
## Au-dessus de cette valeur, une collision est un sol et non un mur.
const WALL_NORMAL_LIMIT := 0.6
## Un appui légèrement anticipé sur le bord d'un tremplin reste valable.
const TRICK_BUFFER := 0.15
## Le contact avec un mur reste vrai un court instant après le rebond.
const WALL_CONTACT_TIME := 0.25
## Hauteur (m) où l'on cherche les bords de la route, à portée de roue, et recul au plus par pas contre l'un d'eux.
const WHEEL_HEIGHT := 0.5
const WALL_PUSH := 0.12
## Où les chercher : sur les côtés, et devant en biais pour un kart qui pique du nez dans le mur.
const WALL_WAYS: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT, Vector3(-0.7071, 0, -0.7071), Vector3(0.7071, 0, -0.7071)]

@export var stats: KartStats
@export var command_source: CommandSource

var command := KartCommand.new()
var grounded: bool = false
var ground_normal: Vector3 = Vector3.UP
var air_time: float = 0.0
## Vitesses dans le repère de la trajectoire.
var forward_speed: float = 0.0
var lateral_speed: float = 0.0
var acceleration: float = 0.0
var yaw_rate: float = 0.0

## Vrai sur la grille et après la course : les commandes sont lues mais ignorées.
var locked: bool = false
## Vrai au bout du treuil de Pico : le kart ne conduit plus, sa place lui est donnée par carry_to().
var carried: bool = false
## Accélérateur réellement demandé, même verrouillé (départ accéléré).
var held_throttle: float = 0.0
## Nombre de WaterZone qui contiennent le kart.
var water_zones: int = 0
## Charge de l'aspiration, de 0 à 1, tenue à jour par KartContacts.
var draft: float = 0.0

## Rotation (rad/s) gardée d'un pas à l'autre : sous l'eau, elle ne suit le volant qu'avec retard.
var _carried_yaw: float = 0.0
var _stall: float = 0.0
var _immunity: float = 0.0
var _hop_lock: float = 0.0
var _wall_slide: float = 0.0
## Un essieu par entrée : écart du moyeu, position en long, rayon et demi-largeur de la roue (m). Donné par KartVisuals.
var _axles: Array[Vector4] = []
## Portée du plus grand essieu, et requête réutilisée pour chercher les bords.
var _axle_reach: float = 0.0
var _feeler := PhysicsRayQueryParameters3D.new()
## Repli des roues en antigravité, de 0 à 1 : à plat, elles débordent bien plus.
var _spread: float = 0.0
var _wall_contact: float = 0.0
var _last_surface: TrackSurface = null
var _can_trick: bool = false
var _trick_pending: bool = false
var _drift_was_held: bool = false
var _drift_press_age: float = INF

@onready var probe: KartGroundProbe = $GroundProbe
@onready var drift: DriftController = $Drift
@onready var boost: BoostController = $Boost
@onready var gravity: GravityController = $Gravity
@onready var glide: GlideController = $Glide
@onready var items: ItemController = $Items
@onready var audio: KartAudio = $Audio


func _ready() -> void:
	add_to_group("karts")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_feeler.collision_mask = LAYER_WALLS
	drift.stats = stats
	glide.stats = stats
	drift.hopped.connect(_on_hopped)
	drift.drift_released.connect(_on_drift_released)
	glide.deployed.connect(_reward_trick)


func _physics_process(delta: float) -> void:
	if carried:
		return
	if command_source:
		command_source.fill(command, delta)
	held_throttle = command.throttle
	_stall = maxf(_stall - delta, 0.0)
	_immunity = maxf(_immunity - delta, 0.0)
	if locked or _stall > 0.0:
		command.from_array([0.0, 0.0, 0.0, 0.0])
	var previous_speed := forward_speed
	_wall_slide = maxf(_wall_slide - delta, 0.0)
	_wall_contact = maxf(_wall_contact - delta, 0.0)
	if items.dizzy > 0.0 and command_source is PlayerInput: # Pris de vertige, il confond sa gauche et sa droite.
		command.steer = -command.steer
	boost.step(delta)
	items.step(delta, command)
	if items.shark > 0.0:
		_ride(delta)
		return
	_update_ground(delta)
	_update_trick(delta)
	glide.step(delta, grounded, not grounded and not probe.hit)
	drift.step(delta, command.steer, command.drift, grounded, forward_speed / stats.max_speed)
	_update_orientation(delta)
	_update_velocity(delta)
	_move(delta)
	acceleration = (forward_speed - previous_speed) / delta


func teleport(target: Transform3D) -> void:
	carried = false
	global_transform = target.orthonormalized()
	_halt(target.basis.y.normalized())
	reset_physics_interpolation()
	teleported.emit()


## Le kart s'en remet à Pico, là où il est.
func carry() -> void:
	carried = true
	_halt(Vector3.UP)


func carry_to(target: Transform3D) -> void:
	global_transform = target.orthonormalized()


## Pico lâche le kart sur la route : il repart arrêté, sans coupure à l'image.
func release(target: Transform3D) -> void:
	carried = false
	global_transform = target.orthonormalized()
	_halt(target.basis.y.normalized())


## Arrête le kart et oublie tout ce qui était en cours.
func _halt(normal: Vector3) -> void:
	velocity = Vector3.ZERO
	items.shark = 0.0 # Déplacé, il ne suit plus la route du Requin.
	items.guide = null
	items.spicy = 0.0
	items.singed = 0.0
	held_throttle = 0.0
	draft = 0.0
	grounded = false
	ground_normal = normal
	air_time = 0.0
	forward_speed = 0.0
	lateral_speed = 0.0
	acceleration = 0.0
	yaw_rate = 0.0
	_carried_yaw = 0.0
	_stall = 0.0
	_immunity = 0.0
	_hop_lock = 0.0
	_wall_slide = 0.0
	_wall_contact = 0.0
	_last_surface = null
	_can_trick = false
	_trick_pending = false
	_drift_was_held = false
	_drift_press_age = INF
	command = KartCommand.new()
	drift.reset()
	boost.reset()
	glide.reset()
	gravity.reset(ground_normal)
	if command_source:
		command_source.reset()


func forward() -> Vector3:
	return -global_basis.z


func up() -> Vector3:
	return global_basis.y


## Direction du nez du kart, glisse comprise.
func chassis_forward() -> Vector3:
	return forward().rotated(up(), -drift.slip_angle)


## Moteur calé : les commandes sont ignorées pendant `duration`.
func stall(duration: float) -> void:
	_stall = duration


## Touché par un objet de `by`. Le bouclier ou le répit qui suit un premier choc protègent ; vrai si le coup a porté.
func take_hit(by: KartController = null) -> bool:
	if carried or _immunity > 0.0 or items.absorb_hit():
		return false
	drift.cancel()
	boost.reset()
	draft = 0.0
	velocity *= stats.hit_speed_kept
	stall(stats.hit_spin_time)
	_immunity = stats.hit_spin_time + stats.hit_immunity
	spun_out.emit()
	if by and by != self:
		by.item_hit.emit(self)
	return true


## Faux pendant le répit qui suit un choc, au bout du treuil, ou devenu Fantôme.
func is_vulnerable() -> bool:
	return not carried and _immunity <= 0.0 and items.ghost <= 0.0


## Ressort : bond sur place ou en roulant, avec une figure récompensée à l'atterrissage. Plus bas en antigravité, où la route tourne, et sous l'eau, où tout flotte.
func leap(speed: float) -> void:
	drift.cancel()
	if gravity.antigravity:
		speed *= 0.6
	if in_water():
		speed *= sqrt(stats.water_gravity_factor)
	velocity = velocity.slide(up()) + up() * speed
	grounded = false
	_hop_lock = 0.1
	_trick_pending = true
	trick_performed.emit()


## Projeté en l'air par une tornade.
func toss(speed: float) -> void:
	velocity = velocity.slide(up()) + up() * speed * (0.6 if gravity.antigravity else 1.0)
	grounded = false
	_hop_lock = 0.1


## Le Requin avale le kart : il ne conduit plus.
func board() -> void:
	drift.cancel()
	boost.reset()
	glide.reset()
	draft = 0.0
	_stall = 0.0


## Porté par le Requin : la route le mène, le joueur ne fait que se décaler.
func _ride(delta: float) -> void:
	var guide := items.guide
	var speed := items.shark_speed()
	guide.advance(speed * delta)
	var road := guide.goal
	var shift := command.steer * 7.0 if command_source is PlayerInput else 0.0
	items.guide_side = clampf(move_toward(items.guide_side, 0.0, 1.5 * delta) + shift * delta, -4.5, 4.5)
	var way := road.origin - guide.center
	var heading := Basis.looking_at(way.normalized(), road.basis.y) if way.length() > 0.5 and absf(way.normalized().dot(road.basis.y)) < 0.95 else global_basis
	global_basis = global_basis.slerp(heading, 1.0 - exp(-10.0 * delta)).orthonormalized()
	global_position = global_position.lerp(guide.center + road.basis.x * items.guide_side + road.basis.y * 0.1, 1.0 - exp(-25.0 * delta))
	velocity = forward() * speed
	forward_speed = speed
	lateral_speed = 0.0
	acceleration = 0.0
	yaw_rate = 0.0
	grounded = true
	air_time = 0.0
	ground_normal = up()
	gravity.up = up()


func leave() -> void:
	glide.reset()
	gravity.reset(up())
	gravity.antigravity = up().dot(Vector3.UP) < 0.9
	_immunity = maxf(_immunity, 0.8)
	if command_source:
		command_source.reset() # L'IA oublie la branche qu'elle avait choisie.


## Échange : chacun prend la place, le cap et l'élan de l'autre. Les deux doivent être au sol.
func trade_places(other: KartController) -> void:
	var places: Array[Transform3D] = [other.global_transform, global_transform]
	var speeds: Array[Vector3] = [other.velocity, velocity]
	var floating: Array[bool] = [other.gravity.antigravity, gravity.antigravity]
	var karts: Array[KartController] = [self, other]
	for i: int in 2:
		var kart := karts[i]
		var stall_left := kart._stall
		var immunity_left := kart._immunity
		var boosts := kart.boost.saved()
		kart.teleport(places[i])
		kart.velocity = speeds[i]
		kart.gravity.antigravity = floating[i]
		kart._stall = stall_left
		kart._immunity = immunity_left
		kart.boost.restore(boosts)


## Choc avec un autre kart : change la vitesse et relâche brièvement l'adhérence.
func bump(velocity_change: Vector3, other: KartController) -> void:
	velocity += velocity_change
	_wall_slide = stats.wall_slide_time
	bumped.emit(other)


func in_water() -> bool:
	return water_zones > 0


func surface() -> TrackSurface:
	return _last_surface


func _update_ground(delta: float) -> void:
	var was_grounded := grounded
	probe.sample()
	_hop_lock = maxf(_hop_lock - delta, 0.0)
	var vertical_speed := velocity.dot(up())
	var reach := stats.ground_snap if was_grounded else maxf(0.02 - vertical_speed * delta, 0.02)
	grounded = probe.hit and _hop_lock <= 0.0 and probe.height <= reach and _is_drivable()
	if not was_grounded and vertical_speed > 0.5 and probe.height > 0.0:
		grounded = false # Encore en phase ascendante.
	if grounded:
		ground_normal = probe.normal
		if was_grounded:
			velocity = KartMath.redirect_on_plane(velocity, ground_normal)
		else:
			_land(-velocity.dot(ground_normal))
		_last_surface = probe.surface
		air_time = 0.0
	else:
		if was_grounded:
			_can_trick = _last_surface != null and _last_surface.trick_ramp
		air_time += delta
	gravity.step(delta, _last_surface if grounded else null, ground_normal, stats.gravity_response, forward())


func _is_drivable() -> bool:
	if probe.surface and probe.surface.antigravity:
		return true
	return probe.normal.dot(Vector3.UP) >= cos(deg_to_rad(stats.max_slope))


func _land(impact_speed: float) -> void:
	velocity = velocity.slide(ground_normal)
	_can_trick = false
	_reward_trick()
	landed.emit(impact_speed)


## Le boost d'une figure part à l'atterrissage, ou à l'ouverture de l'aile.
func _reward_trick() -> void:
	if _trick_pending:
		_trick_pending = false
		boost.trigger(stats.trick_boost)


## Une figure s'obtient en appuyant sur dérapage juste avant ou après le bord d'un tremplin.
func _update_trick(delta: float) -> void:
	_drift_press_age = 0.0 if command.drift and not _drift_was_held else _drift_press_age + delta
	_drift_was_held = command.drift
	var over_the_edge := not grounded and not probe.hit
	if _can_trick and over_the_edge and _drift_press_age <= TRICK_BUFFER and air_time <= stats.trick_window:
		_can_trick = false
		_trick_pending = true
		trick_performed.emit()


func _update_orientation(delta: float) -> void:
	var previous_slip := drift.slip_angle
	var steering_speed := forward_speed
	if _wall_contact > 0.0 and command.throttle > 0.0:
		steering_speed = maxf(forward_speed, stats.wall_escape_speed)
	var normal_rate := stats.steer_rate(steering_speed) * command.steer
	yaw_rate = drift.yaw_rate(command.steer, normal_rate)
	if in_water():
		yaw_rate *= stats.water_drift_factor if drift.is_drifting() else stats.water_steer_factor
		yaw_rate = KartMath.damp(_carried_yaw, yaw_rate, stats.water_steer_response, delta)
	_carried_yaw = yaw_rate
	if glide.active:
		yaw_rate = command.steer * deg_to_rad(stats.glide_steer_rate)
	elif not grounded:
		yaw_rate *= stats.air_steer_factor
	if drift.state == DriftController.State.RECOVER:
		# La trajectoire récupère une partie de l'angle de glisse qui se résorbe.
		yaw_rate += previous_slip * stats.drift_angle_response * stats.drift_exit_alignment
	var target_up := ground_normal if grounded else gravity.up
	var response := stats.ground_align_response if grounded else stats.air_align_response
	var new_up := KartMath.damp_direction(up(), target_up, response, delta, forward())
	global_basis = KartMath.align_up(global_basis.rotated(up(), -yaw_rate * delta), new_up).orthonormalized()


func _update_velocity(delta: float) -> void:
	var normal := ground_normal if grounded else up()
	var ahead := forward().slide(normal).normalized()
	var side := ahead.cross(normal)
	var vertical := velocity.dot(normal)
	forward_speed = velocity.dot(ahead)
	lateral_speed = velocity.dot(side)

	var surface_factor := _last_surface.speed_factor if _last_surface else 1.0
	if _last_surface == null or not _last_surface.trick_ramp: # Foudre et aimant lâchent le kart sur une rampe : ralenti, il manquerait le saut.
		surface_factor *= items.pace()
	var grip := drift.grip() * items.grip() * (_last_surface.grip_factor if _last_surface else 1.0)
	var response_delta := delta
	var fall_acceleration := stats.gravity
	if in_water():
		surface_factor *= stats.water_speed_ratio
		grip *= stats.water_drift_grip_factor if drift.is_drifting() else stats.water_grip_factor
		response_delta *= stats.water_response_factor
		fall_acceleration *= stats.water_gravity_factor
	if grounded:
		_apply_grip(grip, delta)
		forward_speed = stats.next_speed(forward_speed, command.throttle, command.brake, surface_factor, boost.current, response_delta)
		forward_speed -= gravity.up.dot(ahead) * stats.gravity * stats.slope_influence * delta
		vertical = 0.0
	elif glide.active:
		lateral_speed *= exp(-stats.glide_grip * delta)
		forward_speed = stats.next_speed(forward_speed, 1.0, 0.0, glide.speed_factor(command.pitch), boost.current, delta)
		vertical = glide.next_vertical_speed(vertical, command.pitch, delta)
	else:
		lateral_speed *= exp(-stats.air_grip * delta)
		if boost.is_active():
			forward_speed = stats.next_speed(forward_speed, 1.0, 0.0, 1.0, boost.current, delta)
	velocity = ahead * forward_speed + side * lateral_speed + normal * vertical
	if not grounded and not glide.active:
		velocity -= gravity.up * fall_acceleration * delta
		var fall := -velocity.dot(gravity.up)
		if fall > stats.max_fall_speed:
			velocity += gravity.up * (fall - stats.max_fall_speed)


## Amortit la vitesse latérale et en rend une partie vers l'avant.
func _apply_grip(grip: float, delta: float) -> void:
	if _wall_slide > 0.0:
		grip = minf(grip, 4.0)
	var before := Vector2(forward_speed, lateral_speed).length()
	lateral_speed *= exp(-grip * delta)
	var lost := before - Vector2(forward_speed, lateral_speed).length()
	var retention := stats.drift_speed_retention if drift.is_drifting() else stats.turn_speed_retention
	if forward_speed > 1.0:
		forward_speed += lost * retention


func _move(delta: float) -> void:
	var correction := Vector3.ZERO
	if grounded:
		correction = ground_normal * (-probe.height * KartMath.damp_weight(stats.ground_snap_response, delta) / delta)
	var intended := velocity
	velocity += correction
	move_and_slide()
	velocity = intended
	for i: int in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		if normal.dot(up()) < WALL_NORMAL_LIMIT:
			_hit_wall(normal, delta)
		elif not grounded and velocity.dot(normal) < 0.0:
			velocity = velocity.slide(normal)
	_keep_wheels_inside(delta)


## Encombrement des roues, à l'échelle du kart. Sans lui, seul le corps, bien plus étroit, s'arrête aux murs.
func set_axles(axles: Array[Vector4]) -> void:
	_axles = axles
	_axle_reach = 0.0
	for axle: Vector4 in _axles:
		_axle_reach = maxf(_axle_reach, axle.x + absf(axle.y) + axle.z)


## Garde les roues du bon côté des bords, selon leur taille, leur repli et l'angle de glisse.
func _keep_wheels_inside(delta: float) -> void:
	_spread = KartMath.damp(_spread, 1.0 if gravity.antigravity else 0.0, 9.0, delta)
	if _axles.is_empty():
		return
	var bulk := items.bulk()
	var reach := _axle_reach * bulk
	var frame := global_basis
	var chassis := frame * Basis(Vector3.UP, -drift.slip_angle)
	var from := global_position + frame.y * WHEEL_HEIGHT
	var space := get_world_3d().direct_space_state
	for way: Vector3 in WALL_WAYS:
		var aim := frame * way
		_feeler.from = from
		_feeler.to = from + aim * reach
		var hit := space.intersect_ray(_feeler)
		if hit.is_empty() or absf((hit.normal as Vector3).dot(frame.y)) >= WALL_NORMAL_LIMIT:
			continue
		var normal := (hit.normal as Vector3).slide(frame.y).normalized()
		if normal.dot(aim) > 0.0:
			normal = -normal
		var depth := _wheel_reach(chassis, normal) * bulk - (from - (hit.position as Vector3)).dot(normal)
		if depth > 0.0:
			move_and_collide(normal * minf(depth, WALL_PUSH))
			_hit_wall(normal, delta)
			frame = global_basis # Le choc a déplacé et tourné le kart.
			from = global_position + frame.y * WHEEL_HEIGHT


## Distance du centre du kart au point d'une roue le plus proche du mur.
func _wheel_reach(chassis: Basis, normal: Vector3) -> float:
	var across := chassis.x.dot(normal)
	var along := chassis.z.dot(normal)
	var result := 0.0
	for axle: Vector4 in _axles:
		var upright := axle.w * absf(across) + axle.z * absf(along)
		result = maxf(result, axle.x * absf(across) - axle.y * along + lerpf(upright, axle.z, _spread))
	return result


func _hit_wall(normal: Vector3, delta: float) -> void:
	normal = normal.slide(up()).normalized()
	var impact := -velocity.dot(normal)
	if impact <= 0.0:
		return
	_wall_contact = WALL_CONTACT_TIME
	drift.clear_charge() # Un dérapage qui touche le bord repart de zéro.
	var frontal := impact / maxf(velocity.length(), 0.01)
	velocity += normal * impact
	if impact > 2.0 and _wall_slide <= 0.0:
		velocity *= 1.0 - stats.wall_speed_loss * frontal
		velocity += normal * impact * stats.wall_restitution
		_wall_slide = stats.wall_slide_time
		if frontal > stats.wall_drift_cancel:
			drift.cancel()
		wall_hit.emit(impact)
	# Un choc rasant réoriente le kart le long du mur au lieu de l'y coller.
	var along := forward().slide(normal)
	if frontal < 0.8 and along.length() > 0.3 and forward().dot(normal) < 0.0:
		var angle := forward().signed_angle_to(along, up())
		global_basis = global_basis.rotated(up(), angle * KartMath.damp_weight(stats.wall_align_response, delta)).orthonormalized()


func _on_hopped() -> void:
	velocity += up() * stats.hop_speed
	grounded = false
	_hop_lock = 0.05
	if _last_surface and _last_surface.trick_ramp:
		_can_trick = true


func _on_drift_released(level: int) -> void:
	if level > 0:
		boost.trigger(stats.mini_turbos[level - 1])
