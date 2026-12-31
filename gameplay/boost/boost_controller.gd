class_name BoostController
extends Node
## Gère les boosts actifs. Règle unique : le plus rapide l'emporte, rien ne s'additionne.
## Redéclencher un boost prolonge au mieux sa durée jusqu'à sa valeur nominale.

signal boost_started(spec: BoostSpec)
signal boost_ended

## Boost dominant, ou null.
var current: BoostSpec = null

var _remaining: Dictionary[BoostSpec, float] = {}


func trigger(spec: BoostSpec) -> void:
	_remaining[spec] = maxf(_remaining.get(spec, 0.0), spec.duration)
	_refresh()
	if current == spec:
		boost_started.emit(spec)


func step(delta: float) -> void:
	if _remaining.is_empty():
		return
	for spec: BoostSpec in _remaining.keys():
		_remaining[spec] -= delta
		if _remaining[spec] <= 0.0:
			_remaining.erase(spec)
	_refresh()
	if current == null:
		boost_ended.emit()


## Interrompt un boost avant la fin de sa durée.
func cancel(spec: BoostSpec) -> void:
	if _remaining.erase(spec):
		_refresh()
		if current == null:
			boost_ended.emit()


## Boosts en cours et temps restants, pour les rendre après un déplacement qui les efface.
func saved() -> Dictionary[BoostSpec, float]:
	return _remaining.duplicate()


func restore(remaining_times: Dictionary[BoostSpec, float]) -> void:
	_remaining = remaining_times
	_refresh()


func reset() -> void:
	var was_active := is_active()
	_remaining.clear()
	current = null
	if was_active:
		boost_ended.emit()


func is_active() -> bool:
	return current != null


func remaining() -> float:
	return _remaining.get(current, 0.0) if current else 0.0


func speed_multiplier() -> float:
	return current.speed_multiplier if current else 1.0


func _refresh() -> void:
	current = null
	for spec: BoostSpec in _remaining:
		if current == null or spec.speed_multiplier > current.speed_multiplier:
			current = spec
