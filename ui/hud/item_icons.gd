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
		ItemCatalog.Kind.TRIO: _trio(on, center, r, time)
		ItemCatalog.Kind.BOMB: _bomb(on, center, r, time)
		ItemCatalog.Kind.COMET: _comet(on, center, r, time)
		ItemCatalog.Kind.MAGNET: _magnet(on, center, r, time)
		ItemCatalog.Kind.STORM: _storm(on, center, r, time)
		ItemCatalog.Kind.GHOST: _ghost(on, center, r, time)
		ItemCatalog.Kind.BOOMERANG: _boomerang(on, center, r, time)
		ItemCatalog.Kind.SPRING: _spring(on, center, r, time)
		ItemCatalog.Kind.INK: _squid(on, center, r, time)
		ItemCatalog.Kind.MIMIC: _mimic(on, center, r, time)
		ItemCatalog.Kind.GIANT: _potion(on, center, r, time)
		ItemCatalog.Kind.TORNADO: _tornado(on, center, r, time)
		ItemCatalog.Kind.ICE: _ice(on, center, r, time)
		ItemCatalog.Kind.SWAP: _swap(on, center, r, time)
		ItemCatalog.Kind.SHARK: _shark(on, center, r, time)
		ItemCatalog.Kind.ANVIL: _anvil(on, center, r, time)
		ItemCatalog.Kind.DIZZY: _dizzy(on, center, r, time)
		ItemCatalog.Kind.CHILI: _chili(on, center, r, time)
		ItemCatalog.Kind.SNOWBALL: _snowball(on, center, r, time)
		ItemCatalog.Kind.HOURGLASS: _hourglass(on, center, r, time)


## Réacteur à ailettes, comme celui qui s'accroche au kart ; sa flamme vacille.
static func _turbine(on: HudWidget, c: Vector2, r: float, color: Color, time: float) -> void:
	var red := Color(0.8, 0.14, 0.11)
	var steel := Color(0.55, 0.57, 0.64)
	var flame := 1.12 + 0.14 * sin(time * 31.0)
	on.draw_set_transform(c, 0.65)
	on.shape([Vector2(-0.3, 0.5) * r, Vector2(0.3, 0.5) * r, Vector2(0.0, flame) * r], color)
	on.shape([Vector2(-0.16, 0.5) * r, Vector2(0.16, 0.5) * r, Vector2(0.0, flame - 0.2) * r], Color(1.0, 0.9, 0.4))
	for side: float in [-1.0, 1.0]:
		on.shape([Vector2(side * 0.36, -0.25) * r, Vector2(side * 0.8, 0.2) * r, Vector2(side * 0.8, 0.62) * r, Vector2(side * 0.36, 0.3) * r], red.darkened(0.25))
	on.draw_rect(Rect2(Vector2(-0.4, -0.45) * r, Vector2(0.8, 0.85) * r), red)
	for y: float in [-0.58, 0.34]:
		on.draw_rect(Rect2(Vector2(-0.46, y) * r, Vector2(0.92, 0.2) * r), steel)
	on.shape([Vector2(-0.32, -0.58) * r, Vector2(-0.18, -0.88) * r, Vector2(0.18, -0.88) * r, Vector2(0.32, -0.58) * r], steel.lightened(0.15))
	for y: float in [0.0, 0.24]:
		on.draw_polyline(PackedVector2Array([Vector2(-0.24, y) * r, Vector2(0.0, y - 0.18) * r, Vector2(0.24, y) * r]), Color(1.0, 0.82, 0.2), r * 0.13, true)
	on.draw_set_transform(Vector2.ZERO)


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


## Trois palets qui tournent.
static func _trio(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	for i: int in 3:
		_puck(on, c + Vector2.from_angle(time * 1.5 + TAU * i / 3.0) * r * 0.5, r * 0.48, ItemCatalog.COLORS[ItemCatalog.Kind.PUCK])


static func _bomb(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var body := Color(0.2, 0.22, 0.48)
	on.draw_polyline(PackedVector2Array([c + Vector2(0.0, -0.5) * r, c + Vector2(0.12, -0.82) * r, c + Vector2(0.45, -0.88) * r]), Color(0.85, 0.7, 0.5), r * 0.12, true)
	on.disc(c + Vector2(0, r * 0.18), r * 0.7, body)
	on.draw_rect(Rect2(c + Vector2(-0.26, -0.68) * r, Vector2(0.52, 0.22) * r), Color(1.0, 0.76, 0.2))
	on.disc(c + Vector2(0.5, -0.88) * r, r * (0.17 + 0.05 * sin(time * 30.0)), Color(1.0, 0.65, 0.15))
	on.disc(c + Vector2(0.5, -0.88) * r, r * 0.09, Color(1, 1, 0.8))
	for side: float in [-1.0, 1.0]:
		on.disc(c + Vector2(side * 0.24, 0.05) * r, r * 0.16, Color.WHITE)
		on.disc(c + Vector2(side * 0.22, 0.07) * r, r * 0.08, Color(0.08, 0.05, 0.1))
		on.draw_line(c + Vector2(side * 0.42, -0.24) * r, c + Vector2(side * 0.1, -0.1) * r, Color(1, 0.45, 0.1), r * 0.1, true)
	on.draw_arc(c + Vector2(0, r * 0.28), r * 0.3, 0.35, PI - 0.35, 12, Color.WHITE, r * 0.1, true)


## Étoile à cinq branches et sa queue arc-en-ciel.
static func _comet(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	for i: int in 4:
		var hue := Color.from_hsv(fposmod(time * 0.6 + i * 0.22, 1.0), 0.6, 1.0, 0.85)
		on.draw_line(c + Vector2(-0.95 + 0.1 * i, 0.55 + 0.17 * (i - 1.5) + 0.2) * r, c + Vector2(0.1, -0.1 + 0.17 * (i - 1.5)) * r, hue, r * 0.17, true)
	var points: PackedVector2Array = []
	for i: int in 10:
		points.append(c + Vector2(0.25, -0.2) * r + Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0 + 0.12 * sin(time * 4.0)) * r * (0.72 if i % 2 == 0 else 0.36))
	on.shape(points, Color.from_hsv(fposmod(time * 0.6, 1.0), 0.35, 1.0))
	for side: float in [-1.0, 1.0]:
		on.disc(c + Vector2(0.25 + side * 0.13, -0.2) * r, r * 0.07, Color(0.1, 0.05, 0.15))


static func _magnet(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	for side: float in [-1.0, 1.0]:
		var color := Color(0.95, 0.15, 0.17) if side < 0.0 else Color(0.2, 0.5, 1.0)
		on.draw_arc(c + Vector2(0, r * 0.2), r * 0.5, PI / 2.0, PI / 2.0 - side * PI / 2.0, 14, color, r * 0.34, true)
		on.draw_line(c + Vector2(side * 0.5, 0.2) * r, c + Vector2(side * 0.5, -0.2) * r, color, r * 0.34)
		on.draw_line(c + Vector2(side * 0.5, -0.2) * r, c + Vector2(side * 0.5, -0.5) * r, Color(0.92, 0.94, 0.98), r * 0.34)
		var lift := fposmod(time * 1.5, 1.0)
		on.draw_arc(c + Vector2(side * 0.5, -0.5) * r, r * (0.2 + 0.3 * lift), PI * 1.2, PI * 1.8, 8, Color(1.0, 0.95, 0.5, 1.0 - lift), r * 0.09, true)


static func _storm(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var lit := fmod(time, 0.9) < 0.45
	on.shape([c + Vector2(0.1, 0.1) * r, c + Vector2(-0.3, 0.62) * r, c + Vector2(-0.02, 0.6) * r, c + Vector2(-0.14, 1.05) * r, c + Vector2(0.34, 0.46) * r, c + Vector2(0.06, 0.48) * r, c + Vector2(0.32, 0.1) * r],
			Color(1.0, 0.9, 0.3) if lit else Color(0.8, 0.62, 0.15))
	for lump: Vector3 in [Vector3(-0.52, 0.0, 0.36), Vector3(0.52, 0.0, 0.36), Vector3(-0.2, -0.36, 0.4), Vector3(0.24, -0.32, 0.38), Vector3(0.0, 0.02, 0.42)]:
		on.disc(c + Vector2(lump.x, lump.y) * r, r * lump.z, Color(0.47, 0.43, 0.72))
	for side: float in [-1.0, 1.0]:
		on.disc(c + Vector2(side * 0.2, -0.04) * r, r * 0.12, Color(1.0, 0.95, 0.6))
		on.disc(c + Vector2(side * 0.19, -0.03) * r, r * 0.06, Color(0.1, 0.06, 0.2))
		on.draw_line(c + Vector2(side * 0.36, -0.28) * r, c + Vector2(side * 0.08, -0.15) * r, Color(0.14, 0.1, 0.26), r * 0.09, true)


static func _ghost(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	c.y += r * 0.06 * sin(time * 3.0)
	var points: PackedVector2Array = []
	for i: int in 13:
		points.append(c + Vector2(0, -0.2) * r + Vector2.from_angle(PI + PI * i / 12.0) * r * 0.62)
	for i: int in 7: # Bas du drap, en vagues.
		points.append(c + Vector2(0.62 - i * 0.62 / 3.0, 0.72 + (0.14 if i % 2 == 0 else -0.06) + 0.05 * sin(time * 6.0 + i)) * r)
	on.shape(points, Color(0.92, 0.96, 1.0))
	for side: float in [-1.0, 1.0]:
		_ellipse(on, c + Vector2(side * 0.2, -0.2) * r, r * 0.18, Vector2(0.65, 1.0), Color(0.08, 0.06, 0.2))
		on.disc(c + Vector2(side * 0.4, 0.04) * r, r * 0.08, Color(1.0, 0.65, 0.8))
	_ellipse(on, c + Vector2(0, 0.14) * r, r * 0.15, Vector2(1.0, 0.8), Color(0.35, 0.1, 0.25))


static func _boomerang(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	on.draw_set_transform(c + Vector2(0, r * 0.1), 0.35 * sin(time * 2.5))
	var arms := PackedVector2Array([Vector2(-0.82, 0.55) * r, Vector2(-0.45, -0.12) * r, Vector2(0.0, -0.42) * r, Vector2(0.45, -0.12) * r, Vector2(0.82, 0.55) * r])
	on.draw_polyline(arms, Color(0.55, 0.2, 0.02), r * 0.52, true)
	on.draw_polyline(arms, Color(1.0, 0.56, 0.1), r * 0.4, true)
	for side: float in [-1.0, 1.0]:
		on.disc(Vector2(side * 0.82, 0.55) * r, r * 0.21, Color(0.1, 0.68, 0.7))
		on.draw_line(Vector2(side * 0.74, 0.1) * r, Vector2(side * 0.42, 0.26) * r, Color(1, 0.96, 0.84), r * 0.12)
		on.disc(Vector2(side * 0.17, -0.3) * r, r * 0.15, Color.WHITE)
		on.disc(Vector2(side * 0.15, -0.28) * r, r * 0.075, Color(0.08, 0.05, 0.1))
	on.draw_set_transform(Vector2.ZERO)


static func _spring(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var high := 0.72 + 0.16 * sin(time * 6.0)
	var foot := c.y + r * 0.72
	var coil: PackedVector2Array = []
	for i: int in 8:
		coil.append(Vector2(c.x + r * (0.42 if i % 2 else -0.42), foot - r * high * 2.0 * i / 7.0))
	on.draw_polyline(coil, Color(0.55, 0.36, 0.05), r * 0.22, true)
	on.draw_polyline(coil, Color(1.0, 0.8, 0.2), r * 0.13, true)
	for y: float in [foot, foot - r * high * 2.0]:
		on.draw_rect(Rect2(c.x - r * 0.66, y - r * 0.12, r * 1.32, r * 0.24), Color(0.95, 0.2, 0.22))
		for x: float in [-0.4, 0.0, 0.4]:
			on.draw_rect(Rect2(c.x + r * (x - 0.1), y - r * 0.12, r * 0.2, r * 0.24), Color(1.0, 0.95, 0.86))


static func _squid(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var skin := Color(0.66, 0.3, 0.92)
	for i: int in 5:
		var x := (i - 2) * 0.3
		var curl := 0.1 * sin(time * 5.0 + i * 1.4)
		on.draw_polyline(PackedVector2Array([c + Vector2(x * 0.7, 0.2) * r, c + Vector2(x * 1.15 + curl, 0.6) * r, c + Vector2(x * 1.5 - curl, 0.9) * r]), skin.darkened(0.18), r * 0.21, true)
	on.disc(c + Vector2(0, -0.22) * r, r * 0.68, skin)
	on.disc(c + Vector2(-0.3, -0.66) * r, r * 0.09, skin.lightened(0.45))
	on.disc(c + Vector2(-0.1, -0.76) * r, r * 0.06, skin.lightened(0.45))
	for side: float in [-1.0, 1.0]:
		on.disc(c + Vector2(side * 0.26, -0.24) * r, r * 0.21, Color.WHITE)
		on.disc(c + Vector2(side * 0.24, -0.22) * r, r * 0.12, Color(0.1, 0.05, 0.12))
		on.disc(c + Vector2(side * 0.24 - 0.05, -0.28) * r, r * 0.045, Color.WHITE)
	on.disc(c + Vector2(0, 0.16) * r, r * 0.14, Color(1.0, 0.6, 0.78))
	on.disc(c + Vector2(0, 0.16) * r, r * 0.08, Color(0.08, 0.04, 0.12))


static func _mimic(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var skin := Color(0.72, 0.16, 0.6)
	var gold := Color(1.0, 0.76, 0.2)
	var gape := 0.2 + 0.12 * absf(sin(time * 4.0))
	on.draw_rect(Rect2(c + Vector2(-0.68, -0.2) * r, Vector2(1.36, 0.6) * r), Color(0.3, 0.03, 0.1))
	on.draw_rect(Rect2(c + Vector2(-0.75, 0.2 + gape * 0.5) * r, Vector2(1.5, 0.6) * r), skin)
	on.draw_rect(Rect2(c + Vector2(-0.75, -0.75 - gape * 0.5) * r, Vector2(1.5, 0.72) * r), skin)
	for side: float in [-1.0, 1.0]:
		for y: float in [-0.75 - gape * 0.5, 0.58 + gape * 0.5]:
			on.draw_rect(Rect2(c + Vector2(side * 0.64 - 0.13, y) * r, Vector2(0.26, 0.22) * r), gold)
		on.disc(c + Vector2(side * 0.27, -0.4 - gape * 0.5) * r, r * 0.18, Color.WHITE)
		on.disc(c + Vector2(side * 0.24, -0.38 - gape * 0.5) * r, r * 0.09, Color(0.1, 0.05, 0.1))
		on.draw_line(c + Vector2(side * 0.48, -0.68 - gape * 0.5) * r, c + Vector2(side * 0.1, -0.52 - gape * 0.5) * r, Color(0.25, 0.03, 0.2), r * 0.1, true)
	for i: int in 5:
		var x := (i - 2) * 0.29
		on.shape([c + Vector2(x - 0.13, -0.04 - gape * 0.5) * r, c + Vector2(x + 0.13, -0.04 - gape * 0.5) * r, c + Vector2(x, 0.18 - gape * 0.5) * r], Color(1, 0.98, 0.9))
		on.shape([c + Vector2(x - 0.13, 0.21 + gape * 0.5) * r, c + Vector2(x, 0.0 + gape * 0.5) * r, c + Vector2(x + 0.13, 0.21 + gape * 0.5) * r], Color(1, 0.98, 0.9))


static func _potion(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	on.draw_rect(Rect2(c + Vector2(-0.2, -0.72) * r, Vector2(0.4, 0.5) * r), Color(0.78, 0.94, 0.92))
	on.draw_rect(Rect2(c + Vector2(-0.3, -0.66) * r, Vector2(0.6, 0.14) * r), Color(0.88, 1.0, 0.98))
	on.draw_rect(Rect2(c + Vector2(-0.2, -0.98) * r, Vector2(0.4, 0.32) * r), Color(0.74, 0.5, 0.28))
	on.disc(c + Vector2(0, 0.26) * r, r * 0.7, Color(0.78, 0.94, 0.92))
	on.disc(c + Vector2(0, 0.28) * r, r * 0.6, Color(0.36, 0.86, 0.22))
	for i: int in 3: # Bulles.
		var rise := fposmod(time * 0.7 + i / 3.0, 1.0)
		on.dot(c + Vector2(-0.38 + 0.38 * i + 0.04 * sin(time * 5.0 + i), 0.7 - 0.85 * rise) * r, r * 0.08, Color(0.85, 1.0, 0.6, 1.0 - rise * 0.6))
	on.shape([c + Vector2(0, -0.1) * r, c + Vector2(0.34, 0.26) * r, c + Vector2(0.13, 0.26) * r, c + Vector2(0.13, 0.62) * r, c + Vector2(-0.13, 0.62) * r,
			c + Vector2(-0.13, 0.26) * r, c + Vector2(-0.34, 0.26) * r], Color(1.0, 0.98, 0.9))


static func _tornado(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	for i: int in 6:
		var k := i / 5.0
		var sway := 0.12 * sin(time * 6.0 - k * 3.0)
		_ellipse(on, c + Vector2(sway, 0.85 - 1.5 * k) * r, r * lerpf(0.16, 0.86, k), Vector2(1.0, 0.36), Color(0.5, 0.62, 0.8) if i % 2 else Color(0.86, 0.93, 1.0))
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * 0.24 + 0.12 * sin(time * 6.0 - 2.1), -0.2) * r
		on.disc(eye, r * 0.17, Color.WHITE)
		on.disc(eye + Vector2(-side * 0.03, 0.02) * r, r * 0.085, Color(0.1, 0.06, 0.16))
		on.draw_line(eye + Vector2(side * 0.18, -0.24) * r, eye + Vector2(-side * 0.14, -0.1) * r, Color(0.16, 0.2, 0.36), r * 0.1, true)


## Flocon à six branches.
static func _ice(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	for border: float in [0.12, 0.0]:
		var color := Color(0.12, 0.42, 0.75) if border > 0.0 else Color(0.82, 0.97, 1.0)
		for i: int in 6:
			var way := Vector2.from_angle(TAU * i / 6.0 + time * 0.5)
			on.draw_line(c, c + way * r * 0.95, color, r * (0.14 + border), true)
			for side: float in [-1.0, 1.0]:
				on.draw_line(c + way * r * 0.52, c + way * r * 0.52 + way.rotated(side * 0.9) * r * 0.32, color, r * (0.11 + border), true)


## Deux flèches qui se poursuivent.
static func _swap(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	for i: int in 2:
		var color := Color(0.15, 0.88, 0.82) if i == 0 else Color(1.0, 0.42, 0.66)
		var start := time * 2.2 + PI * i
		on.draw_arc(c, r * 0.66, start, start + 2.0, 20, color, r * 0.26, true)
		var tip := Vector2.from_angle(start + 2.0)
		var way := tip.orthogonal() * -1.0
		on.shape([c + tip * r * 1.02 , c + tip * r * 0.3, c + tip * r * 0.66 + way * r * 0.5], color)


## Requin de profil, la gueule ouverte, une flamme à la queue.
static func _shark(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var skin := Color(0.2, 0.52, 0.95)
	var flame := 0.98 + 0.14 * sin(time * 30.0)
	on.shape([c + Vector2(-0.6, -0.12) * r, c + Vector2(-flame - 0.1, 0.08) * r, c + Vector2(-0.6, 0.28) * r], Color(1.0, 0.55, 0.12))
	on.shape([c + Vector2(-0.3, -0.35) * r, c + Vector2(-0.32, -0.95) * r, c + Vector2(0.22, -0.42) * r], skin.darkened(0.2))
	on.shape([c + Vector2(-0.68, 0.0) * r, c + Vector2(-0.3, -0.4) * r, c + Vector2(0.2, -0.5) * r, c + Vector2(0.7, -0.3) * r, c + Vector2(1.0, 0.0) * r, c + Vector2(0.35, 0.12) * r, c + Vector2(0.75, 0.42) * r, c + Vector2(0.1, 0.52) * r, c + Vector2(-0.45, 0.36) * r], skin)
	on.shape([c + Vector2(-0.45, 0.36) * r, c + Vector2(0.1, 0.2) * r, c + Vector2(0.35, 0.12) * r, c + Vector2(0.75, 0.42) * r, c + Vector2(0.1, 0.52) * r], Color(0.94, 0.97, 1.0))
	for i: int in 3:
		var x := 0.48 + i * 0.16
		on.shape([c + Vector2(x - 0.07, 0.08 - i * 0.03) * r, c + Vector2(x + 0.07, 0.05 - i * 0.03) * r, c + Vector2(x, 0.22 - i * 0.02) * r], Color.WHITE)
	on.disc(c + Vector2(0.4, -0.2) * r, r * 0.14, Color.WHITE)
	on.disc(c + Vector2(0.43, -0.18) * r, r * 0.07, Color(0.08, 0.04, 0.08))
	on.draw_line(c + Vector2(0.2, -0.4) * r, c + Vector2(0.56, -0.28) * r, skin.darkened(0.6), r * 0.09, true)


static func _anvil(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var iron := Color(0.45, 0.5, 0.64)
	c.y += r * 0.07 * sin(time * 5.0)
	on.shape([c + Vector2(-1.0, -0.42) * r, c + Vector2(-0.35, -0.55) * r, c + Vector2(-0.35, -0.05) * r], iron.lightened(0.1))
	on.draw_rect(Rect2(c + Vector2(-0.4, -0.58) * r, Vector2(1.25, 0.55) * r), iron)
	on.draw_rect(Rect2(c + Vector2(-0.4, -0.58) * r, Vector2(1.25, 0.12) * r), iron.lightened(0.4))
	on.shape([c + Vector2(-0.12, -0.04) * r, c + Vector2(0.56, -0.04) * r, c + Vector2(0.42, 0.42) * r, c + Vector2(0.02, 0.42) * r], iron.darkened(0.25))
	on.draw_rect(Rect2(c + Vector2(-0.35, 0.4) * r, Vector2(1.14, 0.35) * r), iron.darkened(0.1))
	for side: float in [-0.75, 0.0, 0.75]: # Elle tombe.
		on.draw_line(c + Vector2(0.2 + side * 0.7, -1.02) * r, c + Vector2(0.2 + side * 0.7, -0.74) * r, Color(1, 1, 1, 0.7), r * 0.07, true)


## Spirale qui tourne, et une étoile autour.
static func _dizzy(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	for border: float in [0.1, 0.0]:
		var line: PackedVector2Array = []
		for i: int in 34:
			line.append(c + Vector2.from_angle(i * 0.42 - time * 4.0) * r * 0.026 * i)
		on.draw_polyline(line, Color(0.45, 0.22, 0.02) if border > 0.0 else Color(1.0, 0.86, 0.28), r * (0.13 + border), true)
	for k: int in 3:
		var at := c + Vector2.from_angle(time * 2.0 + TAU * k / 3.0) * r * 0.92
		var star: PackedVector2Array = []
		for i: int in 10:
			star.append(at + Vector2.from_angle(TAU * i / 10.0 + time * 3.0) * r * (0.2 if i % 2 == 0 else 0.09))
		on.shape(star, Color(1.0, 0.97, 0.7))


## Piment dressé, une flamme derrière lui.
static func _chili(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var lick := 0.1 * sin(time * 16.0)
	on.shape([c + Vector2(-0.8, 0.5) * r, c + Vector2(-0.72, -0.2) * r, c + Vector2(-0.45, 0.1) * r, c + Vector2(-0.12, -1.02 - lick) * r, c + Vector2(0.4, -0.1) * r,
			c + Vector2(0.72, -0.42 + lick) * r, c + Vector2(0.8, 0.45) * r, c + Vector2(0.0, 0.95) * r], Color(1.0, 0.56, 0.1))
	var body: PackedVector2Array = []
	for i: int in 9: # Bord gauche, puis bord droit : large en haut, pointu en bas.
		var t := i / 8.0
		body.append(c + Vector2(-0.36 * cos(t * 1.5) + 0.5 * t * t, -0.5 + 1.32 * t) * r)
	for i: int in 8:
		var t := 1.0 - (i + 1) / 8.0
		body.append(c + Vector2(0.36 * cos(t * 1.5) + 0.5 * t * t, -0.5 + 1.32 * t) * r)
	on.shape(body, Color(0.93, 0.1, 0.08))
	on.disc(c + Vector2(0, -0.48) * r, r * 0.35, Color(0.93, 0.1, 0.08))
	on.draw_line(c + Vector2(-0.24, -0.72) * r, c + Vector2(0.24, -0.72) * r, Color(0.25, 0.68, 0.16), r * 0.16, true)
	on.draw_line(c + Vector2(0, -0.74) * r, c + Vector2(0.18, -1.02) * r, Color(0.25, 0.68, 0.16), r * 0.13, true)
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * 0.15 + 0.02, -0.3) * r
		on.disc(eye, r * 0.13, Color.WHITE)
		on.disc(eye + Vector2(-side * 0.02, 0.02) * r, r * 0.065, Color(0.1, 0.02, 0.04))
		on.draw_line(eye + Vector2(side * 0.14, -0.2) * r, eye + Vector2(-side * 0.1, -0.09) * r, Color(0.36, 0.0, 0.04), r * 0.08, true)


static func _snowball(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var tilt := 0.25 * sin(time * 4.0)
	for side: float in [-1.0, 1.0]: # Brindilles.
		var arm := Vector2(side, 0).rotated(tilt - side * 0.3)
		on.draw_line(c + arm * r * 0.6, c + arm * r * 1.05, Color(0.45, 0.27, 0.14), r * 0.1, true)
	on.disc(c, r * 0.8, Color(0.62, 0.78, 0.98))
	on.disc(c + Vector2(-0.06, -0.07) * r, r * 0.7, Color(0.95, 0.98, 1.0))
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * 0.25, -0.12).rotated(tilt) * r
		on.disc(eye, r * 0.13, Color(0.1, 0.12, 0.25))
		on.dot(eye + Vector2(-0.04, -0.05) * r, r * 0.045, Color.WHITE)
		on.draw_line(c + Vector2(side * 0.44, -0.46).rotated(tilt) * r, c + Vector2(side * 0.12, -0.28).rotated(tilt) * r, Color(0.14, 0.2, 0.45), r * 0.09, true)
	on.shape([c + Vector2(-0.08, 0.0).rotated(tilt) * r, c + Vector2(0.08, 0.0).rotated(tilt) * r, c + Vector2(0.0, 0.42).rotated(tilt) * r], Color(1.0, 0.5, 0.12))


## Sablier qui se retourne d'un coup sec.
static func _hourglass(on: HudWidget, c: Vector2, r: float, time: float) -> void:
	var fall := fposmod(time * 0.5, 1.0)
	var turn := PI * smoothstep(0.82, 1.0, fall)
	var level := clampf(fall / 0.82, 0.0, 1.0)
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y).rotated(turn) * r
	on.shape([at.call(-0.52, -0.72), at.call(0.52, -0.72), at.call(0.07, 0.0), at.call(0.52, 0.72), at.call(-0.52, 0.72), at.call(-0.07, 0.0)], Color(0.72, 0.92, 1.0))
	var top := 0.5 * (1.0 - level)
	if top > 0.03:
		on.shape([at.call(-0.72 * top - 0.05, -top), at.call(0.72 * top + 0.05, -top), at.call(0.0, 0.0)], Color(1.0, 0.72, 0.26))
	on.shape([at.call(-0.48, 0.7), at.call(0.48, 0.7), at.call(0.08, 0.66 - 0.46 * level), at.call(-0.08, 0.66 - 0.46 * level)], Color(1.0, 0.72, 0.26))
	for side: float in [-1.0, 1.0]:
		on.draw_line(at.call(side * 0.66, -0.75), at.call(side * 0.66, 0.75), Color(0.6, 0.3, 0.82), r * 0.11, true)
		on.draw_line(at.call(-0.82, side * 0.82), at.call(0.82, side * 0.82), Color(1.0, 0.8, 0.25), r * 0.24, true)


static func _ellipse(on: HudWidget, c: Vector2, r: float, proportions: Vector2, color: Color) -> void:
	on.draw_set_transform(c, 0.0, proportions)
	on.disc(Vector2.ZERO, r, color)
	on.draw_set_transform(Vector2.ZERO)
