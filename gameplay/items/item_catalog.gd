class_name ItemCatalog
## Objets du jeu et probabilités de tirage. Valeurs estimées, à équilibrer.

enum Kind { TURBINE, PUCK, HORNET, JELLY, BUBBLE, WAVE, TRIO, BOMB, COMET, MAGNET, STORM, GHOST, BOOMERANG, SPRING, INK, MIMIC, GIANT, TORNADO, ICE, SWAP, SHARK, ANVIL, DIZZY,
	CHILI, SNOWBALL, HOURGLASS }

const NAMES: Array[String] = ["Turbine", "Palet", "Frelon", "Gelée", "Bulle", "Onde", "Trio", "Pétard", "Comète", "Aimant", "Orage", "Fantôme",
	"Boomerang", "Ressort", "Encre", "Caisse piégée",
	"Géant", "Tornade", "Givre", "Échange", "Requin", "Enclume", "Vertige", "Piment", "Boule de neige", "Sablier"]
const COLORS: Array[Color] = [Color(1.0, 0.4, 0.15), Color(0.2, 0.9, 0.45), Color(1.0, 0.8, 0.1),
	Color(0.75, 0.3, 0.95), Color(0.35, 0.8, 1.0), Color(1.0, 0.95, 0.9),
	Color(0.45, 1.0, 0.6), Color(1.0, 0.35, 0.2), Color(1.0, 0.5, 0.8), Color(0.35, 0.55, 1.0), Color(0.68, 0.6, 1.0), Color(0.85, 0.92, 1.0),
	Color(1.0, 0.58, 0.12), Color(1.0, 0.3, 0.32), Color(0.62, 0.3, 0.92), Color(0.85, 0.2, 0.7),
	Color(0.5, 1.0, 0.3), Color(0.72, 0.84, 1.0), Color(0.45, 0.85, 1.0), Color(0.2, 0.95, 0.85),
	Color(0.25, 0.6, 1.0), Color(0.62, 0.68, 0.85), Color(1.0, 0.85, 0.25),
	Color(1.0, 0.3, 0.12), Color(0.82, 0.93, 1.0), Color(1.0, 0.76, 0.32)]
## Poids de chaque objet en tête et en queue de course ; interpolés entre les deux.
const FRONT_WEIGHTS: Array[float] = [0.0, 3.0, 0.0, 4.0, 3.0, 0.5, 0.8, 1.2, 0.0, 0.0, 0.0, 0.5, 1.2, 1.2, 0.0, 2.0,
	0.0, 0.0, 2.0, 0.0, 0.0, 0.0, 1.2,
	0.0, 2.2, 1.5]
const BACK_WEIGHTS: Array[float] = [8.5, 1.5, 3.0, 0.3, 0.5, 1.0, 1.5, 1.0, 2.0, 2.0, 0.6, 1.0, 1.5, 0.7, 1.0, 0.3,
	1.5, 1.2, 0.4, 1.0, 1.6, 0.8, 0.8,
	2.5, 0.2, 0.4]


## `standing` : 0 = premier, 1 = dernier.
static func draw(random: RandomNumberGenerator, standing: float) -> Kind:
	var weights := PackedFloat32Array()
	for i: int in Kind.size():
		weights.append(lerpf(FRONT_WEIGHTS[i], BACK_WEIGHTS[i], clampf(standing, 0.0, 1.0)))
	return random.rand_weighted(weights) as Kind
