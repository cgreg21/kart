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


func test_first_launch_suits_the_adapter() -> void:
	check(Graphics.suggested(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU) == Graphics.PRESETS.find("Bas"), "GPU intégré : Bas")
	check(Graphics.suggested(RenderingDevice.DEVICE_TYPE_CPU) == Graphics.PRESETS.find("Très bas"), "sans GPU : Très bas")
	check(Graphics.suggested(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU) == Graphics.PRESETS.find("Élevé"), "carte dédiée : Élevé")


func test_menu_order_covers_every_value() -> void:
	for key: String in Graphics.ORDER:
		var sorted := Graphics.ORDER[key].duplicate()
		sorted.sort()
		check(sorted == range(Graphics.CHOICES[key].size()), "%s : chaque valeur une fois" % key)
	var heights := Graphics.ORDER["quality"].map(func(value: int) -> int: return Graphics.HEIGHTS[value])
	check(range(1, heights.size()).all(func(i: int) -> bool: return heights[i] > heights[i - 1]), "nettetés de la plus basse à la plus haute")


func test_light_details() -> void:
	var race := (load("res://gameplay/race/race.tscn") as PackedScene).instantiate() as Race
	race.random_seed = 1
	race.kart_count = 2
	add_child(race)
	await ticks(5)
	Graphics.use_preset(0)
	Graphics.apply_all(get_tree())
	await seconds(0.2)
	var sun := race.get_node("Daylight/Sun") as DirectionalLight3D
	check(sun.shadow_enabled != SunShade.is_active(), "ombres basses : celles calculées d'avance suffisent")
	check(not (race.find_children("*", "SpeedBlur", true, false)[0] as SpeedBlur)._veil.visible, "aucune passe plein écran")
	_reset()
	check(sun.shadow_enabled, "retour aux réglages d'origine")
	race.free()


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
	Graphics.use_preset(Graphics.PRESETS.size() - 1)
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
	GameSettings.values.look = 0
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


func test_image_ripples_under_water() -> void:
	add_floor()
	var rig := RacingCameraRig.new()
	rig.kart = add_kart()
	rig.settings = load("res://resources/camera/default.tres")
	rig.underwater = load("res://resources/camera/underwater.tres")
	GameSettings.values.motion_blur = 0
	GameSettings.values.look = 0
	add_child(rig)
	var blur := rig.find_children("*", "SpeedBlur", true, false)[0] as SpeedBlur
	await seconds(0.3)
	check(not rig.submerged and not blur._veil.visible, "image intacte à l'air libre")
	var zone := WaterZone.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * 60.0
	shape.shape = box
	zone.add_child(shape)
	add_child(zone)
	await seconds(1.2)
	check(rig.submerged and rig.camera.environment == rig.underwater, "caméra sous l'eau")
	check(blur._veil.visible and blur._depth > 0.95, "l'image ondule, même sans flou de vitesse")
	zone.free()
	await seconds(0.4)
	check(blur._veil.visible and blur._drip > 0.3, "gouttes sur l'objectif en ressortant")
	await seconds(2.0)
	check(not blur._veil.visible, "puis plus rien à payer")
	_reset()


func test_arcade_look() -> void:
	add_floor()
	var daylight := (load("res://tracks/daylight.tscn") as PackedScene).instantiate() as Daylight
	add_child(daylight)
	var rig := RacingCameraRig.new()
	rig.kart = add_kart()
	rig.settings = load("res://resources/camera/default.tres")
	GameSettings.values.motion_blur = 0
	GameSettings.values.look = 1
	add_child(rig)
	var blur := rig.find_children("*", "SpeedBlur", true, false)[0] as SpeedBlur
	await seconds(0.3)
	check(blur._veil.visible and blur._material.get_shader_parameter("look") == 1.0, "rendu actif, même à l'arrêt")
	rig.set_process(false)
	rig.set_physics_process(false)
	rig.look_at_from_position(Vector3.UP * 5.0, Vector3.UP * 5.0 + daylight.sun_direction())
	blur._find_sun()
	check(blur._material.get_shader_parameter("sun_force") > 0.9, "éblouit face au soleil")
	check((blur._material.get_shader_parameter("sun_at") as Vector2).distance_to(Vector2(0.5, 0.5)) < 0.1, "au bon endroit de l'écran")
	rig.look_at_from_position(Vector3.UP * 5.0, Vector3.UP * 5.0 - daylight.sun_direction())
	blur._find_sun()
	check(blur._material.get_shader_parameter("sun_force") == 0.0, "pas dos au soleil")
	GameSettings.values.look = 0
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
