class_name KartFace
extends RefCounted
## Expressions du visage : mâchoire, coins de la bouche, sourcils, paupières et regard. Os posés par KartDriver.

## Ouverture de la bouche, coins relevés, sourcils levés, sourcils froncés (négatif : inquiets), paupières baissées.
const CALM: Array[float] = [0.5, 0.2, 0.0, 0.0, 0.0]
const FOCUSED: Array[float] = [0.08, 0.1, -0.5, 0.8, 0.22]
const THRILLED: Array[float] = [1.1, 1.0, 0.8, 0.0, 0.0]
const JOYFUL: Array[float] = [1.15, 1.0, 1.0, -0.3, 0.12]
const ANGRY: Array[float] = [0.55, -0.9, -0.9, 1.2, 0.2]
const SURPRISED: Array[float] = [1.25, -0.6, 1.3, -0.4, 0.0]
const DAZED: Array[float] = [0.9, -1.0, 0.7, -1.2, 0.4]
const HURT: Array[float] = [0.25, -1.0, -0.8, -0.9, 1.0]
## Joues gonflées, bouche fermée : il retient son souffle.
const DIVING: Array[float] = [0.0, -0.2, 0.7, -0.3, 0.0]

## Course de la mâchoire (m), la même que MOUTH dans tools/blender/niko.py.
const JAW_TRAVEL := 0.062
const CORNER_TRAVEL := 0.022
const BROW_TRAVEL := 0.014
const BROW_TILT := 0.28
## Angle (rad) qui rentre les paupières sous l'arcade ; à 0 elles sont fermées.
const LIDS_OPEN := 1.95
const BLINK_TIME := 0.16
## Temps moyen entre deux clignements, estimé.
const BLINK_EVERY := 2.8

var _skeleton: Skeleton3D
var _values: Array[float] = CALM.duplicate()
var _blink: float = 0.0
var _next_blink: float = randf_range(0.5, BLINK_EVERY)
var _gaze := Vector2.ZERO


func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	animate(0.0, CALM, Vector2.ZERO)


## `gaze` : direction des yeux (rad), x positif à gauche, y positif vers le haut.
func animate(delta: float, mood: Array[float], gaze: Vector2) -> void:
	for i: int in _values.size():
		_values[i] = KartMath.damp(_values[i], mood[i], 13.0, delta)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = BLINK_EVERY * randf_range(0.4, 1.6)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, delta / BLINK_TIME)
	_gaze = _gaze.lerp(gaze.clamp(Vector2(-0.42, -0.25), Vector2(0.42, 0.25)), KartMath.damp_weight(18.0, delta))
	_show(clampf(maxf(_values[4], sin(_blink * PI)), 0.0, 1.0))


## Applique l'expression. `shut` : paupières, clignement compris, de 0 (ouvertes) à 1.
func _show(shut: float) -> void:
	_shift(KartDriver.Bone.JAW, (1.0 - _values[0]) * JAW_TRAVEL)
	_shift(KartDriver.Bone.CORNERS, (_values[1] - 1.0) * CORNER_TRAVEL)
	_skeleton.set_bone_pose_rotation(KartDriver.Bone.LIDS, Quaternion(Vector3.RIGHT, LIDS_OPEN * (1.0 - shut)))
	for side: int in [-1, 1]:
		var brow := KartDriver.Bone.BROW_LEFT if side < 0 else KartDriver.Bone.BROW_RIGHT
		_shift(brow, _values[2] * BROW_TRAVEL)
		_skeleton.set_bone_pose_rotation(brow, Quaternion(Vector3.BACK, side * _values[3] * BROW_TILT))
		_skeleton.set_bone_pose_rotation(KartDriver.Bone.EYE_LEFT if side < 0 else KartDriver.Bone.EYE_RIGHT, Quaternion.from_euler(Vector3(_gaze.y, _gaze.x, 0)))


func _shift(bone: KartDriver.Bone, up: float) -> void:
	_skeleton.set_bone_pose_position(bone, _skeleton.get_bone_rest(bone).origin + Vector3.UP * up)
