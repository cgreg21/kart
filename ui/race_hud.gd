extends CanvasLayer
## Assemble les éléments du HUD de course (ui/hud) et relaie les événements de la course.

@export var race: Race

var _splash := SplashWidget.new()


func _ready() -> void:
	_add(LapWidget.new(), Control.PRESET_TOP_LEFT, Vector2(420, 310))
	_add(ItemWidget.new(), Control.PRESET_CENTER_TOP, Vector2(300, 140))
	_add(MinimapWidget.new(), Control.PRESET_TOP_RIGHT, Vector2(230, 270))
	_add(RankWidget.new(), Control.PRESET_BOTTOM_LEFT, Vector2(340, 180))
	_add(SpeedWidget.new(), Control.PRESET_BOTTOM_RIGHT, Vector2(230, 220))
	_add(ResultsWidget.new(), Control.PRESET_FULL_RECT)
	_add(_splash, Control.PRESET_FULL_RECT)
	# Pas de nouvel essai en Grand Prix : chaque manche compte.
	add_child(PauseMenu.new("Abandonner le Grand Prix") if race.grand_prix else \
			PauseMenu.new("Menu principal", func() -> void: get_tree().reload_current_scene()))
	# La course finit de se préparer après ses enfants : on attend une image.
	await get_tree().process_frame
	race.manager.countdown_changed.connect(_splash.countdown)
	race.manager.racer_finished.connect(func(racer: Racer) -> void:
		if racer.is_player:
			_splash.clear())
	if race.trial:
		race.trial.lap_completed.connect(func(number: int, time: float) -> void:
			if number < race.manager.laps:
				_splash.announce(HudWidget.format_time(time)))


func _add(widget: HudWidget, preset: Control.LayoutPreset, area: Vector2 = Vector2.ZERO) -> void:
	widget.race = race
	widget.custom_minimum_size = area
	add_child(widget)
	widget.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
