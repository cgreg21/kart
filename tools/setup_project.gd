extends SceneTree
## Écrit la configuration du projet (InputMap, pas physique, couches) dans project.godot.
## À relancer uniquement pour restaurer les valeurs par défaut :
##   godot --headless --path . --script res://tools/setup_project.gd

func _init() -> void:
	_setting("application/run/main_scene", "res://ui/menu/main_menu.tscn")
	_setting("physics/common/physics_ticks_per_second", 120)
	_setting("physics/common/max_physics_steps_per_frame", 16)
	_setting("physics/common/physics_interpolation", true)
	_setting("physics/3d/physics_engine", "Jolt Physics")
	_setting("layer_names/3d_physics/layer_1", "track")
	_setting("layer_names/3d_physics/layer_2", "walls")
	_setting("layer_names/3d_physics/layer_3", "karts")
	_setting("display/window/size/viewport_width", 1280)
	_setting("display/window/size/viewport_height", 720)
	_setting("display/window/stretch/mode", "canvas_items")
	_setting("display/window/stretch/aspect", "expand") # Pas de bandes noires en 16:10.
	# Rendu réglé pour un GPU intégré ; mesures dans docs/ARCHITECTURE.md (tools/benchmark.sh).
	_setting("rendering/renderer/rendering_method", "mobile")
	_setting("application/config/features", PackedStringArray(["4.8", "Mobile"]))
	_setting("autoload/RenderScale", "*res://core/render_scale.gd")
	_setting("autoload/SoundSwitch", "*res://core/sound_switch.gd")
	_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_2X)
	_setting("rendering/lights_and_shadows/directional_shadow/size", 2048)
	_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality", RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	_setting("debug/gdscript/warnings/untyped_declaration", 1)

	# Touches physiques : la position WASD devient ZQSD sur un clavier AZERTY.
	_action("accelerate", [_key(KEY_W), _key(KEY_UP), _button(JOY_BUTTON_A)])
	_action("brake_reverse", [_key(KEY_S), _key(KEY_DOWN), _button(JOY_BUTTON_B)])
	# Zone morte nulle : la vraie zone morte est réglable dans PlayerInput.
	_action("steer_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0), _button(JOY_BUTTON_DPAD_LEFT)], 0.0)
	_action("steer_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0), _button(JOY_BUTTON_DPAD_RIGHT)], 0.0)
	_action("drift", [_key(KEY_SPACE), _key(KEY_SHIFT), _button(JOY_BUTTON_RIGHT_SHOULDER), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)], 0.5)
	# Planeur : freiner ne sert pas en vol, la même touche cabre.
	_action("glide_up", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)], 0.0)
	_action("glide_down", [_key(KEY_Q), _axis(JOY_AXIS_LEFT_Y, -1.0)], 0.0)
	_action("use_item", [_key(KEY_E), _button(JOY_BUTTON_LEFT_SHOULDER), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)], 0.5)
	_action("look_back", [_key(KEY_C), _button(JOY_BUTTON_Y)])
	_action("pause", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])
	_action("mute", [_letter(KEY_M), _button(JOY_BUTTON_RIGHT_STICK)])
	# Menus : Godot ne donne aucun bouton de manette à ces deux actions, seulement aux directions.
	_action("ui_accept", [_letter(KEY_ENTER), _letter(KEY_KP_ENTER), _letter(KEY_SPACE), _button(JOY_BUTTON_A)], 0.5)
	_action("ui_cancel", [_letter(KEY_ESCAPE), _button(JOY_BUTTON_B)], 0.5)
	# Outils de développement.
	_action("debug_reset", [_key(KEY_R), _button(JOY_BUTTON_BACK)])
	_action("debug_next_section", [_key(KEY_PAGEDOWN), _button(JOY_BUTTON_DPAD_UP)])
	_action("debug_prev_section", [_key(KEY_PAGEUP), _button(JOY_BUTTON_DPAD_DOWN)])
	_action("debug_hud", [_key(KEY_F1)])
	_action("debug_variant_1", [_key(KEY_F2)])
	_action("debug_variant_2", [_key(KEY_F3)])
	_action("debug_variant_3", [_key(KEY_F4)])
	_action("debug_variant_4", [_key(KEY_F7)])
	_action("debug_record", [_key(KEY_F5)])
	_action("debug_replay", [_key(KEY_F6)])
	_action("debug_autopilot", [_key(KEY_F8)])
	_lay_out_buses()
	quit(ProjectSettings.save())


## Master porte un limiteur ; World réunit moteurs et effets, avec un filtre actif seulement sous l'eau. Music a le sien.
func _lay_out_buses() -> void:
	while AudioServer.bus_count > 1:
		AudioServer.remove_bus(1)
	while AudioServer.get_bus_effect_count(0) > 0:
		AudioServer.remove_bus_effect(0, 0)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for bus: Array in [["World", "Master"], ["Engines", "World"], ["Effects", "World"], ["Music", "Master"]]:
		var index := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(index, bus[0])
		AudioServer.set_bus_send(index, bus[1])
	var muffled := AudioEffectLowPassFilter.new()
	muffled.cutoff_hz = 600.0
	AudioServer.add_bus_effect(1, muffled)
	AudioServer.set_bus_effect_enabled(1, 0, false)
	var softened := AudioEffectLowPassFilter.new()
	softened.cutoff_hz = 900.0
	AudioServer.add_bus_effect(4, softened)
	AudioServer.set_bus_effect_enabled(4, 0, false)
	ResourceSaver.save(AudioServer.generate_bus_layout(), "res://default_bus_layout.tres")


func _setting(path: String, value: Variant) -> void:
	ProjectSettings.set_setting(path, value)


func _action(action: String, events: Array, deadzone: float = 0.2) -> void:
	_setting("input/" + action, {"deadzone": deadzone, "events": events})


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.device = -1
	return event


## Selon la lettre imprimée et non la position : la touche M change de place en AZERTY.
func _letter(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.device = -1
	return event


func _button(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.device = -1
	return event


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = -1
	return event
