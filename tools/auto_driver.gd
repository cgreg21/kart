class_name AutoDriver
extends CommandSource
## Pilote automatique de test : vise un point du tracé et dérape dans les virages serrés.
## Sert à valider la piste en headless ; ce n'est pas l'IA de course.

var kart: KartController
var tracker: RouteTracker
@export var use_drift: bool = true

var _drifting: bool = false


func fill(command: KartCommand, _delta: float) -> void:
	var speed := maxf(kart.forward_speed, 0.0)
	var near := _angle_to(8.0 + speed * 0.35)
	var far := _angle_to(12.0 + speed * 0.9)
	command.throttle = 1.0
	command.brake = 0.0
	command.steer = clampf(near * 3.0, -1.0, 1.0)

	var can_drift := use_drift and kart.surface() != null and not kart.surface().antigravity
	if not _drifting:
		_drifting = can_drift and kart.grounded and absf(far) > deg_to_rad(24.0) and signf(near) == signf(far) \
				and absf(command.steer) > 0.35 and speed > kart.stats.max_speed * 0.7
	elif kart.drift.is_drifting():
		# Sens déjà fixé : le stick ne fait plus que resserrer ou élargir.
		var direction := kart.drift.direction
		command.steer = clampf(direction * (near * direction - deg_to_rad(12.0)) * 5.0, -1.0, 1.0)
		_drifting = can_drift and far * direction > deg_to_rad(7.0)
	elif kart.drift.state != DriftController.State.HOP and kart.command.drift:
		_drifting = false
	command.drift = _drifting


func reset() -> void:
	_drifting = false


## Angle signé (rad, positif à droite) vers le tracé, `distance` mètres plus loin.
func _angle_to(distance: float) -> float:
	var target := tracker.builder.samples[tracker.distance_ahead(tracker.index, distance)].origin
	var offset := (target - kart.global_position).slide(kart.up())
	return -kart.forward().signed_angle_to(offset, kart.up())
