extends Node
## Applique les réglages au démarrage, recalcule la définition de la 3D quand la fenêtre change
## et affiche au besoin les images/s.

var _layer := CanvasLayer.new()
var _fps := Label.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() != "headless": # Les tests ne dépendent pas des réglages du joueur.
		GameSettings.load_file()
	GameSettings.apply_volumes()
	if GameSettings.values.fullscreen: # Sinon, l'option --fullscreen de la ligne de commande est respectée.
		Graphics.apply_fullscreen(get_window())
	if not GameSettings.values.vsync: # De même pour --disable-vsync.
		Graphics.apply_vsync()
	# Différé : pendant le passage en plein écran, la taille lue dans le signal est encore provisoire.
	get_window().size_changed.connect(Graphics.apply_scale.bind(get_window()), CONNECT_DEFERRED)
	Graphics.apply_window(get_window())
	_layer.layer = 100
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 6)
	_layer.add_child(_fps)
	add_child(_layer)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 8)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fps.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _process(_delta: float) -> void:
	_layer.visible = GameSettings.values.show_fps > 0
	if _layer.visible:
		_fps.text = "%d images/s" % Engine.get_frames_per_second()
