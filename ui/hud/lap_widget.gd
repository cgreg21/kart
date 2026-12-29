class_name LapWidget
extends HudWidget
## Tour et chrono ; avant le départ, circuit, kart et statistiques.


func _state() -> Array:
	if race.manager.state == RaceManager.State.COUNTDOWN:
		return [0]
	return [viewed.tracker.lap, roundi((viewed.finish_time if viewed.has_finished() else race.manager.time) * 100.0)]


func _draw() -> void:
	if race.manager.state == RaceManager.State.COUNTDOWN:
		_draw_choices()
		return
	var racer := viewed
	var laps := race.manager.laps
	var lap := clampi(racer.tracker.lap + 1, 1, laps)
	slab(Rect2(16, 16, 262, 76), INK, ACCENT)
	_flag(Vector2(48, 31))
	text(Vector2(84, 49), "TOUR %d/%d" % [lap, laps], 23)
	for i: int in laps if laps <= 5 else 0:
		slab(Rect2(208 + i * 17, 34, 15, 13), ACCENT if i < lap else Color(1, 1, 1, 0.18))
	digits(Vector2(42, 82), format_time(racer.finish_time if racer.has_finished() else race.manager.time), 27)


func _draw_choices() -> void:
	if race.is_split(): # Peu de place : le joueur doit seulement se reconnaître.
		slab(Rect2(16, 16, 262, 76), INK, viewed.color)
		text(Vector2(46, 49), viewed.name.to_upper(), 25, viewed.color.lightened(0.45))
		text(Vector2(40, 78), KartCatalog.NAMES[viewed.model], 18, PAPER, 0.0, 0)
		return
	slab(Rect2(16, 16, 372, 58), INK, ACCENT)
	text(Vector2(44, 42), TrackCatalog.NAMES[race.track].to_upper(), 25)
	if race.grand_prix:
		text(Vector2(40, 63), "%s  ·  MANCHE %d/%d  ·  %s" % [race.cup.title().to_upper(), TrackCatalog.CUPS[race.cup.cup].find(race.track) + 1, race.cup.rounds(), Difficulty.NAMES[Race.chosen_difficulty].to_upper()], 14, ACCENT, 0.0, 0)
	else:
		text(Vector2(40, 63), "CONTRE-LA-MONTRE" if race.time_trial else "COURSE  ·  %d TOURS  ·  %s" % [race.manager.laps, Difficulty.NAMES[Race.chosen_difficulty].to_upper()], 14, ACCENT, 0.0, 0)
	slab(Rect2(16, 84, 372, 172), INK, viewed.color)
	text(Vector2(68, 116), KartCatalog.NAMES[viewed.model].to_upper(), 27, viewed.color.lightened(0.45))
	stat_bars(Vector2(62, 142), viewed.model)


func _flag(at: Vector2) -> void:
	for x: int in 4:
		for y: int in 3:
			slab(Rect2(at + Vector2(x * 7 - y * 1.4, y * 7), Vector2(8.4, 7)), PAPER if (x + y) % 2 == 0 else Color(0.1, 0.12, 0.2))
