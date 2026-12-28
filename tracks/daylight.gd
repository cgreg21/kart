extends Node3D
## Soleil et ciel communs à toutes les scènes ; suivent les réglages graphiques.


func _ready() -> void:
	add_to_group("daylight")
	Graphics.apply_light($Sun as DirectionalLight3D)
	Graphics.apply_environment(($Environment as WorldEnvironment).environment)
