class_name HudWidget
extends Control
## Base des éléments du HUD : palette, police et formes communes, aussi reprises par les menus. Tout est dessiné par le code.
## Les couleurs sont relevées sur le logo : lettres crème et or cernées de pétrole, route turquoise, damier rouge.

const NIGHT := Color(0.012, 0.157, 0.188)
const INK := Color(NIGHT, 0.82)
const PAPER := Color(1.0, 0.95, 0.85)
const FADED := Color(PAPER, 0.62)
## Liseré crème des autocollants, et ombre des lettres crème.
const RIM := Color(0.99, 0.91, 0.765)
const TAN := Color(0.85, 0.69, 0.5)
const GOLD := Color(1.0, 0.78, 0.05)
const ACCENT := Color(0.98, 0.53, 0.03)
const TEAL := Color(0.03, 0.68, 0.71)
const ROAD := Color(0.015, 0.4, 0.44)
const RED := Color(0.87, 0.13, 0.08)
const WINE := Color(0.6, 0.02, 0.02)
const GOOD := Color(0.62, 0.92, 0.3)
const BAD := Color(1.0, 0.44, 0.32)
const MEDALS: Array[Color] = [GOLD, Color(0.86, 0.93, 0.92), Color(0.93, 0.58, 0.3)]
## Décalage horizontal par unité de hauteur : donne l'inclinaison des panneaux.
const SLANT := 0.2

## Image de dot() : côté, et marge pour le bord lissé (pixels).
const DOT_SIZE := 64
const DOT_MARGIN := 4.0

static var _dot: ImageTexture
static var _shared_font: FontVariation
## Largeurs déjà mesurées, par taille puis par texte : les mêmes chiffres reviennent sans cesse.
static var _widths: Dictionary[int, Dictionary] = {}

var race: Race
## Joueur dont parle l'élément en écran partagé ; -1 : celui que suit la course.
var seat: int = -1
var viewed: Racer:
	get:
		return race.viewed if seat < 0 else race.manager.humans[seat]


## Redessins par seconde au plus ; 0 : à chaque image. Dessiner coûte cher, surtout quatre fois en écran partagé.
var rate: float = 30.0

var _wait: float = 0.0
var _drawn: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if seat > 0: # Les joueurs ne redessinent pas tous à la même image.
		_wait = seat / 4.0 / maxf(rate, 1.0)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = maxf(_wait + 1.0 / rate, 0.0) if rate > 0.0 else 0.0
	var now := hash(_state())
	if now != _drawn:
		_drawn = now
		queue_redraw()


## Tout ce dont dépend le dessin : il n'est refait que si ces valeurs changent. Par défaut, toujours.
func _state() -> Array:
	return [Engine.get_process_frames()]


## Grandstander (licence OFL, assets/polices), dans sa graisse la plus forte : la plus proche des lettres du logo.
static func font() -> Font:
	if _shared_font == null:
		_shared_font = FontVariation.new()
		_shared_font.base_font = preload("res://assets/polices/Grandstander-Italic.ttf")
		_shared_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	return _shared_font


static func medal(rank: int) -> Color:
	return MEDALS[rank - 1] if rank <= MEDALS.size() else PAPER


static func format_time(seconds: float) -> String:
	# Arrondi avant le découpage : 59,999 s donne 1:00.00 et non 0:60.00.
	var hundredths := roundi(maxf(seconds, 0.0) * 100.0)
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]


func text_width(value: String, font_size: int) -> float:
	var known := _widths.get_or_add(font_size, {}) as Dictionary
	if value not in known:
		if known.size() > 500:
			known.clear()
		known[value] = font().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return known[value]


## `at` est sur la ligne de base ; `align` : 0 gauche, 0,5 centre, 1 droite.
func text(at: Vector2, value: String, font_size: int, color: Color = PAPER, align: float = 0.0, outline: int = -1) -> void:
	at.x -= text_width(value, font_size) * align
	var border := outline if outline >= 0 else maxi(font_size / 5, 4)
	if border > 0:
		draw_string_outline(font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border, Color(NIGHT, color.a))
	draw_string(font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Chiffres à largeur fixe : un chrono ne tremble pas.
func digits(at: Vector2, value: String, font_size: int, color: Color = PAPER, align: float = 0.0) -> void:
	var cell := text_width("0", font_size) * 1.04
	var widths: Array[float] = []
	var total := 0.0
	for character: String in value:
		widths.append(cell if character.is_valid_int() else cell * 0.52)
		total += widths[-1]
	at.x -= total * align
	# Tous les contours, puis tous les chiffres : deux appels de rendu au lieu de deux par chiffre.
	for border: int in [maxi(font_size / 5, 4), 0]:
		var left := at
		for i: int in value.length():
			var place := left + Vector2((widths[i] - text_width(value[i], font_size)) / 2.0, 0)
			if border > 0:
				draw_string_outline(font(), place, value[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border, Color(NIGHT, color.a))
			else:
				draw_string(font(), place, value[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
			left.x += widths[i]


## Panneau incliné, avec un filet coloré facultatif sur le bord gauche.
func slab(rect: Rect2, color: Color = INK, stripe: Color = Color.TRANSPARENT) -> void:
	var lean := rect.size.y * SLANT
	shape([rect.position + Vector2(lean, 0), rect.position + Vector2(rect.size.x, 0),
		rect.end - Vector2(lean, 0), rect.position + Vector2(0, rect.size.y)], color)
	if stripe.a > 0.0:
		shape([rect.position + Vector2(lean - 3, 0), rect.position + Vector2(lean + 4, 0),
			rect.position + Vector2(4, rect.size.y), rect.position + Vector2(-3, rect.size.y)], stripe)


## Panneau du HUD : comme `slab`, mais arrondi et cerné comme le logo. `stripe` colore le bord gauche.
func plate(rect: Rect2, stripe: Color = Color.TRANSPARENT, fill: Color = INK) -> void:
	var points := MenuArt.rounded(rect, minf(12.0, rect.size.y * 0.3))
	for i: int in points.size():
		points[i].x += (rect.end.y - points[i].y - rect.size.y / 2.0) * SLANT
	draw_colored_polygon(points, fill)
	if stripe.a > 0.0:
		var lean := rect.size.y * SLANT / 2.0
		shape([rect.position + Vector2(lean + 8, 7), rect.position + Vector2(lean + 14, 7),
			rect.position + Vector2(14 - lean, rect.size.y - 7), rect.position + Vector2(8 - lean, rect.size.y - 7)], stripe)
	points.append(points[0])
	points.append(points[1])
	draw_polyline(points, NIGHT, 8.0, true)
	draw_polyline(points, RIM, 3.0, true)


## Polygone aux bords lissés.
func shape(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Color(color, color.a * 0.6), 1.2, true)


## Cinq jauges de statistiques d'un kart, décalées selon l'inclinaison du panneau.
func stat_bars(at: Vector2, model: int) -> void:
	for i: int in KartCatalog.STATS.size():
		var row := at + Vector2(-4.8, 24.0) * i
		text(row + Vector2(0, 5), KartCatalog.STATS[i], 16, PAPER, 0.0, 0)
		for step: int in 10:
			var filled: bool = step < roundi(KartCatalog.LEVELS[model][i] / 2.0)
			slab(Rect2(row + Vector2(122 + step * 17, -8), Vector2(17, 14)), ACCENT if filled else Color(1, 1, 1, 0.14))


## Petit disque aux bords lissés. Une même image pour tous : dessinés à la suite, ils ne font qu'un appel de rendu.
func dot(center: Vector2, radius: float, color: Color) -> void:
	if _dot == null:
		_dot = _dot_texture()
	var half := radius * DOT_SIZE / (DOT_SIZE - 2.0 * DOT_MARGIN)
	draw_texture_rect(_dot, Rect2(center - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, color)


static func _dot_texture() -> ImageTexture:
	var image := Image.create_empty(DOT_SIZE, DOT_SIZE, true, Image.FORMAT_RGBA8)
	var radius := DOT_SIZE / 2.0 - DOT_MARGIN
	for y: int in DOT_SIZE:
		for x: int in DOT_SIZE:
			var out := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * DOT_SIZE / 2.0) - radius
			image.set_pixel(x, y, Color(1, 1, 1, clampf(0.5 - out / 2.0, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func disc(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, color)
	draw_arc(center, radius, 0.0, TAU, 32, Color(color, color.a * 0.7), 1.4, true)
