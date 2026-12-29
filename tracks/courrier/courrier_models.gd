class_name CourrierModels
extends ThemeModels
## Poste aérienne : dirigeables à l'enveloppe ailée, montgolfières, îles flottantes, quais de fret, sacs et caisses de courrier.

const RED := Color(0.78, 0.1, 0.14)
const CREAM := Color(0.97, 0.9, 0.78)
const PLUM := Color(0.62, 0.48, 0.55)
const WOOD := Color(0.62, 0.38, 0.22)
const ISLE := Color(0.62, 0.48, 0.55)
const GREEN := Color(0.45, 0.68, 0.34)
const SACK := Color(0.82, 0.66, 0.42)
## Place du tampon, dans le repère de sa presse.
const STAMP := Vector3(0, 1.75, -0.2)


## Aile stylisée de trois plumes, côté droit ; `side` = -1 pour la gauche.
static func _wing(parts: PartMesh, at: Vector3, size: float, color: Color, side: float, turn: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(turn)
	for i: int in 3:
		var long := size * (1.0 - 0.24 * i)
		parts.box(Vector3(long, size * 0.24, size * 0.09), at + basis * Vector3(side * (long * 0.5 + size * 0.05), (0.27 - 0.27 * i) * size, 0), color, (basis * Basis(Vector3.BACK, side * 0.32)).get_euler())


## Enveloppe cachetée entre deux ailes d'or, face vers -Z.
static func _emblem(parts: PartMesh, at: Vector3, size: float, turn: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(turn)
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		_wing(parts, at + basis * Vector3(side * size * 0.75, size * 0.1, 0.06), size * 1.25, GOLD, side, turn)
	parts.finish = F.MATTE
	parts.box(Vector3(size * 1.7, size * 1.15, size * 0.12), at, CREAM.lightened(0.3), turn)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(size * 1.02, size * 0.07, size * 0.05), at + basis * Vector3(side * size * 0.42, size * 0.27, -size * 0.08), PLUM, (basis * Basis(Vector3.BACK, side * 0.62)).get_euler())
	parts.finish = F.PAINT
	parts.lathe([Vector2(-size * 0.06, 0.0), Vector2(-size * 0.06, size * 0.2), Vector2(size * 0.06, size * 0.2)], RED, at + basis * Vector3(0, 0, -size * 0.1), (basis * Basis.from_euler(ACROSS)).get_euler(), 12)


## Dirigeable postal, avance vers -Z, origine sous la nacelle.
static func airship() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var hull: PackedVector2Array = [Vector2(-15.0, 0.0), Vector2(-14.4, 1.4), Vector2(-12.0, 3.4), Vector2(-7.0, 5.0), Vector2(0.0, 5.6), Vector2(7.0, 4.9), Vector2(12.0, 3.0), Vector2(15.0, 0.8), Vector2(15.4, 0.0)]
	var center := Vector3(0, 10.6, 0)
	var axis := Vector3(0, PI / 2.0, 0) # L'axe du tour suit Z, proue en -Z.
	parts.lathe(hull, CREAM, center, axis, 24)
	for band: Array in [[-13.2, -10.6], [9.2, 12.6]]:
		var strip: PackedVector2Array = []
		for i: int in 4:
			var x := lerpf(band[0], band[1], i / 3.0)
			strip.append(Vector2(x, _hull_radius(hull, x) + 0.1))
		parts.lathe(strip, RED, center, axis, 24)
	for i: int in 8: # Ventre rouge et fuseaux.
		var angle := TAU * i / 8.0 + PI / 8.0
		var red := sin(angle) < -0.5
		var path: Array[Vector3] = []
		for point: Vector2 in hull:
			path.append(center + Vector3(cos(angle) * (point.y + 0.03), sin(angle) * (point.y + 0.03), point.x))
		parts.tube(path, 0.7 if red else 0.13, RED if red else GOLD, 5, 1)
	parts.finish = F.METAL
	for x: float in [-10.4, -4.0, 4.0, 9.0]:
		parts.torus(_hull_radius(hull, x) + 0.05, 0.2, GOLD, center + Vector3(0, 0, x), axis, 24)
	for side: float in [-1.0, 1.0]:
		_emblem(parts, center + Vector3(side * 5.75, 0.3, 0), 2.3, Vector3(0, -side * PI / 2.0, 0))
	# Empennage.
	parts.finish = F.PAINT
	for i: int in 4:
		var angle := TAU * i / 4.0
		parts.loft([[10.0, 0.0, 0.16, 0.4], [14.0, 0.0, 0.16, 2.6], [16.6, 0.0, 0.12, 2.4]], RED, center + Vector3(cos(angle), sin(angle), 0) * 2.9, Vector3(0, 0, angle - PI / 2.0), 5.0, 8, 1)
	# Nacelle.
	parts.finish = F.MATTE
	parts.loft([[-7.0, 0.3, 0.8, 0.8], [-5.0, 0.0, 1.9, 1.7], [5.0, 0.0, 1.9, 1.7], [6.6, 0.3, 1.1, 1.0]], WOOD, Vector3(0, 2.6, 0), Vector3.ZERO, 5.0, 14, 2)
	parts.finish = F.METAL
	parts.box(Vector3(4.1, 0.3, 11.0), Vector3(0, 1.5, 0), GOLD)
	parts.box(Vector3(4.1, 0.3, 11.0), Vector3(0, 4.0, 0), GOLD)
	parts.finish = F.LAMP
	for side: float in [-1.0, 1.0]:
		for i: int in 6:
			parts.box(Vector3(0.12, 1.3, 1.1), Vector3(side * 1.95, 2.9, (i - 2.5) * 1.7), Color(1.0, 0.84, 0.55))
		_lantern(parts, Vector3(side * 2.4, 2.2, -5.6), 0.35, GOLD, FLAME)
	parts.finish = F.METAL
	for z: float in [-3.6, 3.6]:
		for side: float in [-1.0, 1.0]:
			beam(parts, Vector3(side * 1.4, 4.0, z), Vector3(side * 2.4, 6.4, z), 0.2, GOLD)
	for side: float in [-1.0, 1.0]: # Moteurs.
		parts.finish = F.PAINT
		parts.lathe([Vector2(-1.7, 0.4), Vector2(-1.4, 1.1), Vector2(0.6, 1.3), Vector2(1.6, 0.8), Vector2(1.6, 0.0)], RED, Vector3(side * 6.2, 4.6, 1.0), axis, 14)
		parts.finish = F.METAL
		parts.torus(1.25, 0.18, GOLD, Vector3(side * 6.2, 4.6, -0.2), axis, 14)
		beam(parts, Vector3(side * 1.8, 3.6, 1.0), Vector3(side * 5.4, 4.6, 1.0), 0.4, GOLD)
	return parts.commit()


static func _hull_radius(hull: PackedVector2Array, x: float) -> float:
	for i: int in hull.size() - 1:
		if x <= hull[i + 1].x:
			return lerpf(hull[i].y, hull[i + 1].y, inverse_lerp(hull[i].x, hull[i + 1].x, x))
	return 0.0


## Hélice tripale, axe Z.
static func propeller(radius: float = 2.4) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	for i: int in 3:
		var turn := Vector3(0, 0, TAU * i / 3.0)
		parts.loft([[-radius, 0.0, radius * 0.1, 0.05], [-radius * 0.75, 0.0, radius * 0.17, 0.07], [-radius * 0.2, 0.0, radius * 0.08, 0.1]], GOLD, Vector3.ZERO, (Basis.from_euler(turn) * Basis(Vector3.RIGHT, PI / 2.0)).get_euler(), 2.2, 8, 2)
	parts.lathe([Vector2(-0.7, 0.0), Vector2(-0.3, 0.32), Vector2(0.4, 0.36), Vector2(0.4, 0.0)], GOLD.lightened(0.15), Vector3.ZERO, Vector3(0, -PI / 2.0, 0), 10)
	return parts.commit()


## Montgolfière rayée, panier au courrier.
static func balloon() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	for i: int in 12:
		var from := TAU * i / 12.0
		var rings: Array[PackedVector3Array] = []
		for point: Vector2 in [Vector2(5.4, 1.2), Vector2(7.4, 3.0), Vector2(10.4, 4.6), Vector2(13.6, 5.0), Vector2(16.4, 4.0), Vector2(18.2, 2.0), Vector2(18.8, 0.0)]:
			var ring: PackedVector3Array = []
			for k: float in [0.0, 0.5, 1.0]:
				var angle := from + TAU / 12.0 * k
				ring.append(Vector3(cos(angle) * point.y, point.x, -sin(angle) * point.y) * (1.0 if k != 0.5 else 1.0) + Vector3(cos(angle), 0, -sin(angle)) * (0.18 * point.y / 5.0 if k == 0.5 else 0.0))
			ring.append(Vector3(0, point.x, 0))
			rings.append(ring)
		parts.skin(rings, RED if i % 2 == 0 else CREAM)
	parts.finish = F.METAL
	parts.torus(1.3, 0.16, GOLD, Vector3(0, 5.4, 0), STAND, 14)
	parts.finish = F.MATTE
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			beam(parts, Vector3(x, 2.2, z), Vector3(x * 1.2, 5.4, z * 1.2), 0.09, ROPE)
	parts.box(Vector3(2.4, 1.9, 2.4), Vector3(0, 1.2, 0), WOOD)
	parts.box(Vector3(2.7, 0.3, 2.7), Vector3(0, 2.2, 0), WOOD.darkened(0.2))
	parts.box(Vector3(1.5, 0.95, 0.1), Vector3(0, 1.2, -1.24), CREAM)
	parts.finish = F.PAINT
	parts.sphere(0.2, 0.2, Vector3(0, 1.2, -1.3), RED, 8)
	return parts.commit()


## Île flottante : temple à coupole, colonnes, cascades qui tombent dans le vide.
static func temple_isle(variant: float = 0.0) -> Mesh:
	var parts := sky_island(ISLE, GREEN, 16.0)
	parts.shade = 0.15
	var base := Vector3(1.0, 3.8, 0)
	parts.lathe([Vector2(-1.0, 7.0), Vector2(0.6, 6.8), Vector2(0.6, 0.0)], CREAM.darkened(0.1), base, STAND, 16)
	for i: int in 10:
		var angle := TAU * i / 10.0
		parts.cylinder(0.5, 0.42, 5.0, base + Vector3(cos(angle) * 5.4, 3.0, sin(angle) * 5.4), CREAM, Vector3.ZERO, 8)
	parts.lathe([Vector2(5.4, 6.2), Vector2(6.4, 6.2), Vector2(6.4, 4.6), Vector2(8.4, 4.4), Vector2(10.6, 2.8), Vector2(11.6, 0.6), Vector2(13.4, 0.0)], CREAM.lerp(PLUM, 0.25), base, STAND, 16)
	parts.finish = F.FLOW
	parts.shade = 0.0
	for i: int in 3:
		var angle := i * 2.1 + variant
		var out := Vector3(cos(angle), 0, sin(angle))
		parts.box(Vector3(3.0, 19.0, 0.5), out * 15.6 + Vector3.DOWN * 8.4, Color(0.85, 0.88, 1.0), Vector3(0, PI / 2.0 - angle, 0))
	parts.finish = F.MATTE
	parts.shade = 0.35
	for i: int in 7:
		var angle := i * 0.9 + 0.5
		parts.blob(Vector3(2.0, 2.4, 2.0), Vector3(cos(angle) * 11.5, 5.2, sin(angle) * 10.5), GREEN.darkened(0.1 * (i % 3)), 0.2, 8, 5, i)
	return parts.commit()


static func plain_isle() -> Mesh:
	var parts := sky_island(ISLE, GREEN, 11.0)
	parts.shade = 0.35
	for i: int in 9:
		var angle := i * 2.4
		var r := 0.9 * i
		parts.blob(Vector3(1.7, 2.6, 1.7), Vector3(cos(angle) * r, 4.2, sin(angle) * r), GREEN.darkened(0.09 * (i % 3)), 0.2, 8, 5, i)
	parts.finish = F.FLOW
	parts.shade = 0.0
	parts.box(Vector3(2.0, 13.0, 0.4), Vector3(0, -5.6, -9.9), Color(0.85, 0.88, 1.0))
	return parts.commit()


## Quai suspendu au bord de la route : plancher, caisses, sacs, lanternes, garde-corps. Large de 22 m.
static func dock() -> Mesh:
	var parts := begin()
	parts.box(Vector3(22, 0.6, 11), Vector3(0, -0.3, 0), WOOD.lightened(0.08))
	for i: int in 11:
		parts.box(Vector3(0.1, 0.62, 11.02), Vector3((i - 5) * 2.0, -0.29, 0), WOOD.darkened(0.25))
	parts.finish = F.METAL
	for z: float in [-5.5, 5.5]:
		parts.box(Vector3(22.4, 0.9, 0.3), Vector3(0, -0.4, z), GOLD)
	for x: float in [-9.0, 0.0, 9.0]:
		parts.loft([[-5.0, -1.2, 0.35, 0.5], [0.0, -2.4, 0.35, 1.6], [5.0, -1.2, 0.35, 0.5]], PLUM.darkened(0.2), Vector3(x, 0, 0), Vector3.ZERO, 6.0, 8, 2)
	for i: int in 7:
		parts.finish = F.METAL
		parts.lathe([Vector2(0.0, 0.2), Vector2(1.2, 0.2), Vector2(1.45, 0.3), Vector2(1.7, 0.0)], GOLD, Vector3((i - 3) * 3.5, 0, 5.1), STAND, 8)
	parts.finish = F.MATTE
	parts.tube([Vector3(-10.5, 1.2, 5.1), Vector3(-5, 0.95, 5.1), Vector3(0, 1.2, 5.1), Vector3(5, 0.95, 5.1), Vector3(10.5, 1.2, 5.1)] as Array[Vector3], 0.1, CREAM, 5, 3)
	parts.shade = 0.15
	_crate(parts, Vector3(-8.0, 1.0, -1.0), 2.0, WOOD, WOOD.darkened(0.2))
	_crate(parts, Vector3(-5.7, 0.8, -0.6), 1.6, WOOD.lightened(0.1), WOOD.darkened(0.2))
	_crate(parts, Vector3(-7.8, 2.7, -0.8), 1.4, RED, GOLD)
	_crate(parts, Vector3(7.2, 1.0, 0.4), 2.0, RED.darkened(0.1), WOOD)
	parts.box(Vector3(1.4, 0.9, 0.1), Vector3(-8.0, 1.1, -2.05), CREAM)
	parts.finish = F.PAINT
	parts.sphere(0.16, 0.16, Vector3(-8.0, 1.1, -2.12), RED, 7)
	parts.finish = F.MATTE
	for i: int in 5:
		var at := Vector3(1.0 + (i % 3) * 1.35, 0, 0.2 + 0.9 * (i / 3))
		parts.lathe([Vector2(0.0, 0.5), Vector2(0.5, 0.8), Vector2(1.0, 0.62), Vector2(1.3, 0.24), Vector2(1.55, 0.42), Vector2(1.6, 0.0)], Color(0.82, 0.66, 0.42).darkened(0.06 * (i % 3)), at, STAND, 9)
	for x: float in [-10.4, 10.4]:
		parts.cylinder(0.14, 0.11, 4.4, Vector3(x, 2.1, -4.6), WOOD.darkened(0.15), Vector3.ZERO, 7)
		_lantern(parts, Vector3(x, 4.7, -4.6), 0.4, GOLD, FLAME)
	return parts.commit()


## Bureau de poste : façade crème, boiseries, toit rouge, grande enveloppe ailée.
static func office() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(20, 0.8, 13), Vector3(0, -0.4, 0), PLUM)
	parts.blob(Vector3(9.5, 9.0, 6.4), Vector3(0, -5.0, 0), ISLE, 0.2, 11, 6)
	parts.box(Vector3(15, 7.5, 8.5), Vector3(0, 3.6, 1.0), CREAM)
	for i: int in 6:
		parts.box(Vector3(0.5, 7.6, 0.4), Vector3((i - 2.5) * 2.9, 3.6, -3.3), WOOD)
	parts.finish = F.PAINT
	gable(parts, Vector3(17, 4.4, 11.4), Vector3(0, 7.3, 1.0), RED)
	parts.finish = F.MATTE
	var roof := PrismMesh.new()
	roof.size = Vector3(8.4, 4.0, 15.0)
	parts.add(roof, Vector3(0, 9.3, 1.0), CREAM, ACROSS)
	parts.shade = 0.0
	parts.finish = F.LAMP
	for i: int in 5:
		if i != 2:
			parts.box(Vector3(1.6, 2.6, 0.2), Vector3((i - 2) * 2.9, 3.4, -3.3), Color(1.0, 0.84, 0.55))
	parts.finish = F.MATTE
	parts.box(Vector3(2.2, 3.6, 0.3), Vector3(0, 1.8, -3.3), WOOD.darkened(0.25))
	_emblem(parts, Vector3(0, 8.6, -5.2), 1.9)
	awning(parts, 8.0, 2.4, Vector3(0, 5.2, -3.3), RED, CREAM)
	for x: float in [-9.0, 9.0]:
		parts.cylinder(0.15, 0.1, 4.0, Vector3(x, 2.0, -5.6), WOOD.darkened(0.15), Vector3.ZERO, 7)
		_lantern(parts, Vector3(x, 4.3, -5.6), 0.4, GOLD, FLAME)
	return parts.commit()


## Drapeau à l'aile.
static func flag() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.cylinder(0.13, 0.1, 7.6, Vector3(0, 3.0, 0), GOLD, Vector3.ZERO, 7)
	parts.sphere(0.26, 0.5, Vector3(0, 6.9, 0), GOLD, 8)
	parts.finish = F.MATTE
	parts.sway = 0.13
	plate(parts, [Vector2(-0.05, 0.9), Vector2(-0.05, -0.9), Vector2(-1.7, -0.8), Vector2(-3.2, -1.0), Vector2(-2.6, 0.0), Vector2(-3.2, 0.9), Vector2(-1.6, 1.0)], 0.06, Vector3(0, 5.6, 0), RED)
	_wing(parts, Vector3(0.7, 5.6, 0), 1.3, CREAM, 1.0)
	return parts.commit()


## Porte ailée au-dessus de la route.
static func wing_gate(half: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	rib(parts, vault(half + 1.4, 13.0, 0.0, -1.0, 18, 4.0), 1.6, 1.3, GOLD)
	parts.finish = F.PAINT
	rib(parts, vault(half + 1.0, 12.4, 0.0, -1.0, 18, 4.0), 2.2, 0.7, RED)
	_emblem(parts, Vector3(0, 13.6, -1.4), 2.4)
	_emblem(parts, Vector3(0, 13.6, 1.4), 2.4, Vector3(0, PI, 0))
	for side: float in [-1.0, 1.0]:
		_lantern(parts, Vector3(side * (half - 0.6), 8.6, 0), 0.6, GOLD, FLAME)
		parts.finish = F.METAL
		parts.loft([[-1.6, 0.0, 1.3, 1.0], [1.6, 0.0, 1.3, 1.0]], GOLD.darkened(0.12), Vector3(side * (half + 1.4), -0.4, 0), Vector3.ZERO, 6.0, 10, 1)
	return parts.commit()


## Carène sous la route.
static func keel(half: float) -> Mesh:
	var parts := begin(0.2)
	parts.finish = F.PAINT
	parts.loft([[-half, -0.9, 0.5, 0.3], [-half * 0.5, -1.9, 0.6, 1.0], [0.0, -2.4, 0.7, 1.5], [half * 0.5, -1.9, 0.6, 1.0], [half, -0.9, 0.5, 0.3]], PLUM.darkened(0.12), Vector3.ZERO, Vector3(0, PI / 2.0, 0), 4.0, 8, 2)
	parts.finish = F.METAL
	parts.lathe([Vector2(-4.6, 0.0), Vector2(-4.2, 0.6), Vector2(-3.4, 0.7), Vector2(-3.4, 0.0)], GOLD, Vector3.ZERO, STAND, 10)
	return parts.commit()


## Tour de la poste centrale, sur son île volante. Rayon : 22 m, le sol de l'île à l'origine.
static func post_tower() -> Mesh:
	var parts := begin(0.12)
	parts.lathe([Vector2(-34, 0.0), Vector2(-31, 2.4), Vector2(-22, 7.0), Vector2(-14, 9.0), Vector2(-6, 16.0), Vector2(-1.6, 20.5), Vector2(0.0, 20.0), Vector2(0.3, 0.0)], ISLE, Vector3.ZERO, STAND, 13)
	parts.lathe([Vector2(-1.0, 21.2), Vector2(0.4, 20.6), Vector2(0.9, 17.0), Vector2(1.0, 0.0)], GREEN, Vector3.ZERO, STAND, 18)
	parts.box(Vector3(17, 9, 17), Vector3(0, 5, 0), CREAM)
	for i: int in 4:
		var w := 11.0 - i * 1.3
		parts.finish = F.MATTE
		parts.box(Vector3(w, 9.0, w), Vector3(0, 13.6 + i * 9.0, 0), CREAM.lightened(0.05 * (i % 2)))
		parts.finish = F.METAL
		parts.box(Vector3(w + 1.4, 0.8, w + 1.4), Vector3(0, 18.2 + i * 9.0, 0), GOLD)
		parts.finish = F.LAMP
		for turn: int in 4:
			var basis := Basis(Vector3.UP, turn * PI / 2.0)
			for x: float in [-0.28, 0.0, 0.28]:
				parts.box(Vector3(w * 0.14, 4.6, 0.2), basis * Vector3(x * w, 13.6 + i * 9.0, -w / 2.0 - 0.05), Color(1.0, 0.84, 0.55), Vector3(0, turn * PI / 2.0, 0))
	parts.finish = F.PAINT
	parts.box(Vector3(10.5, 10.5, 10.5), Vector3(0, 53.0, 0), RED)
	for turn: int in 4:
		var angle := turn * PI / 2.0
		var basis := Basis(Vector3.UP, angle)
		parts.finish = F.PAINT
		parts.cylinder(4.3, 4.3, 0.4, basis * Vector3(0, 53.0, -5.4), CREAM.lightened(0.4), Vector3(PI / 2.0, angle, 0), 28)
		parts.finish = F.METAL
		parts.torus(4.4, 0.35, GOLD, basis * Vector3(0, 53.0, -5.5), Vector3(0, angle + PI / 2.0, 0), 28)
		parts.box(Vector3(0.4, 3.4, 0.2), basis * Vector3(0, 54.4, -5.8), PLUM.darkened(0.4), Vector3(0, angle, 0))
		parts.box(Vector3(2.4, 0.4, 0.2), basis * Vector3(-1.0, 53.0, -5.8), PLUM.darkened(0.4), Vector3(0, angle, 0))
	parts.finish = F.PAINT
	parts.cylinder(8.0, 0.3, 11.0, Vector3(0, 63.6, 0), RED, Vector3(0, PI / 4.0, 0), 4)
	for side: float in [-1.0, 1.0]: # Ailes d'or, l'emblème de la poste.
		_wing(parts, Vector3(side * 7.5, 59.0, 0), 12.0, GOLD, side, Vector3.ZERO)
	_emblem(parts, Vector3(0, 8.0, -9.2), 3.6)
	return parts.commit()


## Moulinet de signalisation : deux pales horizontales autour d'un mât, au ras de la route.
static func whirligig() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.cylinder(0.9, 0.7, 0.5, Vector3(0, 0.25, 0), GOLD, Vector3.ZERO, 14)
	parts.cylinder(0.35, 0.3, 5.0, Vector3(0, 2.5, 0), GOLD, Vector3.ZERO, 10)
	parts.sphere(0.6, 1.2, Vector3(0, 5.2, 0), RED, 12)
	for side: float in [-1.0, 1.0]:
		parts.finish = F.PAINT
		parts.loft([[-4.6, 0.9, 0.5, 0.14], [-3.4, 0.9, 0.95, 0.2], [-1.4, 0.9, 0.6, 0.22], [0.0, 0.9, 0.3, 0.26]], RED if side > 0.0 else CREAM, Vector3.ZERO, Vector3(0, PI / 2.0 * side, 0), 3.0, 10, 3)
		parts.finish = F.LAMP
		parts.sphere(0.32, 0.64, Vector3(-side * 4.6, 0.9, 0), FLAME, 8)
	return parts.commit()


## Nageoire et moteur au flanc du grand dirigeable, à droite de la route (x > 0).
static func flank_engine() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.lathe([Vector2(-3.4, 0.6), Vector2(-2.8, 1.9), Vector2(1.2, 2.2), Vector2(3.2, 1.2), Vector2(3.2, 0.0)], RED, Vector3(5.0, -4.5, 0), Vector3(0, PI / 2.0, 0), 16)
	parts.finish = F.METAL
	parts.torus(2.1, 0.28, GOLD, Vector3(5.0, -4.5, -2.2), Vector3(0, PI / 2.0, 0), 18)
	beam(parts, Vector3(-1.0, -5.0, 0), Vector3(5.0, -4.5, 0), 0.8, GOLD)
	return parts.commit()


# --- Intérieurs : le mobilier regarde vers -Z, la route ; le mur est derrière


static func _sack(parts: PartMesh, at: Vector3, size: float = 1.0, tint: float = 0.0) -> void:
	var profile: PackedVector2Array = []
	for point: Vector2 in [Vector2(0.0, 0.5), Vector2(0.5, 0.8), Vector2(1.0, 0.62), Vector2(1.3, 0.24), Vector2(1.55, 0.42), Vector2(1.6, 0.0)]:
		profile.append(point * size)
	parts.finish = F.MATTE
	parts.lathe(profile, SACK.darkened(tint), at, STAND, 9)


static func _parcel(parts: PartMesh, at: Vector3, size: Vector3, color: Color, turn: float = 0.0) -> void:
	parts.finish = F.MATTE
	parts.box(size, at + Vector3.UP * size.y / 2.0, color, Vector3(0, turn, 0))
	parts.box(Vector3(size.x * 1.02, size.y * 1.02, size.z * 0.14), at + Vector3.UP * size.y / 2.0, RED if color != RED else GOLD, Vector3(0, turn, 0))
	parts.box(Vector3(size.x * 0.14, size.y * 1.02, size.z * 1.02), at + Vector3.UP * size.y / 2.0, RED if color != RED else GOLD, Vector3(0, turn, 0))


## Arche double du hangar : deux cintres dorés reliés par un treillis.
static func hangar_rib(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	var outer := room.outline(-0.3, 0.0)
	var inner := room.outline(-1.5, 0.0)
	rib(parts, outer, 0.7, 0.4, GOLD)
	rib(parts, inner, 0.7, 0.4, GOLD)
	for i: int in range(4, outer.size() - 5):
		var a := outer[i]
		var b := inner[i + 1] if i % 2 == 0 else inner[i]
		var c := outer[i + 1] if i % 2 == 1 else outer[i]
		beam(parts, Vector3(a.x if i % 2 == 0 else c.x, a.y if i % 2 == 0 else c.y, 0), Vector3(b.x, b.y, 0), 0.28, GOLD.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		_lantern(parts, Vector3(side * (room.span + 0.4), 6.4, 0), 0.8, GOLD, FLAME)
		parts.finish = F.METAL
		beam(parts, Vector3(side * (room.span + 0.4), 7.4, 0), Vector3(side * (room.half - 0.8), 8.4, 0), 0.24, GOLD)
	return parts.commit()


## Grande enveloppe ailée au-dessus d'une entrée. `high` : hauteur du centre.
static func winged_front(_room: Interiors.Room, high: float, size: float) -> Mesh:
	var parts := begin()
	_emblem(parts, Vector3(0, high, -0.9), size)
	return parts.commit()


## Hélice neuve sur son berceau, seaux de peinture.
static func propeller_stand() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(4.0, 0.5, 2.4), Vector3(0, 0.25, 0.6), WOOD.darkened(0.2))
	for x: float in [-1.4, 1.4]:
		beam(parts, Vector3(x, 0.4, 0.6), Vector3(0, 3.6, 0.6), 0.35, WOOD)
	parts.join(propeller(3.0), Transform3D(Basis.IDENTITY, Vector3(0, 3.8, 0.1)))
	parts.finish = F.PAINT
	for i: int in 3:
		parts.cylinder(0.36, 0.42, 0.8, Vector3(2.7 + 0.3 * sin(i * 2.0), 0.4, -0.9 + i * 0.9), [RED, CREAM, GOLD][i], Vector3.ZERO, 10)
	return parts.commit()


## Passerelle de chantier : étages, échelle, garde-corps. 7 m de haut.
static func gantry() -> Mesh:
	var parts := begin(0.1)
	for x: float in [-3.4, 3.4]:
		for z: float in [-1.2, 1.8]:
			parts.box(Vector3(0.35, 7.6, 0.35), Vector3(x, 3.8, z), WOOD)
	for y: float in [3.4, 6.8]:
		parts.box(Vector3(7.6, 0.25, 3.6), Vector3(0, y, 0.3), WOOD.lightened(0.15))
	for y: float in [4.4, 7.8]:
		parts.box(Vector3(7.4, 0.14, 0.14), Vector3(0, y, -1.3), GOLD)
	beam(parts, Vector3(-3.4, 0.2, -1.2), Vector3(3.4, 3.3, -1.2), 0.22, WOOD.darkened(0.15))
	beam(parts, Vector3(3.4, 3.6, -1.2), Vector3(-3.4, 6.7, -1.2), 0.22, WOOD.darkened(0.15))
	for x: float in [-0.4, 0.4]:
		beam(parts, Vector3(x + 1.6, 0, -1.7), Vector3(x + 1.6, 3.6, -1.3), 0.14, CREAM)
	for i: int in 7:
		parts.box(Vector3(0.8, 0.1, 0.1), Vector3(1.6, 0.4 + i * 0.48, -1.65 + 0.05 * i), CREAM)
	_crate(parts, Vector3(-1.8, 4.1, 0.6), 1.2, RED, GOLD)
	_sack(parts, Vector3(-2.2, 0, 0.6), 1.1)
	_sack(parts, Vector3(-0.9, 0, 0.9), 0.95, 0.08)
	return parts.commit()


## Bouteilles de gaz de portance, manomètres et tuyaux de cuivre.
static func gas_bottles() -> Mesh:
	var parts := begin()
	for i: int in 5:
		parts.finish = F.PAINT
		parts.lathe([Vector2(0.0, 0.62), Vector2(3.0, 0.62), Vector2(3.5, 0.4), Vector2(3.7, 0.16), Vector2(3.9, 0.0)], [RED, CREAM][i % 2], Vector3((i - 2) * 1.4, 0, 1.0), STAND, 12)
		parts.finish = F.METAL
		parts.torus(0.64, 0.08, GOLD, Vector3((i - 2) * 1.4, 2.4, 1.0), STAND, 12)
	parts.tube([Vector3(-2.8, 3.9, 1.0), Vector3(-2.8, 4.6, 1.0), Vector3(3.2, 4.6, 1.0), Vector3(3.2, 0.4, 0.4)] as Array[Vector3], 0.13, COPPER, 6, 3)
	parts.box(Vector3(6.8, 0.2, 0.3), Vector3(0, 1.4, 0.4), GOLD)
	parts.finish = F.LAMP
	parts.cylinder(0.42, 0.42, 0.12, Vector3(3.2, 3.0, 0.72), CREAM.darkened(0.3), Vector3(PI / 2.0, 0, 0), 14)
	return parts.commit()


## Fret : caisses, colis ficelés et sacs postaux.
static func cargo() -> Mesh:
	var parts := begin(0.12)
	_crate(parts, Vector3(-2.3, 1.0, 0.7), 2.0, WOOD.lightened(0.1), WOOD.darkened(0.2))
	_crate(parts, Vector3(-0.2, 0.8, 0.9), 1.6, RED, GOLD)
	_crate(parts, Vector3(-1.9, 2.7, 0.8), 1.4, WOOD, WOOD.darkened(0.2))
	_parcel(parts, Vector3(-0.2, 1.6, 0.9), Vector3(1.3, 0.8, 1.1), SACK, 0.3)
	_parcel(parts, Vector3(1.6, 0, 1.0), Vector3(1.4, 1.2, 1.2), CREAM.darkened(0.1), -0.2)
	_sack(parts, Vector3(1.2, 0, -0.7), 0.95)
	_sack(parts, Vector3(2.6, 0, -0.3), 1.1, 0.08)
	_sack(parts, Vector3(3.0, 0, 1.1), 1.0, 0.04)
	return parts.commit()


## Lisses de la voûte, d'une nervure à l'autre. À poser au milieu de la travée.
static func _stringers(parts: PartMesh, room: Interiors.Room, size: float) -> void:
	parts.finish = F.METAL
	var path := room.outline(-0.25, 0.0)
	for i: int in range(5, path.size() - 5):
		parts.box(Vector3(size, size, room.bay * 0.96), Vector3(path[i].x, path[i].y, 0), GOLD.darkened(0.08))
	parts.finish = F.MATTE


## Nervure de la soute : cerceau de bois doré, lisses et lanterne.
static func airframe(room: Interiors.Room) -> Mesh:
	var parts := begin()
	rib(parts, room.outline(-0.3, 0.0), 0.8, 0.5, WOOD)
	parts.finish = F.METAL
	rib(parts, room.outline(-0.62, 0.0), 0.35, 0.2, GOLD)
	return parts.commit()


## Filet de colis et lanternes pendus sous le faîte de la soute.
static func cargo_net(room: Interiors.Room) -> Mesh:
	var parts := begin()
	_stringers(parts, room, 0.22)
	var y := room.wall_height + 3.4
	parts.blob(Vector3(1.7, 1.3, 1.7), Vector3(0, y, 0), SACK.darkened(0.1), 0.18, 9, 6)
	_parcel(parts, Vector3(-0.8, y + 0.2, 0.3), Vector3(1.2, 1.0, 1.2), CREAM.darkened(0.1), 0.5)
	_parcel(parts, Vector3(0.7, y + 0.1, -0.2), Vector3(1.1, 1.2, 1.1), RED, 0.2)
	for i: int in 4:
		var angle := TAU * i / 4.0 + 0.4
		beam(parts, Vector3(cos(angle) * 1.6, y, sin(angle) * 1.6), Vector3(0, room.top() - 0.4, 0), 0.1, ROPE)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.04, 0.04, 3.0, Vector3(side * room.span * 0.6, room.wall_height + 2.6, 0), GOLD, Vector3.ZERO, 4)
		_lantern(parts, Vector3(side * room.span * 0.6, room.wall_height + 0.8, 0), 0.8, GOLD, FLAME)
	return parts.commit()


## Pupitre du mécanicien : cadrans éclairés, volants, tuyaux.
static func engine_board() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(5.6, 1.3, 1.4), Vector3(0, 0.65, 0.8), WOOD.darkened(0.1))
	parts.box(Vector3(5.6, 2.6, 0.4), Vector3(0, 2.4, 1.4), PLUM.darkened(0.25))
	parts.finish = F.METAL
	parts.box(Vector3(5.9, 0.2, 0.6), Vector3(0, 3.75, 1.35), GOLD)
	for i: int in 5:
		var x := (i - 2) * 1.05
		parts.torus(0.4, 0.08, GOLD, Vector3(x, 2.8, 1.15), ACROSS, 14)
		parts.box(Vector3(0.12, 0.8, 0.12), Vector3(x, 1.7, 0.5), GOLD, Vector3(-0.4 + 0.2 * (i % 3), 0, 0))
		parts.sphere(0.16, 0.3, Vector3(x, 2.1, 0.45), RED, 7)
	parts.torus(0.75, 0.1, COPPER, Vector3(1.9, 1.6, -0.1), ACROSS, 16)
	parts.finish = F.LAMP
	for i: int in 5:
		parts.cylinder(0.38, 0.38, 0.1, Vector3((i - 2) * 1.05, 2.8, 1.16), Color(1.0, 0.84, 0.55), Vector3(PI / 2.0, 0, 0), 14)
	return parts.commit()


## Dérives du grand courrier : une au sommet, une de chaque côté, au repère de la route.
static func tail_fins(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var out := room.half + room.thickness
	for fin: Array in [[Vector3(0, room.top() + 0.4, 0), 0.0], [Vector3(out, 5.0, 0), -PI / 2.0], [Vector3(-out, 5.0, 0), PI / 2.0]]:
		parts.loft([[-4.0, 0.0, 0.3, 0.6], [2.0, 2.2, 0.35, 3.2], [7.0, 3.6, 0.3, 4.2], [9.0, 3.8, 0.2, 3.6]], RED, fin[0], Vector3(0, 0, fin[1]), 5.0, 10, 3)
	parts.finish = F.METAL
	for fin: Array in [[Vector3(0, room.top() + 0.4, 0), 0.0], [Vector3(out, 5.0, 0), -PI / 2.0], [Vector3(-out, 5.0, 0), PI / 2.0]]:
		parts.loft([[8.2, 3.8, 0.42, 3.9], [9.4, 3.8, 0.36, 3.7]], GOLD, fin[0], Vector3(0, 0, fin[1]), 5.0, 10, 1)
	return parts.commit()


## Ferme du centre de tri : poteaux et entrait de bois, équerres dorées, bannière ailée au-dessus de chaque bas-côté.
static func sorting_frame(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.join(Interiors.timber_frame(room, WOOD.darkened(0.12), GOLD.darkened(0.1), 0.5), Transform3D.IDENTITY)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + room.half + 0.4) / 2.0
		parts.finish = F.MATTE
		for layer: int in 2:
			var w := 1.35 - layer * 0.14
			plate(parts, [Vector2(-w, 1.9), Vector2(-w, -1.9 - layer * -0.12), Vector2(0, -1.3 + layer * 0.12), Vector2(w, -1.9 - layer * -0.12), Vector2(w, 1.9)], 0.06 + layer * 0.05, Vector3(x, room.wall_height - 2.7, 0), GOLD if layer == 0 else RED)
		_wing(parts, Vector3(x - 0.75, room.wall_height - 2.4, 0), 1.3, CREAM, 1.0)
	return parts.commit()


## Casiers de tri garnis d'enveloppes.
static func pigeonholes() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(6.6, 3.3, 0.9), Vector3(0, 1.75, 1.5), WOOD.darkened(0.35))
	for i: int in 8:
		parts.box(Vector3(0.14, 3.4, 1.1), Vector3((i - 3.5) * 0.94, 1.75, 1.4), WOOD.lightened(0.1))
	for y: int in 5:
		parts.box(Vector3(6.7, 0.14, 1.1), Vector3(0, 0.1 + y * 0.82, 1.4), WOOD.lightened(0.1))
	for y: int in 4:
		for i: int in 7:
			var pick := (i * 5 + y * 3) % 7
			if pick < 5:
				parts.box(Vector3(0.6, 0.18 + 0.09 * pick, 0.7), Vector3((i - 3) * 0.94, 0.28 + y * 0.82 + 0.045 * pick, 1.25), [CREAM.lightened(0.3), CREAM, SACK, Color(0.75, 0.8, 0.95), RED][pick], Vector3(0, 0.1 * sin(i + y), 0))
	parts.box(Vector3(5.4, 0.2, 1.3), Vector3(0, 1.1, -0.5), WOOD)
	for x: float in [-2.4, 2.4]:
		parts.box(Vector3(0.2, 1.1, 1.1), Vector3(x, 0.55, -0.5), WOOD.darkened(0.15))
	for i: int in 5:
		parts.box(Vector3(0.7, 0.1 + 0.08 * (i % 3), 0.5), Vector3((i - 2) * 1.0, 1.25, -0.5 + 0.2 * sin(i * 2.0)), CREAM.lightened(0.3), Vector3(0, i * 0.7, 0))
	return parts.commit()


## Presse à oblitérer : bâti doré, colis en attente. Le tampon est à part, voir stamp().
static func stamp_press() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(6.6, 0.9, 1.8), Vector3(0, 0.45, 0), WOOD.darkened(0.15))
	parts.finish = F.METAL
	for x: float in [-1.5, 1.5]:
		parts.cylinder(0.24, 0.2, 5.4, Vector3(x, 2.7, 0.2), GOLD, Vector3.ZERO, 9)
	parts.box(Vector3(3.8, 0.6, 1.0), Vector3(0, 5.4, 0.2), RED)
	parts.box(Vector3(6.7, 0.15, 1.9), Vector3(0, 0.95, 0), IRON)
	for x: float in [-2.6, 2.6]:
		_parcel(parts, Vector3(x, 1.0, -0.1), Vector3(1.1, 0.7, 1.0), SACK, 0.1 * signf(x))
	parts.box(Vector3(1.6, 0.25, 1.1), Vector3(0, 1.12, -0.2), CREAM.lightened(0.3))
	return parts.commit()


## Tampon géant, origine sous la semelle.
static func stamp() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.lathe([Vector2(0.0, 0.0), Vector2(0.0, 0.85), Vector2(0.4, 0.85), Vector2(0.55, 0.3), Vector2(1.4, 0.24), Vector2(1.7, 0.5), Vector2(2.1, 0.45), Vector2(2.3, 0.0)], RED, Vector3.ZERO, STAND, 14)
	parts.finish = F.METAL
	parts.torus(0.86, 0.08, GOLD, Vector3(0, 0.2, 0), STAND, 16)
	return parts.commit()


## Chariots de sacs postaux.
static func sack_carts() -> Mesh:
	var parts := begin(0.1)
	for x: float in [-1.8, 1.8]:
		parts.finish = F.MATTE
		parts.box(Vector3(2.8, 0.25, 2.0), Vector3(x, 0.7, 0.4), RED)
		parts.finish = F.METAL
		for wheel: float in [-0.95, 0.95]:
			parts.cylinder(0.42, 0.42, 0.2, Vector3(x + wheel, 0.42, -0.55), GOLD, Vector3(PI / 2.0, 0, 0), 12)
		beam(parts, Vector3(x + 1.3, 0.8, 0.4), Vector3(x + 1.6, 2.4, 0.4), 0.14, GOLD)
		for i: int in 4:
			_sack(parts, Vector3(x - 0.65 + 1.2 * (i % 2), 0.8, -0.1 + 1.0 * (i / 2)), 0.8, 0.06 * i)
	return parts.commit()


## Tapis roulant chargé de colis, sur de hauts pieds.
static func parcel_belt() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(8.4, 0.3, 1.5), Vector3(0, 2.0, 0.6), IRON)
	for x: float in [-3.4, 0.0, 3.4]:
		parts.box(Vector3(0.3, 2.0, 1.3), Vector3(x, 1.0, 0.6), WOOD.darkened(0.15))
	parts.finish = F.METAL
	for z: float in [-0.2, 1.4]:
		parts.box(Vector3(8.6, 0.4, 0.14), Vector3(0, 2.05, z), GOLD)
	var colors: Array[Color] = [SACK, RED, CREAM.darkened(0.08), Color(0.55, 0.65, 0.85), SACK.darkened(0.12)]
	for i: int in 5:
		_parcel(parts, Vector3((i - 2) * 1.7, 2.15, 0.6), Vector3(1.0 + 0.2 * (i % 2), 0.8 + 0.25 * ((i * 2) % 3), 1.0), colors[i], 0.12 * sin(i * 2.0))
	for i: int in 3:
		_sack(parts, Vector3((i - 1) * 2.2, 0, -1.2), 1.0, 0.05 * i)
	return parts.commit()


## Rail suspendu du centre de tri.
static func overhead_rail(parts: PartMesh, from: Vector3, to: Vector3) -> void:
	parts.finish = F.METAL
	beam(parts, from, to, 0.3, GOLD)
	beam(parts, from, from + Vector3.UP * 1.0, 0.14, GOLD.darkened(0.2))


## Nacelle de colis qui roule sous le rail ; origine sur le rail.
static func hung_parcels() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.box(Vector3(0.6, 0.4, 0.9), Vector3(0, 0, 0), IRON)
	for z: float in [-0.6, 0.6]:
		beam(parts, Vector3(0, 0, 0), Vector3(0, -1.3, z), 0.1, GOLD)
	parts.box(Vector3(1.5, 0.15, 1.7), Vector3(0, -2.3, 0), GOLD)
	for z: float in [-0.75, 0.75]:
		beam(parts, Vector3(0, -1.2, z * 0.8), Vector3(0, -2.3, z), 0.1, GOLD)
	_parcel(parts, Vector3(0, -2.2, 0), Vector3(1.2, 0.9, 1.3), SACK)
	return parts.commit()


## Cintre fin de la verrière du terminal, pilier galbé et applique.
static func terminal_rib(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	rib(parts, room.outline(-0.2, 0.0), 0.5, 0.4, GOLD)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.6)
		parts.finish = F.PAINT
		parts.lathe([Vector2(0.0, 0.8), Vector2(0.6, 0.8), Vector2(0.9, 0.45), Vector2(5.6, 0.34), Vector2(6.4, 0.7), Vector2(6.8, 0.8)], CREAM.lightened(0.1), Vector3(x, 0, 0), STAND, 12)
		parts.finish = F.METAL
		parts.torus(0.5, 0.12, GOLD, Vector3(x, 1.0, 0), STAND, 12)
		var high := room.ceiling_at(room.span + 0.6)
		beam(parts, Vector3(x, 6.6, 0), Vector3(x, high, 0), 0.4, GOLD)
		_lantern(parts, Vector3(x - side * 0.2, 5.0, -0.8), 0.55, GOLD, FLAME)
	return parts.commit()


## Tableau des départs et horloge double face, au-dessus de la route.
static func departures(room: Interiors.Room) -> Mesh:
	var parts := begin()
	_stringers(parts, room, 0.16)
	var y := room.wall_height + 2.6
	parts.box(Vector3(8.4, 2.6, 0.5), Vector3(0, y, 0), PLUM.darkened(0.55))
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(8.8, 0.25, 0.7), Vector3(0, y + side * 1.4, 0), GOLD)
		parts.box(Vector3(0.25, 3.0, 0.7), Vector3(side * 4.3, y, 0), GOLD)
		parts.cylinder(0.07, 0.07, 6.0, Vector3(side * 3.4, y + 4.2, 0), GOLD, Vector3.ZERO, 5)
	for face: float in [-1.0, 1.0]:
		parts.finish = F.LAMP
		for row: int in 4:
			var x := -1.6
			for word: int in 3:
				var long := 0.8 + 0.5 * ((row * 2 + word * 3) % 4) * 0.5
				parts.box(Vector3(long, 0.26, 0.06), Vector3(face * -(x + long / 2.0), y + 0.85 - row * 0.56, face * 0.28), Color(0.95, 0.62, 0.2) if word else Color(0.9, 0.85, 0.7))
				x += long + 0.3
		parts.finish = F.PAINT
		parts.cylinder(1.0, 1.0, 0.12, Vector3(face * 2.9, y, face * 0.3), CREAM.lightened(0.4), Vector3(PI / 2.0, 0, 0), 20)
		parts.box(Vector3(0.12, 0.75, 0.08), Vector3(face * 2.9, y + 0.3, face * 0.4), PLUM.darkened(0.5))
		parts.box(Vector3(0.5, 0.12, 0.08), Vector3(face * 2.68, y, face * 0.4), PLUM.darkened(0.5))
	return parts.commit()


## Banc d'attente entre deux jardinières.
static func waiting_bench() -> Mesh:
	var parts := begin(0.1)
	for i: int in 3:
		parts.box(Vector3(4.4, 0.12, 0.34), Vector3(0, 0.8, 0.1 + i * 0.4), WOOD.lightened(0.1 + 0.04 * i))
	for i: int in 3:
		parts.box(Vector3(4.4, 0.3, 0.12), Vector3(0, 1.2 + i * 0.4, 1.15 + 0.08 * i), WOOD.lightened(0.1))
	parts.finish = F.METAL
	for x: float in [-2.0, 0.0, 2.0]:
		parts.box(Vector3(0.16, 0.8, 1.2), Vector3(x, 0.4, 0.5), GOLD)
	parts.finish = F.MATTE
	for x: float in [-3.6, 3.6]:
		parts.cylinder(0.6, 0.8, 1.0, Vector3(x, 0.5, 0.6), RED, Vector3.ZERO, 12)
		parts.shade = 0.35
		for k: int in 4:
			parts.blob(Vector3(0.75, 0.75, 0.75), Vector3(x + 0.25 * sin(k * 2.0), 1.4 + k * 0.62, 0.6 + 0.25 * cos(k * 2.0)), GREEN.darkened(0.07 * k), 0.2, 7, 5, k)
		parts.shade = 0.1
	parts.box(Vector3(0.9, 0.7, 0.4), Vector3(1.3, 1.22, 0.4), RED)
	return parts.commit()


## Guichet : comptoir, vitre éclairée, auvent rayé.
static func ticket_office() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(5.4, 4.0, 2.4), Vector3(0, 2.0, 1.0), WOOD)
	parts.box(Vector3(5.8, 0.3, 3.0), Vector3(0, 4.1, 0.9), WOOD.darkened(0.2))
	parts.box(Vector3(4.8, 0.2, 0.9), Vector3(0, 1.5, -0.4), CREAM)
	parts.finish = F.LAMP
	for x: float in [-1.2, 1.2]:
		parts.box(Vector3(1.8, 1.7, 0.1), Vector3(x, 2.6, -0.24), Color(1.0, 0.84, 0.55))
	parts.finish = F.METAL
	for i: int in 9:
		parts.cylinder(0.04, 0.04, 1.7, Vector3((i - 4) * 0.5, 2.6, -0.34), GOLD, Vector3.ZERO, 4)
	awning(parts, 5.6, 1.4, Vector3(0, 4.0, -0.2), RED, CREAM, 0.6)
	_emblem(parts, Vector3(0, 5.1, 0.3), 0.75)
	return parts.commit()


## Bagages sur leur chariot doré, à la cloche d'hôtel.
static func luggage() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(3.6, 0.25, 1.9), Vector3(0, 0.6, 0.4), RED)
	parts.finish = F.METAL
	for x: float in [-1.6, 1.6]:
		parts.cylinder(0.3, 0.3, 0.16, Vector3(x, 0.3, -0.3), IRON, Vector3(PI / 2.0, 0, 0), 10)
		parts.cylinder(0.3, 0.3, 0.16, Vector3(x, 0.3, 1.1), IRON, Vector3(PI / 2.0, 0, 0), 10)
	parts.arch(Vector3(0, 2.3, 0.4), 1.65, 0.14, 0.14, 0.0, PI, GOLD, Vector3.ZERO, 12)
	for x: float in [-1.65, 1.65]:
		parts.cylinder(0.08, 0.08, 1.7, Vector3(x, 1.5, 0.4), GOLD, Vector3.ZERO, 6)
	parts.finish = F.MATTE
	var colors: Array[Color] = [WOOD.darkened(0.15), Color(0.35, 0.45, 0.65), RED.darkened(0.15), SACK]
	for i: int in 4:
		var size := Vector3(1.9 - 0.25 * i, 0.55, 1.2 - 0.1 * i)
		var at := Vector3(-0.3 + 0.2 * sin(i * 2.0), 1.02 + i * 0.58, 0.4)
		parts.box(size, at, colors[i], Vector3(0, 0.1 * sin(i * 3.0), 0))
		for x: float in [-0.3, 0.3]:
			parts.box(Vector3(0.12, 0.58, size.z + 0.04), at + Vector3(x * size.x, 0, 0), GOLD.darkened(0.2), Vector3(0, 0.1 * sin(i * 3.0), 0))
	parts.box(Vector3(0.8, 1.3, 1.4), Vector3(3.2, 0.65, 0.8), Color(0.35, 0.45, 0.65))
	parts.box(Vector3(0.9, 1.0, 1.6), Vector3(-3.2, 0.5, 0.8), WOOD)
	return parts.commit()


## Végétation du sommet de l'île percée.
static func isle_crown() -> Mesh:
	var parts := begin(0.3)
	parts.blob(Vector3(7.6, 2.0, 5.6), Vector3.ZERO, GREEN, 0.18, 11, 5)
	for i: int in 4:
		parts.blob(Vector3(1.8, 2.2, 1.8), Vector3(cos(i * 1.9) * 4.2, 2.2, sin(i * 1.9) * 2.8), GREEN.darkened(0.08 + 0.07 * (i % 3)), 0.2, 8, 5, i)
	return parts.commit()


## Rocaille fleurie entre la barrière et la roche : fleurs lumineuses.
static func flower_bed() -> Mesh:
	var parts := begin(0.3)
	parts.box(Vector3(9.4, 0.5, 7.6), Vector3(0, -0.1, 1.2), GREEN.darkened(0.22))
	for i: int in 6:
		parts.blob(Vector3(1.1, 0.95, 1.0), Vector3((i - 2.5) * 1.5, 0.5, 1.2 + 0.7 * sin(i * 2.0)), GREEN.darkened(0.08 * (i % 3)), 0.22, 7, 5, i)
	parts.shade = 0.0
	for i: int in 9:
		var at := Vector3((i - 4) * 0.98, 1.1 + 0.6 * fposmod(i * 0.618, 1.0), 0.2 + 1.1 * sin(i * 2.4))
		parts.finish = F.MATTE
		parts.cylinder(0.06, 0.05, at.y, Vector3(at.x, at.y / 2.0, at.z), GREEN.darkened(0.2), Vector3.ZERO, 4)
		parts.finish = F.LAMP
		parts.lathe([Vector2(-0.12, 0.05), Vector2(0.1, 0.26), Vector2(0.4, 0.42)], [Color(0.85, 0.3, 0.45), Color(0.55, 0.35, 0.85), Color(0.9, 0.5, 0.2)][i % 3], at, STAND, 7)
	return parts.commit()


## Guirlande de lanternes d'une paroi à l'autre, lianes.
static func lantern_string(span: float) -> Mesh:
	var parts := begin()
	var path: Array[Vector3] = []
	for i: int in 9:
		var t := i / 4.0 - 1.0
		path.append(Vector3(t * (span + 1.0), 7.6 + 2.0 * t * t, 0))
	parts.tube(path, 0.06, ROPE, 4, 2)
	for i: int in range(1, 8):
		_lantern(parts, path[i] + Vector3.DOWN * 0.75, 0.5, GOLD, [FLAME, Color(1.0, 0.5, 0.45)][i % 2])
	parts.finish = F.MATTE
	for i: int in 6: # Lianes le long des parois.
		var side := -1.0 if i % 2 else 1.0
		var x := side * (span + 1.6 + 0.5 * (i / 2))
		parts.tube([Vector3(x, 10.0, i * 0.8 - 2.0), Vector3(x + 0.2, 7.5, i * 0.8 - 1.8), Vector3(x, 5.4 + 0.4 * i, i * 0.8 - 2.0)] as Array[Vector3], 0.14, GREEN.darkened(0.15), 5, 2)
	return parts.commit()


## Cascade au flanc de l'île, tombe dans les nuages.
static func isle_fall() -> Mesh:
	var parts := begin()
	parts.finish = F.FLOW
	parts.box(Vector3(4.6, 34.0, 0.7), Vector3(0, -5.0, 0), Color(0.85, 0.88, 1.0))
	parts.finish = F.MATTE
	parts.blob(Vector3(3.4, 1.4, 2.4), Vector3(0, 12.4, 1.2), GREEN, 0.2, 9, 5)
	return parts.commit()


## Kiosque à coupole au sommet de l'île.
static func rotunda() -> Mesh:
	var parts := begin(0.12)
	parts.lathe([Vector2(-1.6, 5.6), Vector2(0.6, 5.4), Vector2(0.6, 0.0)], CREAM.darkened(0.1), Vector3.ZERO, STAND, 16)
	for i: int in 8:
		var angle := TAU * i / 8.0
		parts.cylinder(0.42, 0.36, 4.4, Vector3(cos(angle) * 4.2, 2.8, sin(angle) * 4.2), CREAM, Vector3.ZERO, 8)
	parts.lathe([Vector2(4.9, 5.0), Vector2(5.7, 5.0), Vector2(5.7, 3.9), Vector2(7.6, 3.4), Vector2(9.2, 1.8), Vector2(9.9, 0.0)], RED, Vector3.ZERO, STAND, 16)
	parts.finish = F.METAL
	parts.cylinder(0.14, 0.05, 2.6, Vector3(0, 11.0, 0), GOLD, Vector3.ZERO, 6)
	_emblem(parts, Vector3(0, 6.6, -4.6), 1.0)
	return parts.commit()
