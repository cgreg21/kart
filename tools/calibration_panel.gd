class_name CalibrationPanel
extends Node
## Variantes de réglage comparables en roulant (touches dans KEYS).
## Outil provisoire de la phase 5 : le choix retenu est ensuite reporté dans resources/.

const SAVE_PATH := "user://calibration.json"
const KEYS := ["F2", "F3", "F4", "F7"]
## Thème -> variantes -> propriétés modifiées. La première variante est le réglage du projet.
## Une propriété appartient à KartStats, à CameraSettings, ou à tous les boosts d'un champ
## de KartStats (« mini_turbos.speed_multiplier »).
const VARIANTS: Dictionary = {
	"vitesse": {
		"actuelle": {},
		"rapide": {"max_speed": 33.0, "acceleration_limit": 24.0},
		"très rapide": {"max_speed": 37.0, "acceleration_limit": 27.0},
		"visuelle": {"speed_fov": 14.0}, # Même vitesse réelle, champ de vision plus ouvert.
	},
	"boost": {
		"actuel": {},
		"fort": {"mini_turbos.speed_multiplier": 1.15, "boost_fov": 15.0}, # Maximum documenté.
		"explosif": {"mini_turbos.speed_multiplier": 1.22, "boost_fov": 18.0, "boost_distance": 0.9},
	},
	"caméra": {
		"actuelle": {},
		"souple": {"yaw_response": 7.5, "up_response": 7.0, "anticipation_response": 4.0},
		"proche": {"distance": 4.0, "height": 1.75, "look_height": 0.95, "fov": 66.0},
		"éloignée": {"distance": 6.2, "height": 2.7, "fov": 57.0},
	},
	"accélération": {
		"actuelle": {},
		"vive": {"acceleration_response": 0.97, "acceleration_limit": 29.0}, # Maximum documenté.
		"lente": {"acceleration_response": 0.55, "acceleration_limit": 15.0},
	},
}

var kart: KartController
var camera_rig: RacingCameraRig

var _choice: Dictionary[String, int] = {}
## Propriété -> valeur d'origine de chaque ressource concernée.
var _original: Dictionary[String, Array] = {}


func _ready() -> void:
	for theme: String in VARIANTS:
		_choice[theme] = 0
		for changes: Dictionary in VARIANTS[theme].values():
			for property: String in changes:
				_original[property] = targets(property).map(
						func(target: Resource) -> Variant: return target.get(_leaf(property)))


func _exit_tree() -> void:
	# Les ressources sont partagées : on rend les valeurs d'origine.
	for theme: String in VARIANTS:
		_choice[theme] = 0
	_apply_all()


func _unhandled_input(event: InputEvent) -> void:
	for i: int in VARIANTS.size():
		if event.is_action_pressed("debug_variant_%d" % (i + 1)):
			cycle(VARIANTS.keys()[i])
			_save()


func cycle(theme: String) -> void:
	_choice[theme] = (_choice[theme] + 1) % (VARIANTS[theme] as Dictionary).size()
	_apply_all()


func current(theme: String) -> String:
	return (VARIANTS[theme] as Dictionary).keys()[_choice[theme]]


func describe() -> String:
	var parts: PackedStringArray = []
	for i: int in VARIANTS.size():
		var theme: String = VARIANTS.keys()[i]
		parts.append("%s %s : %s" % [KEYS[i], theme, current(theme).to_upper()])
	return "   ".join(parts)


## Ressources portant `property`.
func targets(property: String) -> Array:
	if property.contains("."):
		var field: Variant = kart.stats.get(property.get_slice(".", 0))
		return field if field is Array else [field]
	return [kart.stats if property in kart.stats else camera_rig.settings]


## Repart des valeurs d'origine : deux thèmes peuvent ainsi toucher la même propriété.
func _apply_all() -> void:
	for property: String in _original:
		var resources := targets(property)
		for i: int in resources.size():
			(resources[i] as Resource).set(_leaf(property), _original[property][i])
	for theme: String in VARIANTS:
		var changes: Dictionary = VARIANTS[theme][current(theme)]
		for property: String in changes:
			for target: Resource in targets(property):
				target.set(_leaf(property), changes[property])


func _save() -> void:
	var names := {}
	for theme: String in VARIANTS:
		names[theme] = current(theme)
	FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_string(JSON.stringify(names))


static func _leaf(property: String) -> String:
	return property.get_slice(".", property.get_slice_count(".") - 1)
