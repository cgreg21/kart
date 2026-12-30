class_name KartCatalog
## Les six karts. Chaque statistique est un niveau de 1 à 20 ; 10 redonne les réglages de base.
## [D] Les écarts relatifs entre niveaux viennent des tables de la référence (niveaux 1, 10 et 20,
## interpolés). [E] La répartition des niveaux par kart est propre au projet.

const NAMES: Array[String] = ["K-01 Classic", "Flèche", "K-03 Volt", "Mastoc", "Rafale", "Dune"]
const TAGLINES: Array[String] = ["Équilibré en tout, avec Niko au volant", "Kart-fusée rapide, lent à relancer", "Électrique et très vif, avec Zap au volant",
	"Lourd et rapide, tourne large", "Faite pour le dérapage", "Tout-terrain qui se relance bien"]
const STATS: Array[String] = ["Vitesse", "Accélération", "Poids", "Maniabilité", "Mini-turbo"]
const LEVELS: Array[Array] = [
	[10, 10, 10, 10, 10],
	[15, 5, 11, 6, 6],
	[6, 18, 3, 17, 14],
	[15, 8, 19, 5, 8],
	[9, 9, 8, 13, 17],
	[10, 15, 14, 11, 9],
]

## Couleur du joueur, celle de la planche ; les adversaires gardent chacun la leur.
const LIVERIES: Dictionary[int, Color] = {1: Color(0.96, 0.43, 0.34), 2: Color(0.42, 0.21, 0.68), 4: Color(0.82, 0.19, 0.12)}

static var _cache: Dictionary[int, KartStats] = {}


## Couleur du kart quand c'est le joueur qui le conduit.
static func livery(model: int, usual: Color) -> Color:
	return LIVERIES.get(model, usual)


static func stats(model: int) -> KartStats:
	var base := preload("res://resources/kart_stats/default.tres") as KartStats
	if model == 0:
		return base
	if model not in _cache:
		_cache[model] = _derive(base, LEVELS[model])
	return _cache[model]


## Valeur d'une table au niveau donné, rapportée à celle du niveau 10.
static func ratio(level: float, low: float, middle: float, high: float) -> float:
	var value := remap(level, 1.0, 10.0, low, middle) if level < 10.0 else remap(level, 10.0, 20.0, middle, high)
	return value / middle


static func _derive(base: KartStats, levels: Array) -> KartStats:
	var result := base.duplicate() as KartStats
	result.max_speed *= ratio(levels[0], 7.525, 7.75, 8.0)
	result.acceleration_response *= ratio(levels[1], 0.0055, 0.01, 0.016)
	result.acceleration_limit *= ratio(levels[1], 0.035, 0.08, 0.13)
	result.weight *= ratio(levels[2], 10.0, 29.0, 80.0)
	var steering := ratio(levels[3], 0.0065, 0.011, 0.014)
	result.steer_rate_low *= steering
	result.steer_rate_high *= steering
	var drifting := ratio(levels[3], 0.0145, 0.019, 0.022)
	result.drift_rate_wide *= drifting
	result.drift_rate_neutral *= drifting
	result.drift_rate_tight *= drifting
	var thresholds := [[280.0, 256.0, 200.0], [590.0, 542.0, 430.0], [900.0, 828.0, 660.0]]
	var lengths := [[21.0, 30.0, 40.0], [72.0, 90.0, 110.0], [123.0, 150.0, 180.0]]
	var turbos: Array[BoostSpec] = []
	var charges: PackedFloat32Array = [] # duplicate() partage les tableaux : on en crée un neuf.
	for i: int in base.mini_turbos.size():
		charges.append(base.charge_thresholds[i] * ratio(levels[4], thresholds[i][0], thresholds[i][1], thresholds[i][2]))
		var turbo := base.mini_turbos[i].duplicate() as BoostSpec
		turbo.duration *= ratio(levels[4], lengths[i][0], lengths[i][1], lengths[i][2])
		turbo.speed_multiplier *= ratio(levels[4], 1.055, 1.1, 1.15)
		turbos.append(turbo)
	result.mini_turbos = turbos
	result.charge_thresholds = charges
	return result
