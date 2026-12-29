class_name NeopolisModels
extends ThemeModels
## Ville de nuit : pylônes à éclairs, gratte-ciel, monorail, anneaux du tube de transport.

const STEEL := Color(0.3, 0.27, 0.38)
const DARK := Color(0.16, 0.14, 0.22)
const AMBER := Color(1.0, 0.66, 0.12)
const CYAN := Color(0.12, 0.92, 1.0)
const VIOLET := Color(0.56, 0.16, 1.0)
const PINK := Color(1.0, 0.35, 0.95)


## Bobine géante : cristal parcouru d'éclairs entre quatre montants, tête à isolateurs.
static func pylon() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.lathe([Vector2(-0.6, 4.3), Vector2(1.5, 4.0), Vector2(2.4, 3.1), Vector2(2.4, 0.0)], STEEL, Vector3.ZERO, STAND, 6)
	parts.lathe([Vector2(12.0, 0.0), Vector2(12.0, 2.6), Vector2(13.0, 3.1), Vector2(14.6, 2.9), Vector2(15.6, 1.7), Vector2(15.6, 0.0)], STEEL, Vector3.ZERO, STAND, 6)
	for i: int in 6:
		var angle := TAU * i / 6.0
		var out := Vector3(cos(angle), 0, sin(angle))
		parts.finish = F.PAINT
		parts.tube([out * 3.1 + Vector3.UP * 1.8, out * 2.15 + Vector3.UP * 12.6] as Array[Vector3], 0.34, DARK, 5, 1)
		parts.finish = F.LAMP
		var face := angle + PI / 6.0
		var side := Vector3(cos(face), 0, sin(face))
		parts.box(Vector3(1.9, 0.55, 0.3), side * 3.62 + Vector3.UP * 0.75, AMBER, Vector3(0, PI / 2.0 - face, 0))
		parts.box(Vector3(1.5, 0.45, 0.3), side * 2.72 + Vector3.UP * 13.8, AMBER, Vector3(0, PI / 2.0 - face, 0))
	parts.finish = F.BOLT
	parts.lathe([Vector2(2.3, 2.6), Vector2(12.1, 1.75)], VIOLET, Vector3.ZERO, STAND, 6)
	for x: float in [-3.7, 0.0, 3.7]: # Isolateurs.
		var foot := 15.4 if x == 0.0 else 13.4
		parts.finish = F.METAL
		parts.cylinder(0.3, 0.3, 3.4, Vector3(x, foot + 1.4, 0), DARK, Vector3.ZERO, 6)
		if x != 0.0:
			parts.box(Vector3(1.6, 0.5, 0.7), Vector3(x * 0.8, foot, 0), STEEL)
		parts.finish = F.LAMP
		for i: int in 4:
			parts.torus(0.72 - 0.08 * i, 0.17, PINK, Vector3(x, foot + 0.9 + i * 0.6, 0), STAND, 10)
	return parts.commit()


## Flèche centrale entourée d'un anneau.
static func spire() -> Mesh:
	var parts := begin()
	parts.finish = F.FACADE
	parts.cylinder(15.0, 11.0, 70.0, Vector3(0, 34, 0), DARK, Vector3.ZERO, 8)
	parts.cylinder(9.0, 5.0, 45.0, Vector3(0, 91, 0), DARK, Vector3.ZERO, 8)
	parts.finish = F.LAMP
	for i: int in 4:
		var angle := TAU * i / 4.0
		parts.tube([Vector3(cos(angle) * 13.6, 0, sin(angle) * 13.6), Vector3(cos(angle) * 9.4, 69, sin(angle) * 9.4), Vector3(cos(angle) * 4.6, 113, sin(angle) * 4.6)] as Array[Vector3], 0.7, CYAN, 4, 1)
	parts.torus(34.0, 1.2, PINK, Vector3(0, 78, 0), STAND, 40)
	parts.torus(22.0, 0.7, CYAN, Vector3(0, 96, 0), STAND, 32)
	parts.finish = F.METAL
	parts.cylinder(1.6, 0.1, 40.0, Vector3(0, 133, 0), STEEL, Vector3.ZERO, 6)
	return parts.commit()


## Tour à restaurant panoramique.
static func saucer() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.cylinder(4.0, 2.4, 52.0, Vector3(0, 25, 0), STEEL, Vector3.ZERO, 10)
	parts.lathe([Vector2(48.0, 2.0), Vector2(52.0, 11.0), Vector2(54.0, 11.6)], STEEL, Vector3.ZERO, STAND, 18)
	parts.finish = F.LAMP
	parts.lathe([Vector2(54.0, 11.7), Vector2(56.4, 11.2)], AMBER, Vector3.ZERO, STAND, 18)
	parts.finish = F.PAINT
	parts.lathe([Vector2(56.4, 11.6), Vector2(60.0, 6.0), Vector2(62.0, 0.0)], STEEL, Vector3.ZERO, STAND, 18)
	parts.finish = F.LAMP
	parts.cylinder(0.5, 0.1, 16.0, Vector3(0, 69, 0), PINK, Vector3.ZERO, 5)
	return parts.commit()


static func train() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.loft([[-5.6, 1.6, 1.25, 1.1], [-4.9, 1.75, 1.6, 1.5], [4.9, 1.75, 1.6, 1.5], [5.6, 1.6, 1.4, 1.3]], Color(0.75, 0.8, 0.95), Vector3.ZERO, Vector3.ZERO, 4.0, 12)
	parts.finish = F.LAMP
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			parts.box(Vector3(0.1, 0.95, 1.5), Vector3(side * 1.6, 2.15, -3.8 + i * 1.9), Color(1.0, 0.88, 0.55))
		parts.box(Vector3(0.12, 0.14, 9.6), Vector3(side * 1.6, 0.85, 0), CYAN)
	return parts.commit()


static func rail(parts: PartMesh, from: Vector3, to: Vector3) -> void:
	var turn := Basis.looking_at(to - from).get_euler()
	parts.finish = F.PAINT
	parts.box(Vector3(2.6, 1.3, from.distance_to(to) + 0.5), (from + to) / 2.0 + Vector3.DOWN * 0.7, STEEL, turn)
	parts.finish = F.LAMP
	for side: float in [-1.36, 1.36]:
		parts.box(Vector3(0.1, 0.22, from.distance_to(to) + 0.5), (from + to) / 2.0 + Vector3.DOWN * 0.3 + Basis.from_euler(turn) * Vector3(side, 0, 0), CYAN, turn)


static func rail_pier() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.cylinder(1.5, 1.0, 0.96, Vector3(0, 0.45, 0), STEEL, Vector3.ZERO, 6)
	parts.box(Vector3(4.4, 0.06, 2.4), Vector3(0, 0.91, 0), DARK)
	return parts.commit()


static func ring(radius: float) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.lathe([Vector2(-0.9, radius), Vector2(-0.9, radius + 0.5), Vector2(0.9, radius + 0.5), Vector2(0.9, radius)], STEEL, Vector3.ZERO, ACROSS, 18)
	parts.finish = F.LAMP
	parts.lathe([Vector2(-0.18, radius + 0.55), Vector2(0.18, radius + 0.55)], AMBER, Vector3.ZERO, ACROSS, 18)
	return parts.commit()


## Portique lumineux au-dessus du boulevard.
static func light_gate(half: float) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var path := PackedVector2Array([Vector2(-half - 1.2, -0.6), Vector2(-half - 0.4, 5.0), Vector2(-half * 0.72, 8.6), Vector2(half * 0.72, 8.6), Vector2(half + 0.4, 5.0), Vector2(half + 1.2, -0.6)])
	rib(parts, path, 2.2, 1.0, STEEL)
	parts.finish = F.LAMP
	for z: float in [-1.12, 1.12]:
		for i: int in 3:
			var out := star(3, 0.42, 1.05, 0.0, 0.0)
			plate(parts, out, 0.1, Vector3((i - 1) * 3.0, 8.6, z), CYAN if i == 1 else PINK)
		parts.box(Vector3(half * 1.3, 0.14, 0.1), Vector3(0, 7.95, z), AMBER)
	return parts.commit()


## Panneau d'affichage animé des façades.
static func sign_board(color: Color, mark: Color) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	for x: float in [-2.6, 2.6]:
		parts.cylinder(0.22, 0.18, 6.0, Vector3(x, 2.6, 0.2), STEEL, Vector3.ZERO, 6)
	parts.box(Vector3(7.4, 3.9, 0.5), Vector3(0, 6.6, 0.1), DARK)
	parts.finish = F.LAMP
	parts.box(Vector3(6.8, 3.3, 0.1), Vector3(0, 6.6, -0.2), color.darkened(0.55))
	for i: int in 3:
		plate(parts, [Vector2(-0.7, 1.0), Vector2(0.1, 1.0), Vector2(0.8, 0.0), Vector2(0.1, -1.0), Vector2(-0.7, -1.0), Vector2(0.0, 0.0)], 0.1, Vector3(1.9 - i * 1.7, 6.6, -0.28), mark)
	return parts.commit()


## Baleine holographique : une carcasse de lumière, nez vers -Z.
static func whale() -> Mesh:
	var parts := begin()
	parts.finish = F.LAMP
	var body: Array[Vector4] = [Vector4(-15, 0.0, 0.8, 0.7), Vector4(-13, 0.2, 3.2, 2.6), Vector4(-8, 0.3, 4.6, 4.2), Vector4(-1, 0.2, 4.7, 4.5), Vector4(6, 0.6, 3.3, 3.2), Vector4(12, 1.5, 1.7, 1.6), Vector4(17, 2.6, 0.6, 0.6)]
	for i: int in 12:
		var path: Array[Vector3] = []
		for ring: Vector4 in body:
			var angle := TAU * i / 12.0
			path.append(Vector3(cos(angle) * ring.z, ring.y + sin(angle) * ring.w, ring.x))
		parts.tube(path, 0.14, CYAN if i % 2 else CYAN.lightened(0.4), 4, 2)
	for ring: Vector4 in body:
		var loop: Array[Vector3] = []
		for i: int in 17:
			loop.append(Vector3(cos(TAU * i / 16.0) * ring.z, ring.y + sin(TAU * i / 16.0) * ring.w, ring.x))
		parts.tube(loop, 0.12, VIOLET.lightened(0.3), 4, 1)
	for side: float in [-1.0, 1.0]:
		for fin: Array in [[Vector3(side * 4.2, -1.6, -6), Vector3(side * 11.0, -4.2, -1.5), Vector3(side * 4.0, -1.8, -2.0)], [Vector3(0, 2.6, 16.5), Vector3(side * 6.4, 3.4, 20.5), Vector3(side * 0.6, 2.8, 18.6)]]:
			parts.tube([fin[0], fin[1], fin[2]] as Array[Vector3], 0.2, PINK, 5, 2)
			parts.tube([fin[0], (fin[1] as Vector3).lerp(fin[2], 0.4), fin[2]] as Array[Vector3], 0.12, CYAN, 4, 2)
		parts.sphere(0.45, 0.9, Vector3(side * 4.3, 0.2, -10.0), AMBER, 8)
	return parts.commit()


## Navette de rue, traverse l'avenue le long de X.
static func shuttle() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.loft([[-4.4, 1.8, 1.0, 1.0], [-3.4, 1.75, 1.7, 1.45], [3.4, 1.75, 1.7, 1.45], [4.4, 1.8, 1.0, 1.0]], Color(0.9, 0.92, 1.0), Vector3.ZERO, ACROSS, 4.5, 14, 2)
	parts.finish = F.LAMP
	for z: float in [-1.68, 1.68]:
		parts.box(Vector3(6.2, 1.0, 0.12), Vector3(0, 2.2, z), CYAN)
		parts.box(Vector3(7.4, 0.2, 0.14), Vector3(0, 1.15, z), PINK)
	for x: float in [-4.3, 4.3]:
		parts.box(Vector3(0.16, 0.5, 1.3), Vector3(x, 1.5, 0), AMBER)
	parts.box(Vector3(7.0, 0.16, 2.4), Vector3(0, 0.3, 0), CYAN)
	parts.finish = F.METAL
	parts.box(Vector3(5.0, 0.4, 1.4), Vector3(0, 3.3, 0), STEEL)
	return parts.commit()


## Voie de navette en travers de la chaussée.
static func shuttle_track(half: float) -> Mesh:
	var parts := begin()
	parts.finish = F.LAMP
	for z: float in [-1.6, 1.6]:
		parts.box(Vector3(half * 2.0, 0.04, 0.22), Vector3(0, 0.05, z), PINK)
	for i: int in int(half / 2.5):
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(0.9, 0.03, 0.3), Vector3(side * (i + 0.5) * 2.5, 0.05, 0), CYAN)
	return parts.commit()


# --- Gare magnétique, galerie marchande, tube de maintenance

## Ferme de la verrière : arc d'acier souligné de lumière, sur deux socles.
static func station_rib(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.45, -0.3), 1.3, 0.9, STEEL)
	parts.finish = F.LAMP
	for z: float in [-0.68, 0.68]:
		rib(parts, room.outline(-0.75, 1.4), 0.14, 0.3, AMBER, z)
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(1.9, 1.8, 2.2), Vector3(side * (room.half - 0.8), 0.6, 0), DARK)
	return parts.commit()


## Rame à quai derrière son bord lumineux.
static func platform_train() -> Mesh:
	var parts := begin()
	parts.join(train(), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, -0.3, 1.3)))
	parts.finish = F.PAINT
	parts.box(Vector3(12.0, 0.4, 2.2), Vector3(0, 0.2, -2.0), STEEL)
	parts.finish = F.LAMP
	parts.box(Vector3(12.0, 0.1, 0.2), Vector3(0, 0.42, -0.95), CYAN)
	return parts.commit()


## Bancs, borne d'information et bac de verdure sur le quai.
static func platform_furniture() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.box(Vector3(12.0, 0.4, 5.6), Vector3(0, 0.2, 0), STEEL)
	for x: float in [-3.8, 3.8]:
		parts.box(Vector3(3.0, 0.16, 0.9), Vector3(x, 0.95, 0.8), VIOLET.darkened(0.3))
		parts.box(Vector3(3.0, 0.9, 0.14), Vector3(x, 1.5, 1.25), VIOLET.darkened(0.3), Vector3(0.15, 0, 0))
		for leg: float in [-1.2, 1.2]:
			parts.box(Vector3(0.12, 0.6, 0.7), Vector3(x + leg, 0.65, 0.8), DARK)
	parts.box(Vector3(2.4, 4.0, 0.4), Vector3(0, 2.4, 1.4), DARK)
	parts.finish = F.LAMP
	parts.box(Vector3(2.0, 2.4, 0.1), Vector3(0, 3.0, 1.16), CYAN.darkened(0.25))
	for i: int in 4:
		parts.box(Vector3(1.5 - 0.25 * (i % 2), 0.16, 0.1), Vector3(-0.1, 3.8 - i * 0.5, 1.1), Color(0.95, 1.0, 1.0))
	parts.box(Vector3(12.0, 0.1, 0.2), Vector3(0, 0.42, -2.4), AMBER)
	return parts.commit()


## Plafond de la galerie : portique d'acier, réglettes et chevrons de lumière.
static func arcade_frame(room: Interiors.Room, color: Color) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.3, -0.3), 1.2, 0.8, STEEL)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.9, room.wall_height + 0.6, 0.9), Vector3(side * (room.span + 0.5), room.wall_height / 2.0, 0), DARK)
	parts.finish = F.LAMP
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.16, room.wall_height - 1.6, 0.94), Vector3(side * (room.span + 0.08), room.wall_height / 2.0 + 0.6, 0), color)
		for i: int in 2:
			beam(parts, Vector3(0, room.top() - 1.0 - i * 0.7, -0.7), Vector3(side * room.span * 0.7, room.top() - 2.1 - i * 0.7, -0.7), 0.2, color if i == 0 else AMBER)
	return parts.commit()


## Boutique : vitrine éclairée, enseigne au néon et auvent. `mark` : 0 étoile, 1 fleur, 2 éclair.
static func shop(glow: Color, mark: int) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.box(Vector3(8.0, 6.8, 0.6), Vector3(0, 3.4, 1.9), DARK)
	parts.box(Vector3(8.2, 0.5, 2.4), Vector3(0, 4.2, 1.0), STEEL)
	parts.finish = F.LAMP
	parts.box(Vector3(5.0, 2.9, 0.1), Vector3(-1.1, 2.1, 1.56), Color(1.0, 0.86, 0.6))
	parts.box(Vector3(1.6, 3.2, 0.1), Vector3(2.8, 1.7, 1.56), glow.darkened(0.35))
	parts.box(Vector3(8.2, 0.14, 0.12), Vector3(0, 3.95, -0.22), glow)
	plate(parts, [star(5, 0.55, 1.15), blossom(1.05), star(4, 0.35, 1.2)][mark], 0.2, Vector3(-2.6, 5.6, 1.45), glow)
	for i: int in 3:
		parts.box(Vector3(0.9, 0.24, 0.14), Vector3(-0.2 + i * 1.3, 5.9 - 0.4 * (i % 2), 1.5), Color(0.95, 1.0, 1.0))
	parts.finish = F.PAINT
	var goods: Array[Color] = [CYAN, PINK, AMBER, Color(0.95, 0.95, 1.0), VIOLET]
	for i: int in 5:
		parts.box(Vector3(0.7, 0.5 + 0.3 * (i % 3), 0.5), Vector3(-3.0 + i * 0.95, 1.0 + 0.15 * (i % 3), 1.2), goods[(i + mark) % 5].darkened(0.1))
	parts.box(Vector3(5.2, 0.7, 1.0), Vector3(-1.1, 0.35, 1.2), STEEL)
	return parts.commit()


## Distributeurs et borne de jeu.
static func arcade_machines() -> Mesh:
	var parts := begin()
	var colors: Array[Color] = [PINK, CYAN, AMBER, VIOLET]
	for i: int in 4:
		var x := (i - 1.5) * 1.9
		parts.finish = F.PAINT
		parts.box(Vector3(1.5, 3.0, 1.2), Vector3(x, 1.5, 1.2), colors[i].darkened(0.45))
		parts.finish = F.LAMP
		parts.box(Vector3(1.15, 1.2, 0.1), Vector3(x, 1.95, 0.56), Color(0.85, 0.95, 1.0) if i % 2 == 0 else colors[i])
		parts.box(Vector3(1.5, 0.34, 0.1), Vector3(x, 3.1, 0.6), colors[i])
	return parts.commit()


## Anneau octogonal du conduit, cerné de lumière.
static func conduit_ring(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.2, -0.2), 0.9, 0.5, STEEL)
	parts.finish = F.LAMP
	rib(parts, room.outline(-0.48, 0.9), 0.3, 0.12, AMBER)
	return parts.commit()
