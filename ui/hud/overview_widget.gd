class_name OverviewWidget
extends MinimapWidget
## À trois joueurs, le quart d'écran libre : plan du circuit et place de chacun.


func _init() -> void:
	side = 0.5
	rate = 20.0


func _draw() -> void:
	draw_racers(race.manager.humans)
	var line := 34.0
	for human: Racer in race.manager.humans:
		slab(Rect2(16, line - 20, 172, 28), INK, human.color)
		text(Vector2(34, line), human.name, 17, PAPER, 0.0, 0)
		text(Vector2(172, line), str(human.rank), 20, medal(human.rank), 1.0, 0)
		line += 34.0
