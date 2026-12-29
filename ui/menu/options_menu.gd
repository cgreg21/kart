class_name OptionsMenu
extends MenuList
## Options communes au menu principal et à la pause. Tout s'applique aussitôt ; `closed` enregistre.

signal closed
## Ouvre les graphismes avancés ; le menu qui contient les options s'en charge.
signal graphics_asked

var _fullscreen: MenuChoice


func _init() -> void:
	super(560.0)
	var steps: PackedStringArray = []
	for i: int in GameSettings.VOLUME_STEPS + 1:
		steps.append("%d %%" % (i * 100 / GameSettings.VOLUME_STEPS))
	_add_setting("Volume général", "volume", steps, GameSettings.apply_volumes)
	_add_setting("Musique", "music", steps, GameSettings.apply_volumes)
	_add_setting("Moteurs", "engines", steps, GameSettings.apply_volumes)
	_add_setting("Effets", "effects", steps, GameSettings.apply_volumes)
	_fullscreen = _add_setting("Plein écran", "fullscreen", PackedStringArray(Graphics.CHOICES["fullscreen"]),
			func() -> void: Graphics.apply_fullscreen(get_window()))
	add_action("Graphismes avancés", graphics_asked.emit)
	add_action("Retour", close)


func close() -> void:
	GameSettings.save_file()
	hide()
	closed.emit()


func open() -> void:
	# La fenêtre a pu changer d'état sans passer par ce menu.
	GameSettings.values.fullscreen = int(get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN])
	_fullscreen.value = GameSettings.values.fullscreen
	super()


func _add_setting(label: String, key: String, names: PackedStringArray, apply: Callable) -> MenuChoice:
	return add_choice(label, names, GameSettings.values[key], func(value: int) -> void:
		GameSettings.values[key] = value
		apply.call())
