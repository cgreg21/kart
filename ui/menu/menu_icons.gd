class_name MenuIcons
## Icônes vectorielles du menu. `r` : demi-taille.

const GOLD := HudWidget.GOLD
const STEEL := Color(0.74, 0.86, 0.85)
const INK := MenuArt.NIGHT


static func trophy(on: CanvasItem, c: Vector2, r: float) -> void:
	for side: float in [-1.0, 1.0]:
		on.draw_arc(c + Vector2(side * 0.56, -0.42) * r, r * 0.3, 0.0, TAU, 24, INK, r * 0.26, true)
		on.draw_arc(c + Vector2(side * 0.56, -0.42) * r, r * 0.3, 0.0, TAU, 24, GOLD.darkened(0.15), r * 0.13, true)
	var bowl: PackedVector2Array = [Vector2(-0.62, -0.9), Vector2(0.62, -0.9), Vector2(0.56, -0.3), Vector2(0.34, 0.08), Vector2(0.12, 0.24), Vector2(0.12, 0.52),
		Vector2(0.44, 0.62), Vector2(0.44, 0.86), Vector2(-0.44, 0.86), Vector2(-0.44, 0.62), Vector2(-0.12, 0.52), Vector2(-0.12, 0.24), Vector2(-0.34, 0.08), Vector2(-0.56, -0.3)]
	_shape(on, c, r, bowl, GOLD)
	_flat(on, c, r, [Vector2(-0.46, -0.78), Vector2(-0.24, -0.78), Vector2(-0.2, -0.05), Vector2(-0.38, -0.3)], Color(1, 1, 1, 0.65))
	_star(on, c + Vector2(0.08, -0.4) * r, r * 0.26, HudWidget.PAPER)


static func flag(on: CanvasItem, c: Vector2, r: float) -> void:
	on.draw_line(c + Vector2(-0.72, -0.92) * r, c + Vector2(-0.5, 0.95) * r, INK, r * 0.24, true)
	on.draw_line(c + Vector2(-0.72, -0.92) * r, c + Vector2(-0.5, 0.95) * r, STEEL, r * 0.12, true)
	var at := func(u: float, v: float) -> Vector2: # Toile ondulée, u et v de 0 à 1.
		return Vector2(-0.68 + v * 0.12 + u * 1.5, -0.84 + v * 1.0 + 0.13 * sin(u * 5.0))
	var edge: PackedVector2Array = []
	for i: int in 13:
		edge.append(at.call(i / 12.0, 0.0))
	for i: int in 13:
		edge.append(at.call(1.0 - i / 12.0, 1.0))
	_shape(on, c, r, edge, HudWidget.PAPER)
	for x: int in 6:
		for y: int in 4:
			if (x + y) % 2 == 0:
				_flat(on, c, r, [at.call(x / 6.0, y / 4.0), at.call((x + 1) / 6.0, y / 4.0), at.call((x + 1) / 6.0, (y + 1) / 4.0), at.call(x / 6.0, (y + 1) / 4.0)], INK)


static func stopwatch(on: CanvasItem, c: Vector2, r: float) -> void:
	c.y += r * 0.12
	for part: Array in [[INK, 0.12], [STEEL, 0.0]]:
		var grow: float = part[1] / 2.0
		on.draw_rect(Rect2(c + Vector2(-0.14 - grow, -1.06 - grow) * r, Vector2(0.28 + grow * 2.0, 0.3 + grow) * r), part[0])
		on.draw_line(c + Vector2(0.5, -0.62) * r, c + Vector2(0.68, -0.8) * r, part[0], r * (0.2 + part[1]), true)
	_disc(on, c, r * 0.84, INK)
	_disc(on, c, r * 0.77, STEEL)
	_disc(on, c, r * 0.6, HudWidget.PAPER)
	_flat(on, c, r, _sector(0.6, -PI / 2.0, 0.35), HudWidget.RED)
	for i: int in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		on.draw_line(c + way * r * 0.55, c + way * r * (0.42 if i % 3 == 0 else 0.49), INK, r * 0.06, true)
	on.draw_line(c, c + Vector2.from_angle(0.35) * r * 0.5, INK, r * 0.1, true)
	_disc(on, c, r * 0.1, INK)


static func gear(on: CanvasItem, c: Vector2, r: float) -> void:
	for part: Array in [[INK, 0.1], [STEEL, 0.0]]:
		for i: int in 8:
			var way := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
			on.draw_line(c, c + way * r * (0.88 + part[1] * 0.5), part[0], r * (0.3 + part[1]), true)
		_disc(on, c, r * (0.66 + part[1] * 0.5), part[0])
	_disc(on, c, r * 0.3, INK)


## Porte ouverte et flèche vers la sortie.
static func door(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [Vector2(-0.75, -0.85), Vector2(0.15, -0.85), Vector2(0.15, 0.85), Vector2(-0.75, 0.85)], STEEL.darkened(0.35))
	_shape(on, c, r, [Vector2(-0.75, -0.85), Vector2(-0.2, -0.6), Vector2(-0.2, 1.0), Vector2(-0.75, 0.85)], STEEL)
	_shape(on, c, r, [Vector2(0.0, -0.14), Vector2(0.5, -0.14), Vector2(0.5, -0.42), Vector2(1.0, 0.04), Vector2(0.5, 0.5), Vector2(0.5, 0.22), Vector2(0.0, 0.22)], MenuArt.FOCUS)


## Cône de chantier : le terrain d'essai.
static func cone(on: CanvasItem, c: Vector2, r: float) -> void:
	_shape(on, c, r, [Vector2(-0.14, -0.9), Vector2(0.14, -0.9), Vector2(0.56, 0.6), Vector2(-0.56, 0.6)], Color(1.0, 0.45, 0.1))
	_flat(on, c, r, [Vector2(-0.24, -0.5), Vector2(0.24, -0.5), Vector2(0.33, -0.2), Vector2(-0.33, -0.2)], HudWidget.PAPER)
	_flat(on, c, r, [Vector2(-0.42, 0.1), Vector2(0.42, 0.1), Vector2(0.49, 0.36), Vector2(-0.49, 0.36)], HudWidget.PAPER)
	_shape(on, c, r, [Vector2(-0.82, 0.6), Vector2(0.82, 0.6), Vector2(0.9, 0.88), Vector2(-0.9, 0.88)], Color(0.9, 0.36, 0.06))


## Compteur d'une cylindrée : un arc de plus par niveau, et l'aiguille qui monte.
static func gauge(on: CanvasItem, c: Vector2, r: float, level: int, color: Color) -> void:
	var from := PI * 0.9
	var sweep := PI * 1.2
	on.draw_arc(c, r * 0.8, from - 0.06, from + sweep + 0.06, 40, INK, r * 0.4, true)
	for i: int in 4:
		on.draw_arc(c, r * 0.8, from + sweep * i / 4.0 + 0.04, from + sweep * (i + 1) / 4.0 - 0.04, 12, color if i <= level else Color(1, 1, 1, 0.16), r * 0.26, true)
	var way := Vector2.from_angle(from + sweep * (level + 0.6) / 4.0)
	on.draw_line(c, c + way * r * 0.74, INK, r * 0.2, true)
	on.draw_line(c, c + way * r * 0.7, HudWidget.PAPER, r * 0.1, true)
	_disc(on, c, r * 0.17, INK)
	_disc(on, c, r * 0.11, HudWidget.PAPER)


## Médaillon d'une coupe : vagues, cimes, braises ou minuit.
static func cup(on: CanvasItem, c: Vector2, r: float, index: int) -> void:
	var color := MenuArt.CUP_COLORS[index]
	_disc(on, c + Vector2(0, r * 0.08), r, Color(INK, 0.4))
	_disc(on, c, r, INK)
	_disc(on, c, r * 0.94, GOLD)
	_disc(on, c, r * 0.78, color.darkened(0.25))
	_disc(on, c, r * 0.72, color)
	match index:
		0:
			for row: int in 3:
				var crest: PackedVector2Array = []
				for i: int in 25:
					var x := lerpf(-1.0, 1.0, i / 24.0) * (0.56 if row == 1 else 0.44)
					crest.append(c + Vector2(x, (row - 1) * 0.3 + 0.1 * sin(x * 14.0 + row)) * r)
				on.draw_polyline(crest, HudWidget.PAPER, r * 0.13, true)
		1:
			_flat(on, c, r, [Vector2(-0.58, 0.36), Vector2(-0.14, -0.42), Vector2(0.12, 0.02), Vector2(0.26, -0.16), Vector2(0.58, 0.36)], HudWidget.PAPER)
			_flat(on, c, r, [Vector2(-0.14, -0.42), Vector2(0.02, -0.14), Vector2(-0.1, -0.02), Vector2(-0.18, -0.12), Vector2(-0.3, -0.02), Vector2(-0.32, -0.1)], color.lightened(0.45))
		2:
			_flat(on, c, r, [Vector2(0.04, -0.6), Vector2(0.26, -0.24), Vector2(0.4, 0.08), Vector2(0.32, 0.36), Vector2(0.0, 0.54), Vector2(-0.32, 0.36), Vector2(-0.4, 0.06), Vector2(-0.24, -0.16), Vector2(-0.12, 0.0), Vector2(-0.04, -0.28)], HudWidget.PAPER)
			_flat(on, c, r, [Vector2(0.04, -0.06), Vector2(0.2, 0.2), Vector2(0.14, 0.4), Vector2(0.0, 0.46), Vector2(-0.16, 0.38), Vector2(-0.18, 0.2)], MenuArt.FOCUS)
		3:
			_disc(on, c + Vector2(-0.06, 0.02) * r, r * 0.5, HudWidget.PAPER)
			_disc(on, c + Vector2(0.18, -0.12) * r, r * 0.42, color)
			_star(on, c + Vector2(0.3, -0.18) * r, r * 0.17, MenuArt.FOCUS)


static func _star(on: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in 10:
		points.append(Vector2.from_angle(-PI / 2.0 + PI * i / 5.0) * (1.0 if i % 2 == 0 else 0.45))
	_flat(on, c, r, points, color)


static func _sector(radius: float, from: float, to: float) -> PackedVector2Array:
	var points: PackedVector2Array = [Vector2.ZERO]
	for i: int in 13:
		points.append(Vector2.from_angle(lerpf(from, to, i / 12.0)) * radius)
	return points


static func _disc(on: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	on.draw_circle(c, r, color, true, -1.0, true)


## Forme cernée d'un trait sombre.
static func _shape(on: CanvasItem, c: Vector2, r: float, points: PackedVector2Array, color: Color) -> void:
	var line := _spread(points, c, r)
	line.append(line[0])
	line.append(line[1])
	on.draw_polyline(line, INK, r * 0.14, true)
	_flat(on, c, r, points, color)


static func _flat(on: CanvasItem, c: Vector2, r: float, points: PackedVector2Array, color: Color) -> void:
	on.draw_colored_polygon(_spread(points, c, r), color)


static func _spread(points: PackedVector2Array, c: Vector2, r: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2.ONE * r, 0.0, c) * points
