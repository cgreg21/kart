class_name PicoFigure
extends Node3D
## Corps animé de Pico : squelette posé à chaque image, rotors, tambour du treuil, gyrophare, paupières.
## Pico (pico.gd) le déplace et lui dit ce qu'il vit ; ici, rien ne touche au jeu.

## Repères du modèle (tools/blender/pico.py et « ANCRAGE pico » de retopo.py), à l'échelle du modèle.
const WINCH := Vector3(0, 0.86, -0.578)
const ROTOR := Vector3(0.962, 1.83, 0.35)
const ROTOR_RADIUS := 0.29
const DRUM := Vector3(0, 1.2, -0.485)
const DRUM_SIZE := Vector2(0.142, 0.3)
const BEACON := Vector3(0, 2.56, 0.02)
## Angles en radians. Aileron levé pour saluer, battement du salut.
const WAVE := 1.65
const WAVE_BEAT := 0.4

## Ce que vit Pico : vitesse et accélération dans son repère, câble déroulé (m/s, négatif s'il s'enroule).
var velocity: Vector3
var pull: Vector3
var reeling: float = 0.0
## Regard : tangage et lacet de la tête.
var gaze: Vector2
## Salut, effort et cri, de 0 à 1.
var waving: float = 0.0
var effort: float = 0.0
var calling: float = 0.0
## Panneau de demi-tour tenu à deux ailerons, de 0 (rangé) à 1.
var sign_up: float = 0.0
## Pirouette du départ, en tours.
var spin: float = 0.0

var _skeleton: Skeleton3D
var _joints: Dictionary[StringName, int] = {}
var _lids := ShaderMaterial.new()
var _drum: ShaderMaterial
var _sign: Node3D
var _light := OmniLight3D.new()
var _glow: MeshInstance3D
var _time: float = 0.0
var _crank: float = 0.0
var _gaze: Vector2
var _wave: float = 0.0
var _effort: float = 0.0
var _call: float = 0.0
var _lean: Vector3
var _thrust: Vector3
## Pattes : balancement et sa vitesse.
var _feet: Vector2
var _feet_speed: Vector2
var _sign_rest: Transform3D
var _signing: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 1.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # Poses recalculées à chaque image.
	_skeleton = KartSculpt.skeleton("pico")
	_skeleton.position = -WINCH
	add_child(_skeleton)
	for bone: int in _skeleton.get_bone_count():
		_joints[StringName(_skeleton.get_bone_name(bone))] = bone
	_lids.shader = preload("res://gameplay/race/pico_lids.gdshader")
	_lids.set_shader_parameter("paupieres", load(KartSculpt.FOLDER + "pico_paupieres.png"))
	for part: Node in _skeleton.get_children():
		if part is MeshInstance3D:
			(part as MeshInstance3D).material_override.next_pass = _lids
	for side: float in [-1.0, 1.0]:
		_add_blades(side)
	_add_drum()
	_sign = _hold(&"CORPS")
	_sign.add_child(KartSculpt.instance("pico_panneau", Color.WHITE))
	_sign_rest = _sign.transform
	_add_beacon()


## Prêt pour un nouveau sauvetage : aucun reste du précédent.
func reset() -> void:
	_wave = 0.0
	_signing = 0.0
	_effort = 0.0
	_call = 0.0
	_lean = Vector3.ZERO
	_thrust = Vector3.ZERO
	_feet = Vector2.ZERO
	_feet_speed = Vector2.ZERO
	_gaze = gaze


func _process(delta: float) -> void:
	_time += delta
	_crank += reeling * 5.0 * delta
	_gaze = _gaze.lerp(gaze, KartMath.damp_weight(12.0, delta))
	_wave = KartMath.damp(_wave, waving, 14.0, delta)
	_effort = KartMath.damp(_effort, effort, 12.0, delta)
	_call = KartMath.damp(_call, calling, 16.0, delta)
	_lean = _lean.lerp(velocity * 0.010 + pull * 0.004, KartMath.damp_weight(9.0, delta))
	_thrust = _thrust.lerp(pull.limit_length(40.0), KartMath.damp_weight(14.0, delta))
	_signing = KartMath.damp(_signing, sign_up, 11.0, delta)
	_place_body()
	_show_sign()
	_pose_head(delta)
	_pose_wings()
	_pose_nacelles()
	_pose_feet(delta)
	_turn(&"QUEUE", Vector3(0.12 * sin(_time * 7.0), 0.45 * sin(_time * 13.0), 0))
	_drum.set_shader_parameter("turn", _crank * 0.35)
	_glow.visible = fmod(_time, 0.36) < 0.18
	_light.light_energy = 2.5 if _glow.visible else 0.0


## Il flotte, penche dans le sens du vol et s'étire comme un ressort sous la charge.
func _place_body() -> void:
	var tremble := _effort * 0.012 * sin(_time * 55.0)
	position = Vector3(0.03 * sin(_time * 3.1) + tremble, 0.05 * sin(_time * 5.3), 0)
	rotation = Vector3(clampf(_lean.z, -0.35, 0.35), spin * TAU, clampf(-_lean.x, -0.35, 0.35) + 0.04 * sin(_time * 3.1))
	var stretch := 1.0 + 0.025 * sin(_time * 5.3 + 0.9) + 0.07 * _effort
	_skeleton.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))
	_skeleton.position = -WINCH * _skeleton.scale


## Il brandit le panneau et l'agite par à-coups.
func _show_sign() -> void:
	_sign.visible = _signing > 0.02
	if not _sign.visible:
		return
	var shake := sin(_time * 19.0) * smoothstep(0.35, 0.8, sin(_time * 4.2))
	var grip := Vector3(0, 1.46, -0.6)
	var turned := Basis.from_euler(Vector3(0.10, 0, 0.13 * shake)) * Basis.from_scale(Vector3.ONE * maxf(_signing, 0.01))
	_sign.transform = _sign_rest * Transform3D(turned, grip - turned * grip + Vector3.UP * 0.05 * absf(shake))


func _pose_head(delta: float) -> void:
	var sway := 0.05 * sin(_time * 2.3)
	# La tête reste d'aplomb quand le corps penche ; au salut, elle s'incline.
	_turn(&"TETE", Vector3(_gaze.x - rotation.x * 0.5 + 0.04 * sin(_time * 5.3 + 0.6), _gaze.y + sway, -rotation.z * 0.6 - 0.2 * _wave))
	_turn(&"BEC", Vector3(lerpf(0.05, -0.2 - 0.12 * sin(_time * 24.0), _call), 0, 0))
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(0.9, 2.6)
		_blink = 1.0
	_blink = maxf(_blink - delta / 0.16, 0.0)
	var shut := maxf(sin(_blink * PI), 0.32 * _effort) # Il plisse les yeux dans l'effort.
	_lids.set_shader_parameter("shut", Vector2(maxf(shut, smoothstep(0.55, 0.9, _wave) * float(fmod(_time, 1.0) < 0.6)), shut)) # Clin d'œil.


## Les ailerons moulinent aux manivelles, l'un après l'autre ; le droit salue.
func _pose_wings() -> void:
	var busy := clampf(absf(reeling) * 0.4, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var phase := _crank + (PI if side > 0.0 else 0.0)
		var pose := Vector3(0.30 * sin(phase) * busy + 0.06 * sin(_time * 5.3) - 0.12 * _effort, 0, side * (0.12 * cos(phase) * busy + 0.05 + 0.10 * _effort))
		if side > 0.0:
			pose = pose.lerp(Vector3(0.15, 0, WAVE + WAVE_BEAT * sin(_time * 17.0)), _wave)
		else:
			pose.z -= 0.5 * _wave
		if _wave < 0.5:
			pose = pose.lerp(Vector3(0.12 + 0.06 * sin(_time * 19.0) * smoothstep(0.35, 0.8, sin(_time * 4.2)), 0, side * 0.10), _signing)
		_turn(&"AILE_D" if side > 0.0 else &"AILE_G", pose)


## Les nacelles s'inclinent vers là où il accélère, à contre-pied l'une de l'autre pour tourner.
func _pose_nacelles() -> void:
	for side: float in [-1.0, 1.0]:
		var pose := Vector3(clampf(_thrust.z * 0.02, -0.55, 0.55) + side * 0.05 * sin(_time * 3.7), 0, clampf(-_thrust.x * 0.015, -0.4, 0.4) + side * (0.06 + 0.04 * sin(_time * 5.3)))
		_turn(&"NACELLE_D" if side > 0.0 else &"NACELLE_G", pose)


## Les pattes pendent, traînent derrière le vol et pédalent un peu.
func _pose_feet(delta: float) -> void:
	delta = minf(delta, 0.05)
	var wanted := Vector2(clampf(-_thrust.z * 0.03 - velocity.z * 0.02, -0.8, 0.8), clampf(_thrust.x * 0.03, -0.5, 0.5))
	_feet_speed += ((wanted - _feet) * 90.0 - _feet_speed * 7.0) * delta
	_feet += _feet_speed * delta
	var paddle := 0.16 + 0.25 * _effort + 0.2 * _wave
	for side: float in [-1.0, 1.0]:
		_turn(&"PATTE_D" if side > 0.0 else &"PATTE_G", Vector3(_feet.x + side * paddle * sin(_time * 11.0), 0, _feet.y))


func _turn(bone: StringName, angles: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(_joints[bone], _skeleton.get_bone_rest(_joints[bone]).basis.get_rotation_quaternion() * Quaternion.from_euler(angles))


## Support fixé à un os, dont les enfants se placent dans le repère du modèle.
func _hold(bone: StringName) -> Node3D:
	var holder := BoneAttachment3D.new()
	_skeleton.add_child(holder)
	holder.bone_name = bone
	var origin := Node3D.new()
	origin.transform = _skeleton.get_bone_global_rest(_joints[bone]).affine_inverse()
	holder.add_child(origin)
	return origin


func _add_blades(side: float) -> void:
	var blades := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * ROTOR_RADIUS * 2.0
	blades.mesh = disc
	var material := ShaderMaterial.new()
	material.shader = preload("res://gameplay/race/pico_rotor.gdshader")
	material.set_shader_parameter("way", side)
	blades.material_override = material
	blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blades.position = ROTOR * Vector3(side, 1, 1)
	_hold(&"NACELLE_D" if side > 0.0 else &"NACELLE_G").add_child(blades)


## Tour de câble qui tourne devant celui, figé, du modèle.
func _add_drum() -> void:
	var drum := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = DRUM_SIZE.x
	mesh.bottom_radius = DRUM_SIZE.x
	mesh.height = DRUM_SIZE.y
	mesh.radial_segments = 20
	mesh.rings = 0
	mesh.cap_top = false
	mesh.cap_bottom = false
	_drum = ShaderMaterial.new()
	_drum.shader = preload("res://gameplay/race/pico_drum.gdshader")
	mesh.material = _drum
	drum.mesh = mesh
	drum.position = DRUM
	drum.rotation.z = PI / 2.0
	_hold(&"CORPS").add_child(drum)


func _add_beacon() -> void:
	var head := _hold(&"TETE")
	_glow = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.albedo_texture = Puffs.radial([0.0, 0.25, 1.0], [Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	material.albedo_color = Color(1.0, 0.55, 0.1)
	quad.material = material
	_glow.mesh = quad
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.position = BEACON
	head.add_child(_glow)
	_light.light_color = Color(1.0, 0.55, 0.15)
	_light.omni_range = 7.0
	_light.position = BEACON + Vector3.UP * 0.4
	head.add_child(_light)
