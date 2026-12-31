class_name DriverPose
extends RefCounted
## Pose qu'un DriverStyle ajoute à la conduite : angles en radians, droite et gauche dans l'ordre [gauche, droite].
## Dans les angles : x bascule vers l'arrière, y tourne vers la gauche, z penche vers la gauche.

## Buste : angles ajoutés, et déplacement (m).
var torso := Vector3.ZERO
var lift := Vector3.ZERO
var head := Vector3.ZERO
## Tours de tête complets (rad) : appliqués sans adoucissement.
var spin: float = 0.0
## Main voulue depuis l'épaule (m, x > 0 vers l'extérieur) et part de ce geste : 0 sur le volant, 1 libre.
var hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var free: Array[float] = [0.0, 0.0]
## Direction du coude, x > 0 vers l'extérieur.
var elbows: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Main décollée du volant (m), sans le lâcher.
var taps: Array[float] = [0.0, 0.0]
## Oreilles, ou yeux du crabe : x couchées en arrière, y tournées vers l'extérieur, z tombant vers l'extérieur.
var ears: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Pinces : 0 au repos, 1 grandes ouvertes, négatif fermées.
var claws: Array[float] = [0.0, 0.0]
## Ailes relevées (rad).
var wings: float = 0.0
## Langue sortie, de 0 à 1.
var tongue: float = 0.0
## Queue : relevée (rad), et ampleur ajoutée à ses battements.
var tail_lift: float = 0.0
var tail_sway: float = 0.0

## Mesures du pilote (m) : longueur du bras, épaule droite vue du cou, bouche vue du cou.
var arm: float = 0.5
var shoulder := Vector3(0.2, -0.05, 0.0)
var mouth := Vector3(0, 0.12, -0.24)


func clear() -> void:
	torso = Vector3.ZERO
	lift = Vector3.ZERO
	head = Vector3.ZERO
	spin = 0.0
	wings = 0.0
	tongue = 0.0
	tail_lift = 0.0
	tail_sway = 0.0
	for i: int in 2:
		free[i] = 0.0
		elbows[i] = Vector3(0.7, -0.8, 0.2)
		taps[i] = 0.0
		ears[i] = Vector3.ZERO
		claws[i] = 0.0


## Main tendue vers `way`, en longueurs de bras depuis l'épaule. `i` : 0 à gauche, 1 à droite.
func reach(i: int, way: Vector3, elbow := Vector3(0.7, -0.8, 0.2)) -> void:
	hands[i] = way * arm
	free[i] = 1.0
	elbows[i] = elbow


## Main posée en `point` (m) vu du cou, x > 0 du côté de cette main.
func touch(i: int, point: Vector3, elbow := Vector3(0.7, -0.8, 0.2)) -> void:
	hands[i] = point - shoulder
	free[i] = 1.0
	elbows[i] = elbow


func both_ears(angles: Vector3) -> void:
	ears[0] += angles
	ears[1] += angles


## Rejoint `goal` en douceur ; une main qui quitte le volant part droit vers son but.
func follow(goal: DriverPose, weight: float) -> void:
	torso = torso.lerp(goal.torso, weight)
	lift = lift.lerp(goal.lift, weight)
	head = head.lerp(goal.head, weight)
	spin = goal.spin if goal.spin != 0.0 else lerpf(wrapf(spin, -PI, PI), 0.0, weight)
	wings = lerpf(wings, goal.wings, weight)
	tongue = lerpf(tongue, goal.tongue, weight)
	tail_lift = lerpf(tail_lift, goal.tail_lift, weight)
	tail_sway = lerpf(tail_sway, goal.tail_sway, weight)
	for i: int in 2:
		if goal.free[i] > 0.0:
			var fresh := free[i] < 0.02
			hands[i] = goal.hands[i] if fresh else hands[i].lerp(goal.hands[i], weight)
			elbows[i] = goal.elbows[i] if fresh else elbows[i].lerp(goal.elbows[i], weight)
		free[i] = lerpf(free[i], goal.free[i], weight)
		taps[i] = lerpf(taps[i], goal.taps[i], weight)
		ears[i] = ears[i].lerp(goal.ears[i], weight)
		claws[i] = lerpf(claws[i], goal.claws[i], weight)
