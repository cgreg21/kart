class_name SplitScreen
extends CanvasLayer
## Écran partagé : une vue 3D du même monde par joueur, avec sa caméra, sous le HUD.
## Le jeu ne dessine plus la 3D dans la fenêtre elle-même.

const GAP := 3.0

var rigs: Array[RacingCameraRig] = []

var _views: Array[SubViewport] = []
var _frames: Array[TextureRect] = []


func _init(humans: Array[Racer]) -> void:
	layer = 0
	process_mode = Node.PROCESS_MODE_ALWAYS # Un réglage changé en pause se voit aussitôt.
	add_to_group("split_screens")
	var ground := ColorRect.new()
	ground.color = Color(0.03, 0.04, 0.08)
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	var areas := Seat.areas(humans.size())
	for i: int in humans.size():
		var view := SubViewport.new()
		view.audio_listener_enable_3d = true # Chaque joueur entend ce qui se passe autour de lui.
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		_views.append(view)
		var rig := RacingCameraRig.new()
		rig.kart = humans[i].kart
		rig.settings = preload("res://resources/camera/default.tres")
		rig.underwater = preload("res://resources/camera/underwater.tres")
		rig.shared = humans.size()
		view.add_child(rig)
		rigs.append(rig)
		var frame := TextureRect.new()
		frame.texture = view.get_texture()
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(frame, areas[i])
		add_child(frame)
		_frames.append(frame)


func _enter_tree() -> void:
	get_tree().root.disable_3d = true
	_set_view_count(_views.size())
	get_tree().root.size_changed.connect(apply, CONNECT_DEFERRED)
	apply()


func _exit_tree() -> void:
	get_tree().root.disable_3d = false
	_set_view_count(1)
	get_tree().root.size_changed.disconnect(apply)


func _set_view_count(count: int) -> void:
	Graphics.views = count
	for daylight: Node in get_tree().get_nodes_in_group("daylight"):
		Graphics.apply_light(daylight.get_node("Sun") as DirectionalLight3D)


## Taille et qualité des vues, d'après les réglages graphiques. Rappelé quand la fenêtre ou un réglage change.
func apply() -> void:
	var window := get_tree().root
	var areas := Seat.areas(_views.size())
	for i: int in _views.size():
		_views[i].size = Graphics.view_size(window, areas[i].size)
		Graphics.apply_view(_views[i], window)


## Occupe une part de l'écran, en laissant un filet entre les vues.
static func _place(control: Control, area: Rect2) -> void:
	control.anchor_left = area.position.x
	control.anchor_top = area.position.y
	control.anchor_right = area.end.x
	control.anchor_bottom = area.end.y
	control.offset_left = GAP / 2.0 if area.position.x > 0.0 else 0.0
	control.offset_top = GAP / 2.0 if area.position.y > 0.0 else 0.0
	control.offset_right = -GAP / 2.0 if area.end.x < 1.0 else 0.0
	control.offset_bottom = -GAP / 2.0 if area.end.y < 1.0 else 0.0
