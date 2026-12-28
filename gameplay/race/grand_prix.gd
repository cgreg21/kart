class_name GrandPrix
extends RefCounted
## Suite de courses avec classement par points. `current` survit au rechargement de la scène de course.

## [D] Barème de la référence pour douze participants.
const POINTS: Array[int] = [15, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]

static var current: GrandPrix

var round_index: int = 0
var points: Dictionary[String, int] = {}
## Noms du premier au dernier à l'arrivée précédente : c'est aussi la grille suivante [D].
var grid: Array[String] = []


func is_over() -> bool:
	return round_index >= TrackCatalog.BUILDERS.size()


## `order` : noms du premier au dernier.
func finish_round(order: Array[String]) -> void:
	for i: int in order.size():
		points[order[i]] = total(order[i]) + POINTS[i]
	grid = order
	round_index += 1


func total(racer_name: String) -> int:
	return points.get(racer_name, 0)


## Classement général ; à égalité, la dernière arrivée départage.
func standings() -> Array[String]:
	var order: Array[String] = grid.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool:
		return total(a) > total(b) or (total(a) == total(b) and grid.find(a) < grid.find(b)))
	return order
