class_name GameSettings
## Réglages du joueur, gardés dans user://settings.cfg. Une valeur absente ou aberrante reprend celle par défaut.

## Hauteur maximale de la 3D selon la qualité choisie (lignes).
const HEIGHTS: Array[int] = [720, 810, 900]
const VOLUME_STEPS := 10
const DEFAULTS: Dictionary[String, int] = {"volume": 10, "engines": 10, "effects": 10, "quality": 2, "fullscreen": 0, "kart": 0, "track": 0, "difficulty": 1}
const BUSES: Dictionary[String, StringName] = {"volume": &"Master", "engines": &"Engines", "effects": &"Effects"}

static var path := "user://settings.cfg"
static var values: Dictionary[String, int] = DEFAULTS.duplicate()


static func load_file() -> void:
	values = DEFAULTS.duplicate()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for key: String in DEFAULTS:
		var value: Variant = file.get_value("settings", key, DEFAULTS[key])
		if value is int:
			values[key] = clampi(value, 0, highest(key))


static func save_file() -> void:
	var file := ConfigFile.new()
	for key: String in values:
		file.set_value("settings", key, values[key])
	file.save(path)


static func highest(key: String) -> int:
	match key:
		"quality":
			return HEIGHTS.size() - 1
		"fullscreen":
			return 1
		"difficulty":
			return Difficulty.NAMES.size() - 1
		"kart":
			return KartCatalog.NAMES.size() - 1
		"track":
			return TrackCatalog.NAMES.size() - 1
	return VOLUME_STEPS


static func apply_volumes() -> void:
	for key: String in BUSES:
		# Le carré suit mieux l'oreille qu'une échelle linéaire.
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(BUSES[key]), pow(float(values[key]) / VOLUME_STEPS, 2.0))


static func apply_quality(window: Window) -> void:
	window.scaling_3d_scale = scale_for(window.size.y)


static func apply_fullscreen(window: Window) -> void:
	window.mode = Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED


static func scale_for(window_height: int) -> float:
	return clampf(float(HEIGHTS[values.quality]) / maxf(window_height, 1.0), 0.25, 1.0)
