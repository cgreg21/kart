class_name MainMenu
extends Node3D
## Menu principal : nombre de joueurs, épreuve, cylindrée, pilote, puis circuit ou coupe. Le retour suit le chemin inverse.
## En multijoueur, chacun prend son pilote au salon avant l'épreuve.

enum Screen { TITLE, HOME, MODE, ENGINE, KART, TRACK, CUP, OPTIONS, GRAPHICS, LOBBY, LOADING }

const RACE := "res://gameplay/race/race.tscn"
const GRAND_PRIX := "res://gameplay/race/grand_prix.tscn"
const TIME_TRIAL := "res://gameplay/race/time_trial.tscn"
const LAB := "res://tracks/physics_lab/physics_lab.tscn"
const RECORD_LAPS := 3
const MODES: Array[String] = [GRAND_PRIX, RACE, TIME_TRIAL]
const MODE_NAMES: Array[String] = ["Grand Prix", "Course", "Contre-la-montre"]
const MODE_COLORS: Array[Color] = [Color(0.97, 0.6, 0.03), HudWidget.RED, HudWidget.TEAL]
const GREY := Color(0.1, 0.38, 0.42)
## Attente avant de charger le kart ou le plan montré : on peut parcourir la grille sans à-coups.
const SETTLE := 0.12

## Écran titre déjà passé : en revenant d'une course, on retrouve directement l'accueil.
static var _greeted := false

var screen: Screen = Screen.TITLE
## Fiche du circuit choisi ; record nul s'il n'y en a pas.
var track_length: float = 0.0
var record: float = 0.0
## Dernier appareil utilisé : l'aide en bas de l'écran montre ses touches.
var on_gamepad := false
var _scene: String = RACE
var _together: bool = false

var _stage := KartStage.new()
var _backdrop := MenuBackdrop.new()
var _card := MenuCard.new()
var _map := TrackMap.new()
var _lobby := Lobby.new()
var _rivals := MenuChoice.new()
var _pages: Dictionary[Screen, MenuPage] = {}
var _lists: Dictionary[Screen, MenuList] = {}
## Circuit de chaque tuile de l'écran des circuits, coupe par coupe.
var _tracks: Array[int] = []
var _settle := Timer.new()
var _sound := MenuSound.new()


func _ready() -> void:
	add_child(_stage)
	add_child(_sound)
	_settle.one_shot = true
	_settle.wait_time = SETTLE
	_settle.timeout.connect(_show_choice)
	add_child(_settle)
	var layer := CanvasLayer.new()
	add_child(layer)
	for full: Control in [_backdrop, _card, _lobby]:
		layer.add_child(full)
		full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.menu = self
	_card.back_asked.connect(_back)
	_lobby.seats_changed.connect(func() -> void: _stage.line_up(_lobby.seats))
	_lobby.confirmed.connect(_open.bind(Screen.MODE))
	_lobby.closed.connect(_open.bind(Screen.HOME))
	_build_pages(layer)
	_build_lists(layer)
	_stage.model = GameSettings.values.kart
	_open(Screen.HOME if _greeted else Screen.TITLE)
	var music := AudioStreamPlayer.new()
	music.stream = SoundBank.music(&"menu")
	music.bus = &"Music"
	music.volume_db = RaceMusic.LEVEL
	music.autoplay = true
	add_child(music)


func _build_pages(layer: CanvasLayer) -> void:
	for key: Screen in [Screen.HOME, Screen.MODE, Screen.ENGINE, Screen.KART, Screen.TRACK, Screen.CUP]:
		_pages[key] = MenuPage.new()
		layer.add_child(_pages[key])
	var home := _pages[Screen.HOME]
	home.add_tile(MenuTile.new(HudWidget.RED, MenuPaint.crew.bind("UN JOUEUR", [0]), "Grand Prix, course ou contre-la-montre"), Rect2(56, 230, 560, 138), 0, _play.bind(false))
	home.add_tile(MenuTile.new(HudWidget.TEAL, MenuPaint.crew.bind("MULTIJOUEUR", [4, 2]), "De deux à quatre joueurs sur le même écran"), Rect2(56, 382, 560, 138), 1, _play.bind(true))
	var small: Array[Array] = [["Terrain d'essai", MenuIcons.cone, Color(0.97, 0.6, 0.03), "Sauts, boucles et virages pour s'entraîner sans adversaires", _launch.bind(LAB)],
		["Options", MenuIcons.gear, GREY, "Volumes, plein écran et graphismes", _open.bind(Screen.OPTIONS)],
		["Quitter", MenuIcons.door, GREY.darkened(0.35), "Fermer le jeu", func() -> void: get_tree().quit()]]
	for i: int in small.size():
		home.add_tile(MenuTile.new(small[i][2], MenuPaint.button.bind(small[i][0], small[i][1]), small[i][3]), Rect2(56 + i * 191, 534, 178, 112), 2, small[i][4])
	var mode := _pages[Screen.MODE]
	var hints: Array[String] = ["Les courses d'une coupe à la suite, avec un classement par points", "Une seule course, sur le circuit de ton choix", "Seul en piste contre ton meilleur temps"]
	var icons: Array[Callable] = [MenuIcons.trophy, MenuIcons.flag, MenuIcons.stopwatch]
	for i: int in MODES.size():
		mode.add_tile(MenuTile.new(MODE_COLORS[i], MenuPaint.poster.bind(MODE_NAMES[i].to_upper(), icons[i]), hints[i]), Rect2(70 + i * 390, 150, 360, 400), 0, _choose.bind(MODES[i]))
	var engine := _pages[Screen.ENGINE]
	for i: int in EngineClass.NAMES.size():
		engine.add_tile(MenuTile.new(EngineClass.COLORS[i], MenuPaint.engine.bind(i, self), EngineClass.TAGLINES[i]), Rect2(70 + i * 290, 130, 270, 350), 0, _on_engine_confirmed.bind(i))
	_rivals.text = "Adversaires"
	_rivals.names = EngineClass.RIVAL_CHOICES
	_rivals.theme = MenuTheme.shared()
	_rivals.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rivals.changed.connect(func(value: int) -> void:
		GameSettings.values.rivals = value
		engine.tiles.map(func(tile: MenuTile) -> void: tile.queue_redraw()))
	engine.add_choice(_rivals, Rect2(370, 526, 540, 52), 1)
	var kart := _pages[Screen.KART]
	for i: int in KartCatalog.NAMES.size():
		kart.add_tile(MenuTile.new(KartCatalog.livery(i, KartStage.PAINT), MenuPaint.face.bind(i), KartCatalog.TAGLINES[i]), Rect2(48 + i % 5 * 116, 100 + i / 5 * 116, 106, 106), i / 5, _on_kart_confirmed)
	kart.looked_at.connect(func(index: int) -> void:
		GameSettings.values.kart = index
		_settle.start())
	var track := _pages[Screen.TRACK]
	for column: int in TrackCatalog.CUPS.size():
		for row: int in TrackCatalog.CUPS[column].size():
			var index: int = TrackCatalog.CUPS[column][row]
			var tile := MenuTile.new(MenuArt.CUP_COLORS[column], MenuPaint.photo.bind(TrackCatalog.NAMES[index]), GrandPrix.cup_title(column))
			tile.picture = MenuArt.photo(index)
			track.add_tile(tile, Rect2(44 + column * 184, 194 + row * 114, 174, 102), row, func() -> void: _launch(_scene))
			_tracks.append(index)
	track.looked_at.connect(func(index: int) -> void:
		GameSettings.values.track = _tracks[index]
		_backdrop.wear(MenuArt.CUP_COLORS[_cup_of(_tracks[index])], MenuArt.photo(_tracks[index]))
		_settle.start())
	_map.custom_minimum_size = Vector2(400, 216)
	track.add_child(_map)
	_map.position = Vector2(818, 424)
	_map.size = _map.custom_minimum_size
	var cup := _pages[Screen.CUP]
	for i: int in TrackCatalog.CUPS.size():
		cup.add_tile(MenuTile.new(MenuArt.CUP_COLORS[i], MenuPaint.trophy.bind(i), "%d courses" % TrackCatalog.CUPS[i].size()), Rect2(70 + i * 290, 116, 270, 226), 0, func() -> void: _launch(GRAND_PRIX))
	cup.looked_at.connect(func(index: int) -> void:
		GameSettings.values.cup = index
		_backdrop.wear(MenuArt.CUP_COLORS[index], MenuArt.photo(TrackCatalog.CUPS[index][0])))


func _build_lists(layer: CanvasLayer) -> void:
	var options := OptionsMenu.new()
	options.closed.connect(_open.bind(Screen.HOME))
	options.graphics_asked.connect(_open.bind(Screen.GRAPHICS))
	var graphics := GraphicsMenu.new()
	graphics.closed.connect(_open.bind(Screen.OPTIONS))
	_lists = {Screen.OPTIONS: options, Screen.GRAPHICS: graphics}
	for list: MenuList in _lists.values():
		layer.add_child(list)
		list.position = Vector2(60, 112)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		on_gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		on_gamepad = false
	if screen == Screen.TITLE and (event.is_action_pressed("ui_accept") or event is InputEventMouseButton and event.pressed or event.is_action_pressed("pause") and event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		_sound.shot(&"confirm")
		_open(Screen.HOME)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()


func _back() -> void:
	match screen:
		Screen.HOME:
			_open(Screen.TITLE)
		Screen.MODE:
			_open(Screen.LOBBY if _together else Screen.HOME)
		Screen.ENGINE:
			_open(Screen.MODE)
		Screen.KART:
			_open(Screen.ENGINE)
		Screen.TRACK, Screen.CUP:
			_open(Screen.ENGINE if _together else Screen.KART)
		Screen.OPTIONS:
			(_lists[Screen.OPTIONS] as OptionsMenu).close()
		Screen.GRAPHICS:
			(_lists[Screen.GRAPHICS] as GraphicsMenu).close()
		_:
			return
	_sound.shot(&"tick")


func _open(next: Screen) -> void:
	screen = next
	_greeted = _greeted or next != Screen.TITLE
	for list: MenuList in _lists.values():
		list.hide()
	for page: MenuPage in _pages.values():
		page.hide()
	var is_flat := next in [Screen.MODE, Screen.ENGINE, Screen.TRACK, Screen.CUP, Screen.LOADING]
	_backdrop.visible = is_flat
	_stage.visible = not is_flat
	if next == Screen.HOME:
		_together = false
	if next == Screen.LOBBY:
		_lobby.open(Race.party)
	elif _stage.is_lined_up() and not _together:
		_stage.stand_alone()
	if next in _lists:
		_lists[next].open()
	match next:
		Screen.TITLE:
			get_viewport().gui_release_focus()
		Screen.HOME:
			_pages[next].open()
		Screen.MODE:
			_backdrop.wear(HudWidget.TEAL if _together else HudWidget.WINE.lightened(0.08))
			_lay_out_modes()
			_pages[next].open()
		Screen.ENGINE:
			_backdrop.wear(mode_color().darkened(0.1))
			_rivals.value = GameSettings.values.rivals
			_rivals.visible = _scene != TIME_TRIAL # Seul en piste : pas d'adversaires.
			_pages[next].open(GameSettings.values.engine)
		Screen.KART:
			_pages[next].open(GameSettings.values.kart)
		Screen.TRACK:
			_pages[next].open(_tracks.find(GameSettings.values.track))
			_show_choice()
		Screen.CUP:
			_pages[next].open(GameSettings.values.cup)
	_card.queue_redraw()


func mode() -> int:
	return MODES.find(_scene)


func mode_color() -> Color:
	return MODE_COLORS[mode()] if mode() >= 0 else GREY


func has_rivals() -> bool:
	return _scene != TIME_TRIAL


## À plusieurs, pas de contre-la-montre : les deux autres épreuves se recentrent.
func _lay_out_modes() -> void:
	var tiles := _pages[Screen.MODE].tiles
	tiles[2].visible = not _together
	for i: int in tiles.size():
		tiles[i].place.position.x = 70 + i * 390 + (195 if _together else 0)


func _play(together: bool) -> void:
	_together = together
	_open(Screen.LOBBY if together else Screen.MODE)


func _choose(scene: String) -> void:
	_scene = scene
	_open(Screen.ENGINE)


func _on_engine_confirmed(engine: int) -> void:
	GameSettings.values.engine = engine
	if _together:
		_on_kart_confirmed()
	else:
		_open(Screen.KART)


## Le Grand Prix enchaîne les circuits d'une coupe.
func _on_kart_confirmed() -> void:
	_open(Screen.CUP if _scene == GRAND_PRIX else Screen.TRACK)


func _cup_of(track: int) -> int:
	return TrackCatalog.CUPS.find_custom(func(cup: Array) -> bool: return track in cup)


## Kart ou plan du dernier choix, une fois le joueur arrêté dessus.
func _show_choice() -> void:
	if screen == Screen.KART:
		_stage.model = GameSettings.values.kart
	elif screen == Screen.TRACK:
		var index := GameSettings.values.track
		var track := TrackCatalog.lay_out(index)
		_map.track = track
		track_length = track.distances[-1]
		var best := GhostRecording.load_from(TrackCatalog.ghost_path(index, GameSettings.values.engine as EngineClass.Level), track_length, RECORD_LAPS)
		record = best.time if best else 0.0


func _launch(scene: String) -> void:
	GameSettings.save_file()
	var engine := GameSettings.values.engine as EngineClass.Level
	Race.chosen_kart = GameSettings.values.kart
	Race.chosen_track = GameSettings.values.track
	Race.chosen_engine = engine
	Race.chosen_difficulty = EngineClass.rivals(engine, GameSettings.values.rivals)
	Race.party.assign(_lobby.seats if _together else [] as Array[Seat])
	GrandPrix.current = null
	GrandPrix.chosen_cup = GameSettings.values.cup
	_scene = scene
	_open(Screen.LOADING)
	# Le chargement fige l'image : on laisse d'abord s'afficher l'écran d'attente.
	for i: int in 2:
		await get_tree().process_frame
	get_tree().change_scene_to_file(scene)
