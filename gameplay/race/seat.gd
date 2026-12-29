class_name Seat
extends RefCounted
## Place d'un joueur en multijoueur local : sa commande et son kart.

const MAX := 4

## PlayerInput.KEYBOARD, ou numéro de manette.
var device: int
## Indice dans KartCatalog.
var model: int


func _init(seat_device: int, seat_model: int = 0) -> void:
	device = seat_device
	model = seat_model


func device_name() -> String:
	return "Clavier" if device == PlayerInput.KEYBOARD else "Manette %d" % (device + 1)


## Partage de l'écran, en parts de sa taille : côte à côte à deux, en quarts à trois ou quatre.
static func areas(count: int) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for i: int in count:
		if count <= 2:
			result.append(Rect2(float(i) / count, 0, 1.0 / count, 1))
		else:
			result.append(Rect2(i % 2 * 0.5, i / 2 * 0.5, 0.5, 0.5))
	return result
