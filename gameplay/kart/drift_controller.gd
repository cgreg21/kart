class_name DriftController
extends Node
## Machine à états du dérapage et charge des mini-turbos. Ne déplace rien : le
## KartController lit la vitesse de lacet, l'adhérence et l'angle de glisse calculés ici.
## Les angles et vitesses de lacet sont positifs vers la droite, comme `steer`.

enum State { NORMAL, HOP, ENGAGE, DRIFT, RECOVER }

signal hopped
signal drift_started(direction: int)
signal charge_level_changed(level: int)
signal drift_released(level: int)
signal drift_cancelled

## Le contact avec le sol n'est pas encore rompu juste après l'impulsion du saut.
const HOP_MIN_TIME := 0.06

var stats: KartStats
var state: State = State.NORMAL
var direction: int = 0
var charge: float = 0.0
## 0 = aucun, 1 = bleu, 2 = orange, 3 = violet.
var level: int = 0
## Angle du châssis par rapport à la trajectoire (rad).
var slip_angle: float = 0.0

var _time: float = 0.0
var _was_held: bool = false


func step(delta: float, steer: float, held: bool, grounded: bool, speed_ratio: float) -> void:
	var pressed := held and not _was_held
	_was_held = held
	_time += delta
	match state:
		State.NORMAL, State.RECOVER:
			if pressed and grounded:
				direction = 0
				_enter(State.HOP)
				hopped.emit()
			elif state == State.RECOVER and _time >= stats.drift_recover_time:
				_enter(State.NORMAL)
		State.HOP:
			_step_hop(steer, held, grounded, speed_ratio)
		State.ENGAGE, State.DRIFT:
			if not held:
				_release()
			elif speed_ratio < stats.drift_keep_speed_ratio:
				cancel()
			else:
				_step_charge(delta, steer)
				if state == State.ENGAGE and _time >= stats.drift_engage_time:
					_enter(State.DRIFT)
	slip_angle = KartMath.damp(slip_angle, _target_slip(steer), stats.drift_angle_response, delta)


func is_drifting() -> bool:
	return state == State.ENGAGE or state == State.DRIFT


## Vitesse de lacet (rad/s), à partir de celle de la conduite normale.
func yaw_rate(steer: float, normal_rate: float) -> float:
	if not is_drifting():
		return normal_rate
	var drift_rate := direction * deg_to_rad(KartMath.lerp3(
			stats.drift_rate_wide, stats.drift_rate_neutral, stats.drift_rate_tight, steer * direction))
	return lerpf(normal_rate, drift_rate, _engagement())


func grip() -> float:
	if is_drifting():
		return stats.drift_grip
	if state == State.RECOVER:
		return lerpf(stats.drift_grip, stats.grip, clampf(_time / stats.drift_recover_time, 0.0, 1.0))
	return stats.grip


func cancel() -> void:
	if state == State.HOP:
		_enter(State.NORMAL)
	elif is_drifting():
		clear_charge()
		_enter(State.RECOVER)
		drift_cancelled.emit()


func reset() -> void:
	clear_charge()
	_enter(State.NORMAL)
	direction = 0
	slip_angle = 0.0
	_was_held = false


func _step_hop(steer: float, held: bool, grounded: bool, speed_ratio: float) -> void:
	if not held:
		_enter(State.NORMAL)
		return
	# Le dernier sens choisi avant le contact au sol est retenu.
	if absf(steer) >= stats.drift_steer_threshold:
		direction = int(signf(steer))
	if not grounded or _time < HOP_MIN_TIME:
		return
	if direction != 0 and speed_ratio >= stats.drift_min_speed_ratio:
		clear_charge()
		_enter(State.ENGAGE)
		drift_started.emit(direction)
	elif _time >= stats.drift_direction_window:
		_enter(State.NORMAL)


func _step_charge(delta: float, steer: float) -> void:
	var fast := steer * direction >= stats.charge_fast_threshold
	charge = minf(charge + (stats.charge_rate_fast if fast else stats.charge_rate_slow) * delta,
			stats.charge_thresholds[-1])
	var new_level := 0
	for threshold: float in stats.charge_thresholds:
		if charge >= threshold:
			new_level += 1
	if new_level != level:
		level = new_level
		charge_level_changed.emit(level)


func _release() -> void:
	var released_level := level
	clear_charge()
	_enter(State.RECOVER)
	drift_released.emit(released_level)


## Vide la charge du mini-turbo sans arrêter le dérapage : elle se refait depuis le début.
func clear_charge() -> void:
	charge = 0.0
	if level != 0:
		level = 0
		charge_level_changed.emit(0)


func _enter(new_state: State) -> void:
	state = new_state
	_time = 0.0


func _engagement() -> float:
	return smoothstep(0.0, stats.drift_engage_time, _time) if state == State.ENGAGE else 1.0


func _target_slip(steer: float) -> float:
	if state == State.HOP:
		return direction * deg_to_rad(stats.drift_angle_wide) # Le châssis pivote dès le saut.
	if not is_drifting():
		return 0.0
	return direction * deg_to_rad(KartMath.lerp3(
			stats.drift_angle_wide, stats.drift_angle_neutral, stats.drift_angle_tight, steer * direction))
