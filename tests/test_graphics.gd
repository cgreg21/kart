extends TestCase
## Réglages graphiques : bornes, préréglages, application à la scène, menu.


func _reset() -> void:
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	Graphics.apply_all(get_tree())


func test_tables_match() -> void:
	for key: String in Graphics.CHOICES:
		check(key in GameSettings.DEFAULTS, "%s : valeur par défaut" % key)
		check(GameSettings.highest(key) == Graphics.CHOICES[key].size() - 1, "%s : borne" % key)
	check(Graphics.CHOICES["resolution"].size() == Graphics.RESOLUTIONS.size(), "résolutions")
	check(Graphics.CHOICES["quality"].size() == Graphics.HEIGHTS.size(), "nettetés")
	for key: String in Graphics.PRESET_VALUES:
		check(Graphics.PRESET_VALUES[key].size() == Graphics.PRESETS.size(), "%s : un par préréglage" % key)
		for value: int in Graphics.PRESET_VALUES[key]:
			check(value >= 0 and value <= GameSettings.highest(key), "%s : %d existe" % [key, value])


func test_render_height() -> void:
	GameSettings.values.resolution = 0
	check(Graphics.render_height(Vector2i(3072, 1920)) == 1920, "écran : celle de la fenêtre")
	GameSettings.values.resolution = 2
	check(Graphics.render_height(Vector2i(2560, 1440)) == 1080, "1080p en 16:9")
	check(Graphics.render_height(Vector2i(3072, 1920)) == 1200, "1080p en 16:10 : %d" % Graphics.render_height(Vector2i(3072, 1920)))
	check(Graphics.render_height(Vector2i(3440, 1440)) == 1080, "1080p en 21:9")
	_reset()


func test_presets() -> void:
	for i: int in Graphics.PRESETS.size():
		Graphics.use_preset(i)
		check(Graphics.preset() == i, "%s reconnu" % Graphics.PRESETS[i])
	GameSettings.values.glow = 2
	check(Graphics.preset() == -1, "valeur changée à la main : personnalisé")
	_reset()


func test_every_choice_applies() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.kart_count = 2
	add_child(race)
	await ticks(5)
	for key: String in Graphics.CHOICES:
		if key == "fullscreen":
			continue
		for value: int in Graphics.CHOICES[key].size():
			GameSettings.values[key] = value
			Graphics.apply_all(get_tree())
			await ticks(1)
		_reset()
	var sun := race.get_node("Daylight/Sun") as DirectionalLight3D
	var environment := (race.get_node("Daylight/Environment") as WorldEnvironment).environment
	Graphics.use_preset(0)
	GameSettings.values.shadows = 0
	Graphics.apply_all(get_tree())
	check(not sun.shadow_enabled and not environment.glow_enabled and race.camera_rig.camera.attributes == null, "tout coupé")
	Graphics.use_preset(3)
	Graphics.apply_all(get_tree())
	check(sun.shadow_enabled and environment.glow_enabled and race.camera_rig.camera.attributes != null, "tout actif")
	check(race.camera_rig.underwater.glow_enabled, "aussi sous l'eau")
	_reset()
	race.free()


func test_motion_blur_follows_speed() -> void:
	add_floor()
	var kart := add_kart()
	var rig := RacingCameraRig.new()
	rig.kart = kart
	rig.settings = load("res://resources/camera/default.tres")
	rig.underwater = load("res://resources/camera/underwater.tres")
	GameSettings.values.motion_blur = 1
	add_child(rig)
	var blur := rig.find_children("*", "SpeedBlur", true, false)[0] as SpeedBlur
	await seconds(0.3)
	check(not blur._veil.visible, "rien à l'arrêt")
	kart.velocity = kart.forward() * kart.stats.max_speed
	controls(kart).throttle = 1.0
	await seconds(0.3)
	check(blur._veil.visible, "visible à pleine vitesse")
	GameSettings.values.motion_blur = 0
	await seconds(0.1)
	check(not blur._veil.visible, "coupé par le réglage")
	_reset()


func test_menu_changes_settings() -> void:
	GameSettings.path = "user://test/graphics_%d.cfg" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(GameSettings.path.get_base_dir())
	var menu := GraphicsMenu.new()
	add_child(menu)
	menu.open()
	var shadows := menu._rows["shadows"]
	shadows.step(1)
	check(GameSettings.values.shadows == GameSettings.DEFAULTS.shadows + 1, "ombres réglées")
	check(menu._preset.value == Graphics.preset(), "préréglage affiché à jour")
	menu._preset.value = -1
	menu._preset.step(1)
	check(Graphics.preset() == 0 and shadows.value == GameSettings.values.shadows, "le préréglage met les lignes à jour")
	menu.close()
	GameSettings.values = GameSettings.DEFAULTS.duplicate()
	GameSettings.load_file()
	check(Graphics.preset() == 0, "enregistré")
	DirAccess.remove_absolute(GameSettings.path)
	menu.free()
	_reset()
