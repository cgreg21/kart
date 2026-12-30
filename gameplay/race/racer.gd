class_name Racer
extends RefCounted
## Un participant : kart, progression et résultat.

const NOWHERE := -1000000

var name: String
var kart: KartController
var tracker: RouteTracker
var ai: AIController
var is_player: bool = false
## Place du joueur, de 0 à 3.
var seat: int = 0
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
## Meilleure progression atteinte, et temps passé sans la dépasser.
var furthest: int = NOWHERE
var idle_time: float = 0.0
## Temps passé tourné à contresens, et Pico venu le signaler (null sinon).
var wrong_way_time: float = 0.0
var guide: Pico


## Après une téléportation, la progression repart du nouveau point.
func forget_progress() -> void:
	furthest = NOWHERE
	idle_time = 0.0


## Distance de classement, en échantillons de piste. Négative avant la ligne au premier tour.
func progress() -> int:
	return tracker.lap * tracker.builder.samples.size() + tracker.index


func has_finished() -> bool:
	return finish_time >= 0.0
