class_name ItemCatalog
## Objets du jeu et probabilités de tirage. Valeurs estimées, à équilibrer.

enum Kind { TURBINE, PUCK, HORNET, JELLY, BUBBLE, WAVE }

const NAMES: Array[String] = ["Turbine", "Palet", "Frelon", "Gelée", "Bulle", "Onde"]
const COLORS: Array[Color] = [Color(1.0, 0.4, 0.15), Color(0.2, 0.9, 0.45), Color(1.0, 0.8, 0.1),
	Color(0.75, 0.3, 0.95), Color(0.35, 0.8, 1.0), Color(1.0, 0.95, 0.9)]
## Poids de chaque objet en tête et en queue de course ; interpolés entre les deux.
const FRONT_WEIGHTS: Array[float] = [0.0, 3.0, 0.0, 4.0, 3.0, 0.5]
const BACK_WEIGHTS: Array[float] = [5.0, 1.5, 3.0, 0.3, 0.5, 1.0]


## `standing` : 0 = premier, 1 = dernier.
static func draw(random: RandomNumberGenerator, standing: float) -> Kind:
	var weights := PackedFloat32Array()
	for i: int in Kind.size():
		weights.append(lerpf(FRONT_WEIGHTS[i], BACK_WEIGHTS[i], clampf(standing, 0.0, 1.0)))
	return random.rand_weighted(weights) as Kind
