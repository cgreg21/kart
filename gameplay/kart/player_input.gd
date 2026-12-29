class_name PlayerInput
extends CommandSource
## Traduit l'InputMap en KartCommand, pour stick analogique ou clavier.

## Toutes les commandes à la fois : partie à un joueur.
const ANY := -2
const KEYBOARD := -1

## ANY, KEYBOARD ou numéro de manette.
@export var device: int = ANY

@export_range(0.0, 0.5, 0.01) var deadzone: float = 0.12
## Exposant de la courbe du stick : 1 = linéaire, plus grand = plus fin au centre.
@export_range(0.5, 3.0, 0.05) var curve_exponent: float = 1.25
@export_range(1.0, 60.0, 0.5, "suffix:/s") var analog_response: float = 28.0
## Le clavier est lissé davantage pour rester dosable.
@export_range(1.0, 60.0, 0.5, "suffix:/s") var digital_response: float = 11.0
@export var auto_accelerate: bool = false

var _steer: float = 0.0
var _digital: bool = true


## Commande d'où vient un événement ; ANY si ce n'est ni le clavier ni une manette.
static func source(event: InputEvent) -> int:
	if event is InputEventKey:
		return KEYBOARD
	return event.device if event is InputEventJoypadButton or event is InputEventJoypadMotion else ANY


func owns(event: InputEvent) -> bool:
	return device == ANY or source(event) == device


func _input(event: InputEvent) -> void:
	if not owns(event):
		return
	if event is InputEventKey or event is InputEventJoypadButton:
		if event.is_action("steer_left") or event.is_action("steer_right"):
			_digital = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > deadzone:
		_digital = false


func fill(command: KartCommand, delta: float) -> void:
	var raw := _strength("steer_right") - _strength("steer_left")
	var target := KartMath.stick_response(clampf(raw, -1.0, 1.0), deadzone, curve_exponent)
	_steer = KartMath.damp(_steer, target, digital_response if _digital else analog_response, delta)
	if absf(_steer - target) < 0.002:
		_steer = target
	command.steer = _steer
	command.brake = 1.0 if _held("brake_reverse") else 0.0
	command.throttle = 1.0 if _held("accelerate") or (auto_accelerate and command.brake == 0.0) else 0.0
	command.pitch = KartMath.stick_response(_strength("glide_up") - _strength("glide_down"), deadzone, curve_exponent)
	command.use_item = _held("use_item")
	command.look_back = looks_back()
	command.drift = _held("drift")


func reset() -> void:
	_steer = 0.0


func looks_back() -> bool:
	return _held("look_back")


func _held(action: StringName) -> bool:
	if device == ANY:
		return Input.is_action_pressed(action)
	return _strength(action) > maxf(InputMap.action_get_deadzone(action), 0.01)


## Input mélange toutes les manettes : à plusieurs, on relit les mêmes touches sur la seule commande du joueur.
func _strength(action: StringName) -> float:
	if device == ANY:
		return Input.get_action_raw_strength(action)
	var strength := 0.0
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			if device == KEYBOARD:
				var key := event as InputEventKey
				var down := Input.is_physical_key_pressed(key.physical_keycode) if key.physical_keycode != KEY_NONE else Input.is_key_pressed(key.keycode)
				strength = maxf(strength, 1.0 if down else 0.0)
		elif device == KEYBOARD:
			continue
		elif event is InputEventJoypadButton:
			strength = maxf(strength, 1.0 if Input.is_joy_button_pressed(device, (event as InputEventJoypadButton).button_index) else 0.0)
		elif event is InputEventJoypadMotion:
			var motion := event as InputEventJoypadMotion
			strength = maxf(strength, Input.get_joy_axis(device, motion.axis) * signf(motion.axis_value))
	return strength
