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
var use_item: bool = false
var look_back: bool = false


func to_array() -> Array:
	return [throttle, brake, steer, 1.0 if drift else 0.0, pitch,
		1.0 if use_item else 0.0, 1.0 if look_back else 0.0]


func from_array(values: Array) -> void:
	throttle = values[0]
	brake = values[1]
	steer = values[2]
	drift = values[3] > 0.5
	# Champs absents des anciens enregistrements.
	pitch = values[4] if values.size() > 4 else 0.0
	use_item = values.size() > 5 and values[5] > 0.5
	look_back = values.size() > 6 and values[6] > 0.5
