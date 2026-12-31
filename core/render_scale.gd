extends Node
## Applique les réglages au démarrage, recalcule la définition de la 3D quand la fenêtre change ou quand
## la carte graphique ne suit plus (résolution adaptative), et affiche au besoin les images/s.

## Durée (s) d'une mesure, et mesures favorables à la suite avant de remonter la définition.
const WINDOW := 0.75
const PATIENCE := 6

var _layer := CanvasLayer.new()
var _fps := Label.new()
var _frames: int = 0
var _elapsed: float = 0.0
var _gpu: float = 0.0
var _calm: int = 0
var _measured: Array[Viewport] = []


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


func _process(delta: float) -> void:
	_layer.visible = GameSettings.values.show_fps > 0
	if _layer.visible:
		_fps.text = "%d images/s" % Engine.get_frames_per_second()
	_adapt(delta)


## N'agit qu'en course : au chargement ou dans les menus, une image lente ne dit rien de la carte graphique.
func _adapt(delta: float) -> void:
	if not GameSettings.values.adaptive or get_tree().paused or get_tree().get_first_node_in_group("camera_rigs") == null:
		if not GameSettings.values.adaptive:
			_set_scale(1.0)
			Graphics.strained = false
		_restart()
		return
	if _measured.is_empty():
		_measured = _views()
		for view: Viewport in _measured:
			RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	elif not _measured.all(is_instance_valid): # Une course vient de se fermer.
		_restart()
		return
	_frames += 1
	_elapsed += delta
	for view: Viewport in _measured:
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid())
	if _elapsed < WINDOW:
		return
	var frame := _elapsed * 1000.0 / _frames
	var budget := 1000.0 / _target()
	var lowest := Graphics.lowest(Graphics.render_height(get_window().size))
	var wanted := Graphics.adapt(Graphics.adapted, frame, _gpu / _frames, budget, lowest)
	Graphics.strained = Graphics.is_strained(Graphics.adapted, frame, _gpu / _frames, budget, lowest)
	_calm = _calm + 1 if wanted > Graphics.adapted else 0
	if wanted < Graphics.adapted or _calm >= PATIENCE:
		_set_scale(wanted)
	var calm := _calm if _calm < PATIENCE else 0
	_restart()
	_calm = calm


func _set_scale(value: float) -> void:
	if is_equal_approx(value, Graphics.adapted):
		return
	Graphics.adapted = value
	Graphics.apply_scale(get_window())
	for split: Node in get_tree().get_nodes_in_group("split_screens"):
		(split as SplitScreen).apply()


func _restart() -> void:
	_frames = 0
	_elapsed = 0.0
	_gpu = 0.0
	_calm = 0
	_measured.clear() # Les vues ont pu changer.


func _views() -> Array[Viewport]:
	var result: Array[Viewport] = [get_window()]
	for rig: Node in get_tree().get_nodes_in_group("camera_rigs"):
		if rig.get_viewport() not in result:
			result.append(rig.get_viewport())
	return result


## Images/s visées : 60, ou celles de l'écran s'il est plus lent.
func _target() -> float:
	var refresh := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	return minf(refresh, 60.0) if refresh > 20.0 else 60.0
