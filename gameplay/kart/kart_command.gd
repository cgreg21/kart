class_name KartCommand
extends RefCounted
## Commandes d'un kart pour un pas physique. Joueur, IA et relecture produisent la même chose.

var throttle: float = 0.0
var brake: float = 0.0
## -1 = gauche, +1 = droite.
var steer: float = 0.0
var drift: bool = false
## Assiette du planeur : -1 = piquer, +1 = cabrer.
var pitch: float = 0.0


func to_array() -> Array:
	return [throttle, brake, steer, 1.0 if drift else 0.0, pitch]


func from_array(values: Array) -> void:
	throttle = values[0]
	brake = values[1]
	steer = values[2]
	drift = values[3] > 0.5
	pitch = values[4] if values.size() > 4 else 0.0 # Absent des anciens enregistrements.
