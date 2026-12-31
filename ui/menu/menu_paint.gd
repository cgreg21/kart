class_name MenuPaint
## Contenu des tuiles du menu : chaque fonction reçoit la tuile, puis ce que MainMenu lui a lié.


## Grande tuile de l'accueil : les pilotes à droite, le titre à gauche.
static func crew(tile: MenuTile, title: String, models: Array) -> void:
	var side := tile.size.y - 6.0
	for i: int in range(models.size() - 1, -1, -1):
		var at := Rect2(tile.size.x - side - 6.0 - i * side * 0.62, 4, side, side)
		# Le bord gauche s'efface : certains portraits y sont coupés net.
		var shade := Color.WHITE.darkened(i * 0.12)
		for part: Array in [[0.0, 0.22, 0.0, 1.0], [0.22, 1.0, 1.0, 1.0]]:
			var piece := Rect2(at.position + Vector2(side * part[0], 0), Vector2(side * (part[1] - part[0]), side))
			tile.draw_polygon([piece.position, piece.position + Vector2(piece.size.x, 0), piece.end, piece.position + Vector2(0, piece.size.y)],
				[Color(shade, part[2]), Color(shade, part[3]), Color(shade, part[3]), Color(shade, part[2])],
				[Vector2(part[0], 0), Vector2(part[1], 0), Vector2(part[1], 1), Vector2(part[0], 1)], MenuArt.portrait(models[i]))
	MenuArt.title(tile, Vector2(30, tile.size.y / 2.0 + 14.0), title, 42, HudWidget.PAPER, HudWidget.TAN, 0.0, false)


static func button(tile: MenuTile, title: String, icon: Callable) -> void:
	icon.call(tile, Vector2(tile.size.x / 2.0, 46), 28.0)
	MenuArt.text(tile, Vector2(tile.size.x / 2.0, tile.size.y - 14.0), title, 19, HudWidget.PAPER, 0.5)


## Épreuve : grande icône sur un damier pâle, nom dans une bande.
static func poster(tile: MenuTile, title: String, icon: Callable) -> void:
	MenuArt.checkers(tile, Rect2(6, tile.size.y - 134, tile.size.x - 12, 40), 20.0, Color(1, 1, 1, 0.13))
	icon.call(tile, Vector2(tile.size.x / 2.0, 154), 98.0)
	tile.draw_rect(Rect2(0, tile.size.y - 94, tile.size.x, 58), Color(MenuArt.NIGHT, 0.82))
	MenuArt.title(tile, Vector2(tile.size.x / 2.0, tile.size.y - 54.0), title, 33, HudWidget.PAPER, HudWidget.TAN, 0.5, false)


static func engine(tile: MenuTile, level: int, menu: MainMenu) -> void:
	var middle := tile.size.x / 2.0
	MenuIcons.gauge(tile, Vector2(middle, 100), 74.0, level, MenuArt.FOCUS)
	var number := EngineClass.NAMES[level].trim_suffix("cc")
	var wide := MenuArt.width(number, 92)
	var left := middle - (wide + MenuArt.width("cc", 40)) / 2.0
	MenuArt.title(tile, Vector2(left, 236), number, 92, HudWidget.PAPER, HudWidget.TAN, 0.0, false)
	MenuArt.title(tile, Vector2(left + wide + 2.0, 236), "cc", 40, HudWidget.PAPER, HudWidget.TAN, 0.0, false)
	tile.draw_rect(Rect2(0, 262, tile.size.x, 66), Color(MenuArt.NIGHT, 0.82))
	MenuArt.text(tile, Vector2(middle, 290), "%d km/h" % roundi(KartCatalog.stats(0).max_speed * EngineClass.RATIOS[level] * 3.6), 21, MenuArt.FOCUS, 0.5, 0)
	var rivals := "Adversaires %s" % ["faciles", "normaux", "difficiles"][EngineClass.rivals(level as EngineClass.Level, GameSettings.values.rivals)]
	MenuArt.text(tile, Vector2(middle, 315), rivals if menu.has_rivals() else "Seul en piste", 16, HudWidget.PAPER, 0.5, 0)


static func face(tile: MenuTile, model: int) -> void:
	MenuArt.picture(tile, MenuArt.portrait(model), Rect2(Vector2(2, 2), tile.size - Vector2(4, 4)), 16.0)


static func photo(tile: MenuTile, title: String) -> void:
	var strip := Rect2(0, tile.size.y - 26, tile.size.x, 26)
	MenuArt.panel(tile, strip, 10.0, Color(MenuArt.NIGHT, 0.8), Color(MenuArt.NIGHT, 0.8))
	MenuArt.text(tile, Vector2(tile.size.x / 2.0, tile.size.y - 8.0), title, 15, HudWidget.PAPER, 0.5, 0)


static func trophy(tile: MenuTile, cup: int) -> void:
	MenuIcons.cup(tile, Vector2(tile.size.x / 2.0, 92), 70.0, cup)
	tile.draw_rect(Rect2(0, tile.size.y - 54, tile.size.x, 40), Color(MenuArt.NIGHT, 0.82))
	MenuArt.text(tile, Vector2(tile.size.x / 2.0, tile.size.y - 25.0), GrandPrix.cup_title(cup), 23, HudWidget.PAPER, 0.5)
