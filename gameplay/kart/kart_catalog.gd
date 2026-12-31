class_name KartCatalog
## Les treize karts. Chaque statistique est un niveau de 1 à 20 ; 10 redonne les réglages de base.
## [D] Les écarts relatifs entre niveaux viennent des tables de la référence (niveaux 1, 10 et 20,
## interpolés). [E] La répartition des niveaux par kart est propre au projet.
## Équilibre mesuré sur Riviera : un niveau de vitesse vaut 0,3 s au tour, deux à quatre fois plus que les autres.
## Accélération et maniabilité ne descendent pas sous 7 : en dessous, le kart est pénible à conduire.

const NAMES: Array[String] = ["K-01 Classic", "Flèche", "K-03 Volt", "Mastoc", "Rafale", "Dune",
	"Squale", "Venin", "Grappin", "Nocturne", "Abysse", "Escarbille", "Blizzard"]
const TAGLINES: Array[String] = ["Équilibré, facile à prendre en main", "Kart-fusée rapide, lent à relancer", "Électrique, léger et très vif",
	"Lourd et rapide, tourne large", "Faite pour le dérapage", "Tout-terrain qui se relance bien",
	"Agile et souple dans les virages", "Rapide, mord dans les dérapages", "Massif, ne se laisse pas pousser",
	"Léger et précis, file en silence", "Lourd, mais démarre et dérape bien", "Très rapide une fois lancée",
	"Élégant, généreux en mini-turbo"]
const STATS: Array[String] = ["Vitesse", "Accélération", "Poids", "Maniabilité", "Mini-turbo"]
const LEVELS: Array[Array] = [
	[10, 10, 10, 10, 10],
	[14, 8, 11, 8, 8],
	[7, 17, 3, 15, 13],
	[13, 10, 19, 8, 9],
	[9, 10, 8, 13, 16],
	[11, 13, 12, 11, 10],
	[10, 10, 8, 14, 11],
	[13, 8, 9, 10, 13],
	[12, 10, 18, 8, 10],
	[11, 11, 6, 14, 8],
	[11, 12, 16, 10, 11],
	[15, 8, 20, 7, 9],
	[11, 12, 9, 10, 13],
]

## Couleur du joueur, celle de la planche ; les adversaires gardent chacun la leur.
const LIVERIES: Dictionary[int, Color] = {1: Color(0.96, 0.43, 0.34), 2: Color(0.42, 0.21, 0.68), 3: Color(0.85, 0.46, 0.25), 4: Color(0.82, 0.19, 0.12),
	5: Color(0.96, 0.68, 0.1), 6: Color(0.05, 0.6, 0.5), 7: Color(0.1, 0.45, 0.22), 8: Color(0.6, 0.12, 0.15), 9: Color(0.38, 0.22, 0.6),
	10: Color(0.9, 0.2, 0.12), 11: Color(0.78, 0.34, 0.14), 12: Color(0.35, 0.6, 0.76)}

## [E] Échelle du kart et de son pilote aux niveaux de poids 1, 10 et 20 : du poids plume au poids lourd.
const SIZES := Vector3(0.8, 1.0, 1.16)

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


## Échelle du kart et de son pilote, selon son poids.
static func size(model: int) -> float:
	return ratio(LEVELS[model][2], SIZES.x, SIZES.y, SIZES.z)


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
	result.size = ratio(levels[2], SIZES.x, SIZES.y, SIZES.z)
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
