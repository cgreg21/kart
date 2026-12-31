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
	plate(Rect2(24, 18, 254, 78), ACCENT)
	_flag(Vector2(48, 31))
	text(Vector2(84, 49), "TOUR %d/%d" % [lap, laps], 23)
	for i: int in laps if laps <= 5 else 0:
		slab(Rect2(208 + i * 17, 34, 15, 13), ACCENT if i < lap else Color(1, 1, 1, 0.18))
	digits(Vector2(46, 84), format_time(racer.finish_time if racer.has_finished() else race.manager.time), 27)


func _draw_choices() -> void:
	if race.is_split(): # Peu de place : le joueur doit seulement se reconnaître.
		plate(Rect2(24, 18, 254, 78), viewed.color)
		text(Vector2(56, 52), viewed.name.to_upper(), 25, viewed.color.lightened(0.45))
		text(Vector2(50, 81), KartCatalog.NAMES[viewed.model], 18, PAPER, 0.0, 0)
		return
	plate(Rect2(24, 18, 366, 60), ACCENT)
	text(Vector2(58, 46), TrackCatalog.NAMES[race.track].to_upper(), 25)
	if race.grand_prix:
		text(Vector2(54, 68), "%s  ·  MANCHE %d/%d  ·  %s" % [race.cup.title().to_upper(), TrackCatalog.CUPS[race.cup.cup].find(race.track) + 1, race.cup.rounds(), EngineClass.NAMES[Race.chosen_engine]], 14, ACCENT, 0.0, 0)
	else:
		text(Vector2(54, 68), "CONTRE-LA-MONTRE  ·  %s" % EngineClass.NAMES[Race.chosen_engine] if race.time_trial else "COURSE  ·  %d TOURS  ·  %s" % [race.manager.laps, EngineClass.NAMES[Race.chosen_engine]], 14, ACCENT, 0.0, 0)
	plate(Rect2(24, 92, 366, 170), viewed.color)
	text(Vector2(76, 122), KartCatalog.NAMES[viewed.model].to_upper(), 27, viewed.color.lightened(0.45))
	stat_bars(Vector2(70, 146), viewed.model)


func _flag(at: Vector2) -> void:
	slab(Rect2(at + Vector2(-2.8, 0), Vector2(32.2, 21)), WINE)
	for x: int in 4:
		for y: int in 3:
			if (x + y) % 2 == 0:
				slab(Rect2(at + Vector2(x * 7 - y * 1.4, y * 7), Vector2(8.4, 7)), PAPER)
