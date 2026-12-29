class_name CathedraleModels
extends ThemeModels
## Cathédrale au clair de lune : arcs ajourés, lustres, rosace, grandes orgues, vitraux et toits de la ville.

const STONE := Color(0.46, 0.37, 0.48)
const DARK := Color(0.27, 0.22, 0.34)
const SLATE := Color(0.18, 0.18, 0.32)
const ROSE := Color(1.0, 0.32, 0.78)
const VIOLET := Color(0.62, 0.28, 1.0)
const CANDLE := Color(1.0, 0.78, 0.4)
const DRAPE := Color(0.62, 0.04, 0.12)


## Arc gothique ajouré qui enjambe la route, avec tentures et lustre suspendu.
static func nave_arch(half: float) -> Mesh:
	var parts := begin(0.12)
	var h := 13.0
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(2.6, 7.2, 2.6), Vector3(side * (half + 1.4), 3.0, 0), STONE)
		parts.box(Vector3(3.2, 0.7, 3.2), Vector3(side * (half + 1.4), 6.7, 0), STONE.lightened(0.15))
		parts.box(Vector3(3.2, 1.0, 3.2), Vector3(side * (half + 1.4), 0.1, 0), STONE.lightened(0.05))
		parts.finish = F.METAL
		parts.cylinder(0.5, 0.0, 2.6, Vector3(side * (half + 1.4), 15.6, 0), GOLD, Vector3.ZERO, 6)
		parts.finish = F.MATTE
		parts.box(Vector3(1.5, 8.4, 1.5), Vector3(side * (half + 1.4), 10.6, 0), DARK)
		parts.sway = 0.03
		for i: int in 3: # Tenture à plis.
			parts.loft([[-3.6, 0.0, 0.42, 0.22], [0.0, 0.1, 0.3, 0.2], [3.3, 0.0, 0.5, 0.3]], DRAPE.lightened(0.05 * (i % 2)), Vector3(side * (half + 0.8 + i * 0.62), 3.1, -1.75), Vector3(PI / 2.0, 0, 0), 2.4, 7)
		parts.sway = 0.0
		parts.finish = F.METAL
		parts.box(Vector3(2.4, 0.2, 0.7), Vector3(side * (half + 1.4), 6.35, -1.8), GOLD)
		parts.finish = F.MATTE
	var outer := vault(half + 0.6, h + 1.6, 0.35, 6.6, 20, 7.0)
	var inner := vault(half - 0.6, h - 0.7, 0.35, 6.6, 20, 7.0)
	rib(parts, outer, 1.7, 0.7, STONE.lightened(0.06))
	rib(parts, inner, 1.7, 0.7, STONE.lightened(0.06))
	for i: int in range(3, 19): # Quatre-feuilles entre les deux nervures.
		var at := outer[i].lerp(inner[i], 0.5)
		parts.torus(0.52, 0.13, STONE.lightened(0.18), Vector3(at.x, at.y, 0), ACROSS, 8)
	_chandelier(parts, Vector3(0, h - 5.6, 0), 1.9, 4.2)
	return parts.commit()


static func _chandelier(parts: PartMesh, at: Vector3, radius: float, chain: float) -> void:
	parts.finish = F.METAL
	parts.lathe([Vector2(-0.16, radius), Vector2(0.24, radius * 1.05), Vector2(0.24, radius * 0.9), Vector2(-0.16, radius * 0.86)], Color(0.5, 0.36, 0.2), at, STAND, 16)
	for i: int in 4:
		var angle := TAU * (i + 0.5) / 4.0
		parts.tube([at + Vector3(cos(angle) * radius, 0.2, sin(angle) * radius), at + Vector3(0, chain, 0)] as Array[Vector3], 0.06, Color(0.4, 0.3, 0.2), 4, 1)
	parts.sphere(0.2, 0.5, at + Vector3(0, -1.15, 0), GOLD, 8)
	parts.finish = F.LAMP
	parts.lathe([Vector2(-1.0, 0.25), Vector2(-0.62, radius * 0.62), Vector2(-0.1, radius * 0.88)], ROSE, at, STAND, 12)
	for i: int in 8:
		var angle := TAU * i / 8.0
		var foot := at + Vector3(cos(angle) * radius, 0.24, sin(angle) * radius)
		parts.finish = F.MATTE
		parts.cylinder(0.1, 0.1, 0.6, foot + Vector3.UP * 0.3, IVORY, Vector3.ZERO, 6)
		parts.finish = F.LAMP
		parts.cylinder(0.12, 0.0, 0.42, foot + Vector3.UP * 0.8, CANDLE, Vector3.ZERO, 5)


## Façade : rosace géante, deux buffets d'orgue, vitraux et flèches. Environ 60 m de large, face vers -Z.
static func facade() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(30, 40, 12), Vector3(0, 19, 7), DARK)
	gable(parts, Vector3(40, 15, 31), Vector3(0, 39, 20), SLATE, PI / 2.0)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(13, 30, 12), Vector3(side * 21, 14, 8), DARK.lightened(0.04))
		parts.box(Vector3(5, 52, 5), Vector3(side * 15.5, 25, 2.6), STONE)
		parts.finish = F.PAINT
		parts.cylinder(4.0, 0.0, 19.0, Vector3(side * 15.5, 60, 2.6), SLATE, Vector3(0, PI / 4.0, 0), 4)
		parts.finish = F.METAL
		parts.cylinder(0.5, 0.0, 4.0, Vector3(side * 15.5, 70.6, 2.6), GOLD, Vector3.ZERO, 6)
		parts.finish = F.PAINT
		parts.cylinder(9.0, 0.0, 14.0, Vector3(side * 21, 36, 8), SLATE, Vector3(0, PI / 4.0, 0), 4)
		parts.finish = F.MATTE
		_window(parts, Vector3(side * 23, 13, 1.8), 2.2, 13.0, ROSE if side > 0.0 else VIOLET)
		# Tuyaux d'orgue, du plus court au plus long vers le centre.
		parts.finish = F.METAL
		for i: int in 8:
			var tall := 15.0 - 1.35 * i
			var x := side * (5.2 + i * 1.15)
			parts.cylinder(0.5, 0.5, tall, Vector3(x, 5.6 + tall / 2.0, -1.0 + 0.12 * i), GOLD.lightened(0.05 * (i % 2)), Vector3.ZERO, 10)
			parts.cylinder(0.12, 0.5, 1.5, Vector3(x, 4.9, -1.0 + 0.12 * i), Color(0.5, 0.46, 0.5), Vector3.ZERO, 10)
			parts.lathe([Vector2(tall + 5.5, 0.6), Vector2(tall + 5.9, 0.6)], GOLD.lightened(0.3), Vector3(x, 0, -1.0 + 0.12 * i), STAND, 10)
		parts.finish = F.MATTE
	parts.box(Vector3(30, 4.6, 5), Vector3(0, 2.0, -0.6), STONE.darkened(0.1))
	parts.finish = F.METAL
	parts.box(Vector3(30.6, 0.5, 5.4), Vector3(0, 4.4, -0.6), GOLD)
	_rose(parts, Vector3(0, 25, 0.6), 9.2)
	parts.finish = F.METAL
	plate(parts, star(9, 1.4, 3.0), 0.8, Vector3(0, 8.4, -1.4), GOLD)
	_window(parts, Vector3(0, 0.6, -3.4), 2.6, 5.4, CANDLE)
	return parts.commit()


static func _rose(parts: PartMesh, at: Vector3, radius: float) -> void:
	parts.finish = F.MATTE
	parts.torus(radius, 1.0, STONE.lightened(0.12), at, ACROSS, 32)
	parts.torus(radius * 0.36, 0.4, STONE.lightened(0.2), at + Vector3(0, 0, -0.3), ACROSS, 20)
	parts.finish = F.LAMP
	plate(parts, star(16, radius * 0.92, radius * 0.98), 0.2, at + Vector3(0, 0, 0.3), VIOLET.darkened(0.35))
	for i: int in 12:
		var angle := TAU * i / 12.0
		var out := Vector3(cos(angle), sin(angle), 0)
		parts.finish = F.LAMP
		plate(parts, _petal(radius * 0.52, radius * 0.17), 0.3, at + out * radius * 0.42 + Vector3(0, 0, -0.1), ROSE if i % 2 == 0 else VIOLET.lightened(0.15), Vector3(0, 0, angle - PI / 2.0))
		plate(parts, star(12, radius * 0.075, radius * 0.1), 0.3, at + Vector3(cos(angle + PI / 12.0), sin(angle + PI / 12.0), 0) * radius * 0.83 + Vector3(0, 0, -0.1), Color(1.0, 0.75, 0.95))
		parts.finish = F.MATTE
		parts.box(Vector3(radius * 0.62, 0.26, 0.5), at + Vector3(cos(angle + PI / 12.0), sin(angle + PI / 12.0), 0) * radius * 0.66 + Vector3(0, 0, -0.2), STONE.lightened(0.2), Vector3(0, 0, angle + PI / 12.0))
	parts.finish = F.LAMP
	plate(parts, blossom(radius * 0.32), 0.3, at + Vector3(0, 0, -0.3), Color(1.0, 0.6, 0.9))
	plate(parts, star(12, radius * 0.08, radius * 0.1), 0.4, at + Vector3(0, 0, -0.4), CANDLE)
	parts.finish = F.MATTE


static func _petal(length: float, width: float) -> PackedVector2Array:
	var outline: PackedVector2Array = []
	for i: int in 14:
		var t := TAU * i / 14.0
		outline.append(Vector2(cos(t) * width * (0.75 + 0.35 * sin(t)), sin(t) * length * 0.5 + length * 0.3))
	return outline


## Fenêtre en ogive : vitrage lumineux, meneaux de pierre.
static func _window(parts: PartMesh, at: Vector3, half: float, height: float, glass: Color) -> void:
	var outline: PackedVector2Array = [Vector2(-half, 0), Vector2(half, 0), Vector2(half, height * 0.66), Vector2(half * 0.55, height * 0.88), Vector2(0, height), Vector2(-half * 0.55, height * 0.88), Vector2(-half, height * 0.66)]
	var center := Vector2(0, height * 0.5)
	for i: int in outline.size():
		outline[i] -= center
	parts.finish = F.LAMP
	plate(parts, outline, 0.3, at + Vector3(0, center.y, 0), glass)
	parts.finish = F.MATTE
	for x: float in [-half, 0.0, half]:
		parts.box(Vector3(0.3, height * (0.68 if x != 0.0 else 0.98), 0.5), at + Vector3(x, height * (0.34 if x != 0.0 else 0.49), -0.1), STONE.lightened(0.15))
	for i: int in 4:
		parts.box(Vector3(half * 2.0, 0.18, 0.45), at + Vector3(0, height * (0.12 + 0.18 * i), -0.1), STONE.lightened(0.1))


## Pan de mur à vitrail et contrefort, pour border la nef.
static func bay_wall(glass: Color) -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(9.0, 15.0, 1.6), Vector3(0, 7.0, 0.9), DARK)
	parts.box(Vector3(1.6, 17.0, 3.2), Vector3(-4.5, 8.0, 0.4), STONE)
	parts.finish = F.METAL
	parts.cylinder(0.7, 0.0, 3.0, Vector3(-4.5, 18.0, 0.4), GOLD, Vector3.ZERO, 4)
	parts.finish = F.MATTE
	_window(parts, Vector3(0.4, 2.0, 0.0), 2.4, 11.0, glass)
	gable(parts, Vector3(9.4, 2.6, 2.8), Vector3(0, 14.4, 0.9), SLATE)
	return parts.commit()


## Maison de la ville basse : pignon pointu, fenêtres allumées.
static func town_house(height: float) -> Mesh:
	var parts := begin()
	parts.finish = F.FACADE
	parts.box(Vector3(9.0, height, 8.0), Vector3(0, height / 2.0 - 0.5, 0), Color(0.3, 0.25, 0.4))
	parts.finish = F.MATTE
	gable(parts, Vector3(9.6, 6.5, 9.4), Vector3(0, height - 0.6, 0), SLATE)
	parts.box(Vector3(1.2, 4.0, 1.2), Vector3(2.8, height + 4.4, 1.4), DARK)
	return parts.commit()


## Dôme et clochers de l'horizon.
static func dome() -> Mesh:
	var parts := begin()
	parts.finish = F.FACADE
	parts.cylinder(13.0, 13.0, 26.0, Vector3(0, 12, 0), Color(0.28, 0.23, 0.4), Vector3.ZERO, 12)
	parts.finish = F.PAINT
	parts.lathe([Vector2(25.0, 14.2), Vector2(30.0, 13.0), Vector2(36.0, 9.0), Vector2(40.0, 3.0), Vector2(44.0, 2.4), Vector2(52.0, 0.0)], SLATE, Vector3.ZERO, STAND, 16)
	for i: int in 4:
		var angle := TAU * (i + 0.5) / 4.0
		var at := Vector3(cos(angle), 0, sin(angle)) * 19.0
		parts.finish = F.FACADE
		parts.box(Vector3(5, 28, 5), at + Vector3.UP * 13.0, Color(0.28, 0.23, 0.4))
		parts.finish = F.PAINT
		parts.cylinder(4.2, 0.0, 14.0, at + Vector3.UP * 34.0, SLATE, Vector3(0, PI / 4.0, 0), 4)
	return parts.commit()


static func candelabrum() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.lathe([Vector2(-0.2, 0.7), Vector2(0.15, 0.6), Vector2(0.4, 0.14), Vector2(3.4, 0.12)], Color(0.55, 0.4, 0.22), Vector3.ZERO, STAND, 8)
	for i: int in 5:
		var x := (i - 2) * 0.62
		var y := 3.5 + 0.4 * absf(i - 2.0) * -1.0 + 0.6
		parts.finish = F.METAL
		parts.tube([Vector3(0, 2.7, 0), Vector3(x * 0.7, 2.6, 0), Vector3(x, y, 0)] as Array[Vector3], 0.07, GOLD, 5, 2)
		parts.finish = F.MATTE
		parts.cylinder(0.11, 0.11, 0.6, Vector3(x, y + 0.3, 0), IVORY, Vector3.ZERO, 6)
		parts.finish = F.LAMP
		parts.cylinder(0.13, 0.0, 0.45, Vector3(x, y + 0.8, 0), CANDLE, Vector3.ZERO, 5)
	return parts.commit()


## Beffroi ajouré, ouvert sur ses cloches. Rayon au sol : 24 m, cloches à suspendre à 31 m.
static func belfry() -> Mesh:
	var parts := begin(0.12)
	const HALF := 13.0
	parts.box(Vector3(34, 6, 34), Vector3(0, 2, 0), DARK)
	parts.box(Vector3(31, 1.2, 31), Vector3(0, 5.4, 0), STONE.lightened(0.1))
	for x: float in [-HALF, HALF]:
		for z: float in [-HALF, HALF]:
			parts.box(Vector3(4.6, 38, 4.6), Vector3(x, 22, z), STONE)
			parts.box(Vector3(5.6, 1.0, 5.6), Vector3(x, 18, z), STONE.lightened(0.15))
			parts.box(Vector3(5.6, 1.2, 5.6), Vector3(x, 40.8, z), STONE.lightened(0.15))
			parts.cylinder(2.7, 0.1, 13.0, Vector3(x, 48, z), SLATE, Vector3(0, PI / 4.0, 0), 4)
			parts.finish = F.METAL
			parts.sphere(0.6, 1.2, Vector3(x, 54.8, z), GOLD, 8)
			parts.finish = F.MATTE
	for turn: int in 4:
		var side := begin(0.1)
		var basis := Basis(Vector3.UP, turn * PI / 2.0)
		rib(side, vault(HALF - 2.0, 33.0, 0.6, 5.5, 18, 20.0), 2.4, 1.4, STONE.lightened(0.05), -HALF)
		rib(side, vault(HALF - 4.4, 29.6, 0.6, 5.5, 18, 18.0), 1.2, 0.5, STONE.lightened(0.14), -HALF)
		side.box(Vector3(22, 6.4, 2.2), Vector3(0, 37.6, -HALF), STONE)
		side.finish = F.LAMP
		for i: int in 7:
			side.box(Vector3(1.3, 3.8, 0.3), Vector3((i - 3) * 2.8, 37.4, -HALF - 1.1), VIOLET if i % 2 else ROSE)
		side.torus(3.4, 0.35, CANDLE, Vector3(0, 45.6, -11.2), ACROSS, 24)
		side.cylinder(3.2, 3.2, 0.3, Vector3(0, 45.6, -11.1), Color(0.95, 0.9, 1.0), Vector3(PI / 2.0, 0, 0), 24) # Cadran.
		side.finish = F.METAL
		side.box(Vector3(0.3, 2.6, 0.2), Vector3(0, 46.6, -11.4), DARK)
		side.box(Vector3(1.9, 0.3, 0.2), Vector3(0.8, 45.6, -11.4), DARK)
		parts.join(side.commit(), Transform3D(basis))
	parts.cylinder(17.0, 0.3, 34.0, Vector3(0, 58, 0), SLATE, Vector3(0, PI / 4.0, 0), 4)
	parts.finish = F.METAL
	parts.cylinder(0.5, 0.05, 9.0, Vector3(0, 78, 0), GOLD, Vector3.ZERO, 6)
	parts.box(Vector3(30, 1.4, 1.4), Vector3(0, 31.6, 0), IRON)
	return parts.commit()


## Cloche de bronze suspendue à l'origine. `size` : hauteur (m).
static func bell(size: float = 9.0) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	var bronze := Color(0.78, 0.5, 0.24)
	var profile: PackedVector2Array = []
	for point: Vector2 in [Vector2(-0.12, 0.0), Vector2(-0.14, 0.14), Vector2(-0.24, 0.24), Vector2(-0.5, 0.29), Vector2(-0.8, 0.37), Vector2(-1.0, 0.52), Vector2(-1.0, 0.46), Vector2(-0.7, 0.3), Vector2(-0.3, 0.2)]:
		profile.append(point * size)
	parts.lathe(profile, bronze, Vector3.ZERO, STAND, 24)
	for y: float in [0.3, 0.82]:
		parts.torus(size * (0.27 if y < 0.5 else 0.39), size * 0.018, GOLD, Vector3(0, -y * size, 0), STAND, 24)
	parts.cylinder(size * 0.04, size * 0.03, size * 0.8, Vector3(0, -size * 0.6, 0), IRON, Vector3.ZERO, 6)
	parts.sphere(size * 0.09, size * 0.18, Vector3(0, -size * 1.02, 0), IRON, 10)
	parts.box(Vector3(size * 0.2, size * 0.14, size * 0.12), Vector3(0, -size * 0.06, 0), IRON)
	return parts.commit()


## Encensoir géant au bout de sa chaîne, suspendu à l'origine, 10,6 m plus bas.
static func censer() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	for i: int in 10:
		parts.torus(0.34, 0.1, IRON.lightened(0.15), Vector3(0, -0.4 - i * 0.78, 0), ACROSS if i % 2 else Vector3.ZERO, 8)
	for i: int in 3:
		var angle := TAU * i / 3.0
		beam(parts, Vector3(0, -7.8, 0), Vector3(cos(angle) * 1.5, -9.4, sin(angle) * 1.5), 0.14, GOLD)
	parts.lathe([Vector2(-11.0, 0.0), Vector2(-10.8, 0.9), Vector2(-10.1, 1.6), Vector2(-9.5, 1.7), Vector2(-9.3, 1.5), Vector2(-8.6, 0.9), Vector2(-8.0, 0.2)], GOLD, Vector3.ZERO, STAND, 16)
	parts.finish = F.LAMP
	for i: int in 8:
		var angle := TAU * i / 8.0
		parts.sphere(0.3, 0.7, Vector3(cos(angle) * 1.5, -9.9, sin(angle) * 1.5), ROSE if i % 2 else CANDLE, 6)
	return parts.commit()


# --- Salles traversées par la route

const WALNUT := Color(0.36, 0.2, 0.14)
const GHOST := Color(0.18, 0.62, 0.66)


## Nef : colonnes, doubleau de la voûte et longues tentures rouges devant les bas-côtés.
static func nave_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	parts.join(Interiors.stone_frame(room, STONE.lightened(0.12), GOLD, 0.75), Transform3D.IDENTITY)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 1.7)
		var high := room.wall_height - 1.4
		parts.finish = F.METAL
		parts.cylinder(0.1, 0.1, 2.6, Vector3(x + side * 0.9, high + 0.1, -0.5), GOLD, Vector3(0, 0, PI / 2.0), 6)
		parts.finish = F.MATTE
		parts.sway = 0.02
		for i: int in 3:
			parts.box(Vector3(0.72, 5.6, 0.16 + 0.1 * (i % 2)), Vector3(x + side * (0.2 + i * 0.7), high - 2.8, -0.5), DRAPE.lightened(0.06 * (i % 2)))
		parts.finish = F.METAL
		parts.box(Vector3(2.2, 0.34, 0.3), Vector3(x + side * 0.9, high - 5.6, -0.5), GOLD)
		parts.sway = 0.0
		plate(parts, blossom(0.62), 0.12, Vector3(x + side * 0.9, high - 2.6, -0.68), GOLD)
		parts.finish = F.MATTE
	return parts.commit()


## Lustre pendu au faîte, assez haut pour les plus grands sauts.
static func hall_lustre(room: Interiors.Room, height: float, radius: float) -> Mesh:
	var parts := begin()
	_chandelier(parts, Vector3(0, height, 0), radius, room.top() - height - 0.3)
	return parts.commit()


## Travée de la nef : le lustre, et de chaque côté un vitrail en ogive vu du dedans et du dehors.
static func nave_bay(room: Interiors.Room, height: float, radius: float) -> Mesh:
	var parts := begin()
	parts.join(hall_lustre(room, height, radius), Transform3D.IDENTITY)
	for side: float in [-1.0, 1.0]:
		var glass := begin()
		_window(glass, Vector3(0, 3.4, 0), 2.1, 8.4, ROSE.darkened(0.12) if side > 0.0 else VIOLET)
		glass.finish = F.LAMP
		plate(glass, blossom(1.0), 0.12, Vector3(0, 8.6, -0.28), CANDLE.darkened(0.1))
		for i: int in 4: # Losanges de couleur entre les meneaux.
			for x: float in [-1.05, 1.05]:
				plate(glass, star(4, 0.3, 0.62), 0.1, Vector3(x, 4.35 + 1.51 * i, -0.24), [CANDLE, GHOST, ROSE.lightened(0.35)][(i + (1 if x > 0.0 else 0)) % 3])
		var mesh := glass.commit()
		parts.join(mesh, Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (room.half - 0.05), 0, 0)))
		parts.join(mesh, Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (room.half + room.thickness + 0.05), 0, 0)))
	return parts.commit()


## Grande rosace seule, son centre à l'origine, face vers -Z.
static func rose_window(radius: float) -> Mesh:
	var parts := begin(0.1)
	_rose(parts, Vector3.ZERO, 9.2)
	return begin().join(parts.commit(), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * radius / 9.2))).commit()


## Façade de la nef : rosace au-dessus du portail, deux tours à flèche, statues dans leurs niches.
static func nave_front(room: Interiors.Room, radius: float, center: float) -> Mesh:
	var parts := begin(0.12)
	parts.join(rose_window(radius), Transform3D(Basis.IDENTITY, Vector3(0, center, -0.9)))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half + 1.6)
		var high := room.wall_height + 7.0
		parts.box(Vector3(5.0, high + 2.0, 5.0), Vector3(x, high / 2.0 - 1.0, 0.4), STONE)
		for y: float in [0.2, room.wall_height * 0.5, room.wall_height, high]:
			parts.box(Vector3(5.6, 0.6, 5.6), Vector3(x, y, 0.4), STONE.lightened(0.14))
		_window(parts, Vector3(x, room.wall_height * 0.5 + 0.8, -2.2), 1.2, room.wall_height * 0.42, VIOLET)
		_window(parts, Vector3(x, room.wall_height + 0.9, -2.2), 1.2, 5.2, ROSE)
		parts.finish = F.PAINT
		parts.cylinder(3.7, 0.0, 13.0, Vector3(x, high + 6.6, 0.4), SLATE, Vector3(0, PI / 4.0, 0), 4)
		parts.finish = F.METAL
		parts.cylinder(0.4, 0.0, 3.2, Vector3(x, high + 14.0, 0.4), GOLD, Vector3.ZERO, 6)
		parts.finish = F.MATTE
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			parts.cylinder(0.6, 0.0, 3.4, Vector3(x + corner.x * 2.3, high + 1.9, 0.4 + corner.y * 2.3), STONE.lightened(0.1), Vector3(0, PI / 4.0, 0), 4)
		_statue(parts, Vector3(x, 1.2, -2.9), 3.6)
		beam(parts, Vector3(side * (room.half + 1.0), room.wall_height + 1.0, -0.6), Vector3(0, room.top() + 1.6, -0.6), 0.9, STONE.lightened(0.12))
	parts.finish = F.METAL
	plate(parts, star(8, 0.8, 1.9), 0.4, Vector3(0, room.top() + 2.8, -0.6), GOLD)
	return parts.commit()


## Figure drapée aux mains jointes, `at` : ses pieds.
static func _statue(parts: PartMesh, at: Vector3, tall: float, stone: Color = STONE.lightened(0.25)) -> void:
	var s := tall / 4.0
	parts.finish = F.MATTE
	parts.box(Vector3(1.7, 1.2, 1.5) * s, at - Vector3(0, 0.6, 0) * s, stone.darkened(0.25))
	var robe: PackedVector2Array = []
	for point: Vector2 in [Vector2(0, 0.72), Vector2(0.3, 0.66), Vector2(1.6, 0.44), Vector2(2.6, 0.5), Vector2(3.0, 0.24), Vector2(3.15, 0.0)]:
		robe.append(point * s)
	parts.lathe(robe, stone, at, STAND, 10)
	parts.sphere(0.32 * s, 0.76 * s, at + Vector3(0, 3.45, 0) * s, stone.lightened(0.08), 9)
	for side: float in [-1.0, 1.0]:
		parts.tube([at + Vector3(side * 0.46, 2.7, 0) * s, at + Vector3(side * 0.5, 2.1, -0.35) * s, at + Vector3(0, 2.35, -0.62) * s] as Array[Vector3], 0.14 * s, stone, 6, 2)


## Bancs d'église, tournés vers la rosace du fond.
static func pews() -> Mesh:
	var parts := begin(0.1)
	for i: int in 4:
		var x := (i - 1.5) * 1.75
		parts.box(Vector3(0.62, 0.14, 3.6), Vector3(x, 0.62, 0.3), WALNUT.lightened(0.1))
		parts.box(Vector3(0.14, 0.95, 3.6), Vector3(x + 0.34, 1.05, 0.3), WALNUT)
		for z: float in [-1.55, 2.15]:
			parts.box(Vector3(0.85, 1.35, 0.16), Vector3(x + 0.1, 0.66, z), WALNUT.darkened(0.15))
			parts.finish = F.METAL
			parts.sphere(0.15, 0.3, Vector3(x + 0.34, 1.5, z), GOLD, 6)
			parts.finish = F.MATTE
	return parts.commit()


## Herse de cierges : trois gradins de flammes devant une statue.
static func votive() -> Mesh:
	var parts := begin(0.1)
	_statue(parts, Vector3(0, 1.4, 1.5), 3.9)
	for row: int in 3:
		var y := 0.7 + 0.42 * row
		parts.finish = F.METAL
		parts.box(Vector3(4.4, 0.12, 0.42), Vector3(0, y, -1.0 + 0.5 * row), Color(0.5, 0.36, 0.2))
		for i: int in 7:
			var foot := Vector3((i - 3) * 0.62, y + 0.06, -1.0 + 0.5 * row)
			var tall := 0.3 + 0.12 * ((i * 3 + row) % 3)
			parts.finish = F.MATTE
			parts.cylinder(0.1, 0.1, tall, foot + Vector3.UP * tall / 2.0, IVORY, Vector3.ZERO, 5)
			parts.finish = F.LAMP
			parts.cylinder(0.1, 0.0, 0.34, foot + Vector3.UP * (tall + 0.17), CANDLE, Vector3.ZERO, 4)
	parts.finish = F.METAL
	for x: float in [-2.0, 2.0]:
		parts.box(Vector3(0.12, 1.6, 1.3), Vector3(x, 0.8, -0.5), Color(0.4, 0.28, 0.16))
	return parts.commit()


## Confessionnal de noyer, rideau rouge entre deux portes ajourées.
static func confessional() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(5.6, 4.0, 2.0), Vector3(0, 1.9, 1.5), WALNUT)
	parts.box(Vector3(6.0, 0.4, 2.4), Vector3(0, 4.0, 1.5), WALNUT.lightened(0.12))
	for x: float in [-1.85, 0.0, 1.85]:
		gable(parts, Vector3(1.7, 1.1, 2.0), Vector3(x, 4.2, 1.5), WALNUT.darkened(0.12))
		parts.box(Vector3(1.4, 3.0, 0.1), Vector3(x, 1.7, 0.46), DRAPE if x == 0.0 else WALNUT.darkened(0.35))
		parts.finish = F.METAL
		parts.box(Vector3(1.6, 0.14, 0.2), Vector3(x, 3.3, 0.42), GOLD)
		parts.finish = F.MATTE
	for x: float in [-2.75, -0.92, 0.92, 2.75]:
		parts.box(Vector3(0.26, 4.1, 0.3), Vector3(x, 1.95, 0.4), WALNUT.lightened(0.16))
	return parts.commit()


## Passage de l'orgue : faisceau de tuyaux dorés qui monte d'un mur, suit la voûte et redescend.
static func organ_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.METAL
	for i: int in 3:
		var path: Array[Vector3] = []
		for point: Vector2 in room.outline(-0.55, 0.0):
			path.append(Vector3(point.x, point.y, (i - 1) * 0.85))
		parts.tube(path, 0.38 if i == 1 else 0.28, GOLD.lightened(0.06 * i), 8, 1)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.9)
		parts.finish = F.MATTE
		parts.box(Vector3(1.5, 1.6, 2.2), Vector3(x, 0.6, 0), DARK.lightened(0.08))
		parts.finish = F.METAL
		for i: int in 3:
			var tall: float = [5.6, 7.4, 5.6][i]
			_organ_pipe(parts, Vector3(x, 1.4, (i - 1) * 0.72), 0.32, tall, GOLD.lightened(0.08 * (i % 2)))
	parts.finish = F.MATTE
	return parts.commit()


## Tuyau : pied conique, bouche sombre, corps et bague claire. `at` : son pied.
static func _organ_pipe(parts: PartMesh, at: Vector3, radius: float, tall: float, color: Color) -> void:
	parts.finish = F.METAL
	parts.lathe([Vector2(0, radius * 0.3), Vector2(radius * 2.6, radius), Vector2(tall, radius), Vector2(tall, radius * 1.18), Vector2(tall + 0.22, radius * 1.18), Vector2(tall + 0.22, radius * 0.7), Vector2(tall - 0.3, 0.0)], color, at, STAND, 10)
	parts.finish = F.MATTE
	parts.box(Vector3(radius * 1.2, radius * 0.9, radius * 0.5), at + Vector3(0, radius * 3.4, -radius * 0.82), Color(0.13, 0.08, 0.1))


## Buffet d'orgue mural : tuyaux en mitre sur un soubassement de noyer. `rising` : le plus haut au milieu, sinon aux bords.
static func organ_case(rising: bool) -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(8.2, 2.6, 2.4), Vector3(0, 1.0, 1.5), WALNUT)
	parts.finish = F.METAL
	parts.box(Vector3(8.5, 0.3, 2.8), Vector3(0, 2.4, 1.5), GOLD)
	for i: int in 9:
		var out := absf(i - 4.0) / 4.0
		var tall := lerpf(8.6, 4.4, out if rising else 1.0 - out)
		_organ_pipe(parts, Vector3((i - 4) * 0.9, 2.5, 1.5 + 0.35 * (i % 2)), 0.4, tall, GOLD.lightened(0.1 * (i % 2)))
	parts.finish = F.MATTE
	for x: float in [-4.15, 4.15]:
		parts.box(Vector3(0.6, 9.4, 1.4), Vector3(x, 4.5, 1.9), WALNUT.lightened(0.08))
		parts.finish = F.METAL
		parts.sphere(0.42, 0.9, Vector3(x, 9.6, 1.9), GOLD, 8)
		parts.finish = F.MATTE
	parts.box(Vector3(8.0, 0.5, 0.5), Vector3(0, 5.4, 1.2), WALNUT.lightened(0.15))
	return parts.commit()


## Console géante : trois claviers en gradins, registres dorés, banc et partition éclairée.
static func organ_console() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(7.4, 5.0, 1.6), Vector3(0, 2.3, 2.1), WALNUT)
	for x: float in [-3.6, 3.6]:
		parts.box(Vector3(0.5, 3.4, 3.4), Vector3(x, 1.5, 0.8), WALNUT.darkened(0.12))
	for row: int in 3:
		var y := 1.5 + 0.62 * row
		var z := -0.4 + 0.62 * row
		parts.box(Vector3(6.8, 0.24, 1.0), Vector3(0, y - 0.18, z), WALNUT.darkened(0.25))
		parts.finish = F.PAINT
		for i: int in 14:
			parts.box(Vector3(0.43, 0.16, 0.86), Vector3((i - 6.5) * 0.47, y, z), IVORY)
			if i % 7 != 2 and i % 7 != 6:
				parts.box(Vector3(0.24, 0.16, 0.48), Vector3((i - 6.0) * 0.47, y + 0.14, z + 0.18), Color(0.1, 0.07, 0.1))
		parts.finish = F.MATTE
	parts.finish = F.METAL
	for i: int in 10:
		parts.cylinder(0.13, 0.13, 0.3, Vector3((i % 5 - 2) * 0.5 + (2.0 if i > 4 else -2.0) * 0.6, 3.9 + 0.0 * i, 1.2), GOLD, Vector3(PI / 2.0, 0, 0), 7)
	parts.finish = F.LAMP
	parts.box(Vector3(2.8, 1.5, 0.12), Vector3(0, 5.3, 1.2), CANDLE.darkened(0.25), Vector3(-0.25, 0, 0))
	parts.finish = F.MATTE
	parts.box(Vector3(4.0, 0.24, 0.8), Vector3(0, 0.95, -1.8), DRAPE)
	return parts.commit()


## Note de lumière qui s'échappe des tuyaux.
static func light_note(color: Color, double: bool) -> Mesh:
	var parts := begin()
	parts.finish = F.LAMP
	for x: float in ([-0.55, 0.55] if double else [0.0]):
		parts.sphere(0.42, 0.6, Vector3(x - 0.26, 0, 0), color, 8)
		parts.box(Vector3(0.13, 1.8, 0.13), Vector3(x + 0.1, 0.9, 0), color)
	if double:
		parts.box(Vector3(1.22, 0.32, 0.14), Vector3(0.1, 1.76, 0), color)
	else:
		parts.box(Vector3(0.62, 0.26, 0.13), Vector3(0.36, 1.56, 0), color, Vector3(0, 0, -0.7))
	return parts.commit()


## Portail de l'orgue : deux tours de tuyaux et une lyre d'or.
static func organ_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half - 1.2)
		parts.box(Vector3(6.4, 3.4, 3.4), Vector3(x, 1.0, -1.6), DARK.lightened(0.05))
		parts.finish = F.METAL
		parts.box(Vector3(6.8, 0.4, 3.8), Vector3(x, 2.8, -1.6), GOLD)
		for i: int in 5:
			_organ_pipe(parts, Vector3(x + side * (i - 2) * 1.15, 3.0, -1.7), 0.52, 7.6 + 1.5 * i, GOLD.lightened(0.08 * (i % 2)))
		parts.finish = F.MATTE
	parts.finish = F.METAL
	var y := room.top() + 1.4
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(side * 0.5, y, -0.8), Vector3(side * 1.9, y + 1.0, -0.8), Vector3(side * 1.2, y + 2.8, -0.8), Vector3(side * 2.0, y + 4.0, -0.8)] as Array[Vector3], 0.26, GOLD, 7, 4)
	parts.box(Vector3(3.2, 0.3, 0.3), Vector3(0, y + 2.9, -0.8), GOLD)
	for i: int in 4:
		parts.cylinder(0.06, 0.06, 2.6, Vector3((i - 1.5) * 0.45, y + 1.6, -0.8), GOLD.lightened(0.3), Vector3.ZERO, 5)
	return parts.commit()


## Crypte : piliers trapus et arc bas en gros claveaux.
static func crypt_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.15)
	rib(parts, room.outline(-0.3, 0.0), 1.7, 0.9, STONE.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.95)
		parts.cylinder(0.85, 0.75, 4.4, Vector3(x, 2.2, 0), STONE.darkened(0.12), Vector3.ZERO, 8)
		parts.box(Vector3(2.1, 0.7, 2.1), Vector3(x, 0.2, 0), STONE.darkened(0.25))
		parts.box(Vector3(2.0, 0.6, 2.0), Vector3(x, 4.5, 0), STONE)
		_bare_skull(parts, 0.55, Vector3(x, 3.4, -0.75), IVORY.darkened(0.2))
	return parts.commit()


## Crâne sans tibias, `at` : son centre, `size` : son rayon.
static func _bare_skull(parts: PartMesh, size: float, at: Vector3, color: Color) -> void:
	parts.finish = F.MATTE
	parts.sphere(size, size * 1.8, at, color, 9)
	parts.box(Vector3(size * 1.05, size * 0.75, size * 0.9), at + Vector3(0, -size * 0.85, -size * 0.35), color.darkened(0.06))
	for side: float in [-1.0, 1.0]:
		parts.sphere(size * 0.27, size * 0.56, at + Vector3(side * size * 0.4, -size * 0.12, -size * 0.8), Color(0.08, 0.05, 0.12), 6)
	parts.box(Vector3(size * 0.16, size * 0.26, size * 0.2), at + Vector3(0, -size * 0.45, -size * 0.85), Color(0.08, 0.05, 0.12))


## Gisant sur son tombeau, veillé par deux flammes froides.
static func tomb() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(5.2, 0.4, 2.8), Vector3(0, 0.15, 0.6), STONE.darkened(0.3))
	parts.box(Vector3(4.5, 1.3, 2.1), Vector3(0, 0.95, 0.6), STONE.darkened(0.1))
	parts.box(Vector3(4.9, 0.3, 2.5), Vector3(0, 1.7, 0.6), STONE.lightened(0.1))
	for i: int in 4:
		parts.finish = F.LAMP
		plate(parts, star(4, 0.16, 0.36), 0.06, Vector3((i - 1.5) * 1.05, 0.95, -0.47), GHOST.darkened(0.35))
		parts.finish = F.MATTE
	var pale := STONE.lightened(0.3)
	parts.loft([[-1.7, 0.0, 0.42, 0.3], [-0.4, 0.05, 0.5, 0.36], [0.9, 0.05, 0.62, 0.4], [1.2, 0.0, 0.3, 0.25]], pale, Vector3(0, 2.05, 0.6), Vector3(0, PI / 2.0, 0), 2.4, 9)
	parts.sphere(0.33, 0.6, Vector3(1.55, 2.15, 0.6), pale.lightened(0.05), 9)
	parts.box(Vector3(0.7, 0.24, 1.1), Vector3(1.6, 1.92, 0.6), DRAPE)
	for x: float in [-3.1, 3.1]:
		_cold_flame(parts, Vector3(x, 0, 0.4), 1.7)
	return parts.commit()


static func _cold_flame(parts: PartMesh, at: Vector3, high: float) -> void:
	parts.finish = F.METAL
	parts.lathe([Vector2(0, 0.42), Vector2(0.15, 0.36), Vector2(0.3, 0.1), Vector2(high - 0.3, 0.1), Vector2(high, 0.42), Vector2(high + 0.12, 0.4)], IRON, at, STAND, 8)
	parts.finish = F.LAMP
	parts.lathe([Vector2(high, 0.3), Vector2(high + 0.35, 0.36), Vector2(high + 0.8, 0.16), Vector2(high + 1.25, 0.0)], GHOST, at, STAND, 7)
	parts.finish = F.MATTE


## Niches à crânes et à fioles, creusées dans le mur.
static func ossuary() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(6.4, 4.4, 0.8), Vector3(0, 2.1, 2.2), STONE.darkened(0.2))
	for row: int in 3:
		parts.box(Vector3(6.0, 0.18, 1.2), Vector3(0, 0.6 + 1.25 * row, 1.5), STONE)
		for i: int in 5:
			var at := Vector3((i - 2) * 1.15, 1.05 + 1.25 * row, 1.45)
			if (i + row * 2) % 4 == 1:
				parts.finish = F.LAMP
				parts.sphere(0.28, 0.6, at, GHOST if row % 2 else VIOLET.darkened(0.2), 7)
				parts.finish = F.MATTE
			else:
				_bare_skull(parts, 0.42, at, IVORY.darkened(0.12 * ((i + row) % 3)))
	parts.box(Vector3(6.8, 0.5, 1.5), Vector3(0, 4.4, 1.9), STONE.lightened(0.08))
	return parts.commit()


## Gargouille assise, ailes repliées.
static func gargoyle() -> Mesh:
	var parts := begin(0.1)
	var stone := STONE.darkened(0.05)
	parts.box(Vector3(2.4, 1.6, 2.2), Vector3(0, 0.6, 0.8), STONE.darkened(0.3))
	parts.blob(Vector3(1.5, 1.9, 1.5), Vector3(0, 2.3, 1.0), stone, 0.06)
	parts.blob(Vector3(1.05, 0.95, 1.1), Vector3(0, 3.6, 0.5), stone.lightened(0.06), 0.05)
	parts.blob(Vector3(0.6, 0.45, 0.7), Vector3(0, 3.4, -0.1), stone.lightened(0.1), 0.04)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.2, 0.0, 0.9, Vector3(side * 0.4, 4.3, 0.6), stone.lightened(0.15), Vector3(0, 0, -side * 0.35), 6)
		parts.cylinder(0.24, 0.2, 1.7, Vector3(side * 0.55, 2.1, 0.0), stone, Vector3(0.12, 0, 0), 6)
		plate(parts, PackedVector2Array([Vector2(0, 0), Vector2(side * 1.0, 1.5), Vector2(side * 2.3, 2.2), Vector2(side * 2.0, 0.8), Vector2(side * 1.5, 0.3), Vector2(side * 1.2, -0.7), Vector2(side * 0.6, -0.4)]), 0.16, Vector3(side * 0.5, 2.6, 1.6), stone.darkened(0.12))
		parts.finish = F.LAMP
		parts.sphere(0.13, 0.2, Vector3(side * 0.26, 3.75, -0.06), GHOST, 6)
		parts.finish = F.MATTE
	return parts.commit()


## Bouche de la crypte : fronton bas, crâne ailé et deux gardiens encapuchonnés.
static func crypt_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	var y := room.top() + 0.6
	parts.box(Vector3(room.half * 1.5, 1.0, 1.8), Vector3(0, y, -0.3), STONE)
	gable(parts, Vector3(1.8, 3.2, room.half * 1.4), Vector3(0, y + 0.4, -0.3), STONE.darkened(0.12), PI / 2.0)
	_bare_skull(parts, 1.5, Vector3(0, y + 1.1, -1.7), IVORY)
	for side: float in [-1.0, 1.0]:
		plate(parts, PackedVector2Array([Vector2(side * 1.2, -0.3), Vector2(side * 2.4, 1.3), Vector2(side * 5.4, 1.7), Vector2(side * 4.4, 0.6), Vector2(side * 3.8, 0.4), Vector2(side * 3.2, -0.3), Vector2(side * 2.4, -0.2)]), 0.4, Vector3(0, y + 0.9, -1.5), STONE.lightened(0.25))
		_statue(parts, Vector3(side * (room.half - 0.6), 1.4, -1.9), 5.2, STONE.lightened(0.05))
		_cold_flame(parts, Vector3(side * (room.span + 0.9), 0, -2.2), 2.6)
	return parts.commit()


## Rayonnage haut comme le mur, échelle et corniche.
static func bookcase(height: float, seed_of: int) -> Mesh:
	var parts := begin(0.08)
	const WIDE := 7.6
	parts.box(Vector3(WIDE, height, 0.3), Vector3(0, height / 2.0, 2.5), WALNUT.darkened(0.3))
	for x: float in [-WIDE / 2.0, 0.0, WIDE / 2.0]:
		parts.box(Vector3(0.34, height, 1.5), Vector3(x, height / 2.0, 1.9), WALNUT)
	parts.box(Vector3(WIDE + 0.7, 0.5, 1.9), Vector3(0, height, 1.8), WALNUT.lightened(0.14))
	var tints: Array[Color] = [DRAPE, Color(0.12, 0.26, 0.46), Color(0.16, 0.36, 0.24), Color(0.62, 0.42, 0.16), Color(0.4, 0.14, 0.42)]
	var rows := int(height / 1.55)
	for row: int in rows:
		var y := 0.35 + row * (height - 0.5) / rows
		parts.box(Vector3(WIDE, 0.16, 1.4), Vector3(0, y, 1.9), WALNUT.lightened(0.06))
		var x := -WIDE / 2.0 + 0.3
		var i := row * 7 + seed_of
		while x < WIDE / 2.0 - 0.7: # Des livres par paquets, un vide de temps en temps.
			var wide := 0.42 + 0.16 * (i % 3)
			if i % 6 != 4:
				var tall := 0.85 + 0.12 * (i * 5 % 4)
				parts.box(Vector3(wide - 0.05, tall, 0.9), Vector3(x + wide / 2.0, y + tall / 2.0 + 0.08, 1.75), tints[i * 3 % 5].lightened(0.05 * (i % 4)))
			x += wide
			i += 1
	for side: float in [-0.35, 0.35]:
		beam(parts, Vector3(1.9 + side, 0, 0.1), Vector3(1.9 + side, height - 0.6, 1.1), 0.12, TIMBER.lightened(0.25))
	for step: int in int(height / 0.7) - 1:
		var t := (step + 1.0) / int(height / 0.7)
		parts.box(Vector3(0.7, 0.08, 0.12), Vector3(1.9, t * (height - 0.6), lerpf(0.1, 1.1, t)), TIMBER.lightened(0.25))
	return parts.commit()


## Escalier des ombres : vis de pierre et de fer qui se perd dans le plafond.
static func spiral_stair(height: float) -> Mesh:
	var parts := begin(0.1)
	parts.join(bookcase(9.0, 5), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.35)))
	parts.cylinder(0.32, 0.32, height, Vector3(0, height / 2.0, -0.7), STONE.lightened(0.1), Vector3.ZERO, 10)
	var steps := int(height / 0.36)
	var rail: Array[Vector3] = []
	for i: int in steps:
		var angle := i * 0.42
		var out := Vector3(cos(angle), 0, sin(angle))
		var y := (i + 0.5) * height / steps
		parts.box(Vector3(2.0, 0.14, 0.86), Vector3(0, y, -0.7) + out * 1.15, STONE if i % 2 else STONE.lightened(0.08), Vector3(0, -angle, 0))
		if i % 2 == 0:
			parts.box(Vector3(0.07, 1.1, 0.07), Vector3(0, y + 0.55, -0.7) + out * 2.05, IRON)
		rail.append(Vector3(0, y + 1.1, -0.7) + out * 2.05)
	parts.finish = F.METAL
	parts.tube(rail, 0.09, GOLD, 5, 1)
	return parts.commit()


## Table de lecture : globe céleste, livres ouverts, lampe.
static func reading_table() -> Mesh:
	var parts := begin(0.1)
	parts.join(bookcase(9.0, 2), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.35)))
	parts.box(Vector3(5.2, 0.22, 2.0), Vector3(0, 1.3, 0), WALNUT.lightened(0.1))
	for x: float in [-2.2, 2.2]:
		parts.box(Vector3(0.4, 1.3, 1.6), Vector3(x, 0.62, 0), WALNUT.darkened(0.1))
	for x: float in [-1.7, 0.2]:
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(0.62, 0.08, 0.9), Vector3(x + side * 0.3, 1.5, -0.2), IVORY, Vector3(0, 0, side * 0.16))
	parts.finish = F.METAL
	parts.lathe([Vector2(1.4, 0.4), Vector2(1.5, 0.35), Vector2(1.6, 0.08), Vector2(2.0, 0.08)], GOLD, Vector3(1.9, 0, 0.1), STAND, 8)
	parts.torus(0.86, 0.07, GOLD, Vector3(1.9, 2.75, 0.1), ACROSS, 16)
	parts.finish = F.PAINT
	parts.sphere(0.74, 1.48, Vector3(1.9, 2.75, 0.1), Color(0.14, 0.22, 0.5), 14)
	parts.finish = F.LAMP
	parts.sphere(0.2, 0.42, Vector3(-0.75, 1.9, 0.5), CANDLE, 7)
	parts.finish = F.MATTE
	return parts.commit()


## Ronde de livres ouverts qui battent des pages autour d'un lustre.
static func book_ring(radius: float) -> Mesh:
	var parts := begin()
	var covers: Array[Color] = [DRAPE.lightened(0.1), Color(0.16, 0.36, 0.66), Color(0.5, 0.2, 0.56), Color(0.2, 0.46, 0.3)]
	for i: int in 4:
		var book := begin()
		var fold: float = [0.42, 0.2, 0.55, 0.3][i]
		for side: float in [-1.0, 1.0]:
			book.box(Vector3(1.2, 0.1, 1.5), Vector3(side * 0.56, 0.2, 0), covers[i], Vector3(0, 0, side * fold))
			book.box(Vector3(1.05, 0.16, 1.35), Vector3(side * 0.52, 0.32, 0), IVORY, Vector3(0, 0, side * fold))
		var angle := TAU * i / 4.0
		parts.join(book.commit(), Transform3D(Basis(Vector3.UP, -angle), Vector3(cos(angle) * radius, 0.8 * sin(angle * 1.5), sin(angle) * radius)))
	return parts.commit()


## Ronde de notes de lumière échappées des tuyaux.
static func note_ring(radius: float) -> Mesh:
	var parts := begin()
	for i: int in 5:
		var angle := TAU * i / 5.0
		var note := light_note([ROSE, CANDLE, VIOLET][i % 3], i % 2 == 0)
		parts.join(note, Transform3D(Basis(Vector3.UP, PI / 2.0 - angle), Vector3(cos(angle) * radius, 0.9 * sin(i * 2.2), sin(angle) * radius)))
	return parts.commit()


## Bibliothèque : pilastres de noyer, galerie à balustres le long des murs et poutre du plafond.
static func library_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	var path := room.outline(-0.25, 0.0)
	rib(parts, path, 0.9, 0.6, WALNUT.lightened(0.05))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.45)
		parts.box(Vector3(0.9, room.wall_height + 0.6, 0.9), Vector3(x, room.wall_height / 2.0, 0), WALNUT.lightened(0.08))
		parts.box(Vector3(1.3, 0.8, 1.3), Vector3(x, 0.3, 0), WALNUT.darkened(0.2))
		beam(parts, Vector3(x, room.wall_height - 0.4, 0), Vector3(side * room.half, room.wall_height - 0.4, 0), 0.5, WALNUT)
		parts.finish = F.METAL
		parts.box(Vector3(1.2, 0.3, 1.2), Vector3(x, room.wall_height - 1.2, 0), GOLD)
		parts.finish = F.LAMP
		parts.sphere(0.32, 0.7, Vector3(x - side * 0.62, 4.6, 0), CANDLE, 8)
		parts.finish = F.MATTE
	return parts.commit()


## Portail de la bibliothèque : grand livre ouvert au-dessus de la porte, piles de volumes géants en pieds-droits.
static func library_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	var y := room.top() + 1.6
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(6.4, 0.5, 4.6), Vector3(side * 3.0, y + 0.9, -0.9), DRAPE, Vector3(0.95, 0, side * 0.24))
		parts.box(Vector3(5.9, 0.7, 4.2), Vector3(side * 2.85, y + 1.3, -1.2), IVORY, Vector3(0.95, 0, side * 0.24))
		var tints: Array[Color] = [Color(0.12, 0.26, 0.46), DRAPE, Color(0.16, 0.36, 0.24), Color(0.4, 0.14, 0.42), Color(0.62, 0.42, 0.16)]
		var high := -0.4
		for i: int in 7:
			var thick := 1.2 + 0.25 * (i * 3 % 4)
			var at := Vector3(side * (room.half - 1.3) + 0.25 * sin(i * 2.4), high + thick / 2.0, -1.7)
			var turn := Vector3(0, 0.12 * sin(i * 1.7), 0)
			parts.box(Vector3(5.2, thick - 0.05, 2.8), at, tints[(i + (2 if side > 0.0 else 0)) % 5], turn)
			parts.box(Vector3(4.8, thick - 0.4, 0.2), at + Vector3(0, 0, -1.4), IVORY.darkened(0.08), turn)
			high += thick
	return parts.commit()


## Balcon suspendu : arceau de pierre ajourée et lanterne.
static func balcony_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	rib(parts, room.outline(-0.2, 0.0), 0.9, 0.5, STONE.lightened(0.2))
	for side: float in [-1.0, 1.0]:
		parts.finish = F.METAL
		parts.cylinder(0.32, 0.0, 2.2, Vector3(side * (room.half + room.thickness), room.wall_height + 1.4, 0), GOLD, Vector3.ZERO, 6)
		parts.finish = F.MATTE
		beam(parts, Vector3(side * (room.half + 0.3), -0.8, 0), Vector3(side * (room.half - 2.4), -3.4, 0), 0.7, STONE)
	return parts.commit()


static func balcony_lantern(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.cylinder(0.05, 0.05, 1.8, Vector3(0, room.top() - 1.0, 0), IRON, Vector3.ZERO, 5)
	parts.finish = F.MATTE
	_lantern(parts, Vector3(0, room.top() - 2.6, 0), 0.9, GOLD, ROSE)
	return parts.commit()


## Fronton du balcon : rosace et deux clochetons.
static func balcony_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	parts.join(rose_window(2.4), Transform3D(Basis.IDENTITY, Vector3(0, room.top() + 2.2, -0.4)))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half + 0.5)
		parts.box(Vector3(1.8, room.wall_height + 5.0, 1.8), Vector3(x, room.wall_height / 2.0, 0), STONE.lightened(0.08))
		parts.finish = F.PAINT
		parts.cylinder(1.5, 0.0, 5.0, Vector3(x, room.wall_height + 5.0, 0), SLATE, Vector3(0, PI / 4.0, 0), 4)
		parts.finish = F.MATTE
	return parts.commit()


## Roue dentée de bronze, moyeu à l'origine, axe Z.
static func gear(radius: float, teeth: int, color: Color) -> Mesh:
	var parts := begin(0.06)
	parts.finish = F.METAL
	parts.torus(radius * 0.84, radius * 0.13, color, Vector3.ZERO, ACROSS, 24)
	for i: int in teeth:
		var angle := TAU * i / teeth
		parts.box(Vector3(radius * 0.2, radius * 0.15, radius * 0.2), Vector3(cos(angle), sin(angle), 0) * radius, color.lightened(0.08), Vector3(0, 0, angle))
	for i: int in 5:
		var angle := TAU * i / 5.0
		parts.box(Vector3(radius * 0.8, radius * 0.12, radius * 0.1), Vector3(cos(angle), sin(angle), 0) * radius * 0.42, color.darkened(0.1), Vector3(0, 0, angle))
	parts.cylinder(radius * 0.2, radius * 0.2, radius * 0.4, Vector3.ZERO, color.lightened(0.15), Vector3(PI / 2.0, 0, 0), 12)
	return parts.commit()


## Bâti du mécanisme : montants de fonte, tambour et câble des poids. Roues à poser à (-1.5 ; 3.4) et (1.35 ; 5.2).
static func clock_works() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(7.0, 0.8, 2.6), Vector3(0, 0.3, 0.9), STONE.darkened(0.25))
	parts.finish = F.METAL
	for x: float in [-3.2, 3.2]:
		parts.box(Vector3(0.45, 7.6, 0.45), Vector3(x, 4.2, 1.5), IRON.lightened(0.05))
	parts.box(Vector3(7.2, 0.5, 0.6), Vector3(0, 7.9, 1.5), IRON.lightened(0.1))
	for at: Vector2 in [Vector2(-1.5, 3.4), Vector2(1.35, 5.2)]:
		parts.box(Vector3(6.4, 0.3, 0.3), Vector3(0, at.y, 1.7), IRON)
		parts.cylinder(0.18, 0.18, 1.9, Vector3(at.x, at.y, 0.9), BRASS, Vector3(PI / 2.0, 0, 0), 8)
	parts.cylinder(0.6, 0.6, 2.4, Vector3(1.6, 1.8, 1.0), COPPER, Vector3(0, 0, PI / 2.0), 12)
	parts.finish = F.MATTE
	return parts.commit()


## Cloches en attente, posées sur leurs cales.
static func bell_store() -> Mesh:
	var parts := begin(0.1)
	for i: int in 3:
		var size: float = [2.6, 3.6, 2.1][i]
		var x: float = [-2.5, 0.3, 2.9][i]
		parts.box(Vector3(size * 1.1, 0.3, 1.8), Vector3(x, 0.15, 0.7), TIMBER)
		parts.join(bell(size), Transform3D(Basis.IDENTITY, Vector3(x, size + 0.35, 0.7)))
	return parts.commit()


## Balancier géant, suspendu à l'origine.
static func pendulum(length: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.box(Vector3(0.22, length, 0.14), Vector3(0, -length / 2.0, 0), BRASS)
	parts.cylinder(1.15, 1.15, 0.36, Vector3(0, -length, 0), GOLD, Vector3(PI / 2.0, 0, 0), 20)
	parts.torus(1.15, 0.14, GOLD.lightened(0.2), Vector3(0, -length, 0), ACROSS, 20)
	return parts.commit()


## Cadran au-dessus de la porte, entre deux jacquemarts.
static func clock_front(room: Interiors.Room, radius: float) -> Mesh:
	var parts := begin(0.1)
	var center := Vector3(0, room.top() + radius * 0.55, -1.0)
	parts.cylinder(radius * 1.12, radius * 1.12, 1.6, center + Vector3(0, 0, 0.7), STONE, Vector3(PI / 2.0, 0, 0), 28)
	parts.finish = F.LAMP
	parts.cylinder(radius, radius, 0.2, center + Vector3(0, 0, -0.2), Color(0.78, 0.7, 0.62), Vector3(PI / 2.0, 0, 0), 28)
	parts.finish = F.METAL
	parts.torus(radius, 0.34, GOLD, center + Vector3(0, 0, -0.25), ACROSS, 28)
	for i: int in 12:
		var angle := TAU * i / 12.0
		parts.box(Vector3(radius * (0.24 if i % 3 == 0 else 0.15), 0.24, 0.14), center + Vector3(cos(angle), sin(angle), 0) * radius * 0.82 + Vector3(0, 0, -0.35), DARK, Vector3(0, 0, angle))
	parts.finish = F.MATTE
	for side: float in [-1.0, 1.0]:
		_statue(parts, Vector3(side * radius * 1.75, room.ceiling_at(radius * 1.75) + 1.9, -0.4), 4.4, BRASS.darkened(0.15))
	return parts.commit()


## Aiguille du cadran, axe à l'origine, pointée vers le haut.
static func clock_hand(length: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	plate(parts, PackedVector2Array([Vector2(-0.16, -length * 0.2), Vector2(0.16, -length * 0.2), Vector2(0.26, length * 0.7), Vector2(0, length), Vector2(-0.26, length * 0.7)]), 0.16, Vector3.ZERO, DARK.darkened(0.4))
	return parts.commit()


## Horlogerie : arceau de brique cerclé de fer.
static func clock_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.METAL
	rib(parts, room.outline(-0.25, 0.0), 0.8, 0.55, IRON.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.4)
		parts.box(Vector3(0.7, room.wall_height + 1.0, 0.7), Vector3(x, room.wall_height / 2.0, 0), IRON.lightened(0.06))
		for y: float in [1.4, room.wall_height - 1.2]:
			parts.box(Vector3(1.0, 0.3, 1.0), Vector3(x, y, 0), BRASS)
	return parts.commit()
