class_name GlideController
extends Node
## Vol plané. Une GlidePad arme le planeur ; le kart plane dès qu'il quitte le sol, l'aile s'ouvre
## un peu après, le temps d'une figure, et se replie au contact. Calcule les vitesses visées, le KartController les applique.

signal deployed
signal folded

## Durée pendant laquelle le planeur reste armé après la plaque.
const ARM_TIME := 1.5
## Mesuré sur vidéo : l'aile s'ouvre 33 à 34 images après le bord de la rampe.
const OPEN_DELAY := 0.55

var stats: KartStats
var active: bool = false
## Durée du vol en cours.
var flight: float = 0.0

var _armed: float = 0.0


func arm() -> void:
	_armed = ARM_TIME


func step(delta: float, grounded: bool, over_the_edge: bool) -> void:
	_armed = maxf(_armed - delta, 0.0)
	if grounded:
		_fold()
	elif over_the_edge and _armed > 0.0 and not active:
		_armed = 0.0
		active = true
	elif active:
		var was_open := is_open()
		flight += delta
		if is_open() and not was_open:
			deployed.emit()


func is_open() -> bool:
	return active and flight >= OPEN_DELAY


func reset() -> void:
	_armed = 0.0
	_fold()


## `pitch` : -1 = piquer, +1 = cabrer.
func next_vertical_speed(speed: float, pitch: float, delta: float) -> float:
	var target := -KartMath.lerp3(stats.glide_sink_dive, stats.glide_sink, stats.glide_sink_climb, pitch)
	return KartMath.damp(speed, target, stats.glide_vertical_response, delta)


func speed_factor(pitch: float) -> float:
	return stats.glide_speed_ratio * (1.0 - pitch * stats.glide_pitch_speed)


func _fold() -> void:
	flight = 0.0
	if active:
		active = false
		folded.emit()
