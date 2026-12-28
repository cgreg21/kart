class_name GlideController
extends Node
## Vol plané. Une GlidePad arme le planeur ; il se déploie dès que le kart quitte le sol
## et se replie au contact. Calcule les vitesses visées, le KartController les applique.

signal deployed
signal folded

## Durée pendant laquelle le planeur reste armé après la plaque.
const ARM_TIME := 1.5

var stats: KartStats
var active: bool = false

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
		deployed.emit()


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
	if active:
		active = false
		folded.emit()
