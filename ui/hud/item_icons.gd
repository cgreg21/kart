class_name ItemIcons
## Icônes vectorielles des objets, dessinées dans un HudWidget. `r` : demi-taille.


static func paint(on: HudWidget, kind: ItemCatalog.Kind, center: Vector2, r: float, time: float) -> void:
	var color := ItemCatalog.COLORS[kind]
	match kind:
		ItemCatalog.Kind.TURBINE: _turbine(on, center, r, color, time)
		ItemCatalog.Kind.PUCK: _puck(on, center, r, color)
		ItemCatalog.Kind.HORNET: _hornet(on, center, r, color, time)
		ItemCatalog.Kind.JELLY: _jelly(on, center, r, color, time)
		ItemCatalog.Kind.BUBBLE: _bubble(on, center, r, color)
		ItemCatalog.Kind.WAVE: _wave(on, center, r, color, time)


## Hélice à cinq pales dans une couronne.
static func _turbine(on: HudWidget, c: Vector2, r: float, color: Color, time: float) -> void:
	on.disc(c, r * 0.92, color.darkened(0.55))
	for i: int in 5:
		var angle := TAU * i / 5.0 + time * 5.0
		var out := Vector2.from_angle(angle)
		var ahead := Vector2.from_angle(angle + 0.75)
		on.shape([c + out * r * 0.16, c + out * r * 0.78, c + ahead * r * 0.72, c + ahead * r * 0.2], color.lightened(0.12))
	on.draw_arc(c, r * 0.9, 0, TAU, 40, color, r * 0.16, true)
	on.disc(c, r * 0.2, HudWidget.PAPER)


## Disque vu de trois quarts.
static func _puck(on: HudWidget, c: Vector2, r: float, color: Color) -> void:
	var flat := Vector2(1.0, 0.5)
	on.draw_rect(Rect2(c + Vector2(-r * 0.9, -r * 0.1), Vector2(r * 1.8, r * 0.36)), color.darkened(0.4))
	_ellipse(on, c + Vector2(0, r * 0.26), r * 0.9, flat, color.darkened(0.4))
	_ellipse(on, c + Vector2(0, -r * 0.1), r * 0.9, flat, color)
	_ellipse(on, c + Vector2(0, -r * 0.1), r * 0.6, flat, color.lightened(0.35))
	_ellipse(on, c + Vector2(0, -r * 0.1), r * 0.36, flat, color)


static func _hornet(on: HudWidget, c: Vector2, r: float, color: Color, time: float) -> void:
	var dark := Color(0.13, 0.1, 0.08)
	var beat := 0.55 + 0.12 * sin(time * 40.0)
	_ellipse(on, c + Vector2(-r * 0.05, -r * 0.55), r * 0.5, Vector2(beat, 1.0), Color(0.85, 0.95, 1.0, 0.75))
	_ellipse(on, c + Vector2(r * 0.4, -r * 0.5), r * 0.44, Vector2(beat, 1.0), Color(0.85, 0.95, 1.0, 0.75))
	on.shape([c + Vector2(-r * 0.7, -r * 0.1), c + Vector2(-r * 1.05, r * 0.2), c + Vector2(-r * 0.7, r * 0.42)], dark)
	_ellipse(on, c + Vector2(-r * 0.12, r * 0.15), r * 0.7, Vector2(1.0, 0.62), color)
	for x: float in [-0.45, -0.1]:
		var half := r * 0.7 * 0.62 * sqrt(1.0 - pow((x + 0.12) / 0.7, 2.0)) - 1.0
		on.draw_rect(Rect2(c + Vector2(r * x - r * 0.08, r * 0.15 - half), Vector2(r * 0.17, half * 2.0)), dark)
	on.disc(c + Vector2(r * 0.6, r * 0.08), r * 0.32, color.lightened(0.15))
	on.disc(c + Vector2(r * 0.7, 0), r * 0.12, dark)


static func _jelly(on: HudWidget, c: Vector2, r: float, color: Color, time: float) -> void:
	var wobble := sin(time * 4.0) * 0.04
	var points: PackedVector2Array = []
	for i: int in 17:
		var angle := PI + PI * i / 16.0
		points.append(c + Vector2(cos(angle) * r * (0.85 - wobble), r * 0.45 + sin(angle) * r * (1.15 + wobble)))
	for i: int in 9: # Bas en gouttes.
		points.append(c + Vector2(r * (0.85 - wobble) * (1.0 - i / 4.0), r * (0.62 if i % 2 == 1 else 0.45)))
	points.remove_at(17)
	points.remove_at(points.size() - 1)
	on.shape(points, color)
	_ellipse(on, c + Vector2(-r * 0.32, -r * 0.3), r * 0.2, Vector2(0.7, 1.0), Color(1, 1, 1, 0.65))
	for x: float in [-0.24, 0.24]:
		on.disc(c + Vector2(r * x, r * 0.12), r * 0.11, Color(0.18, 0.05, 0.25))


static func _bubble(on: HudWidget, c: Vector2, r: float, color: Color) -> void:
	on.disc(c, r * 0.88, Color(color, 0.4))
	on.draw_arc(c, r * 0.86, 0, TAU, 40, color.lightened(0.3), r * 0.12, true)
	on.draw_arc(c, r * 0.6, PI * 1.05, PI * 1.45, 12, Color.WHITE, r * 0.14, true)
	on.disc(c + Vector2(r * 0.34, r * 0.36), r * 0.1, Color(1, 1, 1, 0.8))


static func _wave(on: HudWidget, c: Vector2, r: float, color: Color, time: float) -> void:
	for i: int in 3:
		var phase := fposmod(time * 0.8 + i / 3.0, 1.0)
		on.draw_arc(c, r * lerpf(0.2, 0.95, phase), 0, TAU, 36, Color(color, 1.0 - phase * 0.8), r * 0.13, true)
	on.disc(c, r * 0.2, color)


static func _ellipse(on: HudWidget, c: Vector2, r: float, proportions: Vector2, color: Color) -> void:
	on.draw_set_transform(c, 0.0, proportions)
	on.disc(Vector2.ZERO, r, color)
	on.draw_set_transform(Vector2.ZERO)
