extends Node
## Plafonne la hauteur de rendu 3D. En plein écran sur un bureau mis à l'échelle, la fenêtre peut
## dépasser largement la définition réelle de l'écran. L'interface 2D reste à pleine définition.

const MAX_3D_HEIGHT := 900.0


func _ready() -> void:
	# Différé : pendant le passage en plein écran, la taille lue dans le signal est encore provisoire.
	get_window().size_changed.connect(_update, CONNECT_DEFERRED)
	_update()


func _update() -> void:
	get_window().scaling_3d_scale = scale_for(get_window().size.y)


static func scale_for(window_height: int) -> float:
	return clampf(MAX_3D_HEIGHT / maxf(window_height, 1.0), 0.25, 1.0)
