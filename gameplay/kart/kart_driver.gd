class_name KartDriver
extends Skeleton3D
## Anime le pilote : mains et épaules suivent le volant, la force centrifuge pousse le corps, la tête et la queue vers
## l'extérieur du virage. Réagit aux figures, objets, chocs, antigravité et plongées.
## Purement cosmétique : lit le KartController. Animé par KartVisuals, au rythme de l'affichage.

enum Bone { ROOT, TORSO, HEAD, LEFT, RIGHT, WHEEL, TAIL, TAIL_MIDDLE, TAIL_TIP, GOGGLES, JAW, CORNERS, BROW_LEFT, BROW_RIGHT, EYE_LEFT, EYE_RIGHT, LIDS }
const PARENTS: Array[int] = [-1, Bone.ROOT, Bone.TORSO, Bone.TORSO, Bone.TORSO, Bone.ROOT, Bone.ROOT, Bone.TAIL, Bone.TAIL_MIDDLE, Bone.HEAD,
		Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD]
## Bras levés : combinaison de ces valeurs.
const LEFT_ARM := 1
const RIGHT_ARM := 2
## Main au repos par rapport au centre du volant.
const GRIP := Vector3(0.17, -0.005, 0.0)
## Axe habituel de la colonne de direction, vers le pilote ; KartBody.column donne celui du kart.
const COLUMN := Vector3(0.0, 0.42, 0.91)
const WHEEL_TURN := deg_to_rad(55.0)
## Inclinaison (rad) par m/s² d'accélération latérale ou longitudinale, et butées.
const SIDE_LEAN := 0.009
const SIDE_LIMIT := 0.27
const FRONT_LEAN := 0.007
## Ressort du buste : un peu sous-amorti, il dépasse puis revient.
const STIFFNESS := 110.0
const DAMPING := 12.0
const THROW_TIME := 0.4
## Au-delà de cette distance (m) de la caméra, la pose est figée.
const FAR := 70.0

var _kart: KartController
var _joints: PackedVector3Array
var _column: Vector3
var _time: float = 0.0
var _steer: float = 0.0
## Inclinaison du buste : x vers l'arrière, y vers la gauche.
var _tilt := Vector2.ZERO
var _tilt_speed := Vector2.ZERO
var _look: float = 0.0
## Coup d'œil sur le côté : cap de la tête (rad, positif à gauche) et temps restant.
var _glance: float = 0.0
var _glance_side: float = 0.0
var _glance_time: float = 0.0
## Bras levés, temps écoulé et durée ; `_pumping` : poings secoués.
var _arms: int = 0
var _raised: float = 0.0
var _raise_time: float = 0.0
var _pumping := false
var _tricks: int = 0
## Minuteries de 1 (début) à 0 (fini).
var _throw: float = 0.0
var _dizzy: float = 0.0
var _throw_back: bool = false
## De 0 à 1 : antigravité, plongée.
var _float: float = 0.0
var _dive: float = 0.0
## Visage expressif, seulement pour les pilotes sculptés ; les autres portent une visière.
var _face: KartFace
var _angry := false
## Grimace après un choc, de 1 à 0.
var _wince: float = 0.0
var _tail_phase: float = 0.0
var _tail: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]


## `material` : remplace celui du modèle ; obligatoire pour les pilotes procéduraux.
func _init(kart: KartController, body: KartBody, material: Material) -> void:
	_kart = kart
	_joints = body.joints
	_column = body.column.normalized()
	for bone: int in Bone.size():
		add_bone(Bone.keys()[bone])
		if PARENTS[bone] >= 0:
			set_bone_parent(bone, PARENTS[bone])
			set_bone_rest(bone, Transform3D(Basis.IDENTITY, _joints[bone] - _joints[PARENTS[bone]]))
	reset_bone_poses()
	var instance: MeshInstance3D
	if body.sculpted_driver:
		instance = KartSculpt.instance(body.sculpted_driver, body.team)
		_face = KartScreen.new(self, body.sculpted_screen) if body.sculpted_screen else KartFace.new(self)
	else:
		instance = MeshInstance3D.new()
		instance.mesh = PartMesh.with_lods(body.crew.commit())
		instance.skin = create_skin_from_rest_transforms()
	if material:
		instance.material_override = material
	add_child(instance)
	instance.skeleton = NodePath("..")
	if body.sculpted_helm:
		_attach_helm(KartSculpt.instance(body.sculpted_helm, body.team, body.sculpted_helm + "_volant"), material)


## Volant modelé avec le kart : fixé à l'os WHEEL, il tourne avec les mains.
func _attach_helm(helm: MeshInstance3D, material: Material) -> void:
	if material:
		helm.material_override = material
	var pivot := BoneAttachment3D.new()
	add_child(pivot)
	pivot.bone_name = "WHEEL"
	helm.position = -_joints[Bone.WHEEL] # Modelé à sa place dans le kart.
	pivot.add_child(helm)


## Écoute le kart ; à appeler une fois celui-ci prêt.
func listen() -> void:
	_kart.trick_performed.connect(func() -> void:
		_tricks += 1
		raise([LEFT_ARM | RIGHT_ARM, RIGHT_ARM, LEFT_ARM][_tricks % 3], 0.7))
	_kart.item_hit.connect(func(_victim: KartController) -> void: raise(LEFT_ARM | RIGHT_ARM, 1.3, true))
	_kart.spun_out.connect(func() -> void:
		_dizzy = 1.0
		_raise_time = 0.0)
	_kart.wall_hit.connect(func(speed: float) -> void:
		_tilt_speed.x -= clampf(speed * 0.25, 0.8, 3.5)
		_wince = 1.0)
	_kart.bumped.connect(_on_bumped)
	_kart.items.used.connect(func(_kind: ItemCatalog.Kind) -> void:
		_throw = 1.0
		_throw_back = _kart.command.look_back)


## Lève un bras ou les deux ; `pumping` : poings secoués, de joie ou de colère.
func raise(arms: int, time: float, pumping: bool = false) -> void:
	_arms = arms
	_raise_time = time
	_raised = 0.0
	_pumping = pumping
	_angry = false


## Choc entre karts : secousse, regard vers l'autre pilote et poing levé.
func _on_bumped(other: KartController) -> void:
	if other == null or not is_inside_tree():
		return
	var side := signf((_kart.global_transform.affine_inverse() * other.global_position).x)
	_tilt_speed.y += side * 2.2
	_wince = 1.0
	if _glance_time <= 0.0 and _raise_time <= 0.0:
		_look_aside(-side * 1.1, 0.9)
		raise(RIGHT_ARM if side > 0.0 else LEFT_ARM, 0.9, true)
		_angry = true


func _look_aside(yaw: float, time: float) -> void:
	_glance_side = yaw
	_glance_time = time


## `bounce` : débattement de la suspension (m), que le corps prolonge.
func animate(delta: float, bounce: float) -> void:
	_time += delta
	_raised += delta
	if _raised > _raise_time:
		_raise_time = 0.0
	_throw = move_toward(_throw, 0.0, delta / THROW_TIME)
	_dizzy = move_toward(_dizzy, 0.0, delta / _kart.stats.hit_spin_time)
	_wince = move_toward(_wince, 0.0, delta / 0.35)
	_glance_time = maxf(_glance_time - delta, 0.0)
	_glance = KartMath.damp(_glance, _glance_side if _glance_time > 0.0 else 0.0, 9.0, delta)
	_steer = KartMath.damp(_steer, _kart.command.steer, 12.0, delta)
	_look = KartMath.damp(_look, 1.0 if _kart.command.look_back else 0.0, 12.0, delta)
	if _kart.gravity.antigravity and _float < 0.01: # Surprise : les roues viennent de se replier.
		_look_aside(0.9, 0.7)
	_float = KartMath.damp(_float, 1.0 if _kart.gravity.antigravity else 0.0, 5.0, delta)
	_dive = KartMath.damp(_dive, 1.0 if _kart.in_water() else 0.0, 6.0, delta)
	_swing(delta)
	if is_inside_tree() and RacingCameraRig.nearest_squared(self) > FAR * FAR:
		return
	_pose_body(bounce)
	if _face:
		_face.animate(delta, _mood(), _gaze())
	_pose_tail(delta, bounce)


## Le buste résiste aux changements de vitesse : poussé dehors en virage, en arrière au boost, en avant au freinage.
func _swing(delta: float) -> void:
	var goal := Vector2(clampf(_kart.acceleration * FRONT_LEAN, -0.22, 0.14), clampf(_kart.forward_speed * _kart.yaw_rate * SIDE_LEAN, -SIDE_LIMIT, SIDE_LIMIT))
	if _kart.boost.current:
		goal.x += 0.1
	if _kart.glide.is_open():
		goal.x += _kart.command.pitch * 0.15
	if _kart.locked and _kart.held_throttle > 0.0: # Sur la grille, moteur lancé.
		goal.x -= 0.1 + 0.02 * sin(_time * 22.0)
	var steps := maxi(ceili(delta * 120.0), 1)
	for i: int in steps:
		_tilt_speed += ((goal - _tilt) * STIFFNESS - _tilt_speed * DAMPING) * delta / steps
		_tilt += _tilt_speed * delta / steps
	_tilt = _tilt.clamp(Vector2(-0.45, -0.5), Vector2(0.35, 0.5))


func _pose_body(bounce: float) -> void:
	var breath := sin(_time * 2.4)
	var stagger := Vector2(sin(_time * 13.0), cos(_time * 13.0)) * sqrt(_dizzy)
	var drifting := sin(_time * 1.7) * maxf(_float, _dive) # Flottement, en apesanteur ou dans l'eau.
	var wheel := Basis(_column, -_steer * WHEEL_TURN)
	set_bone_pose_rotation(Bone.WHEEL, wheel.get_rotation_quaternion())
	# Les épaules suivent le volant ; le buste bascule vers l'extérieur.
	var torso := Transform3D(
			Basis.from_euler(Vector3(_tilt.x + stagger.y * 0.1, -_steer * 0.2 - _look * 0.5 + _glance * 0.15, _tilt.y + stagger.x * 0.12 + drifting * 0.05)),
			_joints[Bone.TORSO] + Vector3(-_tilt.y * 0.12, bounce * 0.35 + breath * 0.004 + _float * 0.04 + _dive * 0.03 + drifting * 0.012, 0))
	set_bone_pose_position(Bone.TORSO, torso.origin)
	set_bone_pose_rotation(Bone.TORSO, torso.basis.get_rotation_quaternion())
	var raised := smoothstep(0.0, 0.12, _raised) * smoothstep(0.0, 0.18, _raise_time - _raised)
	# Le regard va vers l'intérieur du virage, le poids de la tête la tire vers l'extérieur.
	set_bone_pose_rotation(Bone.HEAD, Quaternion.from_euler(Vector3(
			_tilt.x * 0.4 - bounce * 1.6 + breath * 0.012 + stagger.y * 0.3 + (sin(_time * 16.0) * 0.12 if _pumping else 0.2) * raised,
			clampf(-_steer * 0.45 * (1.0 - _look) - _look * 1.5 + _glance + sin(_time * 0.9) * 0.18 * _float, -1.6, 1.6),
			_tilt.y * 0.5 + stagger.x * 0.35 + drifting * 0.07)))
	# Lunettes relevées sur la route, baissées sur les yeux sous l'eau.
	set_bone_pose_rotation(Bone.GOGGLES, Quaternion(Vector3.RIGHT, -0.21 * _dive))
	set_bone_pose_position(Bone.GOGGLES, _joints[Bone.GOGGLES] - _joints[Bone.HEAD] + Vector3(0, 0, -0.045 * _dive))
	_pose_arms(torso, wheel, raised)


func _mood() -> Array[float]:
	if _dizzy > 0.0:
		return KartFace.DAZED
	if _wince > 0.0:
		return KartFace.HURT
	if _raise_time > 0.0:
		return KartFace.ANGRY if _angry else KartFace.JOYFUL
	if _dive > 0.4:
		return KartFace.DIVING
	if _glance_time > 0.0: # Les roues viennent de se replier.
		return KartFace.SURPRISED
	if _kart.boost.current or _kart.glide.is_open():
		return KartFace.THRILLED
	if _kart.drift.is_drifting() or _kart.locked or _throw > 0.0:
		return KartFace.FOCUSED
	return KartFace.CALM


## Les yeux devancent la tête vers la sortie du virage et balaient la piste ; ils roulent quand il est sonné.
func _gaze() -> Vector2:
	if _dizzy > 0.0:
		return Vector2(cos(_time * 11.0), sin(_time * 11.0)) * 0.3
	var glimpse := sin(floorf(_time * 1.3) * 12.9898) # Un nouveau point fixé toutes les 0,8 s.
	return Vector2(-_steer * 0.35 + signf(_glance) * minf(absf(_glance), 0.35) + glimpse * 0.07, -_tilt.x * 0.4 + glimpse * 0.03)


func _pose_arms(torso: Transform3D, wheel: Basis, raised: float) -> void:
	for side: int in [-1, 1]:
		var bone := Bone.LEFT if side < 0 else Bone.RIGHT
		var shoulder := _joints[bone] - _joints[Bone.TORSO]
		var grip := GRIP * Vector3(side, 1, 1)
		# Main au repos, puis main sur le volant tourné, vues depuis l'épaule.
		var rest := _joints[Bone.WHEEL] + grip - _joints[bone]
		var hand := torso.affine_inverse() * (_joints[Bone.WHEEL] + wheel * grip) - shoulder
		if _arms & (LEFT_ARM if side < 0 else RIGHT_ARM):
			var beat := sin(_time * 20.0 + side) * (0.13 if _pumping else 0.03)
			hand = hand.slerp(Vector3(side * 0.3, 0.42 + beat, -0.06), raised)
		if side > 0 and _throw > 0.0: # Le bras droit s'arme puis se détend, vers l'avant ou l'arrière.
			var from := Vector3(0.2, 0.2, -0.3) if _throw_back else Vector3(0.24, 0.3, 0.2)
			var to := Vector3(0.32, 0.16, 0.34) if _throw_back else Vector3(0.14, 0.12, -0.42)
			hand = hand.lerp(from.lerp(to, smoothstep(0.75, 0.35, _throw)), smoothstep(0.0, 0.25, _throw) * smoothstep(1.0, 0.9, _throw))
		hand = hand.lerp(Vector3(side * 0.32, 0.18 + 0.16 * sin(_time * 21.0 + side), 0.05), sqrt(_dizzy))
		set_bone_pose_rotation(bone, Quaternion(rest.normalized(), hand.normalized()))
		set_bone_pose_scale(bone, Vector3.ONE * clampf(hand.length() / rest.length(), 0.75, 1.3))


## Chaque tiers suit le précédent avec retard : la queue fouette dans les virages et ondule ; elle se dresse en apesanteur.
func _pose_tail(delta: float, bounce: float) -> void:
	var speed := clampf(_kart.forward_speed / _kart.stats.max_speed, 0.0, 1.2)
	var adrift := maxf(_float, _dive)
	var rhythm := lerpf(lerpf(2.6, 7.5, speed), 2.4, adrift)
	var amplitude := lerpf(lerpf(0.09, 0.05, speed), 0.2, adrift) + (0.12 if _raise_time > 0.0 else 0.0)
	_tail_phase += rhythm * delta
	for i: int in 3:
		var goal := Vector2(0.1 * speed - bounce * 1.5 - 0.14 * _float - (0.0 if _kart.grounded else 0.1), _tilt.y * 0.65 + sin(_tail_phase - i * 1.1) * amplitude)
		_tail[i] = _tail[i].lerp(goal, KartMath.damp_weight(11.0 - i * 3.0, delta))
		set_bone_pose_rotation(Bone.TAIL + i, Quaternion.from_euler(Vector3(_tail[i].x, 0, _tail[i].y)))
