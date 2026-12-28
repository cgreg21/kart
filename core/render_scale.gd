extends Node
## Applique les réglages au démarrage, puis plafonne la hauteur de rendu 3D. En plein écran sur un bureau mis à
## l'échelle, la fenêtre peut dépasser largement la définition réelle de l'écran. L'interface 2D reste à pleine définition.


func _ready() -> void:
	if DisplayServer.get_name() != "headless": # Les tests ne dépendent pas des réglages du joueur.
		GameSettings.load_file()
	GameSettings.apply_volumes()
	if GameSettings.values.fullscreen: # Sinon, l'option --fullscreen de la ligne de commande est respectée.
		GameSettings.apply_fullscreen(get_window())
	# Différé : pendant le passage en plein écran, la taille lue dans le signal est encore provisoire.
	get_window().size_changed.connect(GameSettings.apply_quality.bind(get_window()), CONNECT_DEFERRED)
	GameSettings.apply_quality(get_window())
