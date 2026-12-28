extends TestCase
## Vrais événements clavier et manette, à travers l'InputMap.

const ACTIONS := ["accelerate", "brake_reverse", "steer_left", "steer_right", "drift", "use_item", "look_back", "pause", "mute"]


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	_send(event)


func _stick(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	_send(event)


func _sample(input: PlayerInput, duration: float) -> KartCommand:
	var command := KartCommand.new()
	for i: int in roundi(duration * 120.0):
		input.fill(command, 1.0 / 120.0)
	return command


func test_every_action_has_keyboard_and_gamepad() -> void:
	for action: String in ACTIONS:
		var events := InputMap.action_get_events(action)
		check(events.any(func(e: InputEvent) -> bool: return e is InputEventKey), action + " : clavier")
		check(events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton or e is InputEventJoypadMotion), action + " : manette")


func test_keyboard() -> void:
	var input := PlayerInput.new()
	add_child(input)
	_key(KEY_W, true)
	_key(KEY_A, true)
	_key(KEY_SPACE, true)
	var early := _sample(input, 0.03)
	check(early.steer < -0.05 and early.steer > -0.6, "montée progressive : %.2f" % early.steer)
	var command := _sample(input, 0.6)
	check(command.throttle == 1.0 and command.drift, "accélération et dérapage")
	check_near(command.steer, -1.0, 0.001, "gauche à fond")
	for code: Key in [KEY_W, KEY_A, KEY_SPACE]:
		_key(code, false)
	command = _sample(input, 0.8)
	check(command.steer == 0.0 and command.throttle == 0.0 and not command.drift, "tout relâché")


func test_analog_stick() -> void:
	var input := PlayerInput.new()
	add_child(input)
	_stick(0.08)
	check(_sample(input, 0.5).steer == 0.0, "zone morte")
	_stick(0.5)
	var half := _sample(input, 0.5).steer
	check(half > 0.2 and half < 0.5, "demi-course dosable : %.2f" % half)
	_stick(1.0)
	check_near(_sample(input, 0.5).steer, 1.0, 0.001, "pleine course")
	_stick(0.0)
