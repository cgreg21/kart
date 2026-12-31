class_name GameSettings
## Réglages du joueur, gardés dans user://settings.cfg. Une valeur absente ou aberrante reprend celle par défaut.

const VOLUME_STEPS := 10
const DEFAULTS: Dictionary[String, int] = {"volume": 10, "music": 10, "engines": 10, "effects": 10, "kart": 0, "track": 0, "cup": 0, "engine": 1, "rivals": 0,
	"resolution": 2, "quality": 2, "adaptive": 1, "antialiasing": 3, "shadows": 2, "glow": 1, "motion_blur": 1, "depth_blur": 0, "colors": 0, "look": 1,
	"fullscreen": 0, "vsync": 1, "show_fps": 0, "details": 1}
const BUSES: Dictionary[String, StringName] = {"volume": &"Master", "music": &"Music", "engines": &"Engines", "effects": &"Effects"}

static var path := "user://settings.cfg"
static var values: Dictionary[String, int] = DEFAULTS.duplicate()


static func load_file() -> void:
	values = DEFAULTS.duplicate()
	var file := ConfigFile.new()
	if file.load(path) != OK: # Premier lancement : le préréglage dépend de la carte graphique.
		Graphics.use_preset(Graphics.suggested(RenderingServer.get_video_adapter_type()))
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
	if key in Graphics.CHOICES:
		return Graphics.CHOICES[key].size() - 1
	match key:
		"engine":
			return EngineClass.NAMES.size() - 1
		"rivals":
			return EngineClass.RIVAL_CHOICES.size() - 1
		"kart":
			return KartCatalog.NAMES.size() - 1
		"track":
			return TrackCatalog.NAMES.size() - 1
		"cup":
			return TrackCatalog.CUPS.size() - 1
	return VOLUME_STEPS


static func apply_volumes() -> void:
	for key: String in BUSES:
		# Le carré suit mieux l'oreille qu'une échelle linéaire.
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(BUSES[key]), pow(float(values[key]) / VOLUME_STEPS, 2.0))
