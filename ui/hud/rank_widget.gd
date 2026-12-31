class_name RankWidget
extends HudWidget
## Place dans la course, ou écart avec le fantôme en contre-la-montre.

var _rank: int = 0
var _pop: float = 0.0
var _change: Color = PAPER


func _process(delta: float) -> void:
	var rank := viewed.rank
	if rank != _rank:
		if _rank != 0 and race.manager.state == RaceManager.State.RACING:
			_pop = 1.0
			_change = GOOD if rank < _rank else BAD
		_rank = rank
	_pop = move_toward(_pop, 0.0, delta * 2.2)
	super(delta)


func _state() -> Array:
	return [_rank, _pop, race.trial and race.manager.time > 1.0, snappedf(race.trial.gap, 0.1) if race.trial else 0.0]


func _draw() -> void:
	var base := Vector2(30, size.y - 34.0)
	if race.trial:
		if race.trial.best and race.manager.time > 1.0:
			var gap := snappedf(race.trial.gap, 0.1)
			plate(Rect2(base + Vector2(0, -78), Vector2(214, 92)), GOOD if gap <= 0.0 else BAD)
			text(base + Vector2(30, -50), "FANTÔME", 16, FADED, 0.0, 0)
			digits(base + Vector2(24, 0), "%+.1f s" % gap, 44, GOOD if gap <= 0.0 else BAD)
		return
	var number := str(_rank)
	var font_size := int(112.0 * (1.0 + 0.22 * ease(_pop, 0.5)))
	var color := medal(_rank).lerp(_change, _pop)
	MenuArt.title(self, base, number, font_size, color, color.lerp(ACCENT if _rank == 1 else TAN, 0.75))
	var x := text_width(number, font_size) + 22.0
	text(base + Vector2(x, -52), "er" if _rank == 1 else "e", 38, color)
	text(base + Vector2(x, -2), "/ %d" % race.manager.racers.size(), 26, FADED)
