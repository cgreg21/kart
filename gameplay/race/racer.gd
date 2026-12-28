class_name Racer
extends RefCounted
## Un participant : kart, progression et résultat.

var name: String
var kart: KartController
var tracker: RouteTracker
var ai: AIController
var is_player: bool = false
## Indice dans KartCatalog.
var model: int = 0
var color: Color = Color.WHITE
var rank: int = 1
## Négatif tant que l'arrivée n'est pas franchie.
var finish_time: float = -1.0
var respawns: int = 0
## Durée d'appui sur l'accélérateur avant le signal de départ.
var start_hold: float = 0.0
var stuck_time: float = 0.0


## Distance de classement, en échantillons de piste. Négative avant la ligne au premier tour.
func progress() -> int:
	return tracker.lap * tracker.builder.samples.size() + tracker.index


func has_finished() -> bool:
	return finish_time >= 0.0
