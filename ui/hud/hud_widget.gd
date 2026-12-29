class_name HudWidget
extends Control
## Base des éléments du HUD : palette, police et formes communes. Tout est dessiné par le code.

const INK := Color(0.05, 0.07, 0.14, 0.78)
const PAPER := Color(0.98, 0.97, 0.93)
const FADED := Color(0.98, 0.97, 0.93, 0.55)
const ACCENT := Color(1.0, 0.62, 0.12)
const GOOD := Color(0.4, 1.0, 0.55)
const BAD := Color(1.0, 0.5, 0.42)
const MEDALS: Array[Color] = [Color(1.0, 0.82, 0.25), Color(0.82, 0.88, 0.95), Color(0.93, 0.6, 0.35)]
## Décalage horizontal par unité de hauteur : donne l'inclinaison des panneaux.
const SLANT := 0.2

static var _shared_font: SystemFont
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


static func font() -> SystemFont:
	if _shared_font == null:
		_shared_font = SystemFont.new()
		_shared_font.font_names = PackedStringArray(["Montserrat", "Inter", "Segoe UI", "Helvetica Neue", "Adwaita Sans", "DejaVu Sans", "sans-serif"])
		_shared_font.font_weight = 800
		_shared_font.font_italic = true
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
		draw_string_outline(font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border, Color(0.04, 0.05, 0.1, color.a))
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
	for i: int in value.length():
		text(at + Vector2(widths[i] / 2.0, 0), value[i], font_size, color, 0.5)
		at.x += widths[i]


## Panneau incliné, avec un filet coloré facultatif sur le bord gauche.
func slab(rect: Rect2, color: Color = INK, stripe: Color = Color.TRANSPARENT) -> void:
	var lean := rect.size.y * SLANT
	shape([rect.position + Vector2(lean, 0), rect.position + Vector2(rect.size.x, 0),
		rect.end - Vector2(lean, 0), rect.position + Vector2(0, rect.size.y)], color)
	if stripe.a > 0.0:
		shape([rect.position + Vector2(lean - 3, 0), rect.position + Vector2(lean + 4, 0),
			rect.position + Vector2(4, rect.size.y), rect.position + Vector2(-3, rect.size.y)], stripe)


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


func disc(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, color)
	draw_arc(center, radius, 0.0, TAU, 32, Color(color, color.a * 0.7), 1.4, true)
