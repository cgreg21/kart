class_name PiratesModels
extends ThemeModels
## Port pirate : conteneurs, portiques de levage, vaisseau noir, chaînes géantes, bittes rouillées, entrepôts.

const RUST := Color(0.74, 0.24, 0.1)
const RED := Color(0.72, 0.12, 0.1)
const BLACK := Color(0.12, 0.11, 0.14)
const BONE := Color(0.93, 0.88, 0.76)
const HAZARD := Color(0.95, 0.68, 0.08)
const COLORS: Array[Color] = [Color(0.78, 0.16, 0.12), Color(0.14, 0.32, 0.55), Color(0.9, 0.64, 0.1), Color(0.12, 0.42, 0.42), Color(0.62, 0.3, 0.12)]
const LIGHT := Color(1.0, 0.76, 0.36)
const WRECK := Color(0.42, 0.3, 0.23)
const ROCK := Color(0.34, 0.32, 0.38)
const GLOW := Color(0.08, 0.62, 0.5)


## Conteneur nervuré, long de 12 m en X. `mark` : crâne peint sur la face -Z.
static func _container(parts: PartMesh, at: Vector3, color: Color, mark: bool, yaw: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var turn := Vector3(0, yaw, 0)
	parts.finish = F.PAINT
	parts.box(Vector3(11.8, 5.0, 4.6), at, color, turn)
	for x: float in [-5.85, 5.85]:
		for z: float in [-2.3, 2.3]:
			parts.box(Vector3(0.4, 5.3, 0.4), at + basis * Vector3(x, 0, z), color.darkened(0.2), turn)
	for y: float in [-2.5, 2.5]:
		for z: float in [-2.3, 2.3]:
			parts.box(Vector3(12.0, 0.4, 0.4), at + basis * Vector3(0, y, z), color.darkened(0.2), turn)
	for i: int in 13:
		for z: float in [-2.34, 2.34]:
			parts.box(Vector3(0.42, 4.6, 0.14), at + basis * Vector3((i - 6) * 0.88, 0, z), color.lightened(0.06), turn)
	parts.finish = F.METAL # Portes au bout.
	for z: float in [-1.4, -0.6, 0.6, 1.4]:
		parts.box(Vector3(0.14, 4.6, 0.14), at + basis * Vector3(6.0, 0, z), Color(0.7, 0.72, 0.75), turn)
	if mark:
		parts.finish = F.MATTE
		skull(parts, 2.9, at + basis * Vector3(0, 0.1, -2.5), BONE, color.darkened(0.25), turn)


static func stack(variant: int = 0) -> Mesh:
	var parts := begin(0.08)
	for i: int in 5:
		var at: Vector3 = [Vector3(0, 2.4, 0), Vector3(0.5, 7.6, 0.2), Vector3(12.8, 2.4, 0.4), Vector3(-0.4, 12.8, 0), Vector3(12.2, 7.6, 0.2)][i]
		if variant == 1 and i == 3 or variant == 2 and i > 2:
			continue
		_container(parts, at - Vector3(6.2, 0, 0), COLORS[(i * 2 + variant) % COLORS.size()], (i + variant) % 3 == 1)
	return parts.commit()


## Portique de levage à cheval sur la route, conteneur suspendu bien au-dessus.
static func gantry_crane(half: float) -> Mesh:
	var parts := begin(0.08)
	var x := half + 3.4
	const TOP := 24.0
	for side: float in [-1.0, 1.0]:
		parts.finish = F.PAINT
		for z: float in [-4.6, 4.6]:
			beam(parts, Vector3(side * x, 2.4, z), Vector3(side * x, TOP, z * 0.32), 1.7, RUST)
		beam(parts, Vector3(side * x, 9.0, -3.8), Vector3(side * x, 9.0, 3.8), 1.0, RUST)
		parts.box(Vector3(3.0, 1.8, 13.0), Vector3(side * x, 2.2, 0), RUST.darkened(0.15))
		for i: int in 8:
			parts.box(Vector3(3.1, 0.7, 0.8), Vector3(side * x, 2.2, (i - 3.5) * 1.6), HAZARD if i % 2 == 0 else BLACK, Vector3(0.5, 0, 0))
		parts.finish = F.MATTE
		for z: float in [-4.6, -2.6, 2.6, 4.6]:
			parts.cylinder(1.0, 1.0, 1.4, Vector3(side * x, 0.8, z), BLACK, Vector3(0, 0, PI / 2.0), 14)
		parts.finish = F.PAINT # Échelle.
		for i: int in 14:
			parts.box(Vector3(0.12, 0.12, 1.1), Vector3(side * (x + 1.1), 4.0 + i * 1.4, 3.2 - i * 0.16), HAZARD)
	for z: float in [-1.9, 1.9]:
		parts.box(Vector3(x * 2.0 + 7.0, 2.2, 1.1), Vector3(0, TOP, z), RUST)
		parts.box(Vector3(x * 2.0 + 7.0, 0.16, 0.16), Vector3(0, TOP + 2.4, z * 1.35), HAZARD)
		for i: int in 11:
			parts.box(Vector3(0.14, 1.4, 0.14), Vector3((i - 5) * (x * 0.2), TOP + 1.8, z * 1.35), HAZARD)
	parts.box(Vector3(4.4, 4.0, 4.4), Vector3(half * 0.62, TOP + 2.6, 0), RUST.darkened(0.1))
	parts.box(Vector3(5.0, 0.5, 5.0), Vector3(half * 0.62, TOP + 4.9, 0), RUST)
	parts.finish = F.LAMP
	parts.box(Vector3(3.6, 2.0, 0.2), Vector3(half * 0.62, TOP + 2.9, -2.25), LIGHT)
	for i: int in 3:
		parts.cylinder(0.9, 0.4, 0.8, Vector3((i - 1) * half * 0.9, TOP - 1.6, 0), LIGHT, Vector3.ZERO, 10)
	parts.finish = F.METAL
	for dx: float in [-3.0, 3.0]:
		for z: float in [-1.2, 1.2]:
			beam(parts, Vector3(-half * 0.3 + dx * 0.4, TOP, z), Vector3(-half * 0.3 + dx, 18.4, z), 0.12, IRON)
	_container(parts, Vector3(-half * 0.3, 15.6, 0), COLORS[0], true)
	return parts.commit()


## Maillon par maillon, d'un point à l'autre.
static func _chain(parts: PartMesh, from: Vector3, to: Vector3, sag: float, size: float) -> void:
	var count := maxi(roundi(from.distance_to(to) / (size * 2.1)), 3)
	parts.finish = F.METAL
	for i: int in count:
		var t := (i + 0.5) / count
		var at := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var next := from.lerp(to, t + 0.02) + Vector3.DOWN * sag * 4.0 * (t + 0.02) * (0.98 - t)
		var basis := Basis.looking_at(next - at) * Basis(Vector3.BACK, PI / 2.0 * (i % 2))
		var path: Array[Vector3] = []
		for k: int in 11:
			var angle := TAU * k / 10.0
			path.append(at + basis * Vector3(cos(angle) * size * 0.75, 0, sin(angle) * size * 1.3))
		parts.tube(path, size * 0.27, Color(0.36, 0.28, 0.26), 6, 1)


## Chaîne d'amarrage géante entre deux bornes, le long de X.
static func giant_chain() -> Mesh:
	var parts := begin(0.2)
	for x: float in [-10.0, 10.0]:
		parts.box(Vector3(3.4, 1.6, 3.4), Vector3(x, 0.3, 0), Color(0.42, 0.4, 0.4))
		parts.finish = F.METAL
		parts.lathe([Vector2(1.0, 0.9), Vector2(3.0, 0.8), Vector2(3.2, 1.5), Vector2(3.9, 1.5), Vector2(4.2, 1.0), Vector2(4.2, 0.0)], HAZARD.lerp(RUST, 0.55), Vector3(x, 0, 0), STAND, 12)
	_chain(parts, Vector3(-9.4, 2.6, 0), Vector3(9.4, 2.6, 0), 1.3, 0.8)
	return parts.commit()


## Bitte de barrière.
static func mooring_post() -> Mesh:
	var parts := begin(0.3)
	parts.finish = F.METAL
	parts.lathe([Vector2(-0.4, 0.34), Vector2(0.1, 0.32), Vector2(0.2, 0.24), Vector2(0.95, 0.22), Vector2(1.0, 0.4), Vector2(1.2, 0.44), Vector2(1.34, 0.3), Vector2(1.36, 0.0)], HAZARD.lerp(RUST, 0.5), Vector3.ZERO, STAND, 10)
	return parts.commit()


## Vaisseau noir, long de 62 m, proue vers -Z, ligne de flottaison à zéro.
static func ship() -> Mesh:
	var parts := begin(0.12)
	parts.loft([[-31.0, 9.4, 0.4, 1.4], [-27.0, 6.4, 3.0, 5.2], [-18.0, 4.6, 6.4, 6.6], [0.0, 3.6, 7.6, 6.8], [16.0, 4.4, 7.4, 7.2], [26.0, 6.4, 6.6, 8.0], [29.0, 7.4, 6.0, 7.4]], BLACK, Vector3.ZERO, Vector3.ZERO, 2.8, 18)
	parts.shade = 0.0
	parts.finish = F.PAINT
	for band: Array in [[RED, 2.6, 0.55], [BONE.darkened(0.15), 5.4, 0.16], [RED.darkened(0.1), 8.4, 0.3]]:
		parts.loft([[-26.0, band[1] + 1.8, 3.2, band[2]], [-18.0, band[1] + 0.6, 6.5, band[2]], [0.0, band[1], 7.72, band[2]], [16.0, band[1] + 0.6, 7.52, band[2]], [26.0, band[1] + 2.0, 6.75, band[2]]], band[0], Vector3.ZERO, Vector3.ZERO, 5.0, 14)
	parts.finish = F.MATTE
	parts.loft([[-24.0, 11.0, 4.0, 0.3], [0.0, 10.2, 7.0, 0.3], [14.0, 10.6, 7.0, 0.3]], TIMBER.darkened(0.1), Vector3.ZERO, Vector3.ZERO, 5.0, 12)
	parts.box(Vector3(13.0, 5.0, 12.0), Vector3(0, 14.6, 21.0), BLACK.lightened(0.04))
	parts.box(Vector3(14.0, 0.6, 13.0), Vector3(0, 17.2, 21.0), RED.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		for i: int in 12: # Lisse et sabords.
			parts.box(Vector3(0.3, 1.8, 0.5), Vector3(side * 7.1, 11.6, -14.0 + i * 2.4), RED)
		parts.box(Vector3(0.4, 0.4, 29.0), Vector3(side * 7.1, 12.6, -0.8), RED.darkened(0.1))
		for i: int in 6:
			parts.box(Vector3(0.5, 1.6, 1.8), Vector3(side * 7.55, 6.7, -11.0 + i * 5.0), RED.darkened(0.25))
			parts.finish = F.METAL
			parts.cylinder(0.45, 0.38, 2.4, Vector3(side * 8.4, 6.7, -11.0 + i * 5.0), IRON, Vector3(0, 0, PI / 2.0), 9)
			parts.finish = F.MATTE
		skull(parts, 4.4, Vector3(side * 7.95, 7.2, 17.6), BONE, BLACK, Vector3(0, -side * PI / 2.0, 0))
		parts.finish = F.LAMP
		for i: int in 3:
			parts.box(Vector3(0.2, 1.7, 1.6), Vector3(side * 6.6, 14.6, 17.6 + i * 3.4), LIGHT)
		_lantern(parts, Vector3(side * 5.6, 19.6, 27.6), 0.8, GOLD, LIGHT)
	parts.finish = F.LAMP
	for x: float in [-4.0, 0.0, 4.0]:
		parts.box(Vector3(2.2, 2.0, 0.2), Vector3(x, 14.6, 27.1), LIGHT)
		parts.box(Vector3(1.8, 2.2, 0.2), Vector3(x, 14.4, 14.9), LIGHT)
	parts.finish = F.MATTE
	beam(parts, Vector3(0, 10.0, -28.0), Vector3(0, 17.0, -44.0), 0.9, TIMBER)
	for mast: Array in [[-15.0, 34.0], [2.0, 42.0], [18.0, 32.0]]:
		var z: float = mast[0]
		var tall: float = mast[1]
		parts.cylinder(0.85, 0.4, tall, Vector3(0, 9.0 + tall / 2.0, z), TIMBER.darkened(0.1), Vector3.ZERO, 8)
		parts.cylinder(1.7, 1.4, 1.6, Vector3(0, 9.0 + tall * 0.82, z), TIMBER, Vector3.ZERO, 10)
		for k: int in 2:
			var y := 9.0 + tall * (0.46 + 0.28 * k)
			var w := 11.0 - 3.4 * k
			parts.cylinder(0.32, 0.32, w * 2.0, Vector3(0, y + 4.0, z - 0.6), TIMBER, Vector3(0, 0, PI / 2.0), 7)
			parts.sway = 0.12
			var outline: PackedVector2Array = [Vector2(-w * 0.92, 3.8), Vector2(w * 0.92, 3.8)] # Voile en lambeaux.
			for i: int in 12:
				outline.append(Vector2(w * (0.95 - 1.9 * i / 11.0), -3.6 - 1.4 * sin(i * 2.6) + (1.6 if i % 3 == 0 else 0.0)))
			plate(parts, outline, 0.16, Vector3(0, y, z - 0.8), Color(0.2, 0.18, 0.2))
			if k == 0 and z == 2.0:
				skull(parts, 5.0, Vector3(0, y + 0.4, z - 1.1), BONE, Color(0.2, 0.18, 0.2))
				skull(parts, 5.0, Vector3(0, y + 0.4, z - 0.5), BONE, Color(0.2, 0.18, 0.2), Vector3(0, PI, 0))
			parts.sway = 0.0
		for side: float in [-1.0, 1.0]: # Haubans.
			for i: int in 3:
				beam(parts, Vector3(side * 6.9, 11.0, z - 2.4 + i * 2.4), Vector3(0, 9.0 + tall * 0.8, z), 0.12, ROPE.darkened(0.3))
	parts.sway = 0.2
	plate(parts, [Vector2(0, 1.6), Vector2(0, -1.6), Vector2(-2.6, -1.3), Vector2(-5.2, -1.8), Vector2(-4.4, 0.0), Vector2(-5.4, 1.5), Vector2(-2.6, 1.9)], 0.1, Vector3(0, 49.4, 2.0), RED, Vector3(0, PI / 2.0, 0))
	parts.sway = 0.0
	_chain(parts, Vector3(4.0, 8.0, -23.0), Vector3(9.0, -3.0, -30.0), 0.0, 0.9)
	return parts.commit()


## Drapeau rouge au crâne.
static func flag() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.METAL
	parts.cylinder(0.16, 0.12, 9.4, Vector3(0, 4.0, 0), Color(0.36, 0.28, 0.26), Vector3.ZERO, 7)
	parts.sphere(0.28, 0.6, Vector3(0, 8.8, 0), HAZARD, 7)
	parts.finish = F.MATTE
	parts.sway = 0.14
	plate(parts, [Vector2(-0.1, 1.5), Vector2(-0.1, -1.5), Vector2(-2.0, -1.3), Vector2(-4.4, -1.7), Vector2(-3.7, -0.5), Vector2(-4.6, 0.3), Vector2(-3.9, 1.5), Vector2(-2.0, 1.7)], 0.07, Vector3(0, 7.1, 0), RED)
	for side: float in [0.0, PI]:
		skull(parts, 1.5, Vector3(1.9, 7.15, -0.07 if side == 0.0 else 0.07), BONE, RED.darkened(0.3), Vector3(0, side, 0))
	return parts.commit()


## Entrepôt de briques, fenêtres allumées, toit de tôle.
static func warehouse() -> Mesh:
	var parts := begin(0.15)
	parts.box(Vector3(18, 9, 12), Vector3(0, 4, 0), Color(0.4, 0.26, 0.22))
	for i: int in 7:
		parts.box(Vector3(0.6, 9.2, 0.4), Vector3((i - 3) * 3.0, 4, -6.1), Color(0.3, 0.2, 0.18))
	gable(parts, Vector3(20, 4.0, 14.4), Vector3(0, 8.4, 0), Color(0.3, 0.33, 0.38))
	var roof := PrismMesh.new()
	roof.size = Vector3(11.8, 3.8, 17.9)
	parts.add(roof, Vector3(0, 10.4, 0), Color(0.36, 0.24, 0.2), ACROSS)
	parts.shade = 0.0
	parts.finish = F.LAMP
	for i: int in 6:
		if i not in [2, 3]:
			parts.box(Vector3(1.6, 2.0, 0.2), Vector3((i - 2.5) * 3.0, 5.4, -6.1), LIGHT)
	parts.finish = F.PAINT
	parts.box(Vector3(5.4, 5.6, 0.3), Vector3(0, 2.6, -6.2), RED.darkened(0.15))
	parts.finish = F.MATTE
	skull(parts, 2.0, Vector3(0, 3.0, -6.42), BONE, RED.darkened(0.4))
	parts.finish = F.LAMP
	parts.cylinder(0.7, 0.35, 0.6, Vector3(0, 7.4, -7.0), LIGHT, Vector3.ZERO, 9)
	return parts.commit()


## Filet, caisses et baril au pied d'un poteau.
static func net() -> Mesh:
	var parts := begin(0.15)
	for x: float in [-3.4, 3.4]:
		parts.cylinder(0.3, 0.26, 7.0, Vector3(x, 3.1, 0), TIMBER, Vector3.ZERO, 7)
	for i: int in 9:
		beam(parts, Vector3(-3.4 + i * 0.85, 6.0 - 0.7 * sin(PI * i / 8.0), 0), Vector3(-2.4 + i * 0.85, 1.0, -0.5), 0.11, ROPE)
		beam(parts, Vector3(-3.4 + i * 0.85, 6.0 - 0.7 * sin(PI * i / 8.0), 0), Vector3(-4.4 + i * 0.85, 1.0, -0.5), 0.11, ROPE)
	_crate(parts, Vector3(-1.2, 0.8, -1.6), 1.6, TIMBER.lightened(0.15), TIMBER)
	_crate(parts, Vector3(0.8, 0.7, -1.8), 1.4, TIMBER.lightened(0.1), TIMBER)
	_crate(parts, Vector3(-0.5, 2.2, -1.6), 1.2, TIMBER.lightened(0.2), TIMBER)
	return parts.commit()


## Gréement au-dessus du pont du grand galion : deux mâts de part et d'autre, vergues et voiles hautes.
static func rigging(half: float) -> Mesh:
	var parts := begin(0.1)
	var w := half + 1.6
	for side: float in [-1.0, 1.0]:
		parts.cylinder(1.0, 0.45, 38.0, Vector3(side * w, 15.0, 0), TIMBER.darkened(0.15), Vector3.ZERO, 9)
		parts.finish = F.METAL
		for y: float in [2.0, 9.0, 17.0]:
			parts.torus(0.98 - y * 0.014, 0.14, IRON, Vector3(side * w, y, 0), STAND, 12)
		parts.finish = F.MATTE
		for i: int in 3:
			beam(parts, Vector3(side * (w + 1.0), -2.0, -3.4 + i * 3.4), Vector3(side * w, 24.0, 0), 0.12, ROPE.darkened(0.3))
		_lantern(parts, Vector3(side * (w - 1.3), 7.6, -0.8), 0.7, GOLD, LIGHT)
	for k: int in 2:
		var y := 11.5 + 11.0 * k
		parts.cylinder(0.42, 0.42, w * 2.0 + 7.0 - k * 5.0, Vector3(0, y + 9.0, -0.9), TIMBER, Vector3(0, 0, PI / 2.0), 8)
		parts.sway = 0.12
		var outline: PackedVector2Array = [Vector2(-w * 1.05, 4.6), Vector2(w * 1.05, 4.6)]
		for i: int in 14:
			outline.append(Vector2(w * (1.1 - 2.2 * i / 13.0), -3.4 - 1.2 * sin(i * 2.6) + (1.7 if i % 3 == 0 else 0.0)))
		plate(parts, outline, 0.18, Vector3(0, y + 4.2, -1.1), Color(0.2, 0.18, 0.2) if k == 0 else RED.darkened(0.2))
		if k == 0:
			skull(parts, 6.0, Vector3(0, y + 4.6, -1.5), BONE, Color(0.2, 0.18, 0.2))
		parts.sway = 0.0
	return parts.commit()


## Tentacule qui s'abat : racine au bord droit (x = 13), corps couché sur la moitié de la route.
static func tentacle() -> Mesh:
	var parts := begin(0.05)
	var hide := Color(0.42, 0.16, 0.38)
	parts.finish = F.PAINT
	var path: Array[Vector3] = [Vector3(14.5, -9, 1.0), Vector3(14.2, 1.0, 0.8), Vector3(12.4, 4.6, 0.3), Vector3(9.0, 3.2, 0), Vector3(5.6, 1.35, 0), Vector3(2.4, 0.95, -0.3), Vector3(0.0, 0.8, -1.2)]
	var radii: Array[float] = [1.9, 1.75, 1.6, 1.4, 1.15, 0.85, 0.3]
	for i: int in path.size() - 1: # Tronçons coniques qui se recouvrent.
		for step: int in 4:
			var f := step / 4.0
			var at := path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], f)
			var size := lerpf(radii[i], radii[i + 1], f)
			parts.blob(Vector3.ONE * size * 1.08, at, hide.lightened(0.06 * (step % 2)), 0.03, 10, 7)
			parts.sphere(size * 0.42, size * 0.5, at + Vector3(0, -size * 0.35, -size * 0.92), Color(0.95, 0.68, 0.7), 8)
	parts.tube([Vector3(0.0, 0.8, -1.2), Vector3(-1.1, 0.9, -2.0), Vector3(-1.2, 1.4, -3.0), Vector3(-0.3, 1.5, -3.4)] as Array[Vector3], 0.36, hide.lightened(0.1), 7, 4)
	return parts.commit()


## Grue à tour, flèche vers -Z, crochet à (0, 44, -17). Rayon au sol : 6 m.
static func tower_crane() -> Mesh:
	var parts := begin(0.06)
	parts.finish = F.PAINT
	parts.box(Vector3(11, 3, 11), Vector3(0, 0.6, 0), RUST.darkened(0.3))
	for x: float in [-2.4, 2.4]:
		for z: float in [-2.4, 2.4]:
			beam(parts, Vector3(x, 1, z), Vector3(x, 44, z), 0.7, HAZARD)
	for level: int in 9:
		var y := 2.0 + level * 4.7
		for turn: int in 4:
			var basis := Basis(Vector3.UP, turn * PI / 2.0)
			beam(parts, basis * Vector3(-2.4, y, 2.4), basis * Vector3(2.4, y + 4.7, 2.4), 0.35, HAZARD.darkened(0.08))
			beam(parts, basis * Vector3(-2.4, y, 2.4), basis * Vector3(2.4, y, 2.4), 0.35, HAZARD)
	parts.box(Vector3(6.0, 4.0, 6.0), Vector3(0, 46.4, 0), RUST)
	parts.finish = F.LAMP
	parts.box(Vector3(4.0, 1.6, 0.2), Vector3(0, 46.8, -3.05), LIGHT)
	parts.finish = F.PAINT
	for x: float in [-1.5, 1.5]:
		beam(parts, Vector3(x, 49.0, 13), Vector3(x, 49.0, -21), 0.6, HAZARD)
	beam(parts, Vector3(0, 52.4, 10), Vector3(0, 51.4, -20.4), 0.6, HAZARD)
	for i: int in 11:
		var z := 10.0 - i * 3.0
		for x: float in [-1.5, 1.5]:
			beam(parts, Vector3(x, 49.0, z), Vector3(0, 52.0, z - 1.5), 0.3, HAZARD.darkened(0.1))
			beam(parts, Vector3(0, 52.0, z - 1.5), Vector3(x, 49.0, z - 3.0), 0.3, HAZARD.darkened(0.1))
	parts.box(Vector3(5.0, 4.4, 4.0), Vector3(0, 47.6, 12), IRON)
	return parts.commit()


## Conteneur au bout de ses câbles, suspendu à l'origine. `drop` : hauteur entre le point d'attache et le fond (m).
static func hung_container(drop: float, color: Color = COLORS[1]) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var y := -drop + 1.3
	parts.box(Vector3(2.7, 2.6, 6.0), Vector3(0, y, 0), color)
	for i: int in 9:
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(0.12, 2.2, 0.3), Vector3(side * 1.38, y, -2.6 + i * 0.65), color.darkened(0.14))
	for z: float in [-3.0, 3.0]:
		parts.box(Vector3(2.8, 0.2, 0.12), Vector3(0, y + 0.7, z), HAZARD)
		parts.box(Vector3(2.8, 0.2, 0.12), Vector3(0, y - 0.7, z), HAZARD)
		for x: float in [-1.2, 1.2]:
			beam(parts, Vector3(x, y + 1.3, z * 0.95), Vector3(0, y + 4.2, 0), 0.1, IRON)
	beam(parts, Vector3(0, y + 4.2, 0), Vector3.ZERO, 0.18, IRON)
	return parts.commit()


# --- Intérieurs : le mobilier regarde vers -Z, la route ; le mur est derrière


static func _mug(parts: PartMesh, at: Vector3) -> void:
	parts.cylinder(0.16, 0.18, 0.42, at + Vector3.UP * 0.21, TIMBER.lightened(0.2), Vector3.ZERO, 7)
	parts.cylinder(0.17, 0.12, 0.12, at + Vector3.UP * 0.46, BONE.lightened(0.2), Vector3.ZERO, 7)


static func _bottle(parts: PartMesh, at: Vector3, color: Color) -> void:
	parts.lathe([Vector2(0.0, 0.17), Vector2(0.45, 0.17), Vector2(0.6, 0.07), Vector2(0.85, 0.07)], color, at, STAND, 6)


## Tonneau couché, fond vers -Z.
static func _keg(parts: PartMesh, at: Vector3, radius: float, length: float) -> void:
	parts.finish = F.MATTE
	parts.lathe([Vector2(-length / 2.0, 0.0), Vector2(-length / 2.0, radius * 0.82), Vector2(0.0, radius), Vector2(length / 2.0, radius * 0.82)], TIMBER.lightened(0.12), at, ACROSS, 14)
	parts.finish = F.METAL
	for z: float in [-0.36, 0.36]:
		parts.torus(radius * 0.92, 0.07, IRON.lightened(0.15), at + Vector3(0, 0, z * length), ACROSS, 14)
	parts.finish = F.MATTE


static func _coins(parts: PartMesh, at: Vector3, radius: float, height: float) -> void:
	parts.finish = F.METAL
	parts.blob(Vector3(radius, height, radius * 0.8), at, GOLD, 0.12, 12, 6)
	for i: int in 12:
		var angle := i * 2.4
		var t := fposmod(i * 0.618, 1.0)
		parts.cylinder(0.24, 0.24, 0.07, at + Vector3(cos(angle) * radius * t, height * sqrt(1.0 - t * t) * 0.98, sin(angle) * radius * 0.8 * t), GOLD.lightened(0.2), Vector3(sin(i * 1.7) * 0.7, 0, cos(i * 2.3) * 0.7), 9)
	parts.finish = F.LAMP
	for i: int in 4:
		var angle := i * 1.7 + 0.6
		parts.sphere(0.2, 0.32, at + Vector3(cos(angle) * radius * 0.55, height * 0.86, sin(angle) * radius * 0.45), [Color(0.75, 0.05, 0.12), Color(0.05, 0.5, 0.25), Color(0.1, 0.25, 0.75)][i % 3], 5)
	parts.finish = F.MATTE


## Coffre ouvert, long en X, qui déborde d'or.
static func _chest(parts: PartMesh, at: Vector3, size: float, yaw: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var turn := Vector3(0, yaw, 0)
	parts.finish = F.MATTE
	parts.box(Vector3(2.0, 1.0, 1.3) * size, at + Vector3.UP * 0.5 * size, TIMBER, turn)
	parts.box(Vector3(2.0, 0.3, 1.3) * size, at + basis * Vector3(0, 1.55, 0.72) * size, TIMBER.darkened(0.1), (basis * Basis(Vector3.RIGHT, -1.25)).get_euler())
	parts.finish = F.METAL
	for x: float in [-0.8, 0.0, 0.8]:
		parts.box(Vector3(0.18, 1.06, 1.38) * size, at + basis * Vector3(x, 0.5, 0) * size, GOLD, turn)
	parts.blob(Vector3(0.9, 0.42, 0.55) * size, at + Vector3.UP * size, GOLD.lightened(0.1), 0.15, 9, 5)
	parts.finish = F.MATTE


## Comptoir de la taverne, étagères de bouteilles qui luisent.
static func bar() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(7.2, 1.7, 1.0), Vector3(0, 0.85, -1.0), TIMBER)
	parts.box(Vector3(7.6, 0.2, 1.4), Vector3(0, 1.8, -1.0), TIMBER.lightened(0.18))
	parts.box(Vector3(7.0, 4.4, 0.4), Vector3(0, 2.6, 2.3), TIMBER.darkened(0.25))
	for y: int in 3:
		parts.box(Vector3(7.0, 0.14, 0.9), Vector3(0, 2.1 + y * 1.1, 1.9), TIMBER.lightened(0.1))
		parts.finish = F.LAMP
		for i: int in 10:
			_bottle(parts, Vector3((i - 4.5) * 0.66, 2.17 + y * 1.1, 1.8), [Color(0.5, 0.18, 0.04), Color(0.05, 0.4, 0.15), Color(0.55, 0.38, 0.05), Color(0.35, 0.05, 0.12)][(i * 3 + y) % 4])
		parts.finish = F.MATTE
	for i: int in 4:
		_mug(parts, Vector3(-2.6 + i * 1.6, 1.9, -1.2 + 0.3 * (i % 2)))
	_keg(parts, Vector3(2.8, 2.5, -0.8), 0.55, 1.1)
	return parts.commit()


## Table ronde, tabourets, chopes et cartes.
static func tavern_table() -> Mesh:
	var parts := begin(0.1)
	for x: float in [-2.0, 2.0]:
		parts.cylinder(0.3, 0.3, 1.6, Vector3(x, 0.8, 0), TIMBER.darkened(0.1), Vector3.ZERO, 8)
		parts.cylinder(1.45, 1.45, 0.18, Vector3(x, 1.68, 0), TIMBER.lightened(0.15), Vector3.ZERO, 16)
		for i: int in 4:
			var angle := TAU * i / 4.0 + 0.6
			parts.cylinder(0.32, 0.42, 1.0, Vector3(x + cos(angle) * 1.9, 0.5, sin(angle) * 1.9), TIMBER, Vector3.ZERO, 9)
			_mug(parts, Vector3(x + cos(angle) * 0.9, 1.77, sin(angle) * 0.9))
		parts.finish = F.LAMP
		parts.cylinder(0.12, 0.1, 0.5, Vector3(x, 2.0, 0), LIGHT, Vector3.ZERO, 6)
		parts.finish = F.MATTE
	parts.box(Vector3(3.0, 2.2, 0.12), Vector3(0, 4.4, 2.4), BONE.darkened(0.12)) # Avis de recherche.
	skull(parts, 1.4, Vector3(0, 4.5, 2.3), BLACK, BONE.darkened(0.25))
	return parts.commit()


## Tonneaux couchés sur trois rangs.
static func keg_rack() -> Mesh:
	var parts := begin(0.1)
	for row: int in 2:
		for i: int in 3 - row:
			_keg(parts, Vector3((i - (2 - row) / 2.0) * 2.4, 1.25 + row * 2.1, 0.9), 1.12, 2.4)
			parts.cylinder(0.09, 0.09, 0.4, Vector3((i - (2 - row) / 2.0) * 2.4, 0.8 + row * 2.1, -0.4), GOLD, Vector3(PI / 2.0, 0, 0), 6)
	parts.box(Vector3(7.4, 0.35, 0.4), Vector3(0, 0.18, 0.2), TIMBER.darkened(0.2))
	parts.box(Vector3(7.4, 0.35, 0.4), Vector3(0, 0.18, 1.7), TIMBER.darkened(0.2))
	return parts.commit()


## Cheminée de pierre, chaudron sur les braises.
static func hearth() -> Mesh:
	var parts := begin(0.15)
	var stone := Color(0.42, 0.4, 0.4)
	for x: float in [-2.4, 2.4]:
		parts.box(Vector3(1.3, 3.6, 2.6), Vector3(x, 1.8, 1.1), stone)
	parts.box(Vector3(6.6, 0.7, 3.0), Vector3(0, 3.9, 1.0), TIMBER.darkened(0.1))
	parts.cylinder(3.2, 1.5, 4.6, Vector3(0, 6.5, 1.4), stone.lightened(0.05), Vector3(0, PI / 4.0, 0), 4)
	skull(parts, 1.7, Vector3(0, 5.7, -0.75), BONE, stone.darkened(0.3), Vector3(0.36, 0, 0))
	parts.finish = F.MOLTEN
	parts.blob(Vector3(1.4, 0.5, 0.7), Vector3(0, 0.35, 1.2), Color(1.0, 0.5, 0.12), 0.25, 9, 5)
	parts.box(Vector3(3.4, 2.6, 0.1), Vector3(0, 1.5, 2.2), Color(0.8, 0.3, 0.08))
	parts.finish = F.METAL
	parts.lathe([Vector2(0.9, 0.0), Vector2(1.0, 0.7), Vector2(1.5, 0.95), Vector2(2.0, 0.75), Vector2(2.1, 0.85)], IRON, Vector3(0, 0, 0.7), STAND, 12)
	return parts.commit()


## Gouvernail suspendu à plat, bougies sur la jante. `drop` : de l'attache à la roue (m).
static func wheel_lamp(drop: float) -> Mesh:
	var parts := begin()
	parts.torus(1.9, 0.2, TIMBER.lightened(0.1), Vector3(0, -drop, 0), STAND, 20)
	for i: int in 8:
		var angle := TAU * i / 8.0
		var out := Vector3(cos(angle), 0, sin(angle))
		beam(parts, Vector3(0, -drop, 0), Vector3(0, -drop, 0) + out * 2.5, 0.2, TIMBER)
		parts.finish = F.MATTE
		parts.cylinder(0.13, 0.13, 0.5, Vector3(0, -drop + 0.35, 0) + out * 1.9, BONE, Vector3.ZERO, 6)
		parts.finish = F.LAMP
		parts.sphere(0.17, 0.5, Vector3(0, -drop + 0.82, 0) + out * 1.9, LIGHT, 6)
		parts.finish = F.MATTE
	parts.finish = F.METAL
	parts.cylinder(0.09, 0.09, drop, Vector3(0, -drop / 2.0, 0), IRON, Vector3.ZERO, 5)
	return parts.commit()


## Enseigne de la taverne : chope géante sur un écu, lanternes.
static func tavern_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	var y := (room.door + room.top()) / 2.0 + 0.1
	parts.cylinder(2.2, 2.2, 0.35, Vector3(0, y, -0.7), TIMBER.darkened(0.2), Vector3(PI / 2.0, 0, 0), 20)
	parts.finish = F.METAL
	parts.torus(2.2, 0.22, GOLD, Vector3(0, y, -0.85), ACROSS, 22)
	parts.torus(0.6, 0.17, GOLD, Vector3(1.05, y - 0.2, -1.4), ACROSS, 12)
	parts.finish = F.MATTE
	parts.cylinder(0.95, 1.05, 2.0, Vector3(0, y - 0.2, -1.4), TIMBER.lightened(0.2), Vector3.ZERO, 12)
	for i: int in 5:
		parts.blob(Vector3(0.6, 0.45, 0.6), Vector3((i - 2) * 0.42, y + 0.95 + 0.12 * (i % 2), -1.5), BONE.lightened(0.3), 0.1, 7, 5, i)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 2.6)
		beam(parts, Vector3(x, 6.2, 0), Vector3(x, 6.2, -2.0), 0.25, TIMBER)
		_lantern(parts, Vector3(x, 4.9, -1.8), 0.8, IRON, LIGHT)
		_keg(parts, Vector3(x, 1.0, -1.6), 0.95, 1.8)
	return parts.commit()


## Membrure de l'épave : varangue de bois courbe, serres et courbatons.
static func hull_rib(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	rib(parts, room.outline(-0.35, 0.0), 0.7, 0.8, WRECK.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half - 0.5)
		beam(parts, Vector3(x, room.wall_height - 0.2, 0), Vector3(side * (room.span - 0.4), room.wall_height + 3.4, 0), 0.45, WRECK.lightened(0.05))
	beam(parts, Vector3(-room.half * 0.72, room.wall_height + 3.6, 0), Vector3(room.half * 0.72, room.wall_height + 3.6, 0), 0.5, WRECK.darkened(0.1))
	return parts.commit()


## Pendus dans la cale : hamac, filet de tonneaux, lanternes ; quille vue du dehors.
static func hold_nets(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.box(Vector3(1.4, 1.8, room.bay * 1.02), Vector3(0, room.top() + 1.3, 0), BLACK)
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.3, 0.5, room.bay * 1.02), Vector3(side * (room.half + room.thickness + 0.1), 4.6, 0), RED)
	parts.finish = F.MATTE
	var y := room.wall_height + 2.4
	parts.loft([[-2.0, 0.6, 0.1, 0.1], [-1.2, 0.0, 0.55, 0.12], [0.0, -0.3, 0.7, 0.14], [1.2, 0.0, 0.55, 0.12], [2.0, 0.6, 0.1, 0.1]], BONE.darkened(0.15), Vector3(-room.span * 0.55, y, 0), Vector3.ZERO, 2.4, 10, 2)
	beam(parts, Vector3(-room.span * 0.55, y + 0.6, -2.0), Vector3(-room.span * 0.55, y + 1.4, -3.8), 0.09, ROPE)
	beam(parts, Vector3(-room.span * 0.55, y + 0.6, 2.0), Vector3(-room.span * 0.55, y + 1.4, 3.8), 0.09, ROPE)
	for i: int in 3:
		parts.sphere(0.7, 1.2, Vector3(room.span * 0.55 + 0.6 * cos(i * 2.1), y + 0.3 * i, 0.6 * sin(i * 2.1)), TIMBER.lightened(0.1), 8)
		beam(parts, Vector3(room.span * 0.55 + 0.9 * cos(i * 2.1), y, 0.9 * sin(i * 2.1)), Vector3(room.span * 0.4, room.ceiling_at(room.span * 0.4) - 0.2, 0), 0.09, ROPE)
	parts.cylinder(0.05, 0.05, 3.2, Vector3(0, y + 2.4, 0), IRON, Vector3.ZERO, 4)
	_lantern(parts, Vector3(0, y + 0.2, 0), 1.0, GOLD, LIGHT)
	return parts.commit()


## Bout déchiré de l'épave : bordés brisés, étrave, pavillon au crâne.
static func wreck_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	var path := room.outline(0.4, 0.0)
	for i: int in range(2, path.size() - 2):
		var long := 1.4 + 1.8 * fposmod(i * 0.618, 1.0)
		var angle := path[i].angle()
		parts.box(Vector3(0.35, 1.3, long), Vector3(path[i].x, path[i].y, -long / 2.0), [BLACK.lightened(0.1), WRECK][i % 2], Vector3(0, 0, angle))
	beam(parts, Vector3(0, room.top() + 1.0, 0.5), Vector3(0, room.top() + 5.6, -4.0), 1.0, TIMBER.darkened(0.1))
	skull(parts, 4.6, Vector3(0, room.top() - 1.6, -1.2), BONE, BLACK)
	for side: float in [-1.0, 1.0]:
		_lantern(parts, Vector3(side * (room.span + 1.4), 5.6, -1.0), 0.9, GOLD, LIGHT)
	return parts.commit()


## Canon sur son affût, bouche vers la route, boulets en pyramide.
static func cannon() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(1.5, 0.6, 2.8), Vector3(0, 0.95, 0.5), RED.darkened(0.15))
	for x: float in [-0.85, 0.85]:
		parts.box(Vector3(0.25, 1.1, 2.4), Vector3(x, 1.3, 0.6), RED.darkened(0.05))
		for z: float in [-0.5, 1.4]:
			parts.cylinder(0.5, 0.5, 0.3, Vector3(x * 1.25, 0.5, z), TIMBER.darkened(0.15), Vector3(0, 0, PI / 2.0), 12)
	parts.finish = F.METAL
	parts.lathe([Vector2(-2.2, 0.28), Vector2(-2.2, 0.55), Vector2(-1.9, 0.44), Vector2(0.6, 0.62), Vector2(1.5, 0.72), Vector2(1.9, 0.4), Vector2(2.2, 0.0)], IRON.lightened(0.06), Vector3(0, 1.9, 0.0), Vector3(0.06, -PI / 2.0, 0), 14)
	for i: int in 9:
		var at: Vector3 = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(2, 0, 0), Vector3(0.5, 0, 0.87), Vector3(1.5, 0, 0.87), Vector3(1, 0, 1.7), Vector3(0.5, 0.8, 0.3), Vector3(1.5, 0.8, 0.3), Vector3(1.0, 0.8, 1.1)][i]
		parts.sphere(0.36, 0.72, Vector3(2.2, 0.36, -0.2) + at * 0.72, IRON, 8)
	return parts.commit()


## Coffre qui déborde, or répandu, couronne et coupe.
static func treasure() -> Mesh:
	var parts := begin(0.1)
	_coins(parts, Vector3(-0.6, 0.0, 0.5), 2.5, 1.3)
	_chest(parts, Vector3(0.4, 0.8, 0.9), 1.35, 0.15)
	parts.finish = F.METAL
	parts.lathe([Vector2(0.0, 0.45), Vector2(0.1, 0.12), Vector2(0.6, 0.1), Vector2(0.8, 0.45), Vector2(1.3, 0.55), Vector2(1.3, 0.4)], GOLD.lightened(0.1), Vector3(-2.2, 0.9, 0.3), STAND, 10)
	parts.torus(0.42, 0.1, GOLD, Vector3(2.5, 0.35, -0.4), STAND, 10)
	for i: int in 5:
		parts.cylinder(0.1, 0.0, 0.4, Vector3(2.5 + cos(TAU * i / 5.0) * 0.42, 0.62, -0.4 + sin(TAU * i / 5.0) * 0.42), GOLD, Vector3.ZERO, 4)
	parts.finish = F.MATTE
	return parts.commit()


static func barrel_pile() -> Mesh:
	var parts := begin(0.1)
	parts.join(barrels(TIMBER.lightened(0.05), IRON.lightened(0.2)), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.3), Vector3(-1.6, 0, 0.6)))
	_crate(parts, Vector3(2.3, 1.0, 0.8), 2.0, TIMBER.lightened(0.15), TIMBER.darkened(0.1))
	_crate(parts, Vector3(2.1, 2.7, 0.9), 1.4, TIMBER.lightened(0.05), RED)
	return parts.commit()


## Malles de marins, ancre contre la muraille.
static func sea_chests() -> Mesh:
	var parts := begin(0.1)
	_chest(parts, Vector3(-2.1, 0, 0.4), 1.2, 0.3)
	parts.box(Vector3(2.2, 1.2, 1.4), Vector3(2.2, 0.6, 0.6), TIMBER.darkened(0.1), Vector3(0, -0.2, 0))
	parts.finish = F.METAL
	parts.cylinder(0.2, 0.2, 4.0, Vector3(0.3, 2.3, 1.7), IRON.lightened(0.05), Vector3(-0.12, 0, 0), 8)
	parts.arch(Vector3(0.3, 1.7, 1.6), 1.4, 0.4, 0.4, PI, TAU, IRON.lightened(0.05), Vector3.ZERO, 10)
	parts.box(Vector3(2.0, 0.3, 0.3), Vector3(0.3, 3.7, 1.9), TIMBER)
	parts.torus(0.4, 0.1, IRON, Vector3(0.3, 4.6, 2.0), ACROSS, 10)
	return parts.commit()


## Lambris de la cabine : pilastres dorés, poutre peinte.
static func gilded_rib(room: Interiors.Room) -> Mesh:
	var parts := begin(0.05)
	rib(parts, room.outline(-0.25, 0.0), 0.7, 0.5, TIMBER.darkened(0.2))
	parts.finish = F.METAL
	rib(parts, room.outline(-0.52, 0.0), 0.28, 0.12, GOLD)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.5)
		parts.lathe([Vector2(0.0, 0.5), Vector2(0.9, 0.5), Vector2(1.1, 0.24), Vector2(2.4, 0.36), Vector2(4.6, 0.22), Vector2(5.4, 0.3), Vector2(5.8, 0.55), Vector2(room.wall_height, 0.55)], GOLD, Vector3(x, 0, 0), STAND, 10)
	parts.finish = F.MATTE
	return parts.commit()


## Lustre d'or à six lanternes.
static func chandelier(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.top() - 2.0
	parts.finish = F.METAL
	parts.lathe([Vector2(-1.0, 0.0), Vector2(-0.7, 0.35), Vector2(0.0, 0.18), Vector2(0.6, 0.4), Vector2(0.9, 0.1), Vector2(2.0, 0.08)], GOLD, Vector3(0, y, 0), STAND, 10)
	for i: int in 6:
		var out := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		parts.tube([Vector3(0, y - 0.3, 0), Vector3(0, y - 0.8, 0) + out * 0.9, Vector3(0, y - 0.1, 0) + out * 1.7] as Array[Vector3], 0.08, GOLD, 5, 3)
		parts.finish = F.LAMP
		parts.sphere(0.24, 0.7, Vector3(0, y + 0.3, 0) + out * 1.7, LIGHT, 7)
		parts.finish = F.METAL
	return parts.commit()


## Château arrière : crâne doré, frise, fanaux.
static func stern_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.05)
	var y := (room.door + room.top()) / 2.0 + 0.3
	parts.finish = F.METAL
	parts.box(Vector3(room.span * 1.5, 0.35, 0.5), Vector3(0, room.top() + 0.6, -0.5), GOLD)
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			parts.torus(0.7 - 0.12 * i, 0.16, GOLD, Vector3(side * (2.8 + i * 1.7), y - 0.1 * i, -0.8), ACROSS, 12)
		parts.finish = F.MATTE
		beam(parts, Vector3(side * room.half * 0.8, room.wall_height + 2.0, 0), Vector3(side * room.half * 0.8, room.wall_height + 3.6, -1.4), 0.3, TIMBER)
		_lantern(parts, Vector3(side * room.half * 0.8, room.wall_height + 4.2, -1.4), 1.2, GOLD, LIGHT)
		parts.finish = F.METAL
	parts.finish = F.MATTE
	skull(parts, 3.4, Vector3(0, y + 0.3, -1.0), GOLD.lightened(0.15), BLACK)
	return parts.commit()


## Table des cartes : carte déroulée, globe, longue-vue, poignard.
static func map_table() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(4.6, 0.25, 2.2), Vector3(-0.8, 1.7, 0.1), TIMBER.lightened(0.12))
	for x: float in [-2.6, 1.0]:
		parts.box(Vector3(0.5, 1.6, 1.8), Vector3(x, 0.8, 0.1), TIMBER.darkened(0.1))
	parts.box(Vector3(3.2, 0.06, 1.6), Vector3(-0.9, 1.86, 0.0), BONE, Vector3(0, 0.12, 0))
	for x: float in [-2.5, 0.7]:
		parts.cylinder(0.12, 0.12, 1.7, Vector3(x, 1.95, 0.0), BONE.darkened(0.15), Vector3(PI / 2.0, 0.12, 0), 7)
	parts.box(Vector3(0.7, 0.05, 0.12), Vector3(-0.6, 1.92, 0.1), RED, Vector3(0, 0.8, 0))
	parts.box(Vector3(0.7, 0.05, 0.12), Vector3(-0.6, 1.92, 0.1), RED, Vector3(0, -0.8, 0))
	parts.finish = F.METAL
	parts.cylinder(0.16, 0.24, 1.6, Vector3(-2.2, 2.1, -0.5), GOLD, Vector3(PI / 2.0, 0.6, 0), 9)
	parts.finish = F.PAINT # Globe sur pied.
	parts.sphere(1.0, 2.0, Vector3(2.9, 2.6, 0.4), Color(0.16, 0.4, 0.5), 14)
	for i: int in 4:
		parts.blob(Vector3(0.45, 0.35, 0.45), Vector3(2.9, 2.6, 0.4) + Vector3(cos(i * 1.7), 0.5 * sin(i * 2.3), sin(i * 1.7)) * 0.72, Color(0.75, 0.62, 0.3), 0.25, 7, 5, i)
	parts.finish = F.METAL
	parts.torus(1.12, 0.09, GOLD, Vector3(2.9, 2.6, 0.4), Vector3(0, 0.4, 0.35), 18)
	parts.lathe([Vector2(0.0, 0.8), Vector2(0.2, 0.7), Vector2(0.4, 0.16), Vector2(1.5, 0.14)], GOLD, Vector3(2.9, 0, 0.4), STAND, 10)
	return parts.commit()


static func bookcase() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(6.4, 4.6, 0.5), Vector3(0, 2.3, 1.7), TIMBER.darkened(0.3))
	for x: float in [-3.2, 0.0, 3.2]:
		parts.box(Vector3(0.25, 4.7, 1.2), Vector3(x, 2.35, 1.3), TIMBER)
	for y: int in 5:
		parts.box(Vector3(6.5, 0.18, 1.2), Vector3(0, 0.15 + y * 1.1, 1.3), TIMBER)
	var colors: Array[Color] = [RED, Color(0.14, 0.32, 0.4), Color(0.5, 0.36, 0.12), BLACK.lightened(0.15), Color(0.2, 0.36, 0.2)]
	for y: int in 4:
		for i: int in 14:
			if (i * 5 + y * 3) % 11 < 9:
				var tall := 0.62 + 0.07 * ((i * 3 + y) % 4)
				parts.box(Vector3(0.32, tall, 0.7), Vector3(-2.92 + i * 0.45, 0.25 + y * 1.1 + tall / 2.0, 1.2), colors[(i * 2 + y) % 5])
	skull(parts, 1.5, Vector3(0, 5.6, 1.2), BONE, TIMBER.darkened(0.4))
	return parts.commit()


## Râtelier de sabres croisés et de tromblons sur panneau rouge.
static func weapon_rack() -> Mesh:
	var parts := begin(0.05)
	parts.finish = F.PAINT
	parts.box(Vector3(5.6, 3.8, 0.3), Vector3(0, 3.0, 1.9), RED)
	parts.finish = F.METAL
	parts.box(Vector3(6.0, 0.25, 0.45), Vector3(0, 4.95, 1.85), GOLD)
	parts.box(Vector3(6.0, 0.25, 0.45), Vector3(0, 1.05, 1.85), GOLD)
	for x: float in [-1.5, 1.5]:
		for side: float in [-1.0, 1.0]:
			var turn := Vector3(0, 0, side * 0.75)
			var basis := Basis.from_euler(turn)
			var at := Vector3(x, 3.1, 1.6 - side * 0.08)
			parts.box(Vector3(0.24, 2.5, 0.08), at + basis * Vector3(0, 0.4, 0), Color(0.78, 0.8, 0.85), turn)
			parts.box(Vector3(0.75, 0.14, 0.2), at + basis * Vector3(0, -0.9, 0), GOLD, turn)
			parts.box(Vector3(0.16, 0.6, 0.16), at + basis * Vector3(0, -1.2, 0), BLACK, turn)
	parts.finish = F.MATTE
	_keg(parts, Vector3(-2.0, 0.9, -0.4), 0.85, 1.7)
	parts.box(Vector3(2.4, 0.8, 1.2), Vector3(1.6, 0.4, 0.0), TIMBER)
	return parts.commit()


## Tôle ondulée du conteneur géant, dedans et dehors, lanterne au milieu.
static func corrugation(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var count := 6
	for i: int in count:
		var z := ((i + 0.5) / count - 0.5) * room.bay
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(0.24, room.wall_height + 0.6, 0.5), Vector3(side * (room.half - 0.06), room.wall_height / 2.0 + 0.1, z), room.wall.lightened(0.08))
			parts.box(Vector3(0.24, room.wall_height + 1.8, 0.5), Vector3(side * (room.half + room.thickness + 0.06), room.wall_height / 2.0 - 0.3, z), room.wall.lightened(0.06))
		parts.box(Vector3(room.half * 1.96, 0.2, 0.5), Vector3(0, room.wall_height + 0.22, z), room.ceiling.lightened(0.06))
	parts.finish = F.METAL
	parts.cylinder(0.04, 0.04, 0.8, Vector3(0, room.wall_height - 0.1, 0), IRON, Vector3.ZERO, 4)
	_lantern(parts, Vector3(0, room.wall_height - 0.9, 0), 0.75, IRON, LIGHT)
	return parts.commit()


## Portes du conteneur ouvertes en grand, crâne peint au linteau.
static func container_doors(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var tall := room.wall_height + 0.8
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half + 1.5)
		var turn := Vector3(0, side * 0.55, 0)
		var basis := Basis.from_euler(turn)
		parts.box(Vector3(0.3, tall, 4.4), Vector3(x, tall / 2.0 - 0.2, -2.0), room.wall, turn)
		parts.finish = F.METAL
		for z: float in [-1.2, 0.2, 1.4]:
			parts.cylinder(0.1, 0.1, tall, Vector3(x, tall / 2.0 - 0.2, -2.0) + basis * Vector3(-side * 0.25, 0, z), Color(0.7, 0.72, 0.75), Vector3.ZERO, 6)
		parts.finish = F.PAINT
	parts.box(Vector3(room.half * 1.2, 2.6, 0.4), Vector3(0, room.wall_height + 1.9, -0.3), room.wall.darkened(0.15))
	parts.finish = F.MATTE
	skull(parts, 2.2, Vector3(0, room.wall_height + 2.0, -0.6), BONE, room.wall.darkened(0.35))
	return parts.commit()


## Tas d'or contre la roche.
static func gold_heap() -> Mesh:
	var parts := begin()
	parts.blob(Vector3(4.4, 1.0, 2.6), Vector3(0, 0, 1.2), ROCK.darkened(0.2), 0.2, 10, 5)
	_coins(parts, Vector3(-1.0, 0.4, 0.8), 2.9, 2.2)
	_coins(parts, Vector3(2.4, 0.4, 0.2), 1.6, 1.0)
	_chest(parts, Vector3(1.4, 0.9, 1.3), 1.5, -0.3)
	return parts.commit()


## Bassin qui luit entre les rochers.
static func glow_pool() -> Mesh:
	var parts := begin(0.1)
	for i: int in 8:
		var angle := TAU * i / 8.0
		parts.blob(Vector3(1.4, 0.9, 1.1), Vector3(cos(angle) * 3.3, 0.3, 1.0 + sin(angle) * 2.0), ROCK.darkened(0.15 * (i % 2)), 0.25, 7, 5, i)
	parts.finish = F.LAMP
	parts.cylinder(3.0, 3.0, 0.1, Vector3(0, 0.75, 1.0), GLOW, Vector3.ZERO, 16)
	for i: int in 6: # Cristaux verts.
		parts.cylinder(0.35, 0.0, 1.6 + 0.7 * (i % 3), Vector3(-2.6 + i * 1.05, 1.5, 2.3 + 0.4 * sin(i * 2.0)), GLOW.lightened(0.08 * (i % 3)), Vector3(sin(i * 1.7) * 0.35, 0, cos(i * 2.1) * 0.35), 5)
	return parts.commit()


## Naufragé : squelette adossé, tricorne, bouteille.
static func castaway() -> Mesh:
	var parts := begin(0.1)
	parts.blob(Vector3(3.6, 1.8, 2.0), Vector3(0, 0.4, 1.8), ROCK, 0.22, 10, 6)
	for y: int in 4: # Côtes et colonne.
		parts.arch(Vector3(0, 1.5 + y * 0.32, 0.1), 0.55 - 0.05 * y, 0.12, 0.12, 0.0, TAU, BONE, Vector3(PI / 2.0, 0, 0), 10)
	parts.box(Vector3(0.18, 1.8, 0.18), Vector3(0, 1.8, 0.5), BONE)
	parts.sphere(0.55, 1.05, Vector3(0, 3.1, 0.1), BONE, 10)
	for x: float in [-0.2, 0.2]:
		parts.sphere(0.15, 0.3, Vector3(x, 3.12, -0.4), BLACK, 6)
		beam(parts, Vector3(x * 2.0, 1.2, 0.2), Vector3(x * 4.5, 1.3, -1.2), 0.17, BONE)
		beam(parts, Vector3(x * 4.5, 1.3, -1.2), Vector3(x * 5.0, 0.2, -1.8), 0.17, BONE)
		beam(parts, Vector3(x * 3.0, 2.5, 0.2), Vector3(x * 6.5, 1.4, -0.5), 0.15, BONE)
	parts.cylinder(0.95, 0.95, 0.12, Vector3(0, 3.55, 0.1), RED.darkened(0.2), Vector3.ZERO, 3)
	parts.cylinder(0.5, 0.4, 0.5, Vector3(0, 3.8, 0.1), BLACK, Vector3.ZERO, 9)
	parts.finish = F.LAMP
	_bottle(parts, Vector3(1.6, 1.2, -0.5), Color(0.05, 0.4, 0.15))
	parts.finish = F.MATTE
	_chest(parts, Vector3(-2.6, 0.2, 0.4), 1.1, 0.4)
	return parts.commit()


## Torche plantée dans la roche, tonneaux.
static func torch_rock() -> Mesh:
	var parts := begin(0.15)
	parts.blob(Vector3(3.0, 1.6, 1.9), Vector3(0.4, 0.2, 1.4), ROCK.lightened(0.04), 0.22, 9, 6)
	for x: float in [-1.6, 1.8]:
		beam(parts, Vector3(x, 0.6, 0.6), Vector3(x, 4.2, 0.0), 0.24, TIMBER)
		parts.finish = F.METAL
		parts.cylinder(0.3, 0.45, 0.5, Vector3(x, 4.3, 0.0), IRON, Vector3.ZERO, 8)
		parts.finish = F.MOLTEN
		parts.blob(Vector3(0.42, 0.8, 0.42), Vector3(x, 5.0, 0.0), Color(1.0, 0.55, 0.15), 0.2, 7, 6)
		parts.finish = F.MATTE
	parts.join(barrels(TIMBER.lightened(0.05), IRON.lightened(0.2)), Transform3D(Basis.IDENTITY, Vector3(-3.0, 0.2, 0.4)))
	return parts.commit()


static func stalactites() -> Mesh:
	var parts := begin()
	for i: int in 5:
		var tall := 1.4 + 1.5 * fposmod(i * 0.618, 1.0)
		parts.cylinder(0.02, 0.6, tall, Vector3(cos(i * 2.4) * 0.5 * i, 0.6 - tall / 2.0, sin(i * 2.4) * 0.5 * i), ROCK.lightened(0.05 * (i % 2)), Vector3.ZERO, 6)
	return parts.commit()


## Crâne de pierre au-dessus d'une bouche de grotte, orbites en feu ; origine : axe de la route.
static func stone_skull() -> Mesh:
	var parts := begin(0.1)
	var pale := ROCK.lightened(0.3)
	parts.blob(Vector3(9.4, 7.4, 5.2), Vector3(0, 19.4, 0.6), pale, 0.08, 16, 10)
	parts.blob(Vector3(6.2, 2.6, 3.8), Vector3(0, 13.7, -0.6), pale.darkened(0.06), 0.08, 12, 6)
	for side: float in [-1.0, 1.0]:
		parts.blob(Vector3(3.0, 1.9, 2.2), Vector3(side * 5.6, 15.6, -2.2), pale.lightened(0.05), 0.1, 9, 6)
		parts.blob(Vector3(2.7, 2.4, 1.6), Vector3(side * 3.7, 18.4, -3.9), BLACK, 0.06, 11, 7)
		parts.blob(Vector3(3.3, 0.8, 1.2), Vector3(side * 3.8, 21.0, -4.0), pale.lightened(0.08), 0.1, 9, 5)
		parts.finish = F.MOLTEN
		parts.sphere(0.95, 1.9, Vector3(side * 3.7, 18.3, -5.1), Color(1.0, 0.5, 0.12), 10)
		parts.finish = F.MATTE
	parts.blob(Vector3(0.9, 1.4, 0.8), Vector3(0, 16.0, -4.4), BLACK, 0.1, 7, 6)
	for i: int in 8: # Dents au-dessus de la route.
		var x := (i - 3.5) * 1.45
		var tall := 2.0 if i % 3 else 1.5
		parts.box(Vector3(1.25, tall, 1.0), Vector3(x, 12.0 - tall / 2.0, -3.6 + 0.09 * x * x), BONE.darkened(0.06 * (i % 2)))
	return parts.commit()
