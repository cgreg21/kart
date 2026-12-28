class_name MainMenu
extends Node3D
## Menu principal : mode, puis kart, puis circuit. Le retour suit le chemin inverse.

enum Screen { TITLE, KART, TRACK, OPTIONS, GRAPHICS, LOADING }

const RACE := "res://gameplay/race/race.tscn"
const GRAND_PRIX := "res://gameplay/race/grand_prix.tscn"
const TIME_TRIAL := "res://gameplay/race/time_trial.tscn"
const LAB := "res://tracks/physics_lab/physics_lab.tscn"
const RECORD_LAPS := 3

var screen: Screen = Screen.TITLE
## Fiche du circuit choisi ; record nul s'il n'y en a pas.
var track_length: float = 0.0
var record: float = 0.0

var _scene: String = RACE
var _stage := KartStage.new()
var _card := MenuCard.new()
var _map := TrackMap.new()
var _difficulty: MenuChoice
var _lists: Dictionary[Screen, MenuList] = {}


func _ready() -> void:
	add_child(_stage)
	var layer := CanvasLayer.new()
	add_child(layer)
	_card.menu = self
	layer.add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.custom_minimum_size = Vector2(520, 520)
	layer.add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 70)
	_build_lists(layer)
	_stage.model = GameSettings.values.kart
	_open(Screen.TITLE)


func _build_lists(layer: CanvasLayer) -> void:
	var title := MenuList.new()
	title.add_action("Course", _choose.bind(RACE))
	title.add_action("Grand Prix", _choose.bind(GRAND_PRIX))
	title.add_action("Contre-la-montre", _choose.bind(TIME_TRIAL))
	title.add_action("Terrain d'essai", _launch.bind(LAB))
	title.add_action("Options", _open.bind(Screen.OPTIONS))
	title.add_action("Quitter", func() -> void: get_tree().quit())
	var kart := MenuList.new()
	kart.add_choice("Kart", KartCatalog.NAMES, GameSettings.values.kart, _on_kart_changed, _on_kart_confirmed)
	_difficulty = kart.add_choice("Difficulté", Difficulty.NAMES, GameSettings.values.difficulty,
			func(level: int) -> void: GameSettings.values.difficulty = level)
	kart.add_action("Continuer", _on_kart_confirmed)
	kart.add_action("Retour", _back)
	var track := MenuList.new()
	track.add_choice("Circuit", TrackCatalog.NAMES, GameSettings.values.track, _on_track_changed, func() -> void: _launch(_scene))
	track.add_action("C'est parti !", func() -> void: _launch(_scene))
	track.add_action("Retour", _back)
	var options := OptionsMenu.new()
	options.closed.connect(_open.bind(Screen.TITLE))
	options.graphics_asked.connect(_open.bind(Screen.GRAPHICS))
	var graphics := GraphicsMenu.new()
	graphics.closed.connect(_open.bind(Screen.OPTIONS))
	_lists = {Screen.TITLE: title, Screen.KART: kart, Screen.TRACK: track, Screen.OPTIONS: options, Screen.GRAPHICS: graphics}
	for key: Screen in _lists:
		var list := _lists[key]
		layer.add_child(list)
		list.position = Vector2(60, 250 if key == Screen.TITLE else 160)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()


func _back() -> void:
	match screen:
		Screen.KART:
			_open(Screen.TITLE)
		Screen.TRACK:
			_open(Screen.KART)
		Screen.OPTIONS:
			(_lists[Screen.OPTIONS] as OptionsMenu).close()
		Screen.GRAPHICS:
			(_lists[Screen.GRAPHICS] as GraphicsMenu).close()


func _open(next: Screen) -> void:
	screen = next
	for list: MenuList in _lists.values():
		list.hide()
	if next in _lists:
		_lists[next].open()
	_map.visible = next == Screen.TRACK
	_stage.visible = next != Screen.TRACK
	if next == Screen.TRACK:
		_on_track_changed(GameSettings.values.track)


func _choose(scene: String) -> void:
	_scene = scene
	_difficulty.visible = scene != TIME_TRIAL # Seul en piste : pas d'adversaires.
	_open(Screen.KART)


func _on_kart_changed(model: int) -> void:
	GameSettings.values.kart = model
	_stage.model = model


## Le Grand Prix enchaîne tous les circuits : rien à choisir.
func _on_kart_confirmed() -> void:
	if _scene == GRAND_PRIX:
		_launch(GRAND_PRIX)
	else:
		_open(Screen.TRACK)


func _on_track_changed(index: int) -> void:
	GameSettings.values.track = index
	var track := TrackCatalog.lay_out(index)
	_map.track = track
	track_length = track.distances[-1]
	var best := GhostRecording.load_from(TrackCatalog.ghost_path(index), track_length, RECORD_LAPS)
	record = best.time if best else 0.0


func _launch(scene: String) -> void:
	GameSettings.save_file()
	Race.chosen_kart = GameSettings.values.kart
	Race.chosen_track = GameSettings.values.track
	Race.chosen_difficulty = GameSettings.values.difficulty as Difficulty.Level
	GrandPrix.current = null
	_open(Screen.LOADING)
	# Le chargement fige l'image : on laisse d'abord s'afficher l'écran d'attente.
	for i: int in 2:
		await get_tree().process_frame
	get_tree().change_scene_to_file(scene)
