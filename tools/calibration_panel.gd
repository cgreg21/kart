class_name CalibrationPanel
extends Node
## Variantes de réglage comparables en roulant : F2 saut, F3 freinage, F4 caméra.
## Outil provisoire de la phase 5 : le choix retenu est ensuite reporté dans resources/.

const SAVE_PATH := "user://calibration.json"
## Thème -> variantes -> propriétés modifiées. La première variante est le réglage du projet.
const VARIANTS: Dictionary = {
	"saut": {
		"actuel": {},
		"court": {"hop_speed": 3.4},
		"ample": {"hop_speed": 5.6},
	},
	"freinage": {
		"actuel": {},
		"mordant": {"brake_deceleration": 46.0, "rolling_resistance": 1.0},
		"doux": {"brake_deceleration": 22.0, "rolling_resistance": 0.5},
	},
	"caméra": {
		"actuelle": {},
		"proche": {"distance": 4.0, "height": 1.75, "look_height": 0.95, "fov": 66.0},
		"éloignée": {"distance": 6.2, "height": 2.7, "fov": 57.0},
		"réactive": {"yaw_response": 12.0, "up_response": 10.0, "anticipation_response": 7.0},
	},
}

var kart: KartController
var camera_rig: RacingCameraRig

var _choice: Dictionary[String, int] = {}
var _original: Dictionary[String, Variant] = {}


func _ready() -> void:
	for theme: String in VARIANTS:
		_choice[theme] = 0
		for changes: Dictionary in VARIANTS[theme].values():
			for property: String in changes:
				_original[property] = _target(theme).get(property)


func _exit_tree() -> void:
	# Les ressources sont partagées : on rend les valeurs d'origine.
	for theme: String in VARIANTS:
		_apply(theme, 0)


func _unhandled_input(event: InputEvent) -> void:
	for i: int in VARIANTS.size():
		if event.is_action_pressed("debug_variant_%d" % (i + 1)):
			cycle(VARIANTS.keys()[i])
			_save()


func cycle(theme: String) -> void:
	_apply(theme, (_choice[theme] + 1) % (VARIANTS[theme] as Dictionary).size())


func current(theme: String) -> String:
	return (VARIANTS[theme] as Dictionary).keys()[_choice[theme]]


func describe() -> String:
	var parts: PackedStringArray = []
	for i: int in VARIANTS.size():
		var theme: String = VARIANTS.keys()[i]
		parts.append("F%d %s : %s" % [i + 2, theme, current(theme).to_upper()])
	return "   ".join(parts)


func _apply(theme: String, index: int) -> void:
	_choice[theme] = index
	var target := _target(theme)
	var chosen: Dictionary = (VARIANTS[theme] as Dictionary).values()[index]
	for changes: Dictionary in VARIANTS[theme].values():
		for property: String in changes:
			target.set(property, chosen.get(property, _original[property]))


func _target(theme: String) -> Resource:
	return camera_rig.settings if theme == "caméra" else kart.stats


func _save() -> void:
	var names := {}
	for theme: String in VARIANTS:
		names[theme] = current(theme)
	FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_string(JSON.stringify(names))
