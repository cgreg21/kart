class_name ResultsWidget
extends HudWidget
## Tableaux d'arrivée : course, manche et fin de Grand Prix, contre-la-montre.

const WIDTH := 560.0
const ROW := 36.0

var _age: float = 0.0


func _process(delta: float) -> void:
	visible = race.manager.state == RaceManager.State.FINISHED
	_age = _age + delta if visible else 0.0
	super(delta)


## Une fois les lignes arrivées, seuls les temps des retardataires changent.
func _state() -> Array:
	return super() if _age < 2.0 else [race.gp_over, race.manager.racers.map(func(racer: Racer) -> Array: return [racer.rank, racer.finish_time])]


func _draw() -> void:
	if race.trial:
		_draw_trial(race.trial)
	elif race.gp_over:
		_draw_standings()
	else:
		_draw_arrival()


func _draw_arrival() -> void:
	var order := race.manager.racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.rank < b.rank)
	var top := _frame("ARRIVÉE", _ordinal(race.viewed.rank), order.size(), "continuer" if race.grand_prix else "recommencer")
	for i: int in order.size():
		var racer := order[i] as Racer
		var y := top + i * ROW
		var x := _row(y, i, racer.name, racer.color, racer == race.viewed or racer.is_player)
		var finish := format_time(racer.finish_time) if racer.has_finished() else ""
		var time_x := x + (372.0 if race.grand_prix else 500.0)
		if finish.is_empty():
			text(Vector2(time_x, y + 25), "en course", 17, FADED, 1.0, 0)
		else:
			digits(Vector2(time_x, y + 26), finish, 20, PAPER, 1.0)
		if race.grand_prix:
			var gained := GrandPrix.POINTS[racer.rank - 1]
			text(Vector2(x + 432, y + 26), "+%d" % gained, 19, ACCENT, 1.0, 0)
			text(Vector2(x + 500, y + 26), str(race.cup.total(racer.name) + gained), 21, PAPER, 1.0, 0)


func _draw_standings() -> void:
	var names := race.cup.standings()
	var place := names.find(race.viewed.name) + 1
	var top := _frame(race.cup.title().to_upper(), _ordinal(place), names.size(), "nouveau Grand Prix")
	for i: int in names.size():
		var color := PAPER
		var is_player := false
		for racer: Racer in race.manager.racers:
			if racer.name == names[i]:
				color = racer.color
				is_player = racer.is_player
		var x := _row(top + i * ROW, i, names[i], color, names[i] == race.viewed.name or is_player)
		var points := race.cup.total(names[i])
		text(Vector2(x + 500, top + i * ROW + 26), "%d %s" % [points, "pts" if points > 1 else "pt"], 20, PAPER, 1.0, 0)


func _draw_trial(trial: TimeTrial) -> void:
	var lines: Array[Array] = [["Temps", format_time(trial.run.time), PAPER]]
	if trial.best:
		lines.append(["Ancien record" if trial.new_record else "Record", format_time(trial.best.time), FADED])
		# Différence des temps affichés, pour que le compte tombe juste.
		var gap := snappedf(trial.run.time, 0.01) - snappedf(trial.best.time, 0.01)
		lines.append(["Écart", "%+.2f" % gap, GOOD if gap <= 0.0 else BAD])
	for i: int in trial.run.lap_times.size():
		lines.append(["Tour %d" % (i + 1), format_time(trial.run.lap_times[i]), PAPER])
	var top := _frame("NOUVEAU RECORD !" if trial.new_record else "ARRIVÉE", "", lines.size(), "recommencer")
	for i: int in lines.size():
		var y := top + i * ROW
		var x := (size.x - WIDTH) / 2.0 + 30.0
		slab(Rect2(x - 6, y + 2, WIDTH - 48, ROW - 4), Color(1, 1, 1, 0.12 if i == 0 else 0.05))
		text(Vector2(x + 18, y + 26), lines[i][0], 19, PAPER, 0.0, 0)
		digits(Vector2(x + 486, y + 26), lines[i][1], 22, lines[i][2], 1.0)


## Place du joueur, en grand dans le titre ; à plusieurs, les lignes en couleur suffisent.
func _ordinal(rank: int) -> String:
	return "" if race.is_split() else "%d%s" % [rank, "er" if rank == 1 else "e"]


## Cadre, titre et touche ; retourne l'ordonnée de la première ligne.
func _frame(title: String, badge: String, rows: int, action: String) -> float:
	var height := 74.0 + rows * ROW + 44.0
	var corner := ((size - Vector2(WIDTH, height)) / 2.0).round()
	draw_rect(Rect2(Vector2.ZERO, size), Color(NIGHT, 0.45))
	draw_style_box(_card(), Rect2(corner, Vector2(WIDTH, height)))
	plate(Rect2(corner + Vector2(-14, -6), Vector2(WIDTH + 28, 64)), Color.TRANSPARENT, RED.darkened(0.08))
	MenuArt.headline(self, corner + Vector2(28, 39), title, 35)
	if not badge.is_empty():
		MenuArt.title(self, corner + Vector2(WIDTH - 24, 40), badge, 38, GOLD, ACCENT, 1.0, false)
	text(corner + Vector2(WIDTH / 2.0, height - 16), "Entrée ou A : %s   ·   Échap ou Start : menu" % action, 17, FADED, 0.5, 0)
	return corner.y + 72.0


## Ligne d'un participant, qui glisse depuis la droite ; retourne son abscisse.
func _row(y: float, index: int, racer_name: String, color: Color, is_viewed: bool) -> float:
	var slide := 1.0 - ease(clampf(_age * 3.0 - index * 0.12, 0.0, 1.0), 0.3)
	var x := (size.x - WIDTH) / 2.0 + 24.0 + slide * size.x * 0.6
	slab(Rect2(x, y + 2, WIDTH - 48, ROW - 4), Color(ACCENT, 0.42) if is_viewed else Color(1, 1, 1, 0.1 if index % 2 == 0 else 0.05))
	text(Vector2(x + 46, y + 27), str(index + 1), 22, medal(index + 1), 1.0, 0)
	slab(Rect2(x + 60, y + 9, 24, ROW - 18), color)
	text(Vector2(x + 98, y + 26), racer_name, 20, PAPER, 0.0, 0)
	return x


func _card() -> StyleBoxFlat:
	var card := StyleBoxFlat.new()
	card.bg_color = Color(NIGHT, 0.95)
	card.set_corner_radius_all(18)
	card.border_color = RIM
	card.set_border_width_all(4)
	card.shadow_color = Color(NIGHT, 0.8)
	card.shadow_size = 5
	return card
