class_name StationModels
extends ThemeModels
## Station abyssale : cerceaux orange du tunnel de verre, coraux lumineux, fumeurs, raie manta, sous-marin, vannes.

const ORANGE := Color(0.95, 0.42, 0.06)
const HULL := Color(0.42, 0.45, 0.53)
const ROCK := Color(0.17, 0.2, 0.36)
const VIOLET := Color(0.6, 0.28, 1.0)
const PINK := Color(1.0, 0.35, 0.6)
const AQUA := Color(0.15, 0.75, 1.0)
const AMBER := Color(1.0, 0.72, 0.3)


## Cerceau du tunnel : arc orange, boulons, butées grises éclairées. Origine sur la chaussée.
static func hoop(half: float) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var path := vault(half + 0.7, 11.0, 0.0, -0.4, 22, 2.0)
	rib(parts, path, 1.7, 0.8, ORANGE)
	rib(parts, vault(half + 0.35, 10.6, 0.0, 0.0, 22, 2.0), 0.7, 0.5, ORANGE.darkened(0.3))
	parts.finish = F.METAL
	for i: int in range(3, 22, 3):
		for z: float in [-0.86, 0.86]:
			parts.sphere(0.24, 0.4, Vector3(path[i].x, path[i].y, z), HULL.lightened(0.2), 6)
	parts.finish = F.PAINT
	parts.box(Vector3(2.0, 1.1, 2.3), Vector3(0, 11.2, 0), HULL)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(1.8, 3.0, 2.6), Vector3(side * (half + 0.95), 0.7, 0), HULL)
		parts.box(Vector3(1.5, 0.9, 2.0), Vector3(side * (half + 0.8), 2.5, 0), HULL.lightened(0.1))
		parts.finish = F.LAMP
		parts.box(Vector3(0.12, 0.34, 1.3), Vector3(side * (half + 0.03), 1.25, 0), AMBER)
		parts.finish = F.PAINT
	return parts.commit()


## Éventail ramifié, veines claires.
static func fan(color: Color) -> Mesh:
	var parts := begin()
	parts.sway = 0.1
	parts.finish = F.LAMP
	for i: int in 7:
		var angle := lerpf(0.35, PI - 0.35, i / 6.0)
		var out := Vector3(cos(angle), sin(angle), 0)
		var side := Vector3(-out.y, out.x, 0)
		var long := 4.6 + 0.8 * sin(i * 2.6)
		parts.tube([Vector3(0, -0.3, 0), out * long * 0.45 + side * 0.2, out * long] as Array[Vector3], 0.13, color.lerp(FLAME, 0.75), 3, 1)
		# Lame de l'éventail, dentelée au bout.
		var edge: PackedVector2Array = [Vector2.ZERO]
		for k: int in [0, 1, 3, 5, 6]:
			var turn := angle + (k - 3) * 0.075
			edge.append(Vector2(-cos(turn), sin(turn)) * long * (0.96 if k % 2 else 0.84) * (1.0 - 0.012 * (k - 3) * (k - 3)))
		plate(parts, edge, 0.12, Vector3(0, 0, 0.1 * (i % 2)), color.darkened(0.1 * (i % 2)))
	return parts.commit()


## Corail en plateaux.
static func shelves(color: Color) -> Mesh:
	var parts := begin(0.4)
	parts.cylinder(0.6, 0.35, 3.2, Vector3(0, 1.3, 0), ROCK, Vector3.ZERO, 7)
	parts.finish = F.LAMP
	parts.shade = 0.25
	for i: int in 4:
		var angle := i * 2.4
		var r := 1.9 - 0.25 * i
		parts.lathe([Vector2(-0.35, 0.2), Vector2(0.0, r), Vector2(0.18, r * 0.94), Vector2(0.05, 0.0)], color.lightened(0.09 * i), Vector3(cos(angle) * 0.8, 0.9 + i * 0.85, sin(angle) * 0.8), STAND, 8)
	return parts.commit()


static func tubes(color: Color) -> Mesh:
	var parts := begin(0.4)
	parts.finish = F.LAMP
	for i: int in 9:
		var angle := i * 2.4
		var tall := 0.9 + 1.4 * fposmod(i * 0.618, 1.0)
		var at := Vector3(cos(angle), 0, sin(angle)) * 0.2 * i
		parts.lathe([Vector2(-0.2, 0.18), Vector2(tall, 0.3), Vector2(tall, 0.19), Vector2(tall * 0.6, 0.0)], color.lightened(0.07 * (i % 3)), at, Vector3(sin(angle) * 0.2, 0, PI / 2.0 - cos(angle) * 0.2), 7)
	return parts.commit()


static func reef_rock() -> Mesh:
	var parts := begin(0.3)
	parts.blob(Vector3(4.4, 3.4, 3.6), Vector3(0, 0.8, 0), ROCK, 0.24, 8, 5)
	parts.blob(Vector3(2.8, 4.8, 2.6), Vector3(-2.4, 1.4, 1.2), ROCK.lightened(0.06), 0.24, 8, 5, 2.0)
	parts.finish = F.LAMP
	parts.shade = 0.1
	for i: int in 6:
		var angle := i * 2.4
		parts.sphere(0.5, 0.7, Vector3(cos(angle) * 3.4, 2.0 + sin(i) * 0.8, sin(angle) * 2.8), [VIOLET, PINK, AQUA][i % 3], 5)
	return parts.commit()


## Fumeur : cheminée rougeoyante et colonne de bulles.
static func vent() -> Mesh:
	var parts := begin(0.3)
	parts.lathe([Vector2(-0.5, 2.3), Vector2(1.6, 1.5), Vector2(3.2, 1.0), Vector2(3.2, 0.6), Vector2(2.4, 0.0)], ROCK, Vector3.ZERO, STAND, 9)
	parts.finish = F.LAMP
	parts.shade = 0.0
	parts.torus(1.02, 0.17, Color(1.0, 0.5, 0.1), Vector3(0, 3.15, 0), STAND, 10)
	for i: int in 5:
		parts.box(Vector3(0.35, 0.6, 0.3), Vector3(cos(i * 1.26) * 1.4, 1.5, sin(i * 1.26) * 1.4), Color(1.0, 0.45, 0.08), Vector3(0, -i * 1.26, 0))
	parts.finish = F.ICE
	parts.sway = 0.35
	for i: int in 15:
		var t := i / 14.0
		var size := 0.22 + 0.45 * fposmod(i * 0.618, 1.0) * (0.6 + t)
		parts.sphere(size, size * 2.0, Vector3(sin(i * 2.4) * (0.4 + t * 1.3), 3.6 + t * 15.0, cos(i * 2.4) * (0.4 + t * 1.3)), Color(0.8, 0.95, 1.0), 7)
	return parts.commit()


## Raie manta, vue de dessous claire ; avance vers -Z.
static func manta() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var back := Color(0.12, 0.24, 0.5)
	for layer: int in 2:
		var rings: Array[PackedVector3Array] = []
		for i: int in 21:
			var x := lerpf(-1.0, 1.0, i / 20.0)
			var a := absf(x)
			var chord := lerpf(4.2, 0.15, pow(a, 0.8))
			var center := Vector3(x * 11.0, 1.5 * a * a * 1.4, 1.6 * a + 1.2 * a * a * a * 2.0)
			var thick := lerpf(1.0, 0.05, pow(a, 0.6)) * (1.0 if layer == 0 else 0.96)
			var ring: PackedVector3Array = []
			for j: int in 10:
				var angle := TAU * j / 10.0
				ring.append(center + Vector3(0, sin(angle) * thick - layer * 0.16, cos(angle) * chord))
			rings.append(ring)
		parts.skin(rings, back if layer == 0 else Color(0.75, 0.88, 0.98))
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.32, 0.12, 2.0, Vector3(side * 1.3, 0, -4.8), back, Vector3(-PI / 2.0, 0, 0), 7)
	parts.cylinder(0.24, 0.02, 9.0, Vector3(0, 0.1, 8.0), back, Vector3(PI / 2.0, 0, 0), 6)
	parts.finish = F.LAMP
	for i: int in 26:
		var x := lerpf(-0.75, 0.75, fposmod(i * 0.618, 1.0))
		parts.sphere(0.16, 0.12, Vector3(x * 11.0, 1.9 * x * x + 1.0 - 0.75 * absf(x), sin(i * 3.1) * 1.8 * (1.0 - absf(x)) + 2.0 * absf(x)), Color(0.6, 0.95, 1.0), 5)
	return parts.commit()


static func school(color: Color) -> Mesh:
	var parts := begin()
	parts.finish = F.LAMP
	for i: int in 26:
		var at := Vector3(sin(i * 2.4) * (1.0 + 0.16 * i), cos(i * 1.7) * 1.9, (i - 13) * 0.75)
		parts.loft([[-0.55, 0.0, 0.04, 0.05], [-0.2, 0.0, 0.13, 0.26], [0.35, 0.0, 0.06, 0.1], [0.75, 0.0, 0.02, 0.28]], color.lightened(0.1 * (i % 3)), at, Vector3.ZERO, 2.2, 6, 1)
	return parts.commit()


static func submarine() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.loft([[-6.0, 0.0, 1.0, 1.0], [-4.5, 0.0, 2.4, 2.4], [2.0, 0.0, 2.6, 2.6], [6.0, 0.3, 1.0, 1.0], [7.0, 0.3, 0.4, 0.4]], Color(1.0, 0.7, 0.08), Vector3.ZERO, Vector3.ZERO, 2.2, 14, 3)
	parts.box(Vector3(1.8, 2.2, 3.4), Vector3(0, 3.0, 0), ORANGE)
	parts.box(Vector3(7.0, 0.3, 1.6), Vector3(0, 0.4, 5.4), ORANGE)
	parts.box(Vector3(0.3, 4.4, 1.6), Vector3(0, 0.6, 5.6), ORANGE)
	parts.finish = F.METAL
	parts.torus(1.9, 0.25, HULL, Vector3(0, 0.3, 7.2), ACROSS, 14)
	for x: float in [-2.55, 2.55]:
		for z: float in [-2.4, 0.0, 2.4]:
			parts.torus(0.75, 0.16, HULL, Vector3(x, 0.4, z), Vector3.ZERO, 12)
			parts.finish = F.LAMP
			parts.sphere(0.66, 0.6, Vector3(x * 0.96, 0.4, z), AMBER, 8)
			parts.finish = F.METAL
	parts.finish = F.LAMP
	parts.sphere(1.6, 2.4, Vector3(0, 0.2, -5.4), Color(0.7, 0.95, 1.0), 12)
	return parts.commit()


## Grosse vanne jaune à volant rouge sur sa conduite.
static func valve() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.lathe([Vector2(-5.0, 1.1), Vector2(-1.7, 1.1), Vector2(-1.7, 1.7), Vector2(-1.2, 1.7), Vector2(0, 2.0), Vector2(1.2, 1.7), Vector2(1.7, 1.7), Vector2(1.7, 1.1), Vector2(5.0, 1.1)], Color(1.0, 0.68, 0.06), Vector3(0, 2.4, 0), Vector3.ZERO, 14)
	parts.finish = F.METAL
	for x: float in [-3.4, 3.4]:
		parts.lathe([Vector2(-0.3, 1.1), Vector2(-0.3, 1.6), Vector2(0.3, 1.6), Vector2(0.3, 1.1)], HULL, Vector3(x, 2.4, 0), Vector3.ZERO, 14)
	parts.cylinder(0.75, 0.5, 2.0, Vector3(0, 4.8, 0), Color(0.9, 0.55, 0.06), Vector3.ZERO, 10)
	parts.cylinder(0.16, 0.16, 1.6, Vector3(0, 6.2, 0), HULL, Vector3.ZERO, 6)
	parts.finish = F.PAINT
	parts.torus(1.7, 0.2, Color(0.85, 0.08, 0.06), Vector3(0, 6.8, 0), STAND, 18)
	for i: int in 3:
		parts.box(Vector3(3.3, 0.2, 0.24), Vector3(0, 6.8, 0), Color(0.85, 0.08, 0.06), Vector3(0, i * PI / 3.0, 0))
	for x: float in [-4.6, 4.6]:
		parts.box(Vector3(1.2, 2.6, 2.4), Vector3(x, 0.8, 0), HULL)
	return parts.commit()


## Module d'habitation : dôme de verre, anneau orange, hublots, public.
static func habitat() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.lathe([Vector2(-2.0, 13.0), Vector2(2.5, 11.5), Vector2(7.0, 11.0), Vector2(7.0, 0.0)], HULL, Vector3.ZERO, STAND, 20)
	parts.torus(11.2, 0.8, ORANGE, Vector3(0, 7.0, 0), STAND, 20)
	parts.torus(12.2, 0.6, ORANGE, Vector3(0, 1.0, 0), STAND, 20)
	parts.finish = F.LAMP
	for i: int in 12:
		var angle := TAU * (i + 0.5) / 12.0
		parts.sphere(1.1, 2.2, Vector3(cos(angle) * 10.8, 4.4, sin(angle) * 10.8), AMBER, 8)
	parts.finish = F.ICE
	var curve: PackedVector2Array = []
	for i: int in 7:
		curve.append(Vector2(7.0 + sin(PI / 12.0 * i) * 8.5, cos(PI / 12.0 * i) * 10.4))
	parts.lathe(curve, Color(0.4, 0.8, 1.0), Vector3.ZERO, STAND, 20)
	parts.finish = F.PAINT
	for i: int in 10:
		var angle := TAU * i / 10.0
		var path: Array[Vector3] = []
		for point: Vector2 in curve:
			path.append(Vector3(cos(angle) * point.y, point.x, sin(angle) * point.y))
		parts.tube(path, 0.28, ORANGE, 4, 1)
	parts.finish = F.LAMP
	parts.sphere(0.8, 1.6, Vector3(0, 16.2, 0), Color(1.0, 0.25, 0.15), 8)
	return parts.commit()


static func link(parts: PartMesh, from: Vector3, to: Vector3) -> void:
	pipe(parts, from, to, HULL, 1.5)


## Crâne de baleine : la route entre par la gueule. `half` : demi-largeur libre.
static func whale_skull(half: float) -> Mesh:
	var parts := begin(0.1)
	var bone := Color(0.9, 0.9, 0.82)
	var w := half + 3.0
	parts.loft([[-16.0, 12.2, w * 0.16, 0.7], [-10.0, 13.0, w * 0.42, 1.3], [-3.0, 14.4, w * 0.8, 2.4], [3.0, 15.0, w * 1.02, 3.2], [7.0, 14.6, w * 0.8, 2.6]], bone, Vector3.ZERO, Vector3.ZERO, 2.8, 18, 3)
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(side * w * 0.95, 13.0, 4.0), Vector3(side * (w + 1.6), 6.0, 2.0), Vector3(side * (w + 0.8), 1.4, -4.0), Vector3(side * w * 0.86, 0.4, -14.0)] as Array[Vector3], 1.15, bone.darkened(0.05), 9, 5) # Mâchoire.
		parts.sphere(2.2, 4.0, Vector3(side * w * 0.72, 14.6, -1.6), ROCK.darkened(0.4), 12)
		parts.finish = F.LAMP
		parts.sphere(0.8, 1.6, Vector3(side * w * 0.8, 14.6, -3.2), AQUA, 10)
		parts.finish = F.MATTE
		for i: int in 7:
			parts.cylinder(0.05, 0.34, 1.7, Vector3(side * w * (0.2 + 0.07 * i), 10.8 + i * 0.2, -13.4 + i * 1.8), IVORY, Vector3.ZERO, 6)
	return parts.commit()


## Paire de côtes reliées par une vertèbre.
static func ribs(half: float) -> Mesh:
	var parts := begin(0.1)
	var bone := Color(0.9, 0.9, 0.82)
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(0.4 * side, 13.0, 0), Vector3(side * half * 0.62, 12.4, 0.4), Vector3(side * (half + 2.6), 7.0, 0.8), Vector3(side * (half + 2.2), 1.4, 0.2), Vector3(side * (half + 0.9), -1.6, -0.6)] as Array[Vector3], 0.62, bone, 8, 4)
	parts.blob(Vector3(1.5, 1.2, 1.7), Vector3(0, 13.4, 0), bone.darkened(0.06), 0.08, 9, 6)
	parts.box(Vector3(0.6, 2.6, 1.5), Vector3(0, 15.0, 0.3), bone.darkened(0.1))
	return parts.commit()


## Colonne de bulles brûlantes, 9 m quand elle jaillit.
static func bubble_jet() -> Mesh:
	var parts := begin()
	parts.finish = F.FLOW
	parts.lathe([Vector2(0.0, 1.8), Vector2(1.0, 1.2), Vector2(5.0, 1.3), Vector2(8.0, 1.9), Vector2(9.0, 1.2), Vector2(9.2, 0.0)], Color(0.75, 0.95, 1.0), Vector3.ZERO, STAND, 14)
	parts.finish = F.LAMP
	for i: int in 14:
		var angle := i * 2.4
		parts.sphere(0.3 + 0.12 * (i % 3), 0.7, Vector3(cos(angle) * 1.8, 1.0 + i * 0.62, sin(angle) * 1.8), AQUA.lightened(0.45), 7)
	return parts.commit()


## Mât et passerelle d'épave rouillée, à poser au bord du pont.
static func wreck_mast() -> Mesh:
	var parts := begin(0.1)
	var rust := Color(0.5, 0.3, 0.22)
	parts.finish = F.PAINT
	parts.cylinder(0.7, 0.35, 24.0, Vector3(0, 8, 0), rust, Vector3(0, 0, -0.12), 8)
	beam(parts, Vector3(0.9, 14, -5), Vector3(0.9, 15, 5), 0.5, rust.lightened(0.08))
	for z: float in [-4.6, 4.6]:
		beam(parts, Vector3(0.9, 14.5, z), Vector3(0.6, 0.0, z * 1.4), 0.12, ROPE.darkened(0.4))
	parts.finish = F.MATTE
	parts.blob(Vector3(1.4, 1.1, 1.4), Vector3(0.2, 5.0, 0), PINK, 0.25, 8, 5)
	parts.blob(Vector3(1.0, 0.9, 1.0), Vector3(0.7, 12.0, 0.4), VIOLET, 0.25, 8, 5)
	return parts.commit()


# --- Salles traversées par la route

const CREAM := Color(0.74, 0.76, 0.72)
const RED := Color(0.74, 0.14, 0.1)
const MARBLE := Color(0.5, 0.66, 0.64)
const JELLY := Color(0.5, 0.2, 0.75)


## Méduse : ombrelle, volants et longs filaments. L'origine est au sommet, `size` : rayon de l'ombrelle.
static func jellyfish(size: float, color: Color, glow: Color, long: float = 3.2) -> Mesh:
	var parts := begin()
	var fine := size > 4.0 # La géante se voit de près.
	parts.finish = F.LAMP
	parts.lathe([Vector2(0.0, 0.0), Vector2(-0.12 * size, 0.42 * size), Vector2(-0.4 * size, 0.8 * size), Vector2(-0.75 * size, 1.0 * size), Vector2(-0.95 * size, 0.96 * size), Vector2(-0.8 * size, 0.7 * size), Vector2(-0.6 * size, 0.0)], color, Vector3.ZERO, STAND, 28 if fine else 16)
	for i: int in 10:
		var angle := TAU * i / 10.0
		var out := Vector3(cos(angle), 0, sin(angle))
		parts.sphere(size * 0.12, size * 0.2, out * size * 0.97 + Vector3.DOWN * size * 0.9, glow, 12 if fine else 6)
		var way: Array[Vector3] = []
		for k: int in 5:
			var t := k / 4.0
			way.append(out * size * (0.86 - 0.3 * t + 0.16 * sin(k * 2.0 + i)) + Vector3.DOWN * size * (0.85 + long * t * (0.75 + 0.25 * (i % 2))))
		parts.tube(way, size * 0.035, glow, 7 if fine else 4, 4 if fine else 1)
	for i: int in 4: # Bras centraux, en volants.
		var angle := TAU * (i + 0.5) / 4.0
		var out := Vector3(cos(angle), 0, sin(angle)) * size * 0.26
		parts.tube([Vector3.DOWN * size * 0.6 + out, Vector3.DOWN * size * 1.3 + out * 1.6, Vector3.DOWN * size * 2.0 + out * 0.8, Vector3.DOWN * size * (0.6 + long * 0.75) + out * 1.4] as Array[Vector3], size * 0.13, color.lerp(glow, 0.4), 10 if fine else 6, 5 if fine else 3)
	return parts.commit()


## Aquarium : cerceau orange fin, socle gris et lampe.
static func gallery_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.2, 0.0), 1.2, 0.6, ORANGE)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.6)
		parts.box(Vector3(1.1, 2.2, 1.6), Vector3(x, 0.9, 0), HULL)
		parts.finish = F.LAMP
		parts.box(Vector3(0.12, 0.4, 1.0), Vector3(x - side * 0.58, 1.5, 0), AMBER.darkened(0.2))
		parts.finish = F.PAINT
	return parts.commit()


## Bassin d'exposition : vitre bombée, sable, coraux et poissons immobiles. `kind` : ce qu'il montre.
static func tank(kind: int) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.box(Vector3(8.0, 1.4, 3.6), Vector3(0, 0.5, 0.9), HULL)
	parts.box(Vector3(8.2, 0.7, 3.8), Vector3(0, 6.2, 0.9), HULL.lightened(0.1))
	for x: float in [-3.9, 3.9]:
		parts.box(Vector3(0.4, 5.0, 3.4), Vector3(x, 3.6, 0.9), ORANGE)
	parts.finish = F.LAMP
	parts.box(Vector3(7.4, 4.8, 0.2), Vector3(0, 3.5, 2.5), Color(0.02, 0.2, 0.46)) # Fond d'eau éclairé.
	parts.box(Vector3(7.2, 0.14, 0.3), Vector3(0, 5.8, -0.7), Color(0.4, 0.75, 0.9))
	parts.finish = F.MATTE
	parts.box(Vector3(7.4, 0.4, 2.8), Vector3(0, 1.3, 1.0), Color(0.75, 0.66, 0.46))
	match kind:
		0:
			for i: int in 3:
				parts.join(jellyfish(0.62, [JELLY, Color(0.75, 0.16, 0.4), Color(0.08, 0.42, 0.7)][i], Color(0.5, 0.75, 0.9), 2.4), Transform3D(Basis.IDENTITY, Vector3((i - 1) * 2.3, 4.6 + 0.5 * (i % 2), 1.0)))
		1:
			for i: int in 4:
				var small := Basis.IDENTITY.scaled(Vector3.ONE * (0.5 + 0.12 * (i % 2)))
				parts.join(fan([PINK, VIOLET, ORANGE, AQUA][i]) if i % 2 == 0 else shelves(Color(0.6, 0.2, 0.8)), Transform3D(small, Vector3((i - 1.5) * 1.8, 1.4, 1.1)))
		_:
			for i: int in 7:
				var at := Vector3((i - 3) * 1.0, 2.6 + 1.1 * fposmod(i * 0.62, 1.0) * 2.0, 0.7 + 0.3 * (i % 3))
				parts.finish = F.PAINT
				parts.loft([[-0.7, 0.0, 0.05, 0.1], [-0.3, 0.0, 0.2, 0.42], [0.35, 0.0, 0.1, 0.18], [0.8, 0.0, 0.03, 0.42]], [Color(1.0, 0.62, 0.08), Color(0.2, 0.5, 0.95), RED][i % 3], at, Vector3(0, PI / 2.0 if i % 2 else -PI / 2.0, 0), 2.2, 7, 1)
	parts.finish = F.LAMP
	for i: int in 3: # Reflets en biais, à la place d'une vitre que ce matériau rendrait opaque.
		parts.box(Vector3(0.1 + 0.08 * i, 2.6, 0.04), Vector3(-2.9 + 0.5 * i, 4.3, -0.8), Color(0.2, 0.55, 0.75), Vector3(0, 0, -0.5))
	return parts.commit()


## Portail de l'aquarium : grande raie d'enseigne et deux colonnes de bulles.
static func gallery_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.join(manta(), Transform3D(Basis(Vector3.RIGHT, 1.05).scaled(Vector3.ONE * 0.62), Vector3(0, room.top() + 3.6, -1.0)))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half - 1.6)
		parts.finish = F.PAINT
		parts.cylinder(2.0, 2.0, 1.6, Vector3(x, 0.4, -1.8), HULL, Vector3.ZERO, 14)
		parts.cylinder(2.0, 1.4, 1.4, Vector3(x, 10.6, -1.8), ORANGE, Vector3.ZERO, 14)
		parts.finish = F.LAMP
		parts.cylinder(1.4, 1.4, 9.0, Vector3(x, 5.6, -1.8), Color(0.02, 0.3, 0.56), Vector3.ZERO, 14)
		for i: int in 11:
			parts.sphere(0.2 + 0.09 * (i % 3), 0.5, Vector3(x + cos(i * 2.4) * 1.35, 1.6 + i * 0.75, -1.8 + sin(i * 2.4) * 1.35), Color(0.45, 0.8, 0.95), 6)
	return parts.commit()


## Sas : cerclage d'acier boulonné, bande rayée au sol et conduites.
static func airlock_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.35, 0.0), 2.0, 0.9, HULL.darkened(0.12))
	rib(parts, room.outline(-0.75, 0.0), 0.7, 0.3, ORANGE)
	parts.finish = F.METAL
	var path := room.outline(-0.9, 0.0)
	for i: int in range(4, path.size() - 4):
		parts.sphere(0.26, 0.4, Vector3(path[i].x, path[i].y, -0.75), HULL.lightened(0.25), 6)
	for side: float in [-1.0, 1.0]:
		parts.finish = F.PAINT
		var x := side * (room.span + 0.75)
		parts.box(Vector3(1.3, room.wall_height + 0.8, 1.5), Vector3(x, room.wall_height / 2.0, 0), HULL)
		for i: int in 5: # Rayures de danger.
			parts.box(Vector3(1.36, 0.42, 1.56), Vector3(x, 1.5 + 0.84 * i, 0), Color(0.98, 0.66, 0.05) if i % 2 == 0 else Color(0.08, 0.08, 0.1))
	return parts.commit()


## Porte ronde rabattue de chaque côté de l'entrée du sas, volant au centre.
static func airlock_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		var turn := Vector3(PI / 2.0, 0, 0)
		var at := Vector3(side * (room.half + 3.0), 5.2, -1.2)
		parts.cylinder(5.6, 5.6, 1.1, at, HULL, turn, 24)
		parts.cylinder(4.4, 4.0, 0.7, at + Vector3(0, 0, -0.8), ORANGE, turn, 24)
		parts.cylinder(1.7, 1.7, 0.7, at + Vector3(0, 0, -1.2), HULL.lightened(0.12), turn, 16)
		parts.finish = F.METAL
		for i: int in 8:
			var angle := TAU * i / 8.0
			parts.cylinder(0.42, 0.42, 1.5, at + Vector3(cos(angle), sin(angle), 0) * 4.95 + Vector3(0, 0, -0.5), HULL.lightened(0.3), turn, 8)
		parts.finish = F.PAINT
		parts.box(Vector3(2.6, 1.6, 1.4), Vector3(side * (room.half - 0.2), 5.2, -0.8), HULL.darkened(0.2))
	parts.finish = F.LAMP
	for i: int in 7:
		parts.box(Vector3(1.5, 0.5, 0.2), Vector3((i - 3) * 2.1, room.top() - 0.4, -0.9), Color(0.75, 0.06, 0.03) if i % 2 == 0 else Color(0.8, 0.38, 0.02))
	return parts.commit()


## Volant de porte étanche, moyeu à l'origine, axe Z.
static func hatch_wheel(radius: float) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.torus(radius, radius * 0.11, RED, Vector3.ZERO, ACROSS, 20)
	for i: int in 3:
		parts.box(Vector3(radius * 2.0, radius * 0.14, radius * 0.14), Vector3.ZERO, RED.lightened(0.06), Vector3(0, 0, i * PI / 3.0))
	parts.finish = F.METAL
	parts.cylinder(radius * 0.22, radius * 0.22, radius * 0.5, Vector3.ZERO, HULL.lightened(0.2), Vector3(PI / 2.0, 0, 0), 10)
	return parts.commit()


## Mur de conduites et de manomètres ; un volant à poser à (0 ; 3.4 ; 0.4).
static func pipe_wall() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	for i: int in 3:
		parts.cylinder(0.42, 0.42, 9.0, Vector3(0, 1.0 + 2.3 * i, 1.8), [ORANGE, Color(0.12, 0.42, 0.62), Color(0.98, 0.66, 0.05)][i], Vector3(0, 0, PI / 2.0), 10)
	parts.cylinder(0.62, 0.62, 6.4, Vector3(-2.9, 3.2, 1.2), HULL.lightened(0.08), Vector3.ZERO, 12)
	parts.cylinder(0.8, 0.8, 1.6, Vector3(0, 3.4, 1.4), HULL, Vector3(PI / 2.0, 0, 0), 12)
	for i: int in 3:
		var at := Vector3(2.0 + 0.95 * (i - 1), 4.6 + 0.5 * (i % 2), 0.9)
		parts.finish = F.METAL
		parts.torus(0.42, 0.08, HULL.lightened(0.3), at, ACROSS, 14)
		parts.finish = F.LAMP
		parts.cylinder(0.4, 0.4, 0.12, at, Color(0.35, 0.4, 0.4), Vector3(PI / 2.0, 0, 0), 14)
		parts.finish = F.PAINT
		parts.box(Vector3(0.06, 0.34, 0.06), at + Vector3(0.08, 0.08, -0.1), RED, Vector3(0, 0, -0.6 + i * 0.7))
	return parts.commit()


## Vestiaire de plongée : trois scaphandres à casque de cuivre.
static func diving_suits() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.box(Vector3(7.4, 5.4, 0.6), Vector3(0, 2.6, 2.4), HULL.darkened(0.15))
	parts.box(Vector3(7.8, 0.4, 2.2), Vector3(0, 5.4, 1.7), ORANGE)
	for i: int in 3:
		var at := Vector3((i - 1) * 2.4, 0, 1.2)
		parts.finish = F.MATTE
		var cloth := Color(0.72, 0.5, 0.26).darkened(0.08 * i)
		parts.blob(Vector3(0.85, 1.15, 0.6), at + Vector3(0, 2.4, 0), cloth, 0.05)
		for side: float in [-1.0, 1.0]:
			parts.cylinder(0.34, 0.38, 1.5, at + Vector3(side * 0.42, 0.85, 0), cloth.darkened(0.05), Vector3.ZERO, 8)
			parts.cylinder(0.26, 0.24, 1.6, at + Vector3(side * 0.98, 2.3, 0), cloth, Vector3(0, 0, side * 0.2), 8)
			parts.box(Vector3(0.6, 0.36, 1.0), at + Vector3(side * 0.42, 0.18, -0.15), IRON)
		parts.finish = F.METAL
		parts.sphere(0.72, 1.44, at + Vector3(0, 3.95, 0), COPPER, 14)
		parts.torus(0.68, 0.14, BRASS, at + Vector3(0, 3.3, 0), STAND, 14)
		parts.torus(0.38, 0.09, BRASS, at + Vector3(0, 4.0, -0.62), ACROSS, 12)
		parts.finish = F.LAMP
		parts.cylinder(0.36, 0.36, 0.12, at + Vector3(0, 4.0, -0.62), Color(0.04, 0.32, 0.5), Vector3(PI / 2.0, 0, 0), 12)
	return parts.commit()


## Gyrophare : deux faisceaux courts autour d'une verrine rouge, axe Y.
static func beacon() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.cylinder(0.7, 0.7, 0.4, Vector3(0, 0.6, 0), IRON, Vector3.ZERO, 12)
	parts.finish = F.LAMP
	parts.sphere(0.5, 1.0, Vector3.ZERO, Color(0.8, 0.05, 0.02), 10)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.2, 0.7, 1.5, Vector3(side * 1.1, 0, 0), Color(0.6, 0.08, 0.03), Vector3(0, 0, -side * PI / 2.0), 8)
	return parts.commit()


## Sous-marin : couple de coque riveté et passerelle.
static func sub_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.3, 0.0), 0.9, 0.6, RED)
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		var high := room.ceiling_at(room.span + 0.4) - 0.2
		parts.cylinder(0.16, 0.16, high, Vector3(side * (room.span + 0.4), high / 2.0, 0), BRASS, Vector3.ZERO, 8)
	return parts.commit()


## Travée du sous-marin : hublots de chaque côté, dedans et dehors, conduites et lampe grillagée au plafond.
static func sub_bay(room: Interiors.Room, long: float) -> Mesh:
	var parts := begin()
	for side: float in [-1.0, 1.0]:
		for x: float in [room.half - 0.05, room.half + room.thickness + 0.05]:
			for z: float in [-long * 0.25, long * 0.25]:
				parts.finish = F.METAL
				parts.torus(1.25, 0.26, BRASS, Vector3(side * x, 3.9, z), Vector3.ZERO, 16)
				parts.finish = F.LAMP
				parts.cylinder(1.2, 1.2, 0.14, Vector3(side * x, 3.9, z), Color(0.03, 0.42, 0.68) if x < room.half else Color(0.8, 0.5, 0.12), Vector3(0, 0, PI / 2.0), 16)
		parts.finish = F.PAINT
		for i: int in 2:
			var out := room.half * (0.45 + 0.2 * i)
			parts.cylinder(0.26, 0.26, long, Vector3(side * out, room.ceiling_at(out) - 0.7, 0), [ORANGE, Color(0.12, 0.42, 0.62)][i], Vector3(PI / 2.0, 0, 0), 8)
	parts.finish = F.METAL
	parts.cylinder(0.7, 0.9, 0.5, Vector3(0, room.top() - 0.8, 0), BRASS, Vector3.ZERO, 12)
	parts.finish = F.LAMP
	parts.sphere(0.7, 1.0, Vector3(0, room.top() - 1.2, 0), AMBER.darkened(0.1), 10)
	return parts.commit()


## Torpilles dans leur berceau, au nez rouge.
static func torpedoes() -> Mesh:
	var parts := begin(0.1)
	for i: int in 3:
		var at := Vector3(0, 0.9 + (1.5 if i == 2 else 0.0), 0.2 + (0.0 if i == 0 else 1.7 if i == 1 else 0.85))
		parts.finish = F.PAINT
		parts.lathe([Vector2(-3.4, 0.2), Vector2(-3.0, 0.5), Vector2(-2.4, 0.72), Vector2(2.0, 0.72), Vector2(3.0, 0.4), Vector2(3.3, 0.0)], Color(0.2, 0.42, 0.46), at, Vector3.ZERO, 12)
		parts.lathe([Vector2(2.0, 0.74), Vector2(3.0, 0.43), Vector2(3.36, 0.0)], RED, at, Vector3.ZERO, 12)
		parts.finish = F.METAL
		parts.torus(0.6, 0.1, BRASS, at + Vector3(-3.3, 0, 0), Vector3.ZERO, 12)
	parts.finish = F.PAINT
	for x: float in [-2.0, 1.4]:
		parts.box(Vector3(0.5, 3.2, 3.8), Vector3(x, 0.9, 1.0), HULL.darkened(0.2))
	return parts.commit()


## Diesel : bloc vert, cylindres cerclés de laiton ; son culbuteur se pose à (0 ; 4.1 ; 0.8).
static func diesel() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.box(Vector3(7.4, 2.6, 2.8), Vector3(0, 1.2, 0.9), Color(0.1, 0.34, 0.3))
	parts.box(Vector3(7.8, 0.5, 3.2), Vector3(0, 0.1, 0.9), IRON)
	parts.finish = F.METAL
	for i: int in 4:
		parts.cylinder(0.62, 0.62, 1.2, Vector3((i - 1.5) * 1.6, 3.0, 0.8), HULL.lightened(0.15), Vector3.ZERO, 12)
		parts.torus(0.62, 0.1, BRASS, Vector3((i - 1.5) * 1.6, 3.6, 0.8), STAND, 12)
		parts.tube([Vector3((i - 1.5) * 1.6, 2.2, -0.5), Vector3((i - 1.5) * 1.6, 1.4, -0.9), Vector3((i - 1.5) * 1.6 + 0.6, 0.6, -0.8)] as Array[Vector3], 0.14, COPPER, 6, 3)
	return parts.commit()


## Culbuteur du diesel : quatre pistons sur un balancier, axe à l'origine.
static func rocker() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.box(Vector3(5.8, 0.34, 0.4), Vector3(0, 0.9, 0), IRON.lightened(0.2))
	for i: int in 4:
		var x := (i - 1.5) * 1.6
		parts.cylinder(0.4, 0.4, 1.7, Vector3(x, 0.1, 0), BRASS, Vector3.ZERO, 10)
		parts.cylinder(0.54, 0.54, 0.3, Vector3(x, 1.1, 0), COPPER, Vector3.ZERO, 10)
	return parts.commit()


## Poste de pilotage : pupitre, écrans de sonar, périscope et barre.
static func helm() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.box(Vector3(6.8, 1.7, 1.4), Vector3(0, 0.75, 1.4), HULL.darkened(0.1))
	parts.box(Vector3(6.8, 2.6, 0.5), Vector3(0, 2.9, 2.2), HULL)
	parts.finish = F.LAMP
	for i: int in 3:
		var at := Vector3((i - 1) * 2.1, 3.0, 1.9)
		parts.cylinder(0.82, 0.82, 0.12, at, Color(0.02, 0.3, 0.12), Vector3(PI / 2.0, 0, 0), 16)
		parts.box(Vector3(0.7, 0.07, 0.05), at + Vector3(0.3, 0.12, -0.1), Color(0.2, 0.85, 0.35), Vector3(0, 0, 0.5 + i))
		parts.torus(0.5, 0.04, Color(0.1, 0.55, 0.22), at + Vector3(0, 0, -0.08), ACROSS, 14)
		for k: int in 5:
			parts.box(Vector3(0.18, 0.1, 0.18), Vector3((i - 1) * 2.1 + (k - 2) * 0.34, 1.66, 1.2), [RED, Color(0.8, 0.5, 0.02), Color(0.04, 0.5, 0.2)][(i + k) % 3])
	parts.finish = F.METAL
	parts.cylinder(0.3, 0.3, 6.4, Vector3(2.6, 4.4, -0.6), HULL.lightened(0.25), Vector3.ZERO, 10)
	parts.box(Vector3(1.4, 0.34, 0.34), Vector3(2.6, 2.0, -0.6), BRASS)
	return parts.commit()


## Couronne ouverte à chaque bout du sous-marin : collerette rivetée et feux.
static func sub_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	var path := room.outline(room.thickness + 0.5, -2.4)
	rib(parts, path, 2.2, 1.5, RED)
	parts.finish = F.METAL
	for i: int in path.size():
		parts.sphere(0.36, 0.6, Vector3(path[i].x, path[i].y, -1.2), BRASS, 7)
	parts.finish = F.LAMP
	for side: float in [-1.0, 1.0]:
		for i: int in 2:
			var x := side * room.half * (0.62 + 0.22 * i)
			parts.sphere(0.8, 1.0, Vector3(x, room.ceiling_at(absf(x)) + 1.6, -1.4), Color(0.85, 0.66, 0.3), 10)
	return parts.commit()


## Kiosque, périscope et barres de plongée, posés sur le dos du sous-marin.
static func conning_tower() -> Mesh:
	var parts := begin(0.08)
	parts.finish = F.PAINT
	parts.loft([[-7.0, 0.0, 0.6, 2.6], [-5.0, 0.0, 2.6, 3.0], [3.0, 0.0, 2.6, 3.0], [7.0, -0.4, 0.4, 2.2]], RED, Vector3(0, 2.2, 0), Vector3.ZERO, 3.0, 14, 3)
	parts.box(Vector3(13.0, 0.4, 2.6), Vector3(0, 2.6, -1.0), RED.darkened(0.12))
	parts.box(Vector3(4.2, 0.6, 7.0), Vector3(0, 5.0, -0.6), CREAM)
	parts.finish = F.METAL
	parts.cylinder(0.3, 0.3, 6.0, Vector3(0, 7.6, -1.6), HULL.lightened(0.2), Vector3.ZERO, 8)
	parts.box(Vector3(0.7, 0.8, 1.5), Vector3(0, 10.6, -1.9), HULL.lightened(0.2))
	parts.cylinder(0.12, 0.05, 7.0, Vector3(0.9, 8.2, 1.4), HULL, Vector3.ZERO, 6)
	parts.finish = F.LAMP
	for side: float in [-1.0, 1.0]:
		for z: float in [-3.0, -0.6, 1.8]:
			parts.sphere(0.5, 1.0, Vector3(side * 2.4, 3.2, z), AMBER.darkened(0.1), 8)
	return parts.commit()


## Hélice à cinq pales, moyeu à l'origine, axe Z.
static func propeller(radius: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	for i: int in 5:
		var angle := TAU * i / 5.0
		parts.box(Vector3(radius * 0.82, radius * 0.42, 0.16), Vector3(cos(angle), sin(angle), 0) * radius * 0.56, BRASS, Vector3(0.5, 0, angle))
	parts.lathe([Vector2(-1.2, 0.0), Vector2(-0.7, radius * 0.18), Vector2(0.7, radius * 0.2), Vector2(0.9, 0.0)], BRASS.lightened(0.1), Vector3.ZERO, ACROSS, 12)
	return parts.commit()


## Cratère du puits : bourrelet de roche, eau qui luit et fumeurs.
static func deep_well() -> Mesh:
	var parts := begin(0.2)
	parts.lathe([Vector2(-1.0, 21.0), Vector2(1.6, 18.6), Vector2(2.8, 16.4), Vector2(2.2, 14.6), Vector2(-0.4, 13.6)], ROCK.lightened(0.05), Vector3.ZERO, STAND, 22)
	parts.finish = F.LAMP
	parts.shade = 0.0
	parts.cylinder(14.2, 14.2, 0.3, Vector3(0, 0.9, 0), Color(0.0, 0.34, 0.52), Vector3.ZERO, 26)
	for ring: int in 3:
		parts.torus(12.0 - 3.6 * ring, 0.22, Color(0.12, 0.62, 0.72), Vector3(0, 1.1, 0), STAND, 26)
	for i: int in 14:
		var angle := i * 2.4
		var tall := 2.0 + 2.6 * fposmod(i * 0.618, 1.0)
		parts.cylinder(0.7, 0.0, tall, Vector3(cos(angle) * 16.6, 2.4 + tall / 2.0, sin(angle) * 16.6), [JELLY, Color(0.02, 0.4, 0.6), Color(0.65, 0.12, 0.36)][i % 3], Vector3(sin(angle) * 0.25, 0, -cos(angle) * 0.25), 5)
	return parts.commit()


## Bassin d'eau lumineuse au pied de la paroi, cerné de champignons de mer.
static func glow_pool(color: Color) -> Mesh:
	var parts := begin(0.2)
	for i: int in 7:
		var angle := TAU * i / 7.0
		parts.blob(Vector3(1.0, 0.7, 0.8), Vector3(cos(angle) * 2.9, 0.2, 0.4 + sin(angle) * 1.8), ROCK.lightened(0.04 * (i % 3)), 0.2, 7, 4, i)
	parts.finish = F.LAMP
	parts.shade = 0.0
	parts.cylinder(2.6, 2.6, 0.2, Vector3(0, 0.4, 0.4), color, Vector3.ZERO, 14)
	for i: int in 5:
		var x := (i - 2) * 1.15
		var tall := 1.1 + 1.5 * fposmod(i * 0.62, 1.0)
		parts.cylinder(0.14, 0.1, tall, Vector3(x, tall / 2.0, 2.2), color.lightened(0.2), Vector3.ZERO, 6)
		parts.lathe([Vector2(tall - 0.2, 0.0), Vector2(tall - 0.1, 0.75), Vector2(tall + 0.16, 0.6), Vector2(tall + 0.4, 0.0)], color.lerp(VIOLET.darkened(0.3), 0.5), Vector3(x, 0, 2.2), STAND, 9)
	return parts.commit()


## Cheminée à bulles : colonne de roche percée, bulles qui montent jusqu'à la voûte.
static func bubble_chimney() -> Mesh:
	var parts := begin(0.2)
	parts.lathe([Vector2(-0.4, 2.5), Vector2(1.4, 1.9), Vector2(3.0, 1.2), Vector2(3.4, 1.3), Vector2(3.4, 0.8), Vector2(2.6, 0.0)], ROCK.lightened(0.05), Vector3(0, 0, 1.0), STAND, 10)
	parts.finish = F.LAMP
	parts.shade = 0.0
	parts.torus(1.1, 0.18, Color(0.02, 0.5, 0.62), Vector3(0, 3.4, 1.0), STAND, 12)
	for i: int in 6:
		parts.sphere(0.28, 0.5, Vector3(cos(i * 1.05) * 1.75, 0.9 + 0.3 * i, 1.0 + sin(i * 1.05) * 1.75), Color(0.02, 0.45, 0.6), 6)
	parts.finish = F.ICE
	parts.sway = 0.3
	for i: int in 10:
		parts.sphere(0.2 + 0.2 * fposmod(i * 0.618, 1.0), 0.7, Vector3(sin(i * 2.4) * 0.7, 3.9 + i * 0.75, 1.0 + cos(i * 2.4) * 0.7), Color(0.8, 0.95, 1.0), 7)
	return parts.commit()


## Pointes de cristal bleu pendues à la voûte, origine au plafond.
static func roof_spikes() -> Mesh:
	var parts := begin(0.1)
	for i: int in 6:
		var angle := i * 2.4
		var tall := 1.4 + 1.6 * fposmod(i * 0.618, 1.0)
		parts.finish = F.LAMP if i % 3 == 0 else F.MATTE
		parts.cylinder(0.05, 0.6, tall, Vector3(cos(angle) * 1.5, -tall / 2.0 + 0.3, sin(angle) * 1.5), Color(0.02, 0.36, 0.55) if i % 3 == 0 else ROCK.lightened(0.05), Vector3.ZERO, 6)
	return parts.commit()


## Bouche de la grotte : gueule de baudroie aux dents pâles, son leurre pendu devant.
static func angler_mouth(half: float, height: float) -> Mesh:
	var parts := begin(0.15)
	var skin := Color(0.2, 0.3, 0.46)
	var path := vault(half + 1.6, height + 1.2, 0.0, -0.5, 18, 2.0)
	rib(parts, path, 3.4, 3.0, skin)
	for i: int in range(3, path.size() - 3): # Dents.
		var out := Vector2(path[i].x, path[i].y - 3.0).normalized()
		var tall := 1.5 + 0.5 * (i % 2)
		var reach := path[i] - out * (1.2 + tall / 2.0)
		if reach.y > 4.4:
			parts.cylinder(0.42, 0.0, tall, Vector3(reach.x, reach.y, -1.0), IVORY, Vector3(0, 0, atan2(-out.y, -out.x) - PI / 2.0), 6)
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * half * 0.62, height + 3.2, -1.0)
		parts.blob(Vector3(2.6, 2.4, 2.4), eye, skin.lightened(0.06), 0.05)
		parts.finish = F.LAMP
		parts.sphere(1.5, 2.6, eye + Vector3(0, 0, -1.4), Color(0.72, 0.6, 0.1), 14)
		parts.finish = F.MATTE
		parts.sphere(0.6, 1.5, eye + Vector3(0, 0, -2.6), Color(0.02, 0.02, 0.05), 10)
		plate(parts, PackedVector2Array([Vector2(0, -2.6), Vector2(side * 5.4, -4.0), Vector2(side * 4.4, -0.6), Vector2(side * 5.8, 2.6), Vector2(side * 2.0, 2.2)]), 0.5, Vector3(side * (half + 2.6), 5.4, 0.6), JELLY.darkened(0.35))
	parts.blob(Vector3(half * 0.55, 3.6, 5.0), Vector3(0, height + 3.4, 2.4), skin, 0.08, 12, 7)
	parts.tube([Vector3(0, height + 6.4, 0.6), Vector3(0, height + 9.0, -3.0), Vector3(0, height + 7.4, -6.6), Vector3(0, height + 4.8, -7.4)] as Array[Vector3], 0.26, skin.lightened(0.1), 7, 4)
	parts.finish = F.LAMP
	parts.sphere(1.1, 2.2, Vector3(0, height + 4.0, -7.5), Color(0.1, 0.75, 0.8), 12)
	return parts.commit()


## Temple englouti : colonnes cannelées et entablement, une algue autour d'une colonne sur deux.
static func temple_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.95)
		_column(parts, Vector3(x, 0, 0), 0.85, room.wall_height - 0.6)
		parts.box(Vector3(room.aisle, 0.8, 1.1), Vector3(side * (room.span + room.half) / 2.0, room.wall_height - 0.2, 0), MARBLE.darkened(0.1))
		beam(parts, Vector3(side * room.half * 0.96, room.wall_height + 0.2, 0), Vector3(0, room.top() - 0.4, 0), 0.7, MARBLE.darkened(0.14))
		parts.finish = F.LAMP
		parts.sphere(0.45, 0.8, Vector3(x - side * 0.85, 3.2, -0.6), [Color(0.7, 0.14, 0.36), Color(0.02, 0.45, 0.6)][0 if side > 0.0 else 1], 7)
		parts.finish = F.MATTE
	parts.box(Vector3(room.span * 2.0 + 2.0, 0.8, 1.0), Vector3(0, room.wall_height + 0.1, 0), MARBLE.darkened(0.06))
	return parts.commit()


static func _column(parts: PartMesh, at: Vector3, radius: float, tall: float) -> void:
	parts.box(Vector3(radius * 2.9, 0.6, radius * 2.9), at + Vector3(0, 0.2, 0), MARBLE.darkened(0.12))
	parts.cylinder(radius, radius * 0.84, tall - 1.2, at + Vector3(0, tall / 2.0 - 0.1, 0), MARBLE, Vector3.ZERO, 12)
	for i: int in 8:
		var angle := TAU * i / 8.0
		parts.box(Vector3(0.16, tall - 1.4, 0.16), at + Vector3(cos(angle) * radius * 0.94, tall / 2.0 - 0.1, sin(angle) * radius * 0.94), MARBLE.lightened(0.12), Vector3(0, -angle, 0))
	parts.finish = F.METAL
	parts.torus(radius * 0.95, 0.16, GOLD, at + Vector3(0, tall - 0.9, 0), STAND, 12)
	parts.finish = F.MATTE
	parts.box(Vector3(radius * 2.7, 0.6, radius * 2.7), at + Vector3(0, tall - 0.3, 0), MARBLE.lightened(0.08))


## Gardien au trident, à demi pris dans le corail.
static func sea_guardian() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(3.2, 1.6, 2.6), Vector3(0, 0.6, 0.9), MARBLE.darkened(0.2))
	parts.lathe([Vector2(1.4, 1.1), Vector2(2.2, 0.95), Vector2(3.4, 0.7), Vector2(4.6, 0.95), Vector2(5.3, 0.6), Vector2(5.5, 0.0)], MARBLE.lightened(0.1), Vector3(0, 0, 0.9), STAND, 12)
	parts.sphere(0.6, 1.3, Vector3(0, 6.1, 0.9), MARBLE.lightened(0.16), 10)
	parts.blob(Vector3(0.5, 0.75, 0.4), Vector3(0, 5.6, 0.45), MARBLE, 0.12)
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(side * 0.85, 5.0, 0.9), Vector3(side * 1.6, 4.0, 0.6), Vector3(side * 1.7, 4.4, -0.2)] as Array[Vector3], 0.26, MARBLE.lightened(0.08), 7, 3)
	parts.finish = F.METAL
	parts.cylinder(0.12, 0.12, 6.6, Vector3(1.7, 4.0, -0.3), GOLD, Vector3.ZERO, 7)
	for i: int in 3:
		parts.cylinder(0.13, 0.0, 1.6, Vector3(1.7 + (i - 1) * 0.55, 8.0, -0.3), GOLD, Vector3.ZERO, 6)
	parts.box(Vector3(1.4, 0.2, 0.2), Vector3(1.7, 7.2, -0.3), GOLD)
	for i: int in 5:
		parts.cylinder(0.16, 0.0, 0.7, Vector3((i - 2) * 0.24, 6.9, 0.9), GOLD, Vector3(0, 0, -(i - 2) * 0.2), 5)
	parts.join(shelves(Color(0.65, 0.12, 0.36)), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.6), Vector3(-2.4, 0, 0.4)))
	return parts.commit()


## Trésor du temple : amphores, coquillage géant et sa perle.
static func giant_shell() -> Mesh:
	var parts := begin(0.1)
	for layer: int in 2:
		var turn := Basis(Vector3.RIGHT, -0.12 if layer == 0 else -1.15)
		for i: int in 9:
			var angle := lerpf(-1.15, 1.15, i / 8.0)
			var tip := turn * Vector3(sin(angle) * 3.0, 0, -cos(angle) * 3.0)
			parts.tube([Vector3(0, 0.7, 1.9), Vector3(0, 0.7, 1.9) + tip * 0.6 + Vector3.UP * (0.35 if layer else -0.3), Vector3(0, 0.7, 1.9) + tip] as Array[Vector3], 0.44, Color(0.86, 0.56, 0.6).lightened(0.08 * (i % 2)), 6, 3)
	parts.finish = F.LAMP
	parts.sphere(0.8, 1.6, Vector3(0, 1.7, 0.4), Color(0.62, 0.66, 0.72), 14)
	parts.finish = F.MATTE
	for side: float in [-1.0, 1.0]:
		parts.lathe([Vector2(0, 0.3), Vector2(0.3, 0.45), Vector2(1.3, 0.85), Vector2(2.0, 0.4), Vector2(2.4, 0.34), Vector2(2.5, 0.55), Vector2(2.6, 0.0)], Color(0.7, 0.36, 0.2), Vector3(side * 3.6, 0, 1.4), STAND, 12)
	return parts.commit()


## Fronton du temple : six colonnes d'angle, coquille d'or et acrotères.
static func temple_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	for side: float in [-1.0, 1.0]:
		for i: int in 2:
			_column(parts, Vector3(side * (room.span + 1.9 + i * 3.6), 0, -2.6), 1.05, room.wall_height)
		beam(parts, Vector3(side * (room.half + 1.8), room.wall_height + 1.3, -1.8), Vector3(0, room.top() + 1.7, -1.8), 1.1, MARBLE.lightened(0.1))
		parts.finish = F.METAL
		parts.cylinder(0.8, 0.0, 2.6, Vector3(side * (room.half + 1.4), room.wall_height + 2.9, -1.8), GOLD, Vector3.ZERO, 5)
		parts.finish = F.MATTE
	parts.box(Vector3(room.half * 2.0 + 4.0, 1.4, 3.6), Vector3(0, room.wall_height + 0.6, -1.9), MARBLE)
	parts.finish = F.METAL
	for i: int in 7: # Coquille rayonnante.
		var angle := lerpf(0.35, PI - 0.35, i / 6.0)
		beam(parts, Vector3(0, room.wall_height + 1.5, -2.4), Vector3(cos(angle) * 2.8, room.wall_height + 1.5 + sin(angle) * 2.8, -2.4), 0.55, GOLD.lightened(0.08 * (i % 2)))
	parts.cylinder(0.9, 0.0, 3.0, Vector3(0, room.top() + 3.0, -1.8), GOLD, Vector3.ZERO, 5)
	parts.finish = F.MATTE
	return parts.commit()
