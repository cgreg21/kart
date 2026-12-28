extends CanvasLayer
## HUD de course : place, tour, chrono, vitesse, compte à rebours et résultats.

@export var race: Race

var _rank: Label
var _lap: Label
var _speed: Label
var _center: Label
var _results: Label
var _items: Label
var _charge := ProgressBar.new()
var _charge_style := StyleBoxFlat.new()
var _center_time: float = 0.0


func _ready() -> void:
	_rank = _label(64, Control.PRESET_BOTTOM_LEFT)
	_lap = _label(24, Control.PRESET_TOP_LEFT)
	_speed = _label(32, Control.PRESET_BOTTOM_RIGHT)
	_center = _label(120, Control.PRESET_CENTER)
	_results = _label(24, Control.PRESET_CENTER)
	_items = _label(40, Control.PRESET_CENTER_TOP)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.05, 0.07, 0.12, 0.8)
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(20)
	_results.add_theme_stylebox_override("normal", panel)
	_charge.show_percentage = false
	_charge.custom_minimum_size = Vector2(260, 12)
	_charge.add_theme_stylebox_override("fill", _charge_style)
	add_child(_charge)
	_charge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 28)
	# La course est prête avant son HUD ou après lui selon l'ordre des nœuds : on attend une image.
	await get_tree().process_frame
	race.manager.countdown_changed.connect(_on_countdown)
	race.manager.racer_finished.connect(_on_racer_finished)
	if race.trial:
		race.trial.lap_completed.connect(_on_lap_completed)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		get_tree().paused = not get_tree().paused
	var racer := race.viewed
	var kart := racer.kart
	_rank.text = "%d%s" % [racer.rank, "er" if racer.rank == 1 else "e"]
	if race.trial:
		_show_gap()
	_lap.text = "Tour %d/%d   %s%s" % [clampi(racer.tracker.lap + 1, 1, race.manager.laps), race.manager.laps,
		_time(racer.finish_time if racer.has_finished() else race.manager.time), "   PAUSE" if get_tree().paused else ""]
	if race.manager.state == RaceManager.State.COUNTDOWN:
		_lap.text = _describe_choices()
	_speed.text = "%d km/h" % roundi(absf(kart.forward_speed) * 3.6)
	_charge.visible = kart.drift.is_drifting()
	_charge.max_value = kart.stats.charge_thresholds[-1]
	_charge.value = kart.drift.charge
	_charge_style.bg_color = KartVisuals.LEVEL_COLORS[kart.drift.level]
	_show_items(kart.items)
	_center_time -= delta
	_center.visible = _center_time > 0.0
	_results.visible = race.manager.state == RaceManager.State.FINISHED
	if _results.visible:
		_results.text = _describe_results()


## Circuit et kart, avec leurs touches tant qu'il n'y a pas de menu.
func _describe_choices() -> String:
	var lines: PackedStringArray = [TrackCatalog.NAMES[race.track] + ("   Grand Prix, manche %d/%d" % [race.track + 1, TrackCatalog.NAMES.size()] \
			if race.grand_prix else "   (Page ↓ : autre circuit)"), ""]
	lines.append(KartCatalog.NAMES[race.viewed.model] + ("   (Page ↑ : autre kart)" if race.can_change_kart() else ""))
	for i: int in KartCatalog.STATS.size():
		var filled := roundi(KartCatalog.LEVELS[race.viewed.model][i] / 2.0)
		lines.append("%-13s %s%s" % [KartCatalog.STATS[i], "●".repeat(filled), "○".repeat(10 - filled)])
	return "\n".join(lines)


## Contre la montre, l'écart avec le fantôme remplace la place.
func _show_gap() -> void:
	var known := race.trial.best != null and race.manager.time > 1.0
	_rank.text = "%+.1f s" % race.trial.gap if known else ""
	_rank.modulate = Color(0.45, 1.0, 0.55) if race.trial.gap <= 0.0 else Color(1.0, 0.55, 0.45)


func _on_lap_completed(number: int, time: float) -> void:
	if number < race.manager.laps:
		_center.text = _time(time)
		_center_time = 1.5


## Objet prêt en couleur, puis l'objet en réserve.
func _show_items(items: ItemController) -> void:
	var texts: PackedStringArray = []
	var first := 0
	while first < items.held.size():
		var kind := items.held[first]
		var same := 1
		while first + same < items.held.size() and items.held[first + same] == kind:
			same += 1
		texts.append("[ %s%s ]" % [ItemCatalog.NAMES[kind].to_upper(), " ×%d" % same if same > 1 else ""])
		first += same
	if items.roulette > 0.0:
		var shown := int(items.roulette * 12.0) % ItemCatalog.NAMES.size()
		texts.append("[ %s… ]" % ItemCatalog.NAMES[shown])
	_items.text = "  ".join(texts)
	_items.modulate = ItemCatalog.COLORS[items.held[0]] if not items.held.is_empty() else Color(1, 1, 1, 0.7)


func _on_countdown(number: int) -> void:
	_center.text = str(number) if number > 0 else "PARTEZ !"
	_center_time = 0.95


func _on_racer_finished(racer: Racer) -> void:
	if racer.is_player:
		_center_time = 0.0


func _describe_results() -> String:
	if race.trial:
		return _describe_trial()
	if race.gp_over:
		return _describe_standings()
	var order := race.manager.racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.rank < b.rank)
	var lines: PackedStringArray = ["ARRIVÉE", ""]
	for racer: Racer in order:
		var gained := "  %+3d = %2d" % [GrandPrix.POINTS[racer.rank - 1],
				GrandPrix.current.total(racer.name) + GrandPrix.POINTS[racer.rank - 1]] if race.grand_prix else ""
		lines.append("%2d  %-10s %9s%s%s" % [racer.rank, racer.name,
			_time(racer.finish_time) if racer.has_finished() else "en course", gained, "  ◄" if racer.is_player else ""])
	lines.append("\nEntrée ou A : %s" % ("continuer" if race.grand_prix else "recommencer"))
	return "\n".join(lines)


func _describe_standings() -> String:
	var names := GrandPrix.current.standings()
	var player_name := race.viewed.name
	var place := names.find(player_name) + 1
	var lines: PackedStringArray = ["GRAND PRIX TERMINÉ : %d%s" % [place, "er" if place == 1 else "e"], ""]
	for i: int in names.size():
		lines.append("%2d  %-10s %3d points%s" % [i + 1, names[i], GrandPrix.current.total(names[i]), "  ◄" if names[i] == player_name else ""])
	lines.append("\nEntrée ou A : nouveau Grand Prix")
	return "\n".join(lines)


func _describe_trial() -> String:
	var trial := race.trial
	var lines: PackedStringArray = ["NOUVEAU RECORD !" if trial.new_record else "ARRIVÉE", "", "Temps    %s" % _time(trial.run.time)]
	if trial.best:
		lines.append("Ancien   %s  (%+.2f s)" % [_time(trial.best.time), trial.gap] if trial.new_record else \
				"Record   %s  (%+.2f s)" % [_time(trial.best.time), trial.gap])
	for i: int in trial.run.lap_times.size():
		lines.append("Tour %d   %s" % [i + 1, _time(trial.run.lap_times[i])])
	lines.append("\nEntrée ou A : recommencer")
	return "\n".join(lines)


func _time(seconds: float) -> String:
	return "%d:%05.2f" % [int(seconds / 60.0), fmod(maxf(seconds, 0.0), 60.0)]


func _label(size: int, preset: Control.LayoutPreset) -> Label:
	var label := Label.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["JetBrains Mono", "DejaVu Sans Mono", "Consolas", "monospace"])
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", maxi(size / 5, 5))
	add_child(label)
	label.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 20)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset in [Control.PRESET_CENTER, Control.PRESET_CENTER_TOP] else \
			Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_BOTTOM_RIGHT else Control.GROW_DIRECTION_END
	label.grow_vertical = Control.GROW_DIRECTION_BOTH if preset == Control.PRESET_CENTER else \
			Control.GROW_DIRECTION_END if preset in [Control.PRESET_TOP_LEFT, Control.PRESET_CENTER_TOP] else Control.GROW_DIRECTION_BEGIN
	return label
