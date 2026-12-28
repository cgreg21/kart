class_name PlayerInput
extends CommandSource
## Traduit l'InputMap en KartCommand, pour stick analogique ou clavier.

@export_range(0.0, 0.5, 0.01) var deadzone: float = 0.12
## Exposant de la courbe du stick : 1 = linéaire, plus grand = plus fin au centre.
@export_range(0.5, 3.0, 0.05) var curve_exponent: float = 1.25
@export_range(1.0, 60.0, 0.5, "suffix:/s") var analog_response: float = 28.0
## Le clavier est lissé davantage pour rester dosable.
@export_range(1.0, 60.0, 0.5, "suffix:/s") var digital_response: float = 11.0
@export var auto_accelerate: bool = false

var _steer: float = 0.0
var _digital: bool = true


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		if event.is_action("steer_left") or event.is_action("steer_right"):
			_digital = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > deadzone:
		_digital = false


func fill(command: KartCommand, delta: float) -> void:
	var raw := Input.get_action_raw_strength("steer_right") - Input.get_action_raw_strength("steer_left")
	var target := KartMath.stick_response(clampf(raw, -1.0, 1.0), deadzone, curve_exponent)
	_steer = KartMath.damp(_steer, target, digital_response if _digital else analog_response, delta)
	if absf(_steer - target) < 0.002:
		_steer = target
	command.steer = _steer
	command.brake = 1.0 if Input.is_action_pressed("brake_reverse") else 0.0
	command.throttle = 1.0 if Input.is_action_pressed("accelerate") or (auto_accelerate and command.brake == 0.0) else 0.0
	command.pitch = KartMath.stick_response(Input.get_action_raw_strength("glide_up")
			- Input.get_action_raw_strength("glide_down"), deadzone, curve_exponent)
	command.use_item = Input.is_action_pressed("use_item")
	command.look_back = Input.is_action_pressed("look_back")
	command.drift = Input.is_action_pressed("drift")


func reset() -> void:
	_steer = 0.0
