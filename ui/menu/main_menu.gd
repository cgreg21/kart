class_name MainMenu
extends Node3D
## Menu principal : mode, puis kart, puis circuit ou coupe. Le retour suit le chemin inverse.
## En multijoueur, le salon remplace le choix du kart et les règles suivent.

enum Screen { TITLE, KART, TRACK, OPTIONS, GRAPHICS, LOADING, LOBBY, RULES, CUP }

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
var _rules_difficulty: MenuChoice
var _lobby := Lobby.new()
var _together: bool = false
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
	layer.add_child(_lobby)
	_lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lobby.seats_changed.connect(func() -> void: _stage.line_up(_lobby.seats))
	_lobby.confirmed.connect(_open.bind(Screen.RULES))
	_lobby.closed.connect(_open.bind(Screen.TITLE))
	_build_lists(layer)
	_stage.model = GameSettings.values.kart
	_open(Screen.TITLE)
	var music := AudioStreamPlayer.new()
	music.stream = SoundBank.music(&"menu")
	music.bus = &"Music"
	music.volume_db = RaceMusic.LEVEL
	music.autoplay = true
	add_child(music)


func _build_lists(layer: CanvasLayer) -> void:
	var title := MenuList.new()
	title.add_action("Course", _choose.bind(RACE))
	title.add_action("Grand Prix", _choose.bind(GRAND_PRIX))
	title.add_action("Contre-la-montre", _choose.bind(TIME_TRIAL))
	title.add_action("Multijoueur local", _open.bind(Screen.LOBBY))
	title.add_action("Terrain d'essai", _launch.bind(LAB))
	title.add_action("Options", _open.bind(Screen.OPTIONS))
	title.add_action("Quitter", func() -> void: get_tree().quit())
	var kart := MenuList.new()
	kart.add_choice("Kart", KartCatalog.NAMES, GameSettings.values.kart, _on_kart_changed, _on_kart_confirmed)
	_difficulty = kart.add_choice("Difficulté", Difficulty.NAMES, GameSettings.values.difficulty,
			func(level: int) -> void: GameSettings.values.difficulty = level)
	kart.add_action("Continuer", _on_kart_confirmed)
	kart.add_action("Retour", _back)
	var rules := MenuList.new()
	rules.add_choice("Épreuve", ["Course", "Grand Prix"], 0, func(value: int) -> void: _scene = GRAND_PRIX if value == 1 else RACE)
	_rules_difficulty = rules.add_choice("Difficulté", Difficulty.NAMES, GameSettings.values.difficulty,
			func(level: int) -> void: GameSettings.values.difficulty = level)
	rules.add_action("Continuer", _on_kart_confirmed)
	rules.add_action("Retour", _back)
	var track := MenuList.new()
	track.add_choice("Circuit", TrackCatalog.NAMES, GameSettings.values.track, _on_track_changed, func() -> void: _launch(_scene))
	track.add_action("C'est parti !", func() -> void: _launch(_scene))
	track.add_action("Retour", _back)
	var cup := MenuList.new()
	cup.add_choice("Coupe", TrackCatalog.CUP_NAMES, GameSettings.values.cup, func(index: int) -> void: GameSettings.values.cup = index,
			func() -> void: _launch(GRAND_PRIX))
	cup.add_action("C'est parti !", func() -> void: _launch(GRAND_PRIX))
	cup.add_action("Retour", _back)
	var options := OptionsMenu.new()
	options.closed.connect(_open.bind(Screen.TITLE))
	options.graphics_asked.connect(_open.bind(Screen.GRAPHICS))
	var graphics := GraphicsMenu.new()
	graphics.closed.connect(_open.bind(Screen.OPTIONS))
	_lists = {Screen.TITLE: title, Screen.KART: kart, Screen.TRACK: track, Screen.OPTIONS: options, Screen.GRAPHICS: graphics, Screen.RULES: rules, Screen.CUP: cup}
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
		Screen.TRACK, Screen.CUP:
			_open(Screen.RULES if _together else Screen.KART)
		Screen.RULES:
			_open(Screen.LOBBY)
		Screen.OPTIONS:
			(_lists[Screen.OPTIONS] as OptionsMenu).close()
		Screen.GRAPHICS:
			(_lists[Screen.GRAPHICS] as GraphicsMenu).close()


func _open(next: Screen) -> void:
	if screen == Screen.TITLE and next == Screen.LOBBY:
		_together = true
		_scene = RACE
		(_lists[Screen.RULES].get_child(0) as MenuChoice).value = 0
	elif next == Screen.TITLE:
		_together = false
	screen = next
	for list: MenuList in _lists.values():
		list.hide()
	if next in _lists:
		_lists[next].open()
	_map.visible = next == Screen.TRACK
	_stage.visible = next != Screen.TRACK
	if next == Screen.LOBBY:
		_lobby.open(Race.party)
	elif _stage.is_lined_up() and not _together:
		_stage.stand_alone()
	if next == Screen.RULES:
		_rules_difficulty.value = GameSettings.values.difficulty
	elif next == Screen.KART:
		_difficulty.value = GameSettings.values.difficulty
	if next == Screen.TRACK:
		_on_track_changed(GameSettings.values.track)


func _choose(scene: String) -> void:
	_scene = scene
	_difficulty.visible = scene != TIME_TRIAL # Seul en piste : pas d'adversaires.
	_open(Screen.KART)


func _on_kart_changed(model: int) -> void:
	GameSettings.values.kart = model
	_stage.model = model


## Le Grand Prix enchaîne les circuits d'une coupe.
func _on_kart_confirmed() -> void:
	_open(Screen.CUP if _scene == GRAND_PRIX else Screen.TRACK)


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
	Race.party.assign(_lobby.seats if _together else [] as Array[Seat])
	GrandPrix.current = null
	GrandPrix.chosen_cup = GameSettings.values.cup
	_open(Screen.LOADING)
	# Le chargement fige l'image : on laisse d'abord s'afficher l'écran d'attente.
	for i: int in 2:
		await get_tree().process_frame
	get_tree().change_scene_to_file(scene)
