class_name EngineClass
## Cylindrée : vitesse de tous les karts, joueurs compris, et niveau des adversaires qui va avec.
## [E] Rapports de vitesse estimés, réglés par simulation sur Riviera ; les réglages de base sont ceux de 150cc.

enum Level { CC50, CC100, CC150, CC200 }

const NAMES: Array[String] = ["50cc", "100cc", "150cc", "200cc"]
const TAGLINES: Array[String] = ["Balade tranquille, pour découvrir", "Bonne allure, adversaires corrects", "La vraie course, sans cadeau", "Très rapide : il faut freiner !"]
const COLORS: Array[Color] = [Color(0.03, 0.68, 0.71), Color(0.96, 0.66, 0.05), Color(0.95, 0.42, 0.04), Color(0.8, 0.08, 0.06)]
const RATIOS: Array[float] = [0.8, 0.9, 1.0, 1.22]
const RIVALS: Array[Difficulty.Level] = [Difficulty.Level.EASY, Difficulty.Level.NORMAL, Difficulty.Level.HARD, Difficulty.Level.HARD]
## Réglage du menu : suivre la cylindrée, ou imposer un niveau.
const RIVAL_CHOICES: Array[String] = ["Automatique", "Facile", "Normal", "Difficile"]
## Part de la vitesse gagnée que suit la direction au-delà de 150cc : à 200cc, les virages s'élargissent.
const STEERING := 0.75

static var _cache: Dictionary[KartStats, Array] = {}


## Niveau des adversaires pour cette cylindrée ; `choice` : indice dans RIVAL_CHOICES.
static func rivals(level: Level, choice: int) -> Difficulty.Level:
	return RIVALS[level] if choice == 0 else (choice - 1) as Difficulty.Level


## Réglages d'un kart à cette cylindrée. La gravité suit le carré de la vitesse et les vitesses verticales la vitesse :
## un saut garde ainsi la même longueur, et aucun vide ne devient infranchissable.
static func tune(stats: KartStats, level: Level) -> KartStats:
	if level == Level.CC150:
		return stats
	if stats not in _cache:
		_cache[stats] = [null, null, null, null]
	if _cache[stats][level] == null:
		_cache[stats][level] = _derive(stats, RATIOS[level])
	return _cache[stats][level]


static func _derive(stats: KartStats, ratio: float) -> KartStats:
	var result := stats.duplicate() as KartStats
	for key: StringName in [&"max_speed", &"acceleration_limit", &"hop_speed", &"max_fall_speed", &"glide_sink_dive", &"glide_sink", &"glide_sink_climb",
			&"glide_vertical_response", &"glide_steer_rate", &"gravity_response", &"ground_align_response", &"air_align_response"]:
		result.set(key, stats.get(key) * ratio)
	result.gravity *= ratio * ratio
	if ratio > 1.0: # Moins vite, le kart garde toute sa direction : il n'en est que plus facile.
		var steering := lerpf(1.0, ratio, STEERING)
		for key: StringName in [&"steer_rate_low", &"steer_rate_high", &"drift_rate_wide", &"drift_rate_neutral", &"drift_rate_tight", &"drift_angle_response", &"grip", &"drift_grip"]:
			result.set(key, stats.get(key) * steering)
	return result
