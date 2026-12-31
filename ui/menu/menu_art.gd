class_name MenuArt
## Formes, textes et images communs aux écrans du menu. Tout se dessine dans le `_draw` du CanvasItem donné.

const NIGHT := HudWidget.NIGHT
const FOCUS := HudWidget.GOLD
const CUP_COLORS: Array[Color] = [HudWidget.TEAL, Color(0.45, 0.66, 0.16), Color(0.93, 0.38, 0.04), Color(0.31, 0.3, 0.66)]
## Points par coin arrondi.
const CORNER := 6

## Images déjà lues : un dessin ne retient pas sa texture, qui deviendrait blanche.
static var _pictures: Dictionary[String, Texture2D] = {}


static func portrait(model: int) -> Texture2D:
	return _picture("pilote_%d" % model)


static func photo(track: int) -> Texture2D:
	return _picture(TrackCatalog.IDS[track])


static func _picture(title: String) -> Texture2D:
	if title not in _pictures:
		_pictures[title] = load("res://assets/menu/%s.webp" % title)
	return _pictures[title]


static func rounded(rect: Rect2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var centers: Array[Vector2] = [rect.position + Vector2.ONE * radius, Vector2(rect.end.x - radius, rect.position.y + radius),
		rect.end - Vector2.ONE * radius, Vector2(rect.position.x + radius, rect.end.y - radius)]
	for corner: int in 4:
		for i: int in CORNER + 1:
			points.append(centers[corner] + Vector2.from_angle(PI + (corner + float(i) / CORNER) * PI / 2.0) * radius)
	return points


## Panneau arrondi, en dégradé de haut en bas.
static func panel(on: CanvasItem, rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	var points := rounded(rect, radius)
	var colors: PackedColorArray = []
	for point: Vector2 in points:
		colors.append(top.lerp(bottom, (point.y - rect.position.y) / rect.size.y))
	on.draw_polygon(points, colors)
	points.append(points[0])
	colors.append(colors[0])
	on.draw_polyline_colors(points, colors, 1.4, true)


static func ring(on: CanvasItem, rect: Rect2, radius: float, width: float, color: Color) -> void:
	var points := rounded(rect, radius)
	points.append(points[0])
	points.append(points[1])
	on.draw_polyline(points, color, width, true)


## Image recadrée au centre pour remplir le rectangle.
static func picture(on: CanvasItem, texture: Texture2D, rect: Rect2, radius: float, tint: Color = Color.WHITE) -> void:
	var fill := texture.get_size() / rect.size
	var span := Vector2.ONE * minf(fill.x, fill.y) / fill
	var uvs: PackedVector2Array = []
	var points := rounded(rect, radius)
	for point: Vector2 in points:
		uvs.append((point - rect.get_center()) / rect.size * span + Vector2.ONE / 2.0)
	on.draw_polygon(points, [tint], uvs, texture)


static func checkers(on: CanvasItem, rect: Rect2, cell: float, color: Color) -> void:
	for x: int in ceili(rect.size.x / cell):
		for y: int in ceili(rect.size.y / cell):
			if (x + y) % 2 == 0:
				on.draw_rect(Rect2(rect.position + Vector2(x, y) * cell, Vector2.ONE * cell).intersection(rect), color)


## Panneau façon autocollant : ombre portée, liseré `rim`, cerne pétrole, puis le dégradé.
static func sticker(on: CanvasItem, rect: Rect2, radius: float, top: Color, bottom: Color, rim: Color = HudWidget.RIM, width: float = 4.0) -> void:
	var edge := width * 1.6
	panel(on, Rect2(rect.position + Vector2(0, width * 1.6), rect.size).grow(edge), radius + edge, Color(NIGHT, 0.4), Color(NIGHT, 0.4))
	panel(on, rect.grow(edge), radius + edge, rim, rim)
	panel(on, rect.grow(width * 0.6), radius + width * 0.6, NIGHT, NIGHT)
	panel(on, rect, radius, top, bottom)


## Lettres du logo : claires en haut, ombrées en bas, cernées de pétrole puis, avec `rim`, d'un liseré crème.
static func title(on: CanvasItem, at: Vector2, value: String, font_size: int, light: Color = HudWidget.PAPER, dark: Color = HudWidget.TAN, align: float = 0.0, rim: bool = true) -> void:
	at.x -= width(value, font_size) * align
	var border := maxi(font_size / 4, 5)
	var relief := maxf(font_size * 0.045, 1.5)
	if rim:
		on.draw_string_outline(HudWidget.font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border + maxi(font_size / 7, 5), Color(HudWidget.RIM, light.a))
	on.draw_string_outline(HudWidget.font(), at + Vector2(0, relief), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border, Color(NIGHT, light.a))
	on.draw_string(HudWidget.font(), at + Vector2(0, relief), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(dark, light.a))
	on.draw_string(HudWidget.font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, light)


## Premier mot en crème, le reste en or, comme « Wild » et « Rush ».
static func headline(on: CanvasItem, at: Vector2, value: String, font_size: int, align: float = 0.0, rim: bool = false) -> void:
	var cut := value.find(" ") + 1
	at.x -= width(value, font_size) * align
	if cut > 0:
		title(on, at, value.left(cut), font_size, HudWidget.PAPER, HudWidget.TAN, 0.0, rim)
	title(on, at + Vector2(width(value.left(cut), font_size), 0), value.substr(cut), font_size, HudWidget.GOLD, HudWidget.ACCENT, 0.0, rim)


## `at` est sur la ligne de base ; `align` : 0 gauche, 0,5 centre, 1 droite.
static func text(on: CanvasItem, at: Vector2, value: String, font_size: int, color: Color = HudWidget.PAPER, align: float = 0.0, border: int = -1, edge: Color = NIGHT) -> void:
	at.x -= width(value, font_size) * align
	border = border if border >= 0 else maxi(font_size / 5, 4)
	if border > 0:
		on.draw_string_outline(HudWidget.font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border, Color(edge, edge.a * color.a))
	on.draw_string(HudWidget.font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func width(value: String, font_size: int) -> float:
	return HudWidget.font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Logo du jeu, sur `width` de large.
static func logo(on: CanvasItem, at: Vector2, width: float) -> void:
	var image := _picture("logo")
	on.draw_texture_rect(image, Rect2(at, Vector2(width, width * image.get_height() / image.get_width())), false)
