class_name CerisiersModels
extends ThemeModels
## Port aux cerisiers : toits de tuiles relevés, halle aux poissons, lanternes à fleur, portique rouge, pagode, bateaux.

const RED := Color(0.76, 0.13, 0.1)
const NAVY := Color(0.1, 0.15, 0.36)
const TILE := Color(0.16, 0.22, 0.42)
const PINK := Color(1.0, 0.62, 0.74)
const PLASTER := Color(0.95, 0.9, 0.8)
const WOOD := Color(0.36, 0.2, 0.13)
const GRANITE := Color(0.6, 0.6, 0.6)
const PAPER := Color(1.0, 0.86, 0.6)


## Toit à quatre pans aux coins relevés, tuiles en relief. `size` : largeur, hauteur, profondeur.
static func _roof(parts: PartMesh, size: Vector3, at: Vector3, color: Color = TILE) -> void:
	var rings: Array[PackedVector3Array] = []
	const SIDES := 32
	for level: int in 6:
		var t := level / 5.0
		var w := lerpf(size.x / 2.0, size.x * 0.24, t)
		var d := lerpf(size.z / 2.0, 0.25, t)
		var ring: PackedVector3Array = []
		for j: int in SIDES:
			var angle := TAU * (j + 0.5) / SIDES
			var point := PartMesh._oval(angle, w, d, 14.0)
			var corner := pow(absf(sin(2.0 * angle)), 6.0) * (1.0 - t) * (1.0 - t)
			ring.append(at + Vector3(point.x, size.y * pow(t, 1.35) + corner * size.y * 0.24, -point.y))
		rings.append(ring)
	parts.skin(PartMesh._capped(rings), color)
	for side: float in [-1.0, 1.0]:
		for i: int in roundi(size.x / 1.5):
			var x := ((i + 0.5) / roundi(size.x / 1.5) - 0.5)
			beam(parts, at + Vector3(x * size.x * 0.95, 0.12, side * size.z * 0.48), at + Vector3(x * size.x * 0.48, size.y * 0.98, side * 0.3), 0.26, color.lightened(0.1))
	parts.box(Vector3(size.x * 0.52, 0.55, 0.6), at + Vector3(0, size.y + 0.15, 0), color.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.6, 1.0, 0.75), at + Vector3(side * size.x * 0.26, size.y + 0.4, 0), color.lightened(0.12))


## Lanterne de papier à fleur d'or, suspendue.
static func _paper_lantern(parts: PartMesh, at: Vector3, size: float) -> void:
	parts.finish = F.LAMP
	parts.lathe([Vector2(-1.0, 0.0), Vector2(-1.0, 0.55), Vector2(-0.5, 0.85), Vector2(0.5, 0.85), Vector2(1.0, 0.55), Vector2(1.0, 0.0)].map(func(p: Vector2) -> Vector2: return p * size), PAPER, at, STAND, 10)
	parts.finish = F.MATTE
	for y: float in [-1.0, 1.0]:
		parts.cylinder(size * 0.6, size * 0.6, size * 0.22, at + Vector3.UP * y * size, WOOD, Vector3.ZERO, 10)
	parts.finish = F.METAL
	plate(parts, blossom(size * 0.5), size * 0.1, at + Vector3(0, 0, -size * 0.88), GOLD)
	parts.finish = F.MATTE


## Grande lanterne à tête de temple sur un mât rouge.
static func lantern_post() -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.PAINT
	parts.box(Vector3(0.8, 5.0, 0.8), Vector3(0, 2.0, 0), RED)
	parts.finish = F.METAL
	for y: float in [1.2, 4.1]:
		parts.box(Vector3(0.95, 0.4, 0.95), Vector3(0, y, 0), GOLD)
	parts.finish = F.PAINT
	parts.box(Vector3(1.9, 0.3, 1.9), Vector3(0, 4.6, 0), RED)
	parts.finish = F.LAMP
	parts.box(Vector3(1.4, 1.6, 1.4), Vector3(0, 5.5, 0), PAPER)
	parts.finish = F.PAINT
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.75, 0.75]:
			parts.box(Vector3(0.18, 1.7, 0.18), Vector3(x, 5.5, z), RED)
	parts.finish = F.METAL
	plate(parts, blossom(0.52), 0.08, Vector3(0, 5.5, -0.74), GOLD)
	plate(parts, blossom(0.52), 0.08, Vector3(0, 5.5, 0.74), GOLD)
	parts.finish = F.MATTE
	_roof(parts, Vector3(3.2, 1.1, 3.2), Vector3(0, 6.35, 0))
	parts.finish = F.METAL
	parts.lathe([Vector2(0.0, 0.3), Vector2(0.4, 0.34), Vector2(0.9, 0.0)], GOLD, Vector3(0, 7.5, 0), STAND, 8)
	return parts.commit()


## Lanterne de pierre basse, moussue.
static func stone_lantern() -> Mesh:
	var parts := begin(0.25)
	parts.lathe([Vector2(-0.3, 0.7), Vector2(0.3, 0.6), Vector2(0.4, 0.28), Vector2(1.4, 0.26), Vector2(1.6, 0.6), Vector2(1.8, 0.6), Vector2(1.8, 0.0)], GRANITE, Vector3.ZERO, STAND, 6)
	parts.finish = F.LAMP
	parts.cylinder(0.36, 0.36, 0.6, Vector3(0, 2.1, 0), PAPER, Vector3.ZERO, 6)
	parts.finish = F.MATTE
	parts.lathe([Vector2(2.35, 0.0), Vector2(2.35, 0.95), Vector2(2.5, 0.9), Vector2(2.95, 0.2), Vector2(3.2, 0.16), Vector2(3.35, 0.0)], GRANITE.darkened(0.08), Vector3.ZERO, STAND, 6)
	return parts.commit()


## Maison du port, à étage, fenêtres de papier.
static func house(floors: int = 1, wide: float = 10.0) -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(wide + 1.0, 1.2, 8.4), Vector3(0, 0.1, 0), GRANITE.darkened(0.1))
	for level: int in floors:
		var y := 0.7 + level * 4.6
		var w := wide - level * 1.8
		parts.finish = F.MATTE
		parts.box(Vector3(w, 3.8, 7.0 - level * 1.2), Vector3(0, y + 1.9, 0), PLASTER)
		var count := roundi(w / 2.0)
		for i: int in count + 1:
			parts.box(Vector3(0.3, 3.8, 0.3), Vector3((float(i) / count - 0.5) * w, y + 1.9, -3.55 + level * 0.6), WOOD)
		parts.box(Vector3(w + 0.2, 0.3, 0.32), Vector3(0, y + 1.1, -3.55 + level * 0.6), WOOD)
		parts.finish = F.LAMP
		for i: int in count:
			if (i + level) % 3 != 2:
				parts.box(Vector3(w / count - 0.45, 1.9, 0.14), Vector3(((i + 0.5) / count - 0.5) * w, y + 2.3, -3.5 + level * 0.6), PAPER)
		parts.finish = F.MATTE
		_roof(parts, Vector3(w + 3.2, 2.0 if level < floors - 1 else 3.2, 10.6 - level * 1.2), Vector3(0, y + 3.7, 0))
	parts.shade = 0.0
	for x: float in [-wide * 0.3, wide * 0.3]:
		_paper_lantern(parts, Vector3(x, 3.6, -4.6), 0.42)
	return parts.commit()


## Halle aux poissons : auvent rayé, étals de glace, filets et flotteurs.
static func market() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(17, 0.8, 9), Vector3(0, 0.0, 0.4), GRANITE.darkened(0.12))
	for x: float in [-8.0, -2.7, 2.7, 8.0]:
		for z: float in [-3.4, 4.0]:
			parts.box(Vector3(0.55, 6.4, 0.55), Vector3(x, 3.2, z), WOOD)
	parts.box(Vector3(16.4, 5.6, 0.3), Vector3(0, 3.0, 4.0), WOOD.lightened(0.12))
	parts.box(Vector3(16.8, 0.5, 0.5), Vector3(0, 5.9, -3.4), WOOD)
	_roof(parts, Vector3(20.0, 4.0, 12.4), Vector3(0, 6.3, 0.2))
	_roof(parts, Vector3(7.0, 2.2, 5.0), Vector3(0, 7.6, -3.0), TILE.lightened(0.05))
	parts.finish = F.PAINT
	awning(parts, 17.0, 3.2, Vector3(0, 5.7, -3.5), RED, PLASTER, 1.2)
	parts.finish = F.MATTE
	parts.shade = 0.0
	for i: int in 4:
		var x := (i - 1.5) * 4.0
		parts.box(Vector3(3.5, 1.2, 2.0), Vector3(x, 0.9, -3.4), WOOD.lightened(0.2))
		parts.box(Vector3(3.2, 0.3, 1.8), Vector3(x, 1.55, -3.5), Color(0.86, 0.95, 1.0), Vector3(0.25, 0, 0))
		parts.finish = F.METAL
		for k: int in 6:
			parts.loft([[-0.55, 0.0, 0.03, 0.05], [-0.2, 0.0, 0.17, 0.11], [0.3, 0.0, 0.08, 0.06], [0.6, 0.0, 0.16, 0.03]], [Color(0.65, 0.74, 0.84), Color(0.95, 0.45, 0.35)][i % 2], Vector3(x + (k % 3 - 1) * 1.0, 1.78 + 0.12 * (k / 3), -3.9 + 0.7 * (k / 3)), Vector3(0.25, 0.5 + 0.3 * (k % 2), 0), 2.2, 6, 1)
		parts.finish = F.MATTE
		_paper_lantern(parts, Vector3(x, 4.2, -5.4), 0.55)
	for i: int in 5: # Filet et boules de verre.
		beam(parts, Vector3(8.4, 5.6, -3.0 + i * 0.5), Vector3(9.4, 0.6, -3.6 + i * 0.7), 0.1, ROPE)
	parts.finish = F.PAINT
	for i: int in 4:
		parts.sphere(0.55, 1.1, Vector3(9.4 + 0.3 * (i % 2), 0.6 + 0.5 * (i / 2), -3.2 + i * 0.7), Color(0.12, 0.5, 0.5), 9)
	return parts.commit()


## Portique rouge au-dessus de la route.
static func torii(half: float) -> Mesh:
	var parts := begin(0.06)
	parts.finish = F.PAINT
	var x := half + 1.4
	for side: float in [-1.0, 1.0]:
		parts.cylinder(1.05, 0.85, 13.5, Vector3(side * x, 6.0, 0), RED, Vector3.ZERO, 14)
		parts.cylinder(1.35, 1.35, 1.6, Vector3(side * x, 0.2, 0), NAVY, Vector3.ZERO, 14)
		for z: float in [-2.2, 2.2]:
			parts.cylinder(0.45, 0.4, 5.0, Vector3(side * x, 2.0, z), RED, Vector3.ZERO, 10)
		parts.box(Vector3(0.5, 0.5, 5.4), Vector3(side * x, 3.6, 0), RED)
	parts.box(Vector3(half * 2.0 + 6.0, 1.1, 1.0), Vector3(0, 10.0, 0), RED)
	rib(parts, [Vector2(-x - 4.6, 14.4), Vector2(-x, 13.3), Vector2(-x * 0.5, 13.0), Vector2(0, 12.9), Vector2(x * 0.5, 13.0), Vector2(x, 13.3), Vector2(x + 4.6, 14.4)], 1.7, 1.2, RED)
	rib(parts, [Vector2(-x - 5.2, 15.5), Vector2(-x, 14.3), Vector2(-x * 0.5, 14.0), Vector2(0, 13.9), Vector2(x * 0.5, 14.0), Vector2(x, 14.3), Vector2(x + 5.2, 15.5)], 2.3, 0.7, TILE)
	parts.box(Vector3(2.6, 3.0, 0.9), Vector3(0, 11.5, 0), NAVY)
	parts.finish = F.METAL
	for z: float in [-0.5, 0.5]:
		plate(parts, blossom(1.1), 0.12, Vector3(0, 11.5, z), GOLD)
	for side: float in [-1.0, 1.0]:
		parts.torus(0.98, 0.16, GOLD, Vector3(side * x, 8.6, 0), STAND, 14)
	parts.finish = F.MATTE
	for side: float in [-0.5, 0.5]:
		_paper_lantern(parts, Vector3(side * half, 8.4, 0), 0.75)
	return parts.commit()


static func pagoda() -> Mesh:
	var parts := begin(0.1)
	parts.lathe([Vector2(-1.0, 13.0), Vector2(2.4, 12.0), Vector2(2.4, 0.0)], GRANITE, Vector3.ZERO, STAND, 8)
	for i: int in 5:
		var w := 13.0 - i * 1.7
		var y := 2.4 + i * 6.2
		parts.finish = F.MATTE
		parts.box(Vector3(w * 0.72, 4.4, w * 0.72), Vector3(0, y + 2.2, 0), PLASTER)
		parts.finish = F.PAINT
		for x: float in [-0.36, -0.12, 0.12, 0.36]:
			for z: float in [-0.365, 0.365]:
				parts.box(Vector3(0.45, 4.4, 0.45), Vector3(x * w, y + 2.2, z * w), RED)
				parts.box(Vector3(0.45, 4.4, 0.45), Vector3(z * w, y + 2.2, x * w), RED)
		parts.box(Vector3(w * 0.95, 0.35, w * 0.95), Vector3(0, y + 0.3, 0), RED)
		parts.finish = F.LAMP
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(w * 0.2, 2.2, 0.2), Vector3(0, y + 2.3, side * w * 0.365), PAPER)
			parts.box(Vector3(0.2, 2.2, w * 0.2), Vector3(side * w * 0.365, y + 2.3, 0), PAPER)
		parts.finish = F.MATTE
		_roof(parts, Vector3(w * 1.35, 2.4, w * 1.35), Vector3(0, y + 4.3, 0))
	parts.finish = F.METAL
	parts.cylinder(0.35, 0.1, 9.0, Vector3(0, 40.0, 0), GOLD, Vector3.ZERO, 8)
	for i: int in 5:
		parts.torus(0.95 - 0.12 * i, 0.16, GOLD, Vector3(0, 37.6 + i * 1.1, 0), STAND, 10)
	return parts.commit()


## Phare de pierre, coiffé d'un toit de temple.
static func lighthouse() -> Mesh:
	var parts := begin(0.2)
	parts.blob(Vector3(11, 4.0, 10), Vector3(0, 0, 0), GRANITE.darkened(0.12), 0.2, 12, 6)
	parts.lathe([Vector2(2.0, 5.0), Vector2(17.0, 3.0), Vector2(17.0, 0.0)], GRANITE, Vector3.ZERO, STAND, 8)
	for y: float in [6.0, 10.0, 14.0]:
		parts.lathe([Vector2(y - 0.15, lerpf(5.0, 3.0, (y - 2.0) / 15.0) + 0.14), Vector2(y + 0.15, lerpf(5.0, 3.0, (y - 2.0) / 15.0) + 0.12)], GRANITE.darkened(0.2), Vector3.ZERO, STAND, 8)
	parts.box(Vector3(8.0, 0.6, 8.0), Vector3(0, 17.3, 0), WOOD)
	parts.finish = F.LAMP
	parts.cylinder(2.2, 2.2, 3.4, Vector3(0, 19.3, 0), PAPER, Vector3.ZERO, 8)
	parts.finish = F.MATTE
	_roof(parts, Vector3(8.6, 3.0, 8.6), Vector3(0, 21.0, 0))
	parts.finish = F.METAL
	parts.lathe([Vector2(0.0, 0.4), Vector2(0.6, 0.5), Vector2(1.6, 0.0)], GOLD, Vector3(0, 24.2, 0), STAND, 8)
	return parts.commit()


## Bateau de pêche, avant vers -Z, au mouillage.
static func fishing_boat(hull: Color = Color(0.93, 0.93, 0.9)) -> Mesh:
	var parts := begin(0.1, -0.2)
	parts.loft([[-6.0, 2.3, 0.15, 0.4], [-4.4, 1.5, 1.2, 1.0], [0.0, 1.0, 2.0, 1.2], [3.6, 1.1, 1.9, 1.1], [5.2, 1.3, 1.6, 0.9]], hull, Vector3.ZERO, Vector3.ZERO, 2.6, 12)
	parts.loft([[-6.1, 2.65, 0.2, 0.14], [-4.4, 2.4, 1.3, 0.14], [0.0, 2.1, 2.1, 0.14], [3.6, 2.1, 2.0, 0.14], [5.3, 2.1, 1.7, 0.14]], RED, Vector3.ZERO, Vector3.ZERO, 4.0, 10)
	parts.box(Vector3(2.6, 2.4, 2.8), Vector3(0, 3.2, 2.0), PLASTER)
	parts.box(Vector3(3.1, 0.25, 3.4), Vector3(0, 4.5, 2.0), NAVY)
	parts.finish = F.LAMP
	parts.box(Vector3(2.0, 0.9, 0.1), Vector3(0, 3.6, 0.58), Color(0.75, 0.9, 0.95))
	for i: int in 4:
		parts.sphere(0.28, 0.5, Vector3(0, 5.6 - 0.35 * i, -3.6 + i * 1.3), PAPER, 7)
	parts.finish = F.MATTE
	parts.cylinder(0.13, 0.08, 7.0, Vector3(0, 5.4, -0.4), WOOD, Vector3.ZERO, 6)
	beam(parts, Vector3(0, 8.4, -0.4), Vector3(0, 2.9, -5.6), 0.07, ROPE)
	beam(parts, Vector3(0, 8.4, -0.4), Vector3(0, 4.6, 3.4), 0.07, ROPE)
	parts.box(Vector3(0.06, 1.3, 1.9), Vector3(0, 7.8, 0.6), RED)
	return parts.commit()


## Colline boisée aux cerisiers, village en gradins.
static func village_hill() -> Mesh:
	var parts := begin(0.25)
	parts.blob(Vector3(44, 26, 30), Vector3(0, -3, 0), Color(0.3, 0.42, 0.24), 0.14, 18, 8)
	parts.blob(Vector3(30, 20, 24), Vector3(28, -3, 6), Color(0.34, 0.46, 0.26), 0.16, 14, 7, 2.0)
	for i: int in 22:
		var angle := -PI * (0.08 + 0.84 * fposmod(i * 0.618, 1.0))
		var h := 0.2 + 0.7 * fposmod(i * 0.381, 1.0)
		var at := Vector3(cos(angle) * 43.0 * sqrt(1.0 - h * h), 25.0 * h - 2.0, sin(angle) * 29.0 * sqrt(1.0 - h * h))
		parts.shade = 0.35
		parts.blob(Vector3(4.2, 3.2, 4.0), at, PINK.lightened(0.1 * (i % 3)) if i % 3 else Color(0.24, 0.38, 0.2), 0.2, 8, 5, i)
	parts.shade = 0.0
	for i: int in 6:
		var at := Vector3(-24.0 + i * 9.0, 9.0 + 5.0 * sin(i * 1.6), -22.0 + 3.0 * cos(i * 2.0))
		parts.box(Vector3(6.4, 4.0, 5.0), at, PLASTER)
		parts.finish = F.LAMP
		parts.box(Vector3(4.2, 1.4, 0.2), at + Vector3(0, 0.3, -2.6), PAPER)
		parts.finish = F.MATTE
		_roof(parts, Vector3(9.0, 2.6, 7.6), at + Vector3(0, 2.0, 0))
	return parts.commit()


## Parterre d'azalées et de galets.
static func garden() -> Mesh:
	var parts := begin(0.3)
	for i: int in 4:
		parts.blob(Vector3(1.0, 0.7, 0.8) * (1.0 - 0.12 * i), Vector3(sin(i * 2.4) * 1.5, 0.2, cos(i * 2.4) * 0.7), GRANITE.darkened(0.06 * i), 0.18, 8, 5, i)
	parts.sway = 0.04
	for i: int in 5:
		var at := Vector3(cos(i * 2.4) * 1.4, 0.5, sin(i * 2.4) * 0.9)
		parts.blob(Vector3(0.75, 0.6, 0.7), at, Color(0.32, 0.46, 0.2), 0.2, 7, 4, i)
		for k: int in 5:
			parts.sphere(0.15, 0.2, at + Vector3(cos(k * 1.26) * 0.5, 0.42, sin(k * 1.26) * 0.5), [Color(1.0, 0.45, 0.6), Color(1.0, 0.85, 0.9)][k % 2], 5)
	return parts.commit()


## Vague dressée comme sur une estampe : 90 m de long sur X, elle se courbe vers -Z. Hauteur 27 m.
static func great_wave() -> Mesh:
	var parts := begin()
	const ROWS := 26
	var deep := Color(0.06, 0.2, 0.42)
	var profile: Array[Vector2] = [Vector2(20, -3), Vector2(15, 4), Vector2(10, 12), Vector2(5, 20), Vector2(-2, 25.5), Vector2(-9, 26), Vector2(-14, 22.6), Vector2(-14.6, 19.4), Vector2(-11, 21.6), Vector2(-6, 21.4), Vector2(-1.4, 16.5), Vector2(0.6, 9.0), Vector2(0.4, 3.0), Vector2(-2, -3)]
	parts.finish = F.FLOW
	var rings: Array[PackedVector3Array] = []
	for i: int in ROWS + 1:
		var x := lerpf(-46, 46, float(i) / ROWS)
		var tall := pow(maxf(sin(PI * (0.06 + 0.88 * i / ROWS)), 0.0), 0.6) * (1.0 + 0.07 * sin(x * 0.42))
		var ring: PackedVector3Array = []
		for point: Vector2 in profile:
			ring.append(Vector3(x, -3.0 + (point.y + 3.0) * tall, point.x * lerpf(0.75, 1.0, tall)))
		rings.append(ring)
	parts.skin(PartMesh._capped(rings), deep.lightened(0.12))
	for band: int in 5: # Filets clairs qui montent dans le creux.
		var path: Array[Vector3] = []
		for i: int in range(2, ROWS - 1):
			path.append(rings[i][11 - band].lerp(rings[i][10 - band], 0.5) + Vector3(0, 0, -0.12))
		if band < 4:
			parts.tube(path, 0.26, Color(0.45, 0.72, 0.86) if band % 2 else Color(0.85, 0.94, 0.97), 5, 1)
	parts.finish = F.MATTE
	for i: int in ROWS * 2: # Écume en griffes.
		var f := (i + 0.5) / 2.0
		var low := rings[floori(f)]
		var high := rings[mini(floori(f) + 1, ROWS)]
		var lip := low[6].lerp(high[6], fmod(f, 1.0))
		var size := 1.5 + 0.8 * absf(sin(i * 1.7))
		parts.blob(Vector3(size, size * 0.8, size * 0.8), lip + Vector3(0, 0.3 * sin(i * 2.0), 0), Color(0.97, 0.98, 1.0), 0.25, 7, 4, i)
		if i % 2 == 0:
			parts.cylinder(0.1, 0.8, 3.6, lip + Vector3(0.4 * sin(i), -2.2, -0.9), Color(0.93, 0.97, 1.0), Vector3(-0.35, 0, 0.3 * sin(i * 1.3)), 6)
	return parts.commit()


## Lanterne de fête géante, suspendue à l'origine, 9,4 m plus bas.
static func swinging_lantern() -> Mesh:
	var parts := begin()
	beam(parts, Vector3.ZERO, Vector3(0, -6.0, 0), 0.2, WOOD)
	parts.finish = F.LAMP
	parts.lathe([Vector2(-9.4, 1.0), Vector2(-9.0, 1.5), Vector2(-7.9, 1.85), Vector2(-6.8, 1.5), Vector2(-6.4, 1.0)], Color(1.0, 0.36, 0.2), Vector3.ZERO, STAND, 16)
	parts.finish = F.MATTE
	for y: float in [-9.0, -8.45, -7.9, -7.35, -6.8]:
		parts.torus(1.62 if absf(y + 7.9) > 0.8 else 1.86, 0.07, WOOD, Vector3(0, y, 0), STAND, 16)
	parts.cylinder(1.1, 1.1, 0.4, Vector3(0, -6.2, 0), NAVY, Vector3.ZERO, 14)
	parts.cylinder(1.1, 1.1, 0.4, Vector3(0, -9.6, 0), NAVY, Vector3.ZERO, 14)
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		plate(parts, blossom(1.0), 0.12, Vector3(0, -7.9, side * 1.84), GOLD, Vector3(0, 0.0 if side < 0.0 else PI, 0))
	return parts.commit()
