class_name MinimapWidget
extends TrackMap
## Plan du circuit avec tous les karts, calé contre le bord droit.


func _init() -> void:
	side = 1.0


func builder() -> RibbonBuilder:
	return race.builder


func _draw() -> void:
	if race.trial and race.trial.ghost():
		disc(_place(race.trial.ghost().global_position), 5.5, Color(0.5, 0.8, 1.0, 0.85))
	# Du dernier au premier, le joueur par-dessus tous.
	var order := race.manager.racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.rank > b.rank)
	for racer: Racer in order:
		if racer != race.viewed:
			var at := _place(racer.kart.global_position)
			disc(at, 6.0, Color(0.05, 0.07, 0.14))
			disc(at, 4.4, racer.color)
	var center := _place(race.viewed.kart.global_position)
	var ahead := _flat(race.viewed.kart.forward()).normalized()
	if ahead == Vector2.ZERO:
		ahead = Vector2.UP
	for layer: Array in [[13.0, PAPER], [9.0, race.viewed.color]]:
		var r: float = layer[0]
		shape([center + ahead * r, center - ahead * r * 0.75 + ahead.orthogonal() * r * 0.8,
			center - ahead * r * 0.35, center - ahead * r * 0.75 - ahead.orthogonal() * r * 0.8], layer[1])
