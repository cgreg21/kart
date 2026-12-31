class_name RaceHud
extends CanvasLayer
## Assemble les éléments du HUD de course (ui/hud) et relaie les événements de la course.
## En écran partagé, chaque joueur a les siens dans sa part de l'écran.

## Échelle du HUD de chaque joueur, selon leur nombre.
const SCALES: Array[float] = [1.0, 1.0, 0.72, 0.6, 0.6]

@export var race: Race

var _splashes: Array[SplashWidget] = []
var _pause: PauseMenu


func _ready() -> void:
	if race.is_split():
		var areas := Seat.areas(race.seats.size())
		for i: int in areas.size():
			_add_gauges(_panel(areas[i], SCALES[areas.size()]), i)
		if areas.size() == 3: # Le quart libre montre le circuit.
			_add(_panel(Rect2(0.5, 0.5, 0.5, 0.5), 1.0), OverviewWidget.new(), Control.PRESET_FULL_RECT)
	else:
		_add_gauges(self, -1)
	_add(self, ResultsWidget.new(), Control.PRESET_FULL_RECT)
	# Pas de nouvel essai en Grand Prix : chaque manche compte.
	_pause = PauseMenu.new("Abandonner le Grand Prix") if race.grand_prix else \
			PauseMenu.new("Menu principal", func() -> void: get_tree().reload_current_scene())
	add_child(_pause)
	if race.is_split():
		Input.joy_connection_changed.connect(_on_gamepad_changed)
	# La course finit de se préparer après ses enfants : on attend une image.
	await get_tree().process_frame
	race.manager.countdown_changed.connect(func(number: int) -> void:
		for splash: SplashWidget in _splashes:
			splash.countdown(number))
	race.manager.racer_finished.connect(_on_racer_finished)
	if race.trial:
		race.trial.lap_completed.connect(func(number: int, time: float) -> void:
			if number < race.manager.laps:
				_splashes[0].announce(HudWidget.format_time(time)))


func _add_gauges(parent: Node, seat: int) -> void:
	_add(parent, InkWidget.new(), Control.PRESET_FULL_RECT, Vector2.ZERO, seat) # Sous le reste : les jauges restent lisibles.
	_add(parent, LapWidget.new(), Control.PRESET_TOP_LEFT, Vector2(420, 310), seat)
	_add(parent, ItemWidget.new(), Control.PRESET_CENTER_TOP, Vector2(300, 140), seat)
	_add(parent, MinimapWidget.new(), Control.PRESET_TOP_RIGHT, Vector2(230, 270), seat)
	_add(parent, RankWidget.new(), Control.PRESET_BOTTOM_LEFT, Vector2(340, 180), seat)
	_add(parent, SpeedWidget.new(), Control.PRESET_BOTTOM_RIGHT, Vector2(230, 220), seat)
	var splash := SplashWidget.new()
	_add(parent, splash, Control.PRESET_FULL_RECT, Vector2.ZERO, seat)
	_splashes.append(splash)


func _add(parent: Node, widget: HudWidget, preset: Control.LayoutPreset, area: Vector2 = Vector2.ZERO, seat: int = -1) -> void:
	widget.race = race
	widget.seat = seat
	widget.custom_minimum_size = area
	parent.add_child(widget)
	widget.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)


## Part de l'écran d'un joueur : plus grande que nature puis réduite, pour garder les mêmes éléments.
func _panel(area: Rect2, factor: float) -> Control:
	var panel := Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.scale = Vector2.ONE * factor
	add_child(panel)
	var fit := func() -> void:
		var screen := panel.get_viewport_rect().size
		panel.position = screen * area.position
		panel.size = screen * area.size / factor
	# La fenêtre survit à la course : sans débranchement, elle rappellerait `fit` avec un panneau libéré.
	var resized := get_viewport().size_changed
	resized.connect(fit)
	panel.tree_exiting.connect(func() -> void: resized.disconnect(fit))
	fit.call()
	return panel


func _on_racer_finished(racer: Racer) -> void:
	if not racer.is_player:
		return
	var splash := _splashes[racer.seat]
	if race.is_split() and not race.manager.everyone_home(): # Les autres roulent encore.
		splash.announce("ARRIVÉE !", HudWidget.ACCENT, 3.0)
	else:
		for each: SplashWidget in _splashes:
			each.clear()


## Manette débranchée : la course attend son joueur.
func _on_gamepad_changed(device: int, connected: bool) -> void:
	if not connected and not get_tree().paused and race.seats.any(func(seat: Seat) -> bool: return seat.device == device):
		_pause.toggle()
