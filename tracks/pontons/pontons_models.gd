class_name PontonsModels
extends ThemeModels
## Pontons tropicaux : roue à aubes, cabanes rouges sur pilotis, îlots, arche de roche, chapelets de bouées.

const TEAL := Color(0.1, 0.58, 0.55)
const RED := Color(0.82, 0.13, 0.13)
const WHITE := Color(0.97, 0.96, 0.9)
const ROCK := Color(0.66, 0.6, 0.52)
const SAND := Color(0.95, 0.85, 0.6)
const LEAF := Color(0.3, 0.62, 0.2)


## Pieux sous le ponton, hauts d'un mètre : Scenery.piles() les étire.
static func pile(half: float) -> Mesh:
	var parts := begin(0.2)
	for x: float in [-half, 0.0, half]:
		parts.cylinder(0.42, 0.42, 1.0, Vector3(x, 0.5, 0), TIMBER, Vector3.ZERO, 7)
	parts.box(Vector3(half * 2.0 + 1.6, 0.12, 0.5), Vector3(0, 0.93, 0), TIMBER.lightened(0.08))
	return parts.commit()


## Roue à aubes, centrée sur son axe X. Rayon 7,5.
static func wheel() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	for x: float in [-1.9, 1.9]:
		parts.lathe([Vector2(-0.22, 6.2), Vector2(-0.22, 7.1), Vector2(0.22, 7.1), Vector2(0.22, 6.2), Vector2(-0.22, 6.2)], TEAL, Vector3(x, 0, 0), Vector3.ZERO, 24)
		parts.lathe([Vector2(-0.35, 0.0), Vector2(-0.35, 1.3), Vector2(0.35, 1.3), Vector2(0.35, 0.0)], TIMBER, Vector3(x, 0, 0), Vector3.ZERO, 12)
	parts.finish = F.MATTE
	for i: int in 12:
		var angle := TAU * i / 12.0
		var out := Vector3(0, sin(angle), cos(angle))
		parts.box(Vector3(4.4, 0.3, 2.6), out * 6.5, TIMBER.lightened(0.12), Vector3(-angle, 0, 0))
		if i % 2 == 0:
			for x: float in [-1.9, 1.9]:
				beam(parts, Vector3(x, 0, 0), Vector3(x, 0, 0) + out * 6.6, 0.42, TIMBER.lightened(0.05))
	parts.finish = F.METAL
	parts.cylinder(0.5, 0.5, 6.4, Vector3.ZERO, IRON, Vector3(0, 0, PI / 2.0), 10)
	return parts.commit()


## Bâti de la roue, gouttière et rideau d'eau. Même origine que la roue, au niveau de la mer.
static func wheel_frame() -> Mesh:
	var parts := begin(0.15)
	for x: float in [-3.1, 3.1]:
		beam(parts, Vector3(x, -9.0, -3.2), Vector3(x, 0.4, 0), 0.8, TIMBER)
		beam(parts, Vector3(x, -9.0, 3.2), Vector3(x, 0.4, 0), 0.8, TIMBER)
		beam(parts, Vector3(x, -5.0, -1.8), Vector3(x, -5.0, 1.8), 0.5, TIMBER)
	parts.box(Vector3(4.6, 0.35, 11.0), Vector3(0, 8.6, 8.4), TIMBER.lightened(0.1))
	for x: float in [-2.2, 2.2]:
		parts.box(Vector3(0.3, 1.1, 11.0), Vector3(x, 9.0, 8.4), TEAL)
		for z: float in [6.0, 13.0]:
			parts.box(Vector3(0.6, 17.0, 0.6), Vector3(x, 0.2, z), TIMBER)
	parts.finish = F.FLOW
	parts.shade = 0.0
	parts.box(Vector3(3.9, 0.3, 11.4), Vector3(0, 8.95, 8.0), Color(0.55, 0.88, 0.95))
	parts.box(Vector3(3.9, 14.0, 0.5), Vector3(0, 1.7, 7.4), Color(0.6, 0.9, 0.97))
	parts.finish = F.MATTE
	for i: int in 9:
		parts.sphere(1.1 + 0.4 * (i % 3), 1.5, Vector3(sin(i * 2.4) * 2.6, -6.6, 6.4 + cos(i * 2.4) * 2.4), Color(0.95, 1.0, 1.0), 7)
	return parts.commit()


static func _boards(parts: PartMesh, size: Vector3, at: Vector3, color: Color) -> void:
	parts.box(size, at, color)
	for i: int in roundi(size.y / 0.55):
		parts.box(Vector3(size.x + 0.06, 0.07, size.z + 0.06), at + Vector3.UP * ((i + 0.5) * 0.55 - size.y / 2.0), color.darkened(0.22))


## Cabane rouge sur pilotis, toit turquoise, hublots et bouées de sauvetage.
static func stilt_house(wall: Color = RED, wide: float = 8.0) -> Mesh:
	var parts := begin(0.15)
	for x: float in [-wide / 2.0, 0.0, wide / 2.0]:
		for z: float in [-4.6, 0.0, 3.4]:
			parts.cylinder(0.32, 0.32, 5.0, Vector3(x, -1.3, z), TIMBER, Vector3.ZERO, 6)
	parts.box(Vector3(wide + 2.0, 0.4, 10.0), Vector3(0, 1.0, -0.6), TIMBER.lightened(0.15))
	_boards(parts, Vector3(wide, 4.0, 6.2), Vector3(0, 3.2, 0.6), wall)
	for x: float in [-wide / 2.0, wide / 2.0]:
		parts.box(Vector3(0.4, 4.2, 0.4), Vector3(x, 3.2, -2.55), WHITE)
	gable(parts, Vector3(wide + 1.6, 2.6, 8.4), Vector3(0, 5.2, 0.4), TEAL)
	var roof := PrismMesh.new()
	roof.size = Vector3(6.2, 2.3, wide - 0.1)
	parts.add(roof, Vector3(0, 6.3, 0.6), wall, ACROSS)
	parts.shade = 0.0
	parts.box(Vector3(1.6, 2.8, 0.2), Vector3(-wide * 0.2, 2.6, -2.6), TEAL.darkened(0.15))
	parts.finish = F.PAINT
	parts.torus(0.75, 0.2, WHITE, Vector3(wide * 0.24, 3.5, -2.6), ACROSS, 14)
	parts.finish = F.LAMP
	parts.sphere(0.62, 0.4, Vector3(wide * 0.24, 3.5, -2.5), Color(0.72, 0.9, 0.95), 10)
	parts.finish = F.MATTE
	for i: int in 5: # Bouée de sauvetage au garde-corps.
		parts.cylinder(0.09, 0.09, 1.2, Vector3((i - 2.0) * wide * 0.27, 1.7, -5.3), TIMBER, Vector3.ZERO, 5)
	parts.box(Vector3(wide + 1.6, 0.14, 0.16), Vector3(0, 2.3, -5.3), TIMBER)
	parts.finish = F.PAINT
	parts.torus(0.5, 0.16, RED if wall != RED else WHITE, Vector3(wide * 0.27, 1.8, -5.45), ACROSS, 12)
	parts.finish = F.MATTE
	parts.sway = 0.04
	for i: int in 4: # Hibiscus.
		parts.blob(Vector3(0.9, 0.7, 0.7), Vector3(-wide * 0.5 + i * 0.5, 1.6 + 0.3 * (i % 2), -4.6), LEAF, 0.2, 7, 4, i)
		parts.sphere(0.3, 0.3, Vector3(-wide * 0.5 + i * 0.55, 2.0 + 0.25 * (i % 2), -5.2), Color(1.0, 0.22, 0.2), 6)
	return parts.commit()


## Îlot rocheux coiffé de sable et de verdure. `size` : rayon.
static func islet(variant: float = 0.0) -> PartMesh:
	var parts := begin(0.3)
	parts.blob(Vector3(15, 4.6, 13), Vector3(0, -1.4, 0), ROCK, 0.18, 14, 7, variant)
	parts.blob(Vector3(9, 7.0, 7.5), Vector3(-3.5, -0.4, 2.0), ROCK.lightened(0.06), 0.2, 11, 7, variant + 2.0)
	parts.blob(Vector3(11.5, 1.5, 10), Vector3(1.5, 2.9, -0.5), LEAF, 0.18, 12, 5, variant)
	parts.blob(Vector3(6.4, 1.3, 5.2), Vector3(-3.4, 6.2, 2.0), LEAF.lightened(0.08), 0.2, 9, 5, variant + 1.0)
	return parts


static func _palm(parts: PartMesh, at: Vector3, tall: float, lean: Vector2) -> void:
	var top := at + Vector3(lean.x, tall, lean.y)
	parts.shade = 0.2
	parts.tube([at + Vector3.DOWN, at + Vector3(lean.x * 0.25, tall * 0.5, lean.y * 0.25), top] as Array[Vector3], 0.3, Color(0.6, 0.45, 0.28), 6, 3)
	parts.shade = 0.0
	parts.sway = 0.18
	for i: int in 9:
		var angle := TAU * i / 9.0
		var out := Vector3(cos(angle), 0, sin(angle))
		parts.tube([top, top + out * 1.7 + Vector3.UP * 0.7, top + out * 3.5 - Vector3.UP * 0.7] as Array[Vector3], 0.4, LEAF.lightened(0.08 * (i % 3)), 3, 2)
	parts.sway = 0.0


static func palm_islet(variant: float = 0.0) -> Mesh:
	var parts := islet(variant)
	for i: int in 5:
		_palm(parts, Vector3(cos(i * 2.4) * 5.0, 4.0, sin(i * 2.4) * 4.6), 6.0 + 1.2 * (i % 3), Vector2(cos(i * 1.3), sin(i * 1.9)) * 1.8)
	return parts.commit()


## Phare rouge et blanc, toit vert, sur son rocher.
static func lighthouse() -> Mesh:
	var parts := islet(3.0)
	parts.shade = 0.08
	parts.finish = F.PAINT
	for i: int in 5:
		var low := 3.5 - i * 0.3
		parts.lathe([Vector2(0, low), Vector2(4.6, low - 0.3)], WHITE if i % 2 == 0 else RED, Vector3(0, 3.4 + i * 4.6, 0), STAND, 18)
	parts.lathe([Vector2(26.2, 1.6), Vector2(26.6, 3.0), Vector2(27.1, 3.0), Vector2(27.1, 0.0)], TEAL, Vector3.ZERO, STAND, 18)
	parts.torus(2.8, 0.09, WHITE, Vector3(0, 28.3, 0), STAND, 18)
	parts.finish = F.LAMP
	parts.cylinder(1.5, 1.5, 2.8, Vector3(0, 28.5, 0), Color(1.0, 0.9, 0.5), Vector3.ZERO, 12)
	parts.finish = F.PAINT
	parts.lathe([Vector2(29.8, 2.1), Vector2(30.3, 2.1), Vector2(31.7, 1.1), Vector2(32.2, 0.25), Vector2(33.6, 0.05)], TEAL, Vector3.ZERO, STAND, 16)
	parts.finish = F.MATTE
	for i: int in 4:
		_palm(parts, Vector3(cos(i * 1.7 + 0.5) * 8.0, 3.0, sin(i * 1.7 + 0.5) * 7.0), 5.5, Vector2(cos(i * 1.7 + 0.5), sin(i * 1.7 + 0.5)) * 1.5)
	return parts.commit()


## Arche de roche au-dessus de la route.
static func sea_arch(half: float) -> Mesh:
	var parts := begin(0.2)
	var reach := half + 6.5
	var rings: Array[PackedVector3Array] = []
	for i: int in 23:
		var angle := PI * i / 22.0
		var thick := lerpf(9.5, 3.6, pow(sin(angle), 0.8))
		var center := Vector3(-cos(angle) * reach, pow(sin(angle), 0.75) * 15.5 - 3.0, 0)
		var out := Vector3(-cos(angle), sin(angle) * 1.1, 0).normalized()
		var ring: PackedVector3Array = []
		for j: int in 12:
			var turn := TAU * j / 12.0
			var bump := 1.0 + 0.17 * sin(turn * 2.0 + i * 0.9) + 0.1 * sin(turn * 3.0 - i * 0.6)
			ring.append(center + out * maxf(sin(turn), -0.62) * thick * 0.7 * bump + Vector3(0, 0, cos(turn) * thick * bump))
		rings.append(ring)
	parts.skin(PartMesh._capped(rings), ROCK)
	for i: int in 7:
		var angle := PI * (0.16 + 0.68 * i / 6.0)
		parts.blob(Vector3(4.0, 1.5, 3.4), Vector3(-cos(angle) * (reach + 1.0), pow(sin(angle), 0.75) * 15.5 + 0.2, sin(i * 2.0) * 1.5), LEAF.lightened(0.06 * (i % 3)), 0.22, 9, 5, i)
	for i: int in 3:
		_palm(parts, Vector3((i - 1) * 5.0, 12.8, 0), 4.6, Vector2((i - 1) * 1.3, 0.6))
	return parts.commit()


## Trois bouées sur leur filin, le long de X.
static func buoys() -> Mesh:
	var parts := begin()
	parts.sway = -0.12
	parts.finish = F.PAINT
	for i: int in 5:
		var x := (i - 2) * 2.6
		parts.sphere(0.72, 1.44, Vector3(x, -1.15, 0), RED if i % 2 == 0 else WHITE, 10)
		parts.lathe([Vector2(-0.12, 0.735), Vector2(0.12, 0.735)], WHITE if i % 2 == 0 else RED, Vector3(x, -1.15, 0), STAND, 12)
		parts.cylinder(0.14, 0.1, 0.4, Vector3(x, -0.35, 0), IRON, Vector3.ZERO, 6)
	parts.finish = F.MATTE
	parts.tube([Vector3(-6.4, -1.2, 0), Vector3(0, -1.25, 0), Vector3(6.4, -1.2, 0)] as Array[Vector3], 0.09, ROPE, 5, 4)
	return parts.commit()


## Massif d'hibiscus en bac, sur un petit palier accroché au ponton.
static func planter() -> Mesh:
	var parts := begin(0.2)
	parts.box(Vector3(3.6, 1.3, 2.0), Vector3(0, 0.2, 0), TIMBER.lightened(0.08))
	for x: float in [-1.5, 1.5]:
		parts.cylinder(0.25, 0.25, 4.0, Vector3(x, -2.2, 0), TIMBER, Vector3.ZERO, 6)
	parts.sway = 0.06
	for i: int in 9:
		var at := Vector3(sin(i * 2.4) * 1.4, 1.4 + 0.5 * cos(i * 1.7), cos(i * 2.4) * 0.8)
		parts.blob(Vector3(0.95, 0.75, 0.8), at, LEAF.lightened(0.07 * (i % 3)), 0.22, 7, 4, i)
		for k: int in 5:
			var angle := TAU * k / 5.0
			parts.sphere(0.2, 0.18, at + Vector3(cos(angle) * 0.22, 0.65 + sin(angle) * 0.2, -0.6), Color(1.0, 0.2, 0.17), 5)
		parts.sphere(0.1, 0.3, at + Vector3(0, 0.65, -0.72), GOLD, 5)
	return parts.commit()


## Grande roue foraine, axe X, centrée sur son moyeu. Rayon 24 m.
static func big_wheel() -> Mesh:
	var parts := begin()
	const RADIUS := 22.0
	const CABINS := 14
	for x: float in [-2.2, 2.2]:
		parts.finish = F.PAINT
		parts.torus(RADIUS, 0.45, WHITE, Vector3(x, 0, 0), Vector3.ZERO, 42)
		parts.torus(RADIUS * 0.62, 0.28, TEAL, Vector3(x, 0, 0), Vector3.ZERO, 32)
		for i: int in CABINS:
			var out := Vector3(0, cos(TAU * i / CABINS), sin(TAU * i / CABINS))
			beam(parts, Vector3(x, 0, 0), Vector3(x, 0, 0) + out * RADIUS, 0.34, RED if i % 2 else WHITE)
		parts.finish = F.LAMP
		for i: int in CABINS * 3:
			var out := Vector3(0, cos(TAU * i / (CABINS * 3.0)), sin(TAU * i / (CABINS * 3.0)))
			parts.sphere(0.36, 0.72, Vector3(x * 1.24, 0, 0) + out * RADIUS, FLAME if i % 2 else Color(1.0, 0.45, 0.35), 6)
	parts.finish = F.PAINT
	for i: int in CABINS:
		var out := Vector3(0, cos(TAU * i / CABINS), sin(TAU * i / CABINS))
		var tint: Color = [RED, TEAL, GOLD][i % 3]
		parts.cylinder(0.3, 0.3, 4.6, out * RADIUS, WHITE, Vector3(0, 0, PI / 2.0), 7)
		parts.blob(Vector3(1.9, 1.5, 1.5), out * (RADIUS + 1.4), tint, 0.0, 12, 8)
		parts.blob(Vector3(1.3, 0.9, 1.62), out * (RADIUS + 1.4), Color(0.75, 0.93, 0.97), 0.0, 12, 6)
	parts.finish = F.METAL
	parts.cylinder(1.7, 1.7, 7.0, Vector3.ZERO, GOLD, Vector3(0, 0, PI / 2.0), 16)
	return parts.commit()


## Pieds de la grande roue : moyeu à 27 m.
static func big_wheel_frame() -> Mesh:
	var parts := begin(0.08)
	parts.finish = F.PAINT
	for x: float in [-4.6, 4.6]:
		for z: float in [-13.0, 13.0]:
			beam(parts, Vector3(x * 1.35, -5, z), Vector3(x, 27, 0), 1.3, WHITE)
		beam(parts, Vector3(x * 1.2, 9, -7.4), Vector3(x * 1.2, 9, 7.4), 0.7, RED)
		parts.finish = F.METAL
		parts.lathe([Vector2(-0.7, 0.0), Vector2(-0.7, 2.2), Vector2(0.7, 2.2), Vector2(0.7, 0.0)], GOLD, Vector3(x, 27, 0), Vector3.ZERO, 16)
		parts.finish = F.PAINT
	parts.finish = F.MATTE
	parts.box(Vector3(18, 1.0, 34), Vector3(0, -0.4, 0), TIMBER.lightened(0.1))
	for x: float in [-7.5, 0.0, 7.5]:
		for z: float in [-15.0, -5.0, 5.0, 15.0]:
			parts.cylinder(0.7, 0.7, 6.0, Vector3(x, -3.6, z), TIMBER.darkened(0.15), Vector3.ZERO, 7)
	return parts.commit()


## Ballon de plage géant, rayé, centré.
static func beach_ball() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	const SIDES := 18
	for slice: int in 6:
		var rings: Array[PackedVector3Array] = []
		for i: int in 11:
			var tilt := PI * (i / 10.0 - 0.5)
			var ring: PackedVector3Array = []
			for j: int in 4: # Fuseau fermé par l'intérieur.
				var angle := TAU * (slice + minf(j, 2) / 2.0) / 6.0 if j < 3 else TAU * (slice + 0.5) / 6.0
				var reach := 2.3 if j < 3 else 0.2
				ring.append(Vector3(cos(angle) * cos(tilt), sin(angle) * cos(tilt), sin(tilt)) * reach)
			rings.append(ring)
		parts.skin(rings, [RED, WHITE, TEAL, WHITE, GOLD, WHITE][slice])
	for z: float in [-2.2, 2.2]:
		parts.sphere(0.6, 0.5, Vector3(0, 0, z), WHITE, 10)
	return parts.commit()


# --- Moulin du lagon, hangar à bateaux, grotte à marée basse

## Engrenage de bois cerclé, centré, denté sur l'axe Z.
static func mill_gear(radius: float) -> Mesh:
	var parts := begin(0.1)
	parts.torus(radius * 0.84, radius * 0.13, TIMBER.lightened(0.14), Vector3.ZERO, ACROSS, 24)
	parts.cylinder(radius * 0.2, radius * 0.2, 0.7, Vector3.ZERO, IRON, Vector3(PI / 2.0, 0, 0), 12)
	for i: int in 4:
		parts.box(Vector3(radius * 1.65, radius * 0.13, 0.22), Vector3.ZERO, TIMBER.lightened(0.05), Vector3(0, 0, PI * i / 4.0))
	for i: int in 16:
		var angle := TAU * i / 16.0
		parts.box(Vector3(radius * 0.18, radius * 0.13, 0.36), Vector3(cos(angle), sin(angle), 0) * radius * 1.02, TIMBER.lightened(0.24), Vector3(0, 0, angle))
	return parts.commit()


## Bâti d'engrenages contre le mur du moulin.
static func mill_wall() -> Mesh:
	var parts := begin(0.12)
	for x: float in [-3.4, 3.4]:
		parts.box(Vector3(0.5, 6.4, 0.5), Vector3(x, 3.2, 1.7), TIMBER)
	for y: float in [1.4, 6.2]:
		parts.box(Vector3(7.4, 0.45, 0.45), Vector3(0, y, 1.7), TIMBER.lightened(0.06))
	for i: int in 5:
		parts.blob(Vector3(0.62, 0.78, 0.5), Vector3((i - 2) * 1.35, 0.7, 0.4 + 0.3 * (i % 2)), IVORY.darkened(0.08 * (i % 3)), 0.08, 9, 6, i)
		parts.cylinder(0.16, 0.24, 0.22, Vector3((i - 2) * 1.35, 1.5, 0.4 + 0.3 * (i % 2)), ROPE, Vector3.ZERO, 7)
	return parts.commit()


## Meule, trémie et sacs de farine.
static func millstone() -> Mesh:
	var parts := begin(0.12)
	parts.cylinder(1.9, 1.9, 0.9, Vector3(0, 0.5, 0.2), TIMBER, Vector3.ZERO, 16)
	for i: int in 2:
		parts.cylinder(1.6, 1.6, 0.42, Vector3(0, 1.2 + i * 0.46, 0.2), ROCK.lightened(0.12 * i), Vector3.ZERO, 18)
	parts.cylinder(0.3, 1.15, 1.3, Vector3(0, 2.7, 0.2), TIMBER.lightened(0.15), Vector3.ZERO, 4)
	parts.cylinder(0.16, 0.16, 5.0, Vector3(0, 4.6, 0.2), IRON, Vector3.ZERO, 8)
	for side: float in [-1.0, 1.0]:
		parts.join(barrels(TIMBER.lightened(0.1), IRON), Transform3D(Basis(Vector3.UP, side).scaled(Vector3.ONE * 0.7), Vector3(side * 3.2, 0, 0.6)))
	return parts.commit()


## Arbre de transmission et lanterne au milieu d'une travée.
static func mill_shaft(room: Interiors.Room) -> Mesh:
	var parts := begin(0.05)
	parts.finish = F.METAL
	parts.cylinder(0.22, 0.22, room.half * 1.96, Vector3(0, room.wall_height + 0.6, 0), IRON, STAND, 9)
	parts.finish = F.MATTE
	for x: float in [-0.6, 0.6]:
		parts.cylinder(0.75, 0.75, 0.5, Vector3(x * room.span, room.wall_height + 0.6, 0), TIMBER.lightened(0.15), STAND, 14)
	for x: float in [-0.45, 0.45]:
		parts.cylinder(0.04, 0.04, 1.0, Vector3(x * room.span, room.wall_height - 0.2, 0), ROPE, Vector3.ZERO, 4)
		_lantern(parts, Vector3(x * room.span, room.wall_height - 1.1, 0), 0.9, IRON, FLAME)
	return parts.commit()


## Barque de couleur. `at` : quille au centre.
static func _boat(parts: PartMesh, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> void:
	parts.finish = F.PAINT
	parts.loft([[-3.0, 0.75, 0.12, 0.35], [-2.0, 0.5, 0.75, 0.5], [0.0, 0.4, 1.0, 0.55], [2.0, 0.45, 0.85, 0.5], [2.8, 0.55, 0.6, 0.42]], color, at, turn, 2.6, 12)
	parts.finish = F.MATTE
	var basis := Basis.from_euler(turn)
	for z: float in [-1.2, 0.2, 1.5]:
		parts.box(Vector3(1.75, 0.1, 0.5), at + basis * Vector3(0, 0.95, z), TIMBER.lightened(0.2), turn)
	for side: float in [-1.0, 1.0]:
		beam(parts, at + basis * Vector3(side * 0.85, 0.9, 2.5), at + basis * Vector3(side * 0.95, 0.92, -1.6), 0.13, WHITE)


## Barque en cale sèche sur ses tins.
static func dry_boat(color: Color) -> Mesh:
	var parts := begin(0.1)
	for x: float in [-1.7, 1.7]:
		parts.box(Vector3(0.4, 1.0, 2.6), Vector3(x, 0.5, 0.3), TIMBER)
	_boat(parts, Vector3(0, 0.95, 0.3), color, ACROSS)
	parts.torus(0.6, 0.2, RED, Vector3(3.6, 0.65, -0.6), ACROSS + Vector3(0.25, 0, 0), 14)
	return parts.commit()


## Râtelier de planches de surf, filets et flotteurs.
static func surf_rack() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(7.4, 0.25, 0.3), Vector3(0, 2.7, 1.5), TIMBER)
	var colors: Array[Color] = [Color(1.0, 0.75, 0.15), TEAL, RED, WHITE, Color(0.2, 0.45, 0.85)]
	for i: int in 5:
		var x := (i - 2) * 1.45
		parts.finish = F.PAINT
		parts.blob(Vector3(0.55, 2.1, 0.12), Vector3(x, 2.2, 1.15), colors[i], 0.0, 12, 8)
		parts.box(Vector3(0.12, 3.3, 0.06), Vector3(x, 2.2, 1.02), WHITE if i != 3 else RED)
	parts.finish = F.MATTE
	for i: int in 4:
		parts.sphere(0.36, 0.72, Vector3(-2.4 + i * 1.6, 0.4, -0.3), [RED, WHITE][i % 2], 9)
	parts.join(crate(TIMBER.lightened(0.2), TIMBER, 1.1), Transform3D(Basis(Vector3.UP, 0.3), Vector3(3.0, 0, -0.6)))
	return parts.commit()


## Barque pendue aux poutres, filet et lanternes.
static func hung_boat(room: Interiors.Room, color: Color) -> Mesh:
	var parts := begin(0.05)
	var y := room.wall_height + 0.9
	_boat(parts, Vector3(0, y, 0), color)
	for z: float in [-1.6, 1.6]:
		for side: float in [-1.0, 1.0]:
			beam(parts, Vector3(side * 0.9, y + 0.7, z), Vector3(side * 0.4, room.top() - 0.4, z), 0.09, ROPE)
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			parts.sphere(0.24, 0.48, Vector3(side * (room.span * 0.45 + i * 0.9), room.wall_height - 0.5 - 0.5 * sin(i * 0.8), 0), [RED, WHITE][i % 2], 8)
		parts.cylinder(0.04, 0.04, 0.9, Vector3(side * room.span * 0.35, room.wall_height - 0.3, 0), ROPE, Vector3.ZERO, 4)
		_lantern(parts, Vector3(side * room.span * 0.35, room.wall_height - 1.1, 0), 0.85, IRON, FLAME)
	return parts.commit()


## Fronton : étoile de mer, bouée géante et ancres. Origine : axe de la route.
static func boat_front(room: Interiors.Room, mill: bool) -> Mesh:
	var parts := begin(0.1)
	var y := (room.door + room.top()) / 2.0 + 0.2
	if mill:
		parts.join(mill_gear(1.7), Transform3D(Basis.IDENTITY, Vector3(0, y, -0.7)))
	else:
		parts.finish = F.PAINT
		parts.torus(1.3, 0.42, RED, Vector3(0, y, -0.7), ACROSS, 18)
		for i: int in 4:
			parts.torus(1.3, 0.46, WHITE, Vector3(0, y, -0.7), ACROSS, 18) if i < 0 else parts.box(Vector3(0.5, 0.95, 0.95), Vector3(cos(i * PI / 2.0), sin(i * PI / 2.0), 0) * 1.3 + Vector3(0, y, -0.7), WHITE, Vector3(0, 0, i * PI / 2.0 + PI / 2.0))
	parts.finish = F.MATTE
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 2.6)
		parts.box(Vector3(1.5, 3.8, 0.3), Vector3(x, 3.0, -0.55), TEAL.darkened(0.1))
		for bar: float in [1.6, 4.4]:
			parts.box(Vector3(1.7, 0.3, 0.36), Vector3(x, bar, -0.6), WHITE)
	return parts.commit()


## Massif de la grotte : roche, coraux et anémones lumineuses. `hue` choisit la couleur.
static func reef_cluster(hue: int) -> Mesh:
	var parts := begin(0.25)
	var glow: Array[Color] = [Color(1.0, 0.42, 0.5), Color(0.3, 0.95, 0.9), Color(1.0, 0.72, 0.25), Color(0.75, 0.45, 1.0)]
	var tint := glow[hue % 4]
	parts.blob(Vector3(1.5, 1.3, 1.1), Vector3(0, -0.6, 0.2), ROCK, 0.22, 8, 5, hue)
	for i: int in 6:
		var angle := i * 2.4 + hue
		var lean := Vector3(cos(angle), 0, sin(angle))
		var tall := 1.4 + 0.35 * (i % 4)
		parts.tube([lean * 0.2, lean * 0.5 + Vector3.UP * tall * 0.5, lean * 0.7 + Vector3.UP * tall] as Array[Vector3], 0.17, tint.darkened(0.15), 5, 1)
		parts.finish = F.LAMP
		parts.sphere(0.26, 0.46, lean * 0.7 + Vector3.UP * tall, tint.lightened(0.3), 6)
		parts.finish = F.MATTE
	parts.finish = F.PAINT
	plate(parts, star(5, 0.3, 0.75), 0.2, Vector3(0.9, 0.55, -0.8), Color(1.0, 0.45, 0.2), Vector3(-0.7, 0, 0.3))
	return parts.commit()


## Stalactites groupées sous la voûte ; origine au plafond.
static func stalactites(seed_value: int) -> Mesh:
	var parts := begin(0.1)
	for i: int in 7:
		var angle := i * 2.4 + seed_value
		var out := Vector3(cos(angle), 0, sin(angle)) * (0.5 + 0.4 * i)
		var long := 1.4 + fposmod(sin(i * 5.7 + seed_value) * 31.0, 1.0) * 1.8
		parts.cylinder(0.06, 0.6, long + 1.6, out + Vector3.UP * (0.8 - long / 2.0), ROCK.lightened(0.05 * (i % 3)), Vector3.ZERO, 7)
	return parts.commit()
