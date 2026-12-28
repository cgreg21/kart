class_name LapWidget
extends HudWidget
## Tour et chrono ; avant le départ, circuit, kart et statistiques.

const KEY := Color(0.93, 0.92, 0.88)


func _draw() -> void:
	if race.manager.state == RaceManager.State.COUNTDOWN:
		_draw_choices()
		return
	var racer := race.viewed
	var laps := race.manager.laps
	var lap := clampi(racer.tracker.lap + 1, 1, laps)
	slab(Rect2(16, 16, 262, 76), INK, ACCENT)
	_flag(Vector2(48, 31))
	text(Vector2(84, 49), "TOUR %d/%d" % [lap, laps], 23)
	for i: int in laps if laps <= 5 else 0:
		slab(Rect2(208 + i * 17, 34, 15, 13), ACCENT if i < lap else Color(1, 1, 1, 0.18))
	digits(Vector2(42, 82), format_time(racer.finish_time if racer.has_finished() else race.manager.time), 27)


func _draw_choices() -> void:
	slab(Rect2(16, 16, 372, 58), INK, ACCENT)
	text(Vector2(44, 42), TrackCatalog.NAMES[race.track].to_upper(), 25)
	if race.grand_prix:
		text(Vector2(40, 63), "GRAND PRIX  ·  MANCHE %d/%d" % [race.track + 1, TrackCatalog.NAMES.size()], 14, ACCENT, 0.0, 0)
	else:
		_key(Vector2(38, 50), "Page ↓", "autre circuit")
	slab(Rect2(16, 84, 372, 206), INK, race.viewed.color)
	text(Vector2(68, 116), KartCatalog.NAMES[race.viewed.model].to_upper(), 27, race.viewed.color.lightened(0.45))
	for i: int in KartCatalog.STATS.size():
		var y := 142.0 + i * 24.0
		text(Vector2(62 - i * 4.8, y + 5), KartCatalog.STATS[i], 16, PAPER, 0.0, 0)
		for step: int in 10:
			var filled: bool = step < roundi(KartCatalog.LEVELS[race.viewed.model][i] / 2.0)
			slab(Rect2(184 + step * 17 - i * 4.8, y - 8, 17, 14), ACCENT if filled else Color(1, 1, 1, 0.14))
	if race.can_change_kart():
		_key(Vector2(34, 264), "Page ↑", "autre kart")


func _key(at: Vector2, key: String, action: String) -> void:
	var width := text_width(key, 13) + 14.0
	draw_rect(Rect2(at, Vector2(width, 18)), KEY)
	text(at + Vector2(7, 14), key, 13, Color(0.1, 0.12, 0.2), 0.0, 0)
	text(at + Vector2(width + 8, 14), action, 14, FADED, 0.0, 0)


func _flag(at: Vector2) -> void:
	for x: int in 4:
		for y: int in 3:
			slab(Rect2(at + Vector2(x * 7 - y * 1.4, y * 7), Vector2(8.4, 7)), PAPER if (x + y) % 2 == 0 else Color(0.1, 0.12, 0.2))
