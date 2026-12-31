class_name RouteGuide
extends RefCounted
## Point qui file le long de la route, vides compris, et choisit sa branche aux fourches. Guide la Tornade, le Requin et, à contresens, la Boule de neige.

## Distance (m) du point visé : assez loin pour arrondir les virages.
const LOOK := 5.0
## Points du tracé après l'entrée d'une fourche où l'on peut encore changer de route.
const FORK_REACH := 26

var track: RibbonBuilder
## Autre route empruntée à une fourche, et point visé sur la route suivie.
var fork: RibbonBuilder.Cut
var index: int = 0
## Position sur l'axe de la route, et point visé.
var center: Vector3
var goal: Transform3D

var _owner: KartController
## 1 dans le sens de la course, -1 à contresens.
var _way: int = 1


func _init(kart: KartController, tracker: RouteTracker, at: Vector3, way: int = 1) -> void:
	_owner = kart
	_way = way
	track = tracker.builder
	fork = tracker.route if tracker.route and tracker.route.paved else null
	index = tracker.route_index if fork else tracker.index
	center = at
	goal = _point(index)


func advance(distance: float) -> void:
	for i: int in 8:
		if center.distance_to(_point(index).origin) > LOOK:
			break
		_step_on()
	goal = _point(index)
	center = center.move_toward(goal.origin, distance)


## Route d'un seul tenant autour du point visé : un kart lâché ici ne tombe pas dans un vide.
func is_steady() -> bool:
	var count := _samples().size()
	for i: int in range(index - 6, index + 26):
		if fork and (i < 0 or i + 1 >= count):
			return false # Trop près d'un raccord.
		if _point(i).origin.distance_to(_point(i + 1).origin) > RibbonBuilder.STEP * 2.0:
			return false
	return true


func _samples() -> Array[Transform3D]:
	return fork.path.samples if fork else track.samples


func _point(at: int) -> Transform3D:
	var samples := _samples()
	return samples[posmod(at, samples.size())]


## Point suivant ; à l'entrée d'une fourche, prend la route où roulent le plus de karts devant.
func _step_on() -> void:
	index += _way
	if fork:
		if index < 0 or index >= fork.path.samples.size():
			index = (fork.first if index < 0 else fork.last) % track.samples.size()
			fork = null
		return
	index = posmod(index, track.samples.size())
	for other: RibbonBuilder.Cut in track.forks:
		var inside := index - other.first if _way > 0 else other.last - index
		if inside > 0 and inside <= FORK_REACH and _votes(other) > 0:
			fork = other
			index = clampi(other.path_index(index), 0, other.path.samples.size() - 1)
			return


## Karts proches engagés sur cette autre route, moins ceux restés sur la principale.
func _votes(other: RibbonBuilder.Cut) -> int:
	var votes := 0
	for node: Node in _owner.get_tree().get_nodes_in_group("karts"):
		var kart := node as KartController
		var place := kart.items.tracker
		if kart != _owner and place and kart.global_position.distance_to(center) < 90.0 and (place.index - index) * _way > 0 \
				and place.index > other.first and place.index < other.last:
			votes += 1 if place.route == other else -1
	return votes
