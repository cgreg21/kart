extends TestCase
## Fluidité, orientation et indépendance au framerate de la caméra.


func _rig(kart: KartController) -> RacingCameraRig:
	var rig := RacingCameraRig.new()
	rig.kart = kart
	rig.settings = load("res://resources/camera/default.tres")
	add_child(rig)
	rig.set_process(false)
	return rig


## Même scénario physique, caméra échantillonnée à 30, 60 et 120 images/s.
func test_same_result_at_30_60_120_fps() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var rigs: Array[RacingCameraRig] = []
	for i: int in 3:
		rigs.append(_rig(kart))
	controls(kart).steer = 1.0
	controls(kart).drift = true
	var worst := 0.0
	for tick: int in range(1, 241):
		await ticks(1)
		for i: int in 3:
			var stride := [4, 2, 1][i] as int
			if tick % stride == 0:
				rigs[i].step(stride / 120.0, kart.global_transform, false)
		if tick % 4 == 0:
			worst = maxf(worst, rigs[0].global_position.distance_to(rigs[2].global_position))
	print("       écart caméra 30 / 120 FPS : %.3f m" % worst)
	check(worst < 0.25, "écart %.3f m" % worst)


func test_behind_kart_and_look_back() -> void:
	add_floor()
	var kart := add_kart()
	var rig := _rig(kart)
	await ticks(10)
	rig.step(0.016, kart.global_transform, false)
	check(rig.global_position.z > kart.global_position.z + 3.0, "derrière le kart")
	rig.step(0.0, kart.global_transform, true)
	check(rig.global_position.z < kart.global_position.z - 3.0, "vue arrière instantanée")
	check((-rig.global_basis.z).z > 0.8, "regarde vers l'arrière")


func test_boost_widens_fov_then_returns() -> void:
	add_floor()
	var kart: KartController = await add_fast_kart()
	var rig := _rig(kart)
	for i: int in 60:
		await ticks(1)
		rig.step(1.0 / 120.0, kart.global_transform, false)
	var normal := rig.camera.fov
	kart.boost.trigger(load("res://resources/boosts/pad.tres"))
	for i: int in 60:
		await ticks(1)
		rig.step(1.0 / 120.0, kart.global_transform, false)
	check(rig.camera.fov > normal + 5.0, "FOV élargi : %.1f -> %.1f" % [normal, rig.camera.fov])
	for i: int in 480:
		await ticks(1)
		rig.step(1.0 / 120.0, kart.global_transform, false)
	check_near(rig.camera.fov, normal, 0.6, "FOV revenu")


## Sur un tour complet, l'image ne saute jamais, y compris dans la boucle et au plafond.
func test_smooth_over_full_lap() -> void:
	var lab := (load("res://tracks/physics_lab/physics_lab.tscn") as PackedScene).instantiate() as PhysicsLab
	add_child(lab)
	lab.camera_rig.set_process(false)
	lab.set_autopilot(true)
	var result := {"turn": 0.0, "place": "", "hidden": 0, "previous": lab.camera_rig.global_basis}
	await drive_one_lap(lab, _watch_camera.bind(lab, result))
	print("       rotation max : %.0f °/s (%s), images sans kart visible : %d" % [result.turn, result.place, result.hidden])
	check(result.turn < 260.0, "rotation %.0f °/s dans %s" % [result.turn, result.place])
	check(result.hidden == 0, "kart hors champ %d images" % result.hidden)


func _watch_camera(lab: PhysicsLab, result: Dictionary) -> void:
	var rig := lab.camera_rig
	rig.step(1.0 / 120.0, lab.kart.global_transform, false)
	var previous: Basis = result.previous
	var turn := rad_to_deg(previous.get_rotation_quaternion().angle_to(rig.global_basis.get_rotation_quaternion())) * 120.0
	if turn > result.turn:
		result.turn = turn
		result.place = lab.tracker.segment_name()
	result.previous = rig.global_basis
	var local := rig.global_transform.affine_inverse() * lab.kart.global_position
	var limit := tan(deg_to_rad(rig.camera.fov / 2.0)) * -local.z
	if local.z > -1.0 or absf(local.y) > limit or absf(local.x) > limit * 1.7:
		result.hidden += 1
