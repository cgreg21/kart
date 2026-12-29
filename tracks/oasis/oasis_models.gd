class_name OasisModels
extends ThemeModels
## Désert : arches de grès, porte du soleil, souk, fort, lanternes et oriflammes.

const SANDSTONE := Color(0.83, 0.46, 0.25)
const PALE := Color(0.93, 0.72, 0.44)
const TEAL := Color(0.05, 0.56, 0.56)
const ORANGE := Color(0.96, 0.47, 0.12)


## Arche naturelle au-dessus de la route. `half` : demi-largeur à enjamber.
static func rock_arch(half: float) -> Mesh:
	var parts := begin(0.15)
	var reach := half + 5.0
	for layer: int in 3:
		var rings: Array[PackedVector3Array] = []
		for i: int in 23:
			var t := i / 22.0
			var angle := PI * t
			var thick := lerpf(7.6, 3.1, pow(sin(angle), 0.8)) - layer * 0.8
			var center := Vector3(-cos(angle) * reach, pow(sin(angle), 0.8) * 13.5 - 1.6, 0)
			var out := Vector3(-cos(angle), sin(angle) * 1.1, 0).normalized()
			var ring: PackedVector3Array = []
			for j: int in 12:
				var turn := TAU * j / 12.0
				var bump := 1.0 + 0.16 * sin(turn * 2.0 + i * 0.9) + 0.1 * sin(turn * 3.0 - i * 0.6 + layer)
				ring.append(center + out * maxf(sin(turn), -0.72) * thick * 0.72 * bump + Vector3(0, 0, cos(turn) * (thick * 0.95 + layer * 1.3) * bump) + Vector3.UP * layer * 0.7)
			rings.append(ring)
		parts.skin(PartMesh._capped(rings), SANDSTONE.lightened(0.07 * layer))
	for side: float in [-1.0, 1.0]:
		parts.blob(Vector3(5.5, 4.2, 8.0), Vector3(side * (half + 9.0), 0.8, 1.0), SANDSTONE.darkened(0.06), 0.18, 10, 6, side)
	return parts.commit()


## Demi-disque d'or à rayons, sur deux piles crénelées.
static func sun_gate(half: float) -> Mesh:
	var parts := begin(0.15)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(4.6, 7.4, 5.0), Vector3(side * (half + 2.4), 3.1, 0), PALE)
		parts.box(Vector3(5.2, 0.8, 5.6), Vector3(side * (half + 2.4), 6.9, 0), PALE.lightened(0.15))
		for x: float in [-1.8, 0.0, 1.8]:
			parts.box(Vector3(1.0, 1.0, 5.2), Vector3(side * (half + 2.4) + x, 7.7, 0), PALE)
	parts.finish = F.METAL
	parts.shade = 0.0
	var ring := half + 1.6
	parts.arch(Vector3(0, 5.6, 0), ring, 2.4, 2.6, 0.0, 180.0, GOLD, ACROSS, 24)
	parts.arch(Vector3(0, 5.6, 0), ring, 2.9, 0.7, 0.0, 180.0, GOLD.lightened(0.25), ACROSS, 24)
	for i: int in 9:
		var angle := PI * (i + 0.5) / 9.0
		var out := Vector3(cos(angle), sin(angle), 0)
		parts.cylinder(1.35, 0.0, 4.4, Vector3(0, 5.6, 0) + out * (ring + 3.2), GOLD, Vector3(0, 0, angle - PI / 2.0), 4)
		for z: float in [-1.3, 1.3]:
			plate(parts, star(6, 0.35, 0.8), 0.2, Vector3(0, 5.6, z) + Vector3(cos(angle), sin(angle), 0) * ring, GOLD.lightened(0.35))
	return parts.commit()


## Étal : quatre pieux, toile tendue, tapis et jarres.
static func stall(cloth: Color, trim: Color) -> Mesh:
	var parts := begin(0.2)
	for x: float in [-3.6, 3.6]:
		for z: float in [-1.9, 1.9]:
			parts.cylinder(0.2, 0.16, 5.0 if z > 0.0 else 4.0, Vector3(x, 2.1 if z > 0.0 else 1.7, z), TIMBER, Vector3.ZERO, 6)
	parts.shade = 0.0
	parts.sway = 0.02
	parts.loft([[-3.0, 3.5, 4.3, 0.06], [-1.0, 3.75, 4.0, 0.06], [1.2, 4.05, 4.0, 0.06], [2.3, 4.7, 4.1, 0.06]], cloth, Vector3.ZERO, Vector3.ZERO, 8.0, 10, 3)
	for i: int in 11:
		plate(parts, [Vector2(-0.4, 0.1), Vector2(0.4, 0.1), Vector2(0.0, -0.65)], 0.05, Vector3((i - 5) * 0.78, 3.4, -3.0), trim if i % 2 == 0 else cloth.lightened(0.2))
	parts.sway = 0.0
	parts.shade = 0.2
	parts.box(Vector3(6.4, 1.0, 1.6), Vector3(0, 0.4, 0.2), SceneryModels.WOOD)
	for i: int in 6:
		parts.finish = F.PAINT
		parts.lathe([Vector2(0.0, 0.2), Vector2(0.35, 0.36), Vector2(0.62, 0.2), Vector2(0.75, 0.26)], [ORANGE, TEAL, GOLD][i % 3], Vector3((i - 2.5) * 1.05, 0.9, 0.1), STAND, 8)
	parts.finish = F.MATTE
	_lantern(parts, Vector3(-2.4, 2.75, -2.2), 0.26, GOLD, FLAME)
	_lantern(parts, Vector3(2.4, 2.75, -2.2), 0.26, GOLD, FLAME)
	return parts.commit()


static func flag_banner() -> Mesh:
	return banner(TIMBER, TEAL, GOLD, star(10, 0.34, 0.66))


static func jars() -> Mesh:
	var parts := begin(0.25)
	parts.finish = F.PAINT
	for i: int in 3:
		var size: float = [1.0, 0.7, 0.85][i]
		var at: Vector3 = [Vector3.ZERO, Vector3(1.2, 0, 0.3), Vector3(-1.1, 0, 0.5)][i]
		parts.lathe([Vector2(0.0, 0.34 * size), Vector2(0.7 * size, 0.7 * size), Vector2(1.3 * size, 0.42 * size), Vector2(1.45 * size, 0.5 * size), Vector2(1.45 * size, 0.0)], [TEAL, ORANGE, PALE][i], at, STAND, 12)
		parts.lathe([Vector2(0.62 * size, 0.71 * size), Vector2(0.82 * size, 0.7 * size)], IVORY, at, STAND, 12)
	return parts.commit()


## Tour carrée crénelée, portes en arc et tentures.
static func fort_tower(height: float = 14.0) -> Mesh:
	var parts := begin(0.15)
	var w := 8.0
	parts.box(Vector3(w, height, w), Vector3(0, height / 2.0 - 0.5, 0), PALE)
	parts.box(Vector3(w + 1.0, 1.0, w + 1.0), Vector3(0, height - 0.4, 0), PALE.lightened(0.12))
	for i: int in 4:
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(1.2, 1.3, 1.0), Vector3((i - 1.5) * 2.4, height + 0.7, side * (w / 2.0)), PALE)
			parts.box(Vector3(1.0, 1.3, 1.2), Vector3(side * (w / 2.0), height + 0.7, (i - 1.5) * 2.4), PALE)
	parts.shade = 0.0
	for y: float in [height * 0.3, height * 0.66]:
		for x: float in [-2.0, 2.0]:
			for face: float in [-1.0, 1.0]:
				parts.box(Vector3(1.0, 1.9, 0.2), Vector3(x, y, face * w * 0.505), Color(0.35, 0.18, 0.12))
				parts.box(Vector3(0.2, 1.9, 1.0), Vector3(face * w * 0.505, y, x), Color(0.35, 0.18, 0.12))
	parts.box(Vector3(1.5, height * 0.5, 0.16), Vector3(0, height * 0.58, -w * 0.52), TEAL)
	plate(parts, star(10, 0.3, 0.6), 0.2, Vector3(0, height * 0.66, -w * 0.53), GOLD)
	return parts.commit()


static func rampart(length: float = 20.0) -> Mesh:
	var parts := begin(0.15)
	parts.box(Vector3(length, 6.0, 2.6), Vector3(0, 2.5, 0), PALE)
	for i: int in roundi(length / 2.2):
		parts.box(Vector3(1.2, 1.1, 2.8), Vector3((i + 0.5) * 2.2 - length / 2.0, 6.0, 0), PALE.lightened(0.05))
	return parts.commit()


## Pierres rouges en équilibre.
static func boulder() -> Mesh:
	return begin(0.35).blob(Vector3(2.4, 1.9, 2.0), Vector3(0, 0.9, 0), SANDSTONE, 0.18, 10, 6) \
			.blob(Vector3(1.5, 1.1, 1.3), Vector3(2.2, 0.5, 0.6), SANDSTONE.lightened(0.08), 0.18, 8, 5, 1.4).commit()


static func dune() -> Mesh:
	return begin(0.2).blob(Vector3(26, 5.0, 14), Vector3(0, -0.6, 0), Color(0.95, 0.74, 0.42), 0.08, 18, 7) \
			.blob(Vector3(16, 3.4, 10), Vector3(18, -0.6, 6), Color(0.97, 0.78, 0.47), 0.08, 14, 6, 2.0).commit()


static func agave() -> Mesh:
	var parts := begin(0.45)
	for i: int in 12:
		var angle := i * 2.4
		var lean := 0.35 + 0.05 * i
		parts.cylinder(0.17, 0.0, 1.7, Vector3(cos(angle) * lean * 0.75, 0.62, sin(angle) * lean * 0.75), Color(0.35, 0.58, 0.32).lightened(0.04 * (i % 3)), Vector3(sin(angle) * lean * 1.25, 0, -cos(angle) * lean * 1.25), 4)
	return parts.commit()


## Temple à degrés, coiffé d'un disque solaire. Rayon au sol : 21 m.
static func temple() -> Mesh:
	var parts := begin(0.1)
	for i: int in 6:
		var w := 29.0 - i * 4.0
		var y := i * 5.4
		parts.box(Vector3(w, 5.8, w), Vector3(0, y + 2.5, 0), SANDSTONE.lerp(PALE, 0.12 * i))
		parts.box(Vector3(w + 0.8, 0.8, w + 0.8), Vector3(0, y + 5.1, 0), PALE)
		parts.finish = F.PAINT
		parts.box(Vector3(w + 0.2, 0.7, w + 0.2), Vector3(0, y + 3.4, 0), TEAL)
		parts.finish = F.MATTE
	for turn: int in 4: # Escaliers sur les quatre faces.
		var basis := Basis(Vector3.UP, turn * PI / 2.0)
		for k: int in 16:
			parts.box(Vector3(5.0, 2.4, 1.6), basis * Vector3(0, 0.9 + k * 2.03, -15.6 + k * 0.78), PALE.lightened(0.05 * (k % 2)), Vector3(0, turn * PI / 2.0, 0))
		for side: float in [-1.0, 1.0]:
			beam(parts, basis * Vector3(side * 3.0, 0.6, -16.6), basis * Vector3(side * 3.0, 33.0, -4.4), 0.9, SANDSTONE)
			parts.finish = F.LAMP
			parts.sphere(0.8, 1.6, basis * Vector3(side * 3.0, 2.8, -16.4), FLAME, 8)
			parts.finish = F.MATTE
	for x: float in [-3.0, 3.0]:
		for z: float in [-3.0, 3.0]:
			parts.cylinder(0.9, 0.8, 6.0, Vector3(x, 35.4, z), PALE, Vector3.ZERO, 8)
	parts.box(Vector3(9.4, 1.2, 9.4), Vector3(0, 38.8, 0), TEAL)
	parts.finish = F.METAL
	for turn: float in [0.0, PI / 2.0]:
		plate(parts, star(16, 3.4, 5.6), 0.7, Vector3(0, 45.2, 0), GOLD, Vector3(0, turn, 0))
	parts.finish = F.LAMP
	parts.sphere(2.4, 4.8, Vector3(0, 45.2, 0), ORANGE.lightened(0.3), 14)
	return parts.commit()


## Gueule de jaguar : la route passe entre les crocs. `half` : demi-largeur libre.
static func jaguar_gate(half: float) -> Mesh:
	var parts := begin(0.1)
	var w := half + 4.0
	for side: float in [-1.0, 1.0]: # Pattes.
		parts.loft([[-7.0, 1.2, 1.7, 1.8], [-4.0, 1.8, 2.2, 2.6], [1.0, 5.0, 2.2, 6.0], [4.0, 5.0, 2.0, 5.6]], SANDSTONE, Vector3(side * (half + 2.6), 0, 0), Vector3.ZERO, 4.0, 12)
		for i: int in 3:
			parts.cylinder(0.42, 0.05, 1.5, Vector3(side * (half + 2.6) + (i - 1) * 1.2, 0.6, -7.4), IVORY, Vector3(-PI / 2.0, 0, 0), 6)
	parts.loft([[-6.4, 12.4, w * 0.62, 1.5], [-4.6, 13.0, w * 0.86, 2.7], [0.0, 14.4, w, 4.4], [4.0, 14.6, w * 0.96, 4.4], [6.0, 14.2, w * 0.8, 3.2]], SANDSTONE.lightened(0.04), Vector3.ZERO, Vector3.ZERO, 3.4, 20)
	parts.loft([[-7.6, 14.0, w * 0.2, 0.9], [-6.0, 14.6, w * 0.26, 1.3], [-3.6, 16.4, w * 0.2, 1.2]], TEAL.darkened(0.2), Vector3.ZERO, Vector3.ZERO, 3.0, 12) # Truffe.
	for side: float in [-1.0, 1.0]:
		parts.loft([[-6.6, 12.6, w * 0.24, 1.3], [-4.6, 13.0, w * 0.32, 1.9]], PALE, Vector3(side * w * 0.3, -0.2, -0.6), Vector3.ZERO, 2.4, 12) # Babines.
		parts.cylinder(2.4, 0.3, 5.4, Vector3(side * w * 0.72, 20.0, 1.0), SANDSTONE, Vector3(0, 0, -side * 0.3), 6)
		parts.cylinder(1.4, 0.2, 3.8, Vector3(side * w * 0.71, 19.6, -0.4), ORANGE, Vector3(0, 0, -side * 0.3), 6)
		parts.finish = F.LAMP
		parts.sphere(1.25, 1.7, Vector3(side * w * 0.46, 16.6, -4.0), Color(0.2, 1.0, 0.85), 12)
		parts.finish = F.MATTE
		parts.box(Vector3(4.6, 0.9, 1.6), Vector3(side * w * 0.46, 18.0, -3.7), SANDSTONE.darkened(0.15), Vector3(0, 0, side * 0.32))
		for i: int in 4: # Crocs.
			var tall := 3.4 if i == 1 else 1.7
			parts.cylinder(0.2, 0.85 if i == 1 else 0.6, tall, Vector3(side * (0.14 + 0.17 * i) * w, 11.2 - tall / 2.0, -4.6), IVORY, Vector3.ZERO, 7)
		for i: int in 4: # Taches.
			parts.torus(1.0, 0.24, TEAL.darkened(0.1), Vector3(side * (w * 0.95 - 0.1), 13.0 + (i % 2) * 2.6, -1.8 + i * 1.7), Vector3.ZERO, 10)
	return parts.commit()


## Boule de pierre gravée, posée au sol en (0, 2.4, 0) : elle roule sur l'axe X.
static func rolling_stone() -> Mesh:
	var parts := begin(0.05)
	parts.blob(Vector3.ONE * 2.4, Vector3.ZERO, SANDSTONE.darkened(0.12), 0.03, 16, 10)
	parts.finish = F.PAINT
	for turn: float in [0.0, PI / 2.0]:
		parts.torus(2.4, 0.2, TEAL, Vector3.ZERO, Vector3(0, turn, 0), 20)
	parts.finish = F.METAL
	for z: float in [-1.0, 1.0]:
		plate(parts, star(8, 0.8, 1.4), 0.3, Vector3(0, 0, z * 2.36), GOLD, Vector3(0, 0.0 if z < 0.0 else PI, 0))
	return parts.commit()


# --- Salle du soleil (temple) et souk couvert

## Brasier sur pied entre deux griffes, devant une stèle gravée du soleil.
static func brazier() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(3.4, 5.2, 0.5), Vector3(0, 2.6, 0.9), PALE.darkened(0.12))
	parts.box(Vector3(3.8, 0.5, 0.8), Vector3(0, 5.3, 0.9), TEAL)
	parts.finish = F.METAL
	plate(parts, star(12, 0.75, 1.2), 0.2, Vector3(0, 3.8, 0.6), GOLD)
	parts.lathe([Vector2(0.0, 0.7), Vector2(0.15, 0.7), Vector2(0.3, 0.2), Vector2(1.2, 0.18), Vector2(1.35, 0.5), Vector2(1.75, 0.95), Vector2(1.85, 0.95)], BRASS, Vector3(0, 0, -0.4), STAND, 12)
	parts.finish = F.LAMP
	for i: int in 5:
		parts.cylinder(0.36, 0.0, 1.3 + 0.3 * (i % 3), Vector3(cos(i * 1.26) * 0.4, 2.4, sin(i * 1.26) * 0.4 - 0.4), FLAME if i % 2 == 0 else ORANGE, Vector3.ZERO, 6)
	return parts.commit()


## Gardien du temple : jaguar assis sur un socle peint.
static func guardian() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(2.8, 1.2, 2.6), Vector3(0, 0.6, 0.2), PALE)
	parts.box(Vector3(3.0, 0.3, 2.8), Vector3(0, 1.3, 0.2), TEAL)
	parts.loft([[-0.9, 2.4, 0.75, 1.0], [0.0, 2.7, 0.95, 1.3], [0.9, 2.2, 0.9, 0.8]], SANDSTONE, Vector3.ZERO, Vector3.ZERO, 2.6, 12)
	parts.blob(Vector3(0.95, 0.85, 0.9), Vector3(0, 4.3, -0.5), SANDSTONE.lightened(0.06), 0.04, 12, 8)
	parts.blob(Vector3(0.5, 0.36, 0.42), Vector3(0, 4.0, -1.25), PALE, 0.0, 10, 6)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.3, 0.26, 1.7, Vector3(side * 0.55, 2.2, -0.9), SANDSTONE, Vector3.ZERO, 8)
		parts.cylinder(0.36, 0.05, 0.8, Vector3(side * 0.65, 5.2, -0.3), SANDSTONE, Vector3(0, 0, -side * 0.25), 6)
		parts.finish = F.LAMP
		parts.sphere(0.17, 0.3, Vector3(side * 0.4, 4.5, -1.25), Color(0.2, 1.0, 0.85), 8)
		parts.finish = F.MATTE
	parts.finish = F.METAL
	parts.torus(0.85, 0.16, GOLD, Vector3(0, 3.5, -0.4), STAND + Vector3(0.2, 0, 0), 14)
	return parts.commit()


## Soleil d'or suspendu au plafond, cœur allumé.
static func sun_lamp(top: float) -> Mesh:
	var parts := begin()
	for x: float in [-1.6, 1.6]:
		parts.cylinder(0.06, 0.06, 2.4, Vector3(x, top - 1.1, 0), BRASS, Vector3.ZERO, 5)
	parts.finish = F.METAL
	for turn: float in [0.0, PI / 2.0]:
		plate(parts, star(16, 1.5, 2.5), 0.3, Vector3(0, top - 2.9, 0), GOLD, Vector3(0, turn, 0))
	parts.finish = F.LAMP
	parts.sphere(1.05, 2.1, Vector3(0, top - 2.9, 0), ORANGE.lightened(0.35), 12)
	return parts.commit()


## Tapis pendus et roulés.
static func carpet_stall() -> Mesh:
	var parts := begin(0.12)
	var dyes: Array[Color] = [Color(0.75, 0.13, 0.12), TEAL, ORANGE, Color(0.35, 0.16, 0.42)]
	parts.box(Vector3(7.0, 0.16, 0.16), Vector3(0, 4.4, 0.9), TIMBER)
	for x: float in [-3.5, 0.0, 3.5]:
		parts.box(Vector3(0.18, 4.6, 0.18), Vector3(x, 2.3, 0.95), TIMBER)
	for i: int in 3:
		var x := (i - 1) * 2.2
		parts.box(Vector3(1.9, 3.4, 0.1), Vector3(x, 2.65, 0.78), dyes[i])
		parts.box(Vector3(1.4, 2.8, 0.12), Vector3(x, 2.65, 0.76), GOLD.lerp(dyes[i], 0.35))
		parts.box(Vector3(1.0, 2.3, 0.14), Vector3(x, 2.65, 0.74), dyes[(i + 1) % 4])
		plate(parts, star(8, 0.25, 0.48), 0.16, Vector3(x, 2.65, 0.72), IVORY)
	for i: int in 7:
		parts.cylinder(0.27, 0.27, 2.6, Vector3(-2.4 + (i % 4) * 1.2 + (0.6 if i > 3 else 0.0), 0.3 + (0.5 if i > 3 else 0.0), -0.6), dyes[i % 4], Vector3(PI / 2.0, 0, 0), 9)
	return parts.commit()


## Sacs d'épices en cônes sous une toile.
static func spice_stall() -> Mesh:
	var parts := begin(0.12)
	var spices: Array[Color] = [Color(0.95, 0.6, 0.08), Color(0.78, 0.16, 0.08), Color(0.55, 0.62, 0.2), Color(0.42, 0.22, 0.12), Color(0.98, 0.85, 0.4)]
	for row: int in 2:
		for i: int in 5:
			var at := Vector3((i - 2) * 1.35, row * 0.65, -0.7 + row * 1.1)
			if row > 0:
				parts.box(Vector3(1.3, 0.65, 1.1), at - Vector3(0, 0.33, 0), TIMBER)
			parts.lathe([Vector2(0.0, 0.45), Vector2(0.5, 0.58), Vector2(0.75, 0.52), Vector2(0.85, 0.6)], ROPE, at, STAND, 10)
			parts.cylinder(0.52, 0.0, 0.75, at + Vector3(0, 1.15, 0), spices[(i + row * 2) % 5], Vector3.ZERO, 10)
	for x: float in [-3.4, 3.4]:
		parts.box(Vector3(0.18, 4.3, 0.18), Vector3(x, 2.15, 1.1), TIMBER)
		parts.box(Vector3(0.18, 3.5, 0.18), Vector3(x, 1.75, -1.2), TIMBER)
	awning(parts, 7.2, 2.6, Vector3(0, 4.3, 1.1), ORANGE, IVORY, 0.9)
	return parts.commit()


## Marchand de lanternes : cuivre et verres de couleur.
static func lantern_stall() -> Mesh:
	var parts := begin(0.1)
	var glass: Array[Color] = [Color(1.0, 0.55, 0.2), Color(0.3, 0.9, 0.85), Color(0.95, 0.3, 0.45), FLAME]
	parts.box(Vector3(6.6, 1.0, 1.2), Vector3(0, 0.5, 0.2), Color(0.55, 0.2, 0.16))
	parts.box(Vector3(6.8, 0.14, 1.4), Vector3(0, 1.05, 0.2), TIMBER)
	parts.box(Vector3(7.0, 0.16, 0.16), Vector3(0, 4.3, 0.2), TIMBER)
	for x: float in [-3.4, 3.4]:
		parts.box(Vector3(0.18, 4.3, 0.18), Vector3(x, 2.15, 0.2), TIMBER)
	for i: int in 7:
		_lantern(parts, Vector3((i - 3) * 0.95, 3.0 + 0.45 * (i % 2), 0.2), 0.62, BRASS, glass[i % 4])
		if i % 2 == 0:
			_lantern(parts, Vector3((i - 3) * 0.95, 1.55, 0.2), 0.7, COPPER, glass[(i + 1) % 4])
	return parts.commit()


## Toiles tendues d'un mur à l'autre et lanternes, au milieu d'une travée. `half` : demi-largeur de la salle ; `top` : accroche.
static func souk_cloth(half: float, top: float) -> Mesh:
	var parts := begin(0.05)
	for i: int in 3:
		var path: PackedVector2Array = []
		for k: int in 13:
			var t := k / 6.0 - 1.0
			path.append(Vector2(t * half, top - 1.7 * (1.0 - t * t) - 0.3 * i))
		rib(parts, path, 1.5, 0.08, [ORANGE, IVORY, TEAL][i], (i - 1) * 2.0)
	for x: float in [-0.45, 0.0, 0.45]:
		parts.cylinder(0.03, 0.03, 0.9, Vector3(x * half, top - 2.0, 0), BRASS, Vector3.ZERO, 4)
		_lantern(parts, Vector3(x * half, top - 2.9 if x else top - 3.0, 0), 0.75, BRASS, FLAME)
	return parts.commit()


## Fronton du temple : disque solaire d'or, obélisques et tentures. Origine : axe de la route.
static func temple_front(half: float, door: float) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.METAL
	plate(parts, star(20, 2.1, 3.4), 0.5, Vector3(0, door + 3.2, -0.7), GOLD)
	parts.finish = F.LAMP
	parts.sphere(1.3, 1.6, Vector3(0, door + 3.2, -0.9), ORANGE.lightened(0.3), 12)
	parts.finish = F.MATTE
	for side: float in [-1.0, 1.0]:
		var x := side * (half + 2.0)
		parts.box(Vector3(1.5, 6.6, 0.16), Vector3(x, 4.4, -0.75), TEAL)
		parts.finish = F.METAL
		plate(parts, star(12, 0.38, 0.62), 0.12, Vector3(x, 5.6, -0.88), GOLD)
		parts.box(Vector3(1.8, 0.2, 0.3), Vector3(x, 7.75, -0.75), GOLD)
		parts.finish = F.MATTE
	return parts.commit()
