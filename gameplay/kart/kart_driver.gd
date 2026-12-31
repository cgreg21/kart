class_name KartDriver
extends Skeleton3D
## Anime le pilote : mains et épaules suivent le volant, la force centrifuge pousse le corps, la tête et la queue vers
## l'extérieur du virage. Réagit aux figures, objets, chocs, antigravité et plongées ; son caractère vient de DriverStyle.
## Purement cosmétique : lit le KartController. Animé par KartVisuals, au rythme de l'affichage.

enum Bone { ROOT, TORSO, HEAD, LEFT, RIGHT, WHEEL, TAIL, TAIL_MIDDLE, TAIL_TIP, GOGGLES, JAW, CORNERS, BROW_LEFT, BROW_RIGHT, EYE_LEFT, EYE_RIGHT, LIDS,
		ELBOW_LEFT, ELBOW_RIGHT, EAR_LEFT, EAR_RIGHT, CLAW_LEFT, CLAW_RIGHT, WING_LEFT, WING_RIGHT, TONGUE }
const PARENTS: Array[int] = [-1, Bone.ROOT, Bone.TORSO, Bone.TORSO, Bone.TORSO, Bone.ROOT, Bone.ROOT, Bone.TAIL, Bone.TAIL_MIDDLE, Bone.HEAD,
		Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD, Bone.HEAD,
		Bone.LEFT, Bone.RIGHT, Bone.HEAD, Bone.HEAD, Bone.ELBOW_LEFT, Bone.ELBOW_RIGHT, Bone.TORSO, Bone.TORSO, Bone.HEAD]
## Main au repos par rapport au centre du volant.
const GRIP := Vector3(0.17, -0.005, 0.0)
## Axe habituel de la colonne de direction, vers le pilote ; KartBody.column donne celui du kart.
const COLUMN := Vector3(0.0, 0.42, 0.91)
const WHEEL_TURN := deg_to_rad(55.0)
## Inclinaison (rad) par m/s² d'accélération latérale ou longitudinale, et butées.
const SIDE_LEAN := 0.009
const SIDE_LIMIT := 0.27
const FRONT_LEAN := 0.007
## Durée du geste signature après avoir touché un adversaire (s).
const JOY_TIME := 1.6
## Entre deux colères (s) : dans le peloton, les karts se touchent sans arrêt.
const TEMPER := 5.0
const CLAW_OPEN := 0.55
const TRICK_TIME := 0.7
const ATTACK_TIME := 0.6
## Figures et attaques sont brèves : même un nonchalant s'y met vite.
const QUICK := 24.0
## Il quitte le siège après ce temps en l'air (s) : ni les bosses ni les petits sauts de dérapage ne comptent.
const HANG_DELAY := 0.22
## Au-delà de cette distance (m) de la caméra, la pose est figée.
const FAR := 70.0
## Au-delà de celle-ci, il n'est posé qu'une image sur deux.
const HALF_RATE := 30.0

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
## Caractère, geste en cours, temps écoulé et durée ; `_act_side` : main concernée, 0 à gauche, 1 à droite.
var _style: DriverStyle
var _act := DriverStyle.Act.NONE
var _act_time: float = 0.0
var _act_length: float = 0.0
var _act_side: int = 0
var _next_tic: float
var _next_anger: float = 0.0
## Figure en cours, prise à tour de rôle dans celles du personnage.
var _tricks: int = randi() % 3
var _item := ItemCatalog.Kind.PUCK
var _throw_back: bool = false
## Au menu : pas de course pour l'occuper, il enchaîne ses gestes.
var _presenting := false
var _shows: int = 0
## Port permanent, geste voulu et geste affiché.
var _habit := DriverPose.new()
var _goal := DriverPose.new()
var _shown := DriverPose.new()
## Oreilles : angles et vitesses, [gauche, droite].
var _ears: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ear_speeds: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _height: float = 0.0
## Bras au repos, vus de l'épaule : coude, main, axe et angle du coude.
var _upper: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _fore: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hinge: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _fold: Array[float] = [0.0, 0.0]
## Minuteries de 1 (début) à 0 (fini).
var _dizzy: float = 0.0
## De 0 à 1 : antigravité, plongée.
var _float: float = 0.0
var _dive: float = 0.0
## Visage expressif, seulement pour les pilotes sculptés ; les autres portent une visière.
var _face: KartFace
## Grimace après un choc, de 1 à 0.
var _wince: float = 0.0
var _tail_phase: float = 0.0
## Temps écoulé depuis la dernière pose, quand il n'est posé qu'une image sur deux.
var _unposed: float = 0.0
## Tour de rôle : les pilotes lointains ne sont pas tous posés à la même image.
var _turn: int = randi() % 2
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
	_style = DriverStyles.of(body.sculpted_driver)
	_time = randf() * 60.0 # Deux pilotes ne bougent jamais ensemble.
	_next_tic = randf_range(0.5, 3.0) # Les premières manies tombent pendant le compte à rebours.
	_measure_arms()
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


## Main droite, dans le repère du pilote.
func hand() -> Vector3:
	return get_bone_global_pose(Bone.ELBOW_RIGHT) * (_joints[Bone.WHEEL] + GRIP - _joints[Bone.ELBOW_RIGHT])


## Bas du tronc, dans le repère du kart.
func hips() -> Vector3:
	return _joints[Bone.TORSO]


## Longueurs et plis des bras, pour les gestes où la main quitte le volant.
func _measure_arms() -> void:
	for i: int in 2:
		var shoulder := _joints[Bone.LEFT + i]
		var grip := _joints[Bone.WHEEL] + GRIP * Vector3(i * 2 - 1, 1, 1)
		_upper[i] = _joints[Bone.ELBOW_LEFT + i] - shoulder
		_fore[i] = grip - shoulder - _upper[i]
		var across := _upper[i].cross(_fore[i])
		if across.length() < 0.002: # Bras tendu : coude vers le bas.
			across = _upper[i].cross(Vector3.UP)
		_hinge[i] = across.normalized()
		_fold[i] = _upper[i].angle_to(_fore[i])
	for pose: DriverPose in [_habit, _goal]:
		pose.arm = _upper[1].length() + _fore[1].length()
		pose.shoulder = _joints[Bone.RIGHT] - _joints[Bone.HEAD]
		pose.mouth = _style.mouth


## Écoute le kart ; à appeler une fois celui-ci prêt.
func listen() -> void:
	_kart.trick_performed.connect(func() -> void:
		_tricks += 1
		play(DriverStyle.Act.TRICK, TRICK_TIME))
	_kart.landed.connect(func(speed: float) -> void: # Tassé sur son siège, le menton qui tombe.
		_tilt_speed.x -= clampf((speed - 4.0) * 0.25, 0.0, 2.5))
	_kart.item_hit.connect(func(_victim: KartController) -> void: play(DriverStyle.Act.JOY, JOY_TIME))
	_kart.spun_out.connect(func() -> void:
		_dizzy = 1.0
		_act = DriverStyle.Act.NONE)
	_kart.wall_hit.connect(func(speed: float) -> void:
		_tilt_speed.x -= clampf(speed * 0.25, 0.8, 3.5)
		_wince = 1.0)
	_kart.bumped.connect(_on_bumped)
	_kart.items.used.connect(func(kind: ItemCatalog.Kind) -> void:
		_item = kind
		_throw_back = _kart.command.look_back
		play(DriverStyle.Act.ATTACK, ATTACK_TIME))


## Figure du kart qui va avec son geste.
func figure() -> DriverStyle.Figure:
	return _style.figures[_tricks % _style.figures.size()]


## Joue un geste du personnage pendant `time` secondes ; `side` : main concernée, 0 à gauche, 1 à droite.
func play(act: DriverStyle.Act, time: float, side: int = 1) -> void:
	_act = act
	_act_time = 0.0
	_act_length = time
	_act_side = side


## Au menu : geste signature, puis manies.
func present() -> void:
	_presenting = true
	play(DriverStyle.Act.JOY, 3.0)
	_next_tic = 1.5


## Choc entre karts : secousse, regard vers l'autre pilote et réaction, chacun la sienne.
func _on_bumped(other: KartController) -> void:
	if other == null or not is_inside_tree():
		return
	var side := signf((_kart.global_transform.affine_inverse() * other.global_position).x)
	_tilt_speed.y += side * 2.2
	_wince = 1.0
	if _glance_time <= 0.0 and _next_anger <= 0.0 and _act in [DriverStyle.Act.NONE, DriverStyle.Act.TIC]:
		_next_anger = TEMPER * randf_range(0.6, 1.4)
		_look_aside(-side * 1.1, 0.9)
		play(DriverStyle.Act.ANGER, 0.9, 1 if side > 0.0 else 0)


func _look_aside(yaw: float, time: float) -> void:
	_glance_side = yaw
	_glance_time = time


## `bounce` : débattement de la suspension (m), que le corps prolonge.
func animate(delta: float, bounce: float) -> void:
	_time += delta
	_act_time += delta
	if _act_time > _act_length:
		_act = DriverStyle.Act.NONE
	if _dizzy > 0.0:
		_dizzy = move_toward(_dizzy, 0.0, delta / _kart.stats.hit_spin_time)
		if _dizzy <= 0.0 and _act == DriverStyle.Act.NONE: # Remis d'aplomb, il fulmine.
			play(DriverStyle.Act.ANGER, 0.9, _tricks % 2)
			_next_anger = TEMPER
	_wince = move_toward(_wince, 0.0, delta / 0.35)
	_glance_time = maxf(_glance_time - delta, 0.0)
	_glance = KartMath.damp(_glance, _glance_side if _glance_time > 0.0 else 0.0, 9.0, delta)
	_steer = KartMath.damp(_steer, _kart.command.steer, 12.0, delta)
	_look = KartMath.damp(_look, 1.0 if _kart.command.look_back else 0.0, 12.0, delta)
	if _kart.gravity.antigravity and _float < 0.01: # Surprise : les roues viennent de se replier.
		_look_aside(0.9, 0.7)
	_float = KartMath.damp(_float, 1.0 if _kart.gravity.antigravity else 0.0, 5.0, delta)
	_dive = KartMath.damp(_dive, 1.0 if _kart.in_water() else 0.0, 6.0, delta)
	_wait(delta)
	_swing(delta)
	if is_inside_tree():
		var distance := RacingCameraRig.nearest_squared(self)
		if distance > FAR * FAR or RacingCameraRig.behind_all(self):
			_unposed = 0.0
			return
		if distance > HALF_RATE * HALF_RATE and (Engine.get_process_frames() + _turn) % 2 == 0:
			_unposed += delta
			return
	delta += _unposed
	_unposed = 0.0
	_express(delta)
	_pose_body(bounce)
	_pose_ears(delta, bounce)
	if _face:
		_face.animate(delta, _mood(), _gaze())
	_pose_tail(delta, bounce)


## Ses manies le prennent quand la conduite lui en laisse le loisir : en ligne droite, sur la grille ou au menu.
func _wait(delta: float) -> void:
	_next_anger -= delta
	var busy := absf(_kart.command.steer) > (0.7 if _act == DriverStyle.Act.TIC else 0.35) or _kart.drift.is_drifting() or _kart.boost.current != null or _kart.glide.is_open() or _kart.command.look_back \
			or _dizzy > 0.0 or _float > 0.1 or _dive > 0.1
	if _act == DriverStyle.Act.TIC and busy:
		_act = DriverStyle.Act.NONE
	if busy or _act != DriverStyle.Act.NONE or not (_presenting or _kart.locked or _kart.forward_speed > 6.0):
		return
	_next_tic -= delta
	if _next_tic > 0.0:
		return
	_next_tic = randf_range(1.5, 3.0) if _presenting else _style.tic_every * randf_range(0.4, 0.9)
	_shows += 1
	if _presenting and _shows % 3 == 0:
		play(DriverStyle.Act.JOY, 3.0)
	else:
		play(DriverStyle.Act.TIC, _style.tic_time)


## Port du personnage et geste en cours.
func _express(delta: float) -> void:
	_style.now = _time
	_style.speed = clampf(_kart.forward_speed / _kart.stats.max_speed, 0.0, 1.2)
	_style.boost = KartMath.damp(_style.boost, 1.0 if _kart.boost.current else 0.0, 7.0, delta)
	_style.air = KartMath.damp(_style.air, 1.0 if _kart.glide.is_open() else 0.0, 6.0, delta)
	_style.drift = KartMath.damp(_style.drift, _steer if _kart.drift.is_drifting() else 0.0, 7.0, delta)
	_style.fall = KartMath.damp(_style.fall, 1.0 if _kart.air_time > HANG_DELAY and not _kart.grounded and not _kart.glide.is_open() else 0.0, 9.0, delta)
	_style.shock = _wince
	_habit.clear()
	_style.habit(_habit)
	_style.hang(_habit)
	_goal.clear()
	match _act:
		DriverStyle.Act.TIC: _style.tic(_goal, _act_time)
		DriverStyle.Act.JOY: _style.joy(_goal, _act_time)
		DriverStyle.Act.TRICK: _style.trick(_goal, _act_time, figure())
		DriverStyle.Act.SULK: _style.sulk(_goal, _act_time)
		DriverStyle.Act.ANGER: _style.anger(_goal, _act_time, _act_side)
		DriverStyle.Act.ATTACK: _style.attack(_goal, _act_time, _item, _throw_back)
	var snap := _style.snap
	match _act:
		DriverStyle.Act.TRICK, DriverStyle.Act.ATTACK: snap = maxf(snap, QUICK)
		DriverStyle.Act.NONE: snap = maxf(snap, 14.0) # Même un nonchalant reprend vite le volant.
	_shown.follow(_goal, KartMath.damp_weight(snap, delta))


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
		_tilt_speed += ((goal - _tilt) * _style.stiffness - _tilt_speed * _style.damping) * delta / steps
		_tilt += _tilt_speed * delta / steps
	_tilt = _tilt.clamp(Vector2(-0.45, -0.5), Vector2(0.35, 0.5))


func _pose_body(bounce: float) -> void:
	var breath := sin(_time * _style.breath_rate) * _style.breath
	var steady := 1.0 - sqrt(_dizzy)
	var manner := (_habit.torso + _shown.torso) * steady
	var stagger := Vector2(sin(_time * 13.0), cos(_time * 13.0)) * sqrt(_dizzy)
	var drifting := sin(_time * 1.7) * maxf(_float, _dive) # Flottement, en apesanteur ou dans l'eau.
	var wheel := Basis(_column, -_steer * WHEEL_TURN)
	set_bone_pose_rotation(Bone.WHEEL, wheel.get_rotation_quaternion())
	# Les épaules suivent le volant ; le buste bascule vers l'extérieur.
	var torso := Transform3D(
			Basis.from_euler(manner + Vector3(_tilt.x + stagger.y * 0.1, -_steer * 0.2 - _look * _style.look_torso + _glance * 0.15, _tilt.y + stagger.x * 0.12 + drifting * 0.05)),
			_joints[Bone.TORSO] + (_habit.lift + _shown.lift) * steady + Vector3(-_tilt.y * 0.12, bounce * 0.35 + breath * 0.004 + _float * 0.04 + _dive * 0.03 + drifting * 0.012, 0))
	set_bone_pose_position(Bone.TORSO, torso.origin)
	set_bone_pose_rotation(Bone.TORSO, torso.basis.get_rotation_quaternion())
	# Le regard va vers l'intérieur du virage, le poids de la tête la tire vers l'extérieur.
	var turn := maxf(_style.look_head, 1.6)
	manner = (_habit.head * (1.0 - _look) + _shown.head) * steady
	set_bone_pose_rotation(Bone.HEAD, Quaternion.from_euler(manner + Vector3(
			_tilt.x * 0.8 * _style.head_follow - bounce * 1.6 + breath * 0.012 + stagger.y * 0.3,
			clampf(-_steer * 0.45 * (1.0 - _look) - _look * _style.look_head + _glance + sin(_time * 0.9) * 0.18 * _float, -turn, turn) + _shown.spin,
			_tilt.y * _style.head_follow + stagger.x * 0.35 + drifting * 0.07)))
	# Lunettes relevées sur la route, baissées sur les yeux sous l'eau.
	set_bone_pose_rotation(Bone.GOGGLES, Quaternion(Vector3.RIGHT, -0.21 * _dive))
	set_bone_pose_position(Bone.GOGGLES, _joints[Bone.GOGGLES] - _joints[Bone.HEAD] + Vector3(0, 0, -0.045 * _dive))
	set_bone_pose_scale(Bone.TONGUE, Vector3.ONE * lerpf(0.12, 1.0, clampf(maxf(_habit.tongue, _shown.tongue), 0.0, 1.0)))
	for i: int in 2:
		set_bone_pose_rotation(Bone.WING_LEFT + i, Quaternion(Vector3.BACK, (i * 2 - 1) * (_habit.wings + _shown.wings)))
	_pose_arms(torso, wheel)


## Les oreilles (ou les yeux du crabe) suivent la tête avec retard : elles ballottent aux bosses, plient dans les virages et le vent.
func _pose_ears(delta: float, bounce: float) -> void:
	var height := bounce + _habit.lift.y + _shown.lift.y
	var rise := clampf((height - _height) / maxf(delta, 0.001), -2.0, 2.0)
	_height = height
	for i: int in 2:
		var side := i * 2 - 1
		var goal := _habit.ears[i] + _shown.ears[i] + Vector3(clampf(_kart.acceleration * 0.008, -0.25, 0.35), 0, rise * 0.35 - side * _tilt.y * 0.8)
		var steps := maxi(ceili(delta * 120.0), 1)
		for k: int in steps:
			_ear_speeds[i] += ((goal - _ears[i]) * _style.ear_stiffness - _ear_speeds[i] * _style.ear_damping) * delta / steps
			_ears[i] += _ear_speeds[i] * delta / steps
		_ears[i] = _ears[i].clampf(-1.5, 1.5)
		set_bone_pose_rotation(Bone.EAR_LEFT + i, Quaternion.from_euler(Vector3(_ears[i].x, -side * _ears[i].y, -side * _ears[i].z)))


func _mood() -> Array[float]:
	if _dizzy > 0.0:
		return KartFace.DAZED
	if _wince > 0.0:
		return KartFace.HURT
	match _act:
		DriverStyle.Act.ANGER: return KartFace.ANGRY
		DriverStyle.Act.JOY, DriverStyle.Act.TRICK: return KartFace.JOYFUL
		DriverStyle.Act.SULK: return KartFace.HURT
	if _dive > 0.4:
		return KartFace.DIVING
	if _glance_time > 0.0: # Les roues viennent de se replier.
		return KartFace.SURPRISED
	if _kart.boost.current or _kart.glide.is_open():
		return KartFace.THRILLED
	if _kart.drift.is_drifting() or _kart.locked or _act == DriverStyle.Act.ATTACK:
		return KartFace.FOCUSED
	return KartFace.CALM


## Les yeux devancent la tête vers la sortie du virage et balaient la piste ; ils roulent quand il est sonné.
func _gaze() -> Vector2:
	if _dizzy > 0.0:
		return Vector2(cos(_time * 11.0), sin(_time * 11.0)) * 0.3
	var glimpse := sin(floorf(_time * 1.3) * 12.9898) # Un nouveau point fixé toutes les 0,8 s.
	return Vector2(-_steer * 0.35 + signf(_glance) * minf(absf(_glance), 0.35) + glimpse * 0.07, -_tilt.x * 0.4 + glimpse * 0.03)


func _pose_arms(torso: Transform3D, wheel: Basis) -> void:
	for i: int in 2:
		var side := i * 2 - 1
		var bone := Bone.LEFT + i
		var free := _shown.free[i] * (1.0 - sqrt(_dizzy))
		var shoulder := _joints[bone] - _joints[Bone.TORSO]
		var grip := GRIP * Vector3(side, 1, 1)
		# Main au repos, puis main sur le volant tourné, vues depuis l'épaule.
		var rest := _joints[Bone.WHEEL] + grip - _joints[bone]
		var hand := torso.affine_inverse() * (_joints[Bone.WHEEL] + wheel * grip) - shoulder
		hand.y += (_habit.taps[i] + _shown.taps[i]) * (1.0 - free)
		hand = hand.lerp(Vector3(side * 0.32, 0.18 + 0.16 * sin(_time * 21.0 + side), 0.05), sqrt(_dizzy))
		var turn := Quaternion(rest.normalized(), hand.normalized())
		var stretch := clampf(hand.length() / rest.length(), 0.75, 1.3)
		var fold := Quaternion.IDENTITY
		if free > 0.004: # La main a quitté le volant : le coude plie.
			var bent := _bend(i, _shown.hands[i] * Vector3(side, 1, 1), _shown.elbows[i] * Vector3(side, 1, 1))
			turn = turn.slerp(bent[0], free)
			fold = fold.slerp(bent[1], free)
			stretch = lerpf(stretch, 1.0, free)
		set_bone_pose_rotation(bone, turn)
		set_bone_pose_scale(bone, Vector3.ONE * stretch)
		set_bone_pose_rotation(Bone.ELBOW_LEFT + i, fold)
		# Une pince s'ouvre dans son plan, autour de l'axe que tools/blender/pilotes.py donne aux mains.
		set_bone_pose_rotation(Bone.CLAW_LEFT + i, Quaternion(Vector3(0, _column.z, -_column.y), side * CLAW_OPEN * (_habit.claws[i] + _shown.claws[i])))


## Rotations de l'épaule et du coude qui mènent la main en `target`, vue de l'épaule ; le coude part vers `pole`.
func _bend(i: int, target: Vector3, pole: Vector3) -> Array[Quaternion]:
	var upper := _upper[i].length()
	var fore := _fore[i].length()
	var far := clampf(target.length(), maxf(absf(upper - fore) * 1.05, (upper + fore) * 0.3), (upper + fore) * 0.998)
	var way := target.normalized()
	var out := (pole - way * pole.dot(way)).normalized()
	var along := (upper * upper - fore * fore + far * far) / (2.0 * far)
	var elbow := way * along + out * sqrt(maxf(upper * upper - along * along, 0.0))
	var axis := out.cross(way).normalized()
	var new_arm := elbow.normalized()
	var old_arm := _upper[i].normalized()
	var turned := Basis(new_arm, axis, new_arm.cross(axis)) * Basis(old_arm, _hinge[i], old_arm.cross(_hinge[i])).transposed()
	return [turned.get_rotation_quaternion(), Quaternion(_hinge[i], elbow.angle_to(way * far - elbow) - _fold[i])]


## Chaque tiers suit le précédent avec retard : la queue fouette dans les virages et ondule ; elle se dresse en apesanteur.
func _pose_tail(delta: float, bounce: float) -> void:
	var speed := clampf(_kart.forward_speed / _kart.stats.max_speed, 0.0, 1.2)
	var adrift := maxf(_float, _dive)
	var rhythm := lerpf(lerpf(2.6, 7.5, speed), 2.4, adrift) * _style.tail_rate
	var amplitude := lerpf(lerpf(0.09, 0.05, speed), 0.2, adrift) * _style.tail_swing + _shown.tail_sway + (0.12 if _act in [DriverStyle.Act.JOY, DriverStyle.Act.TRICK] else 0.0)
	_tail_phase += rhythm * delta
	for i: int in 3:
		var goal := Vector2(0.1 * speed - bounce * 1.5 - 0.14 * _float - (0.0 if _kart.grounded else 0.1) - _shown.tail_lift, _tilt.y * 0.65 + sin(_tail_phase - i * 1.1) * amplitude)
		_tail[i] = _tail[i].lerp(goal, KartMath.damp_weight(11.0 - i * 3.0, delta))
		set_bone_pose_rotation(Bone.TAIL + i, Quaternion.from_euler(Vector3(_tail[i].x, 0, _tail[i].y)))
