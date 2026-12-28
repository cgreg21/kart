class_name Difficulty
extends RefCounted
## Niveau des adversaires. Ils gardent la physique et les objets du joueur : seules leurs décisions changent.
## Valeurs estimées, réglées par simulation (docs/ROADMAP.md).

enum Level { EASY, NORMAL, HARD }

const NAMES: Array[String] = ["Facile", "Normal", "Difficile"]

## Part de la vitesse maximale : x loin devant le joueur, y à sa hauteur ou derrière lui.
var pace := Vector2(0.88, 0.97)
## Retard au départ accéléré (s) ; en dessous de -2, pas de boost.
var start_delay := Vector2(-1.2, -0.2)
## Attente avant d'utiliser un objet (s).
var item_delay := Vector2(1.0, 4.0)
## Chance de voir un piège à temps.
var vigilance: float = 0.6
var seeks_boxes: bool = true
var uses_shortcuts: bool = true


static func level(index: Level) -> Difficulty:
	var result := Difficulty.new()
	match index:
		Level.EASY:
			result.pace = Vector2(0.8, 0.91)
			result.start_delay = Vector2(-2.6, -1.4)
			result.item_delay = Vector2(3.0, 7.0)
			result.vigilance = 0.2
			result.seeks_boxes = false
			result.uses_shortcuts = false
		Level.HARD:
			result.pace = Vector2(0.95, 1.0)
			result.start_delay = Vector2(-0.4, -0.1)
			result.item_delay = Vector2(0.6, 2.0)
			result.vigilance = 0.95
	return result
