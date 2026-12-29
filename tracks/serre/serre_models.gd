class_name SerreModels
extends ThemeModels
## Serre carnivore : plantes à urne, arche à dents, nervures de fonte, tuyaux de cuivre, lys violets.

const FRAME := Color(0.13, 0.25, 0.2)
const GLASS := Color(0.62, 0.85, 0.8)
const LEAF := Color(0.27, 0.56, 0.14)
const URN := Color(0.72, 0.74, 0.16)
const WINE := Color(0.62, 0.07, 0.2)
const LILY := Color(0.5, 0.16, 0.8)
const BRICK := Color(0.6, 0.36, 0.28)
const BARK := Color(0.45, 0.31, 0.2)
const ACID := Color(0.25, 0.8, 0.12)
## Axe du balancier, dans le repère de la pompe.
const PUMP_AXLE := Vector3(0, 4.3, 0.4)


## Feuille en lame : longue, pliée, arquée vers l'extérieur.
static func _blade(parts: PartMesh, at: Vector3, angle: float, length: float, width: float, color: Color, lift: float = 0.9, steps: int = 6) -> void:
	var out := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-out.z, 0, out.x)
	var rings: Array[PackedVector3Array] = []
	for i: int in steps + 1:
		var t := i / float(steps)
		var center := at + out * length * t * 0.75 + Vector3.UP * length * lift * (t - 0.75 * t * t)
		var w := width * sin(PI * clampf(t * 0.88 + 0.1, 0.0, 1.0))
		rings.append(PackedVector3Array([center + side * w + Vector3.UP * w * 0.35, center + Vector3.UP * 0.07, center - side * w + Vector3.UP * w * 0.35, center - Vector3.UP * 0.07]))
	parts.skin(rings, color)


static func _curl(parts: PartMesh, at: Vector3, angle: float, size: float) -> void:
	var out := Vector3(cos(angle), 0, sin(angle))
	var path: Array[Vector3] = [at]
	for i: int in 9:
		var turn := -PI * 0.5 + i * 0.75
		path.append(at + out * size * (0.55 + cos(turn) * (0.5 - 0.045 * i)) + Vector3.UP * size * (1.6 + sin(turn) * (0.5 - 0.045 * i)))
	parts.tube(path, size * 0.07, LEAF.lightened(0.15), 5, 2)


## Urne tachetée, lèvre charnue, couvercle, larges feuilles.
static func _pitcher(parts: PartMesh, at: Vector3, size: float, variant: float = 0.0) -> void:
	parts.finish = F.PAINT
	parts.shade = 0.25
	parts.lathe([Vector2(0.0, 0.0), Vector2(0.1, 0.55), Vector2(0.9, 1.15), Vector2(1.9, 1.3), Vector2(2.9, 1.0), Vector2(3.7, 1.12), Vector2(3.7, 0.9), Vector2(2.4, 0.5)].map(func(p: Vector2) -> Vector2: return p * size), URN, at, STAND, 14)
	parts.shade = 0.0
	var spots := 20 if size > 1.0 else 9
	for i: int in spots: # Taches.
		var angle := i * 2.4 + variant
		var y := 0.6 + 2.6 * fposmod(i * 0.618, 1.0)
		var r := lerpf(1.12, 1.3, sin(PI * clampf((y - 0.5) / 2.6, 0.0, 1.0))) if y < 2.4 else 1.1
		parts.sphere(0.2 * size, 0.34 * size, at + Vector3(cos(angle) * (r - 0.1), y, sin(angle) * (r - 0.1)) * size, WINE, 5)
	var lip: PackedVector3Array = []
	for i: int in 13:
		var angle := TAU * i / 12.0
		lip.append(at + Vector3(cos(angle) * 1.12, 3.72 + 0.28 * sin(angle), sin(angle) * 1.12) * size)
	var path: Array[Vector3] = []
	path.assign(lip)
	parts.tube(path, 0.27 * size, WINE.lightened(0.1), 7, 1)
	parts.loft([[1.1 * size, 3.9 * size, 0.35 * size, 0.1 * size], [0.9 * size, 5.0 * size, 0.9 * size, 0.12 * size], [-0.1 * size, 5.7 * size, 1.25 * size, 0.12 * size], [-1.5 * size, 5.6 * size, 0.9 * size, 0.1 * size], [-2.2 * size, 5.2 * size, 0.1 * size, 0.05 * size]], URN.lerp(LEAF, 0.35), at, Vector3.ZERO, 2.2, 10, 2)


static func pitcher() -> Mesh:
	var parts := begin()
	_pitcher(parts, Vector3.ZERO, 1.5)
	_pitcher(parts, Vector3(3.6, 0, 1.2), 0.75, 2.0)
	_pitcher(parts, Vector3(-3.4, 0, 0.6), 0.55, 4.0)
	parts.sway = 0.08
	parts.shade = 0.35
	for i: int in 9:
		_blade(parts, Vector3(0, 0, 0.8), 0.2 + i * 0.7, 6.5 + 1.5 * (i % 3), 1.05, LEAF.lightened(0.08 * (i % 3)), 0.9, 5)
	_curl(parts, Vector3(1.6, 0, -0.8), 0.4, 3.0)
	_curl(parts, Vector3(-1.8, 0, -0.6), 2.7, 2.4)
	return parts.commit()


## Une seule urne et peu de feuilles : pour les bosquets lointains.
static func small_pitcher() -> Mesh:
	var parts := begin()
	_pitcher(parts, Vector3.ZERO, 1.0)
	parts.sway = 0.08
	parts.shade = 0.35
	for i: int in 5:
		_blade(parts, Vector3(0, 0, 0.6), 0.2 + i * 1.26, 4.6 + (i % 3), 0.8, LEAF.lightened(0.08 * (i % 3)), 0.9, 4)
	return parts.commit()


## Dionée : deux mâchoires ourlées de cils.
static func flytrap() -> Mesh:
	var parts := begin(0.3)
	for k: int in 3:
		var foot: Vector3 = [Vector3.ZERO, Vector3(2.6, 0, 0.8), Vector3(-2.4, 0, 0.9)][k]
		var size: float = [1.5, 1.0, 0.85][k]
		var head: Vector3 = foot + Vector3(0, 3.4 * size, -0.5 * size)
		parts.finish = F.MATTE
		parts.tube([foot, foot + Vector3(0.3, 1.6 * size, 0.6 * size), head] as Array[Vector3], 0.17 * size, LEAF, 6, 3)
		parts.finish = F.PAINT
		for side: float in [-1.0, 1.0]:
			var tilt := Vector3(side * 0.6, 0, 0)
			var basis := Basis.from_euler(tilt)
			var jaw := head + Vector3(0, side * 0.35 * size, -0.3 * size)
			parts.lathe([Vector2(-0.12, 0.0), Vector2(-0.1, 1.2), Vector2(0.12, 1.25), Vector2(0.14, 0.0)].map(func(p: Vector2) -> Vector2: return p * size), LEAF.lightened(0.12), jaw, tilt + STAND, 12)
			parts.lathe([Vector2(-0.17, 0.0), Vector2(-0.17, 1.05), Vector2(0.17, 1.05), Vector2(0.17, 0.0)].map(func(p: Vector2) -> Vector2: return p * size), Color(0.86, 0.14, 0.26), jaw, tilt + STAND, 12)
			for i: int in 7:
				var angle := -PI + PI * i / 6.0
				var at := jaw + basis * Vector3(cos(angle) * 1.2, -side * 0.3, sin(angle) * 1.2) * size
				parts.cylinder(0.08 * size, 0.0, 0.75 * size, at, IVORY, Vector3(0 if side < 0.0 else PI, 0, 0), 4)
	parts.finish = F.MATTE
	parts.sway = 0.06
	for i: int in 8:
		_blade(parts, Vector3.ZERO, i * 0.8, 3.2, 0.6, LEAF.darkened(0.08 * (i % 2)), 0.6, 4)
	return parts.commit()


static func lily() -> Mesh:
	var parts := begin(0.3, 0.05)
	for i: int in 6:
		_blade(parts, Vector3.ZERO, i * 1.05, 1.9, 0.38, LEAF.lightened(0.1 * (i % 2)), 0.8, 3)
	for k: int in 3:
		var at: Vector3 = [Vector3(0, 1.15, 0), Vector3(0.85, 0.8, 0.4), Vector3(-0.7, 0.75, -0.5)][k]
		for i: int in 5:
			_blade(parts, at, TAU * i / 5.0 + k, 0.85, 0.25, LILY.lightened(0.12 * (i % 2)), 0.7, 2)
		parts.sphere(0.12, 0.3, at + Vector3.UP * 0.2, GOLD, 4)
	return parts.commit()


## Touffe de feuilles géantes, haute de six mètres.
static func giant_leaf() -> Mesh:
	var parts := begin(0.4, 0.12)
	for i: int in 9:
		_blade(parts, Vector3.ZERO, i * 2.4, 6.5 + 1.2 * (i % 3), 1.3, LEAF.darkened(0.1 * (i % 3)), 1.35)
	_curl(parts, Vector3.ZERO, 1.1, 3.4)
	return parts.commit()


static func fern() -> Mesh:
	var parts := begin(0.4, 0.06)
	for i: int in 11:
		_blade(parts, Vector3.ZERO, i * 2.4, 2.3 + 0.5 * (i % 3), 0.3, Color(0.22, 0.5, 0.17).lightened(0.09 * (i % 3)), 0.85, 4)
	return parts.commit()


## Mâchoire : anneau de fonte riveté, longues dents, lierre, moteurs au pied.
static func jaw_gate(half: float) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	var r := half + 1.6
	parts.arch(Vector3(0, 0.6, 0), r, 2.6, 1.7, -4.0, 184.0, IRON.lightened(0.05), ACROSS, 26)
	parts.finish = F.METAL
	parts.arch(Vector3(0, 0.6, 0), r + 0.75, 0.5, 0.5, 0.0, 180.0, COPPER, ACROSS, 26)
	for z: float in [-1.35, 1.35]:

		for i: int in 17:
			var angle := PI * i / 16.0
			parts.sphere(0.22, 0.4, Vector3(-cos(angle) * r, 0.6 + sin(angle) * r, z), COPPER.lightened(0.15), 6)
	parts.finish = F.PAINT
	for i: int in 13:
		var angle := PI * (i + 1.0) / 14.0
		var out := Vector3(-cos(angle), sin(angle), 0)
		var long := lerpf(1.0, 3.4 if i % 2 == 0 else 2.4, smoothstep(0.45, 0.85, out.y)) # Courtes sur les côtés : la route reste libre.
		var turn := Vector3(0, 0, atan2(out.y, out.x) + PI / 2.0)
		parts.cylinder(0.75, 0.45, long * 0.55, out * (r - 0.8 - long * 0.27) + Vector3.UP * 0.6, Color(0.88, 0.2, 0.32), turn, 8)
		parts.cylinder(0.45, 0.0, long * 0.5, out * (r - 0.8 - long * 0.78) + Vector3.UP * 0.6, Color(0.98, 0.85, 0.4), turn, 8)
	for side: float in [-1.0, 1.0]:
		parts.finish = F.METAL
		parts.lathe([Vector2(-2.2, 0.0), Vector2(-2.2, 1.5), Vector2(2.2, 1.5), Vector2(2.2, 0.0)], COPPER.darkened(0.1), Vector3(side * (r + 0.4), 1.1, 0), Vector3(0, PI / 2.0, 0), 14)
		plate(parts, star(12, 1.5, 2.0, 0.5), 0.5, Vector3(side * (r + 0.4), 1.1, -2.3), BRASS)
	parts.finish = F.MATTE
	parts.shade = 0.35
	parts.sway = 0.05
	for i: int in 24:
		var angle := PI * (0.06 + 0.9 * fposmod(i * 0.618, 1.0))
		parts.blob(Vector3(1.4, 0.7, 1.3), Vector3(-cos(angle) * (r + 1.0), 0.8 + sin(angle) * (r + 1.0), sin(i * 2.0) * 0.8), LEAF.lightened(0.07 * (i % 4)), 0.25, 7, 4, i)
	return parts.commit()


## Nervure de la serre : deux arcs de fonte reliés par des cercles, colonnes.
static func iron_rib(half: float) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var outer := vault(half + 4.0, 20.0, 0.15, -0.6, 22, 6.0)
	var inner := vault(half + 2.0, 17.6, 0.15, -0.6, 22, 6.0)
	rib(parts, outer, 0.8, 0.7, FRAME)
	rib(parts, inner, 0.7, 0.5, FRAME)
	for i: int in range(3, 22):
		var a := (outer[i] + inner[i]) / 2.0
		parts.torus(0.85, 0.16, FRAME.lightened(0.08), Vector3(a.x, a.y, 0), ACROSS, 10)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(3.6, 1.6, 2.2), Vector3(side * (half + 3.0), 0.3, 0), Color(0.42, 0.44, 0.38))
		parts.finish = F.LAMP
		parts.box(Vector3(1.4, 0.35, 0.15), Vector3(side * (half + 3.0), 0.55, -1.15), FLAME)
		parts.finish = F.PAINT
	parts.finish = F.MATTE
	parts.sway = 0.07
	parts.shade = 0.3
	for i: int in 16: # Lianes qui pendent.
		var at: Vector2 = inner[3 + (i * 7) % 18]
		var drop := 1.2 + 1.6 * fposmod(i * 0.618, 1.0)
		parts.blob(Vector3(0.6, drop, 0.55), Vector3(at.x, at.y - drop * 0.6, sin(i * 1.9) * 0.4), LEAF.darkened(0.12 * (i % 3)), 0.28, 6, 4, i)
	return parts.commit()


## Pavillon de verre à lanternon, une fleur rouge à l'intérieur se devine par les arcades.
static func pavilion() -> Mesh:
	var parts := begin()
	var r := 24.0
	parts.shade = 0.3
	parts.lathe([Vector2(-3.0, r + 2.5), Vector2(1.6, r + 1.5), Vector2(1.6, 0.0)], Color(0.4, 0.43, 0.36), Vector3.ZERO, STAND, 24)
	parts.shade = 0.0
	parts.finish = F.ICE
	parts.lathe([Vector2(1.6, r - 0.6), Vector2(13.0, r - 0.6)], GLASS, Vector3.ZERO, STAND, 24)
	var curve: PackedVector2Array = []
	for i: int in 8:
		var angle := PI / 2.0 * i / 8.0
		curve.append(Vector2(14.0 + sin(angle) * 17.0, cos(angle) * r))
	curve.append(Vector2(30.6, 4.0))
	parts.lathe(curve, GLASS, Vector3.ZERO, STAND, 24)
	parts.finish = F.PAINT
	parts.torus(r, 0.9, FRAME, Vector3(0, 13.6, 0), STAND, 24)
	parts.torus(r * 0.8, 0.5, FRAME, Vector3(0, 24.3, 0), STAND, 24)
	for i: int in 24:
		var angle := TAU * i / 24.0
		var out := Vector3(cos(angle), 0, sin(angle))
		var path: Array[Vector3] = [out * r + Vector3.UP * 1.0]
		for point: Vector2 in curve:
			path.append(out * (point.y + 0.15) + Vector3.UP * point.x)
		parts.tube(path, 0.42, FRAME, 4, 1)
		if i % 2 == 0:
			parts.arch(Vector3(cos(angle + TAU / 48.0), 0, sin(angle + TAU / 48.0)) * (r - 0.3) + Vector3.UP * 9.2, 2.7, 0.6, 0.5, 0.0, 180.0, FRAME, Vector3(0, -angle - TAU / 48.0, 0), 8)
	parts.lathe([Vector2(30.4, 4.4), Vector2(31.2, 4.4), Vector2(35.0, 3.9), Vector2(37.5, 2.2), Vector2(38.6, 0.4), Vector2(43.0, 0.0)], FRAME.lightened(0.1), Vector3.ZERO, STAND, 12)
	parts.finish = F.LAMP
	for i: int in 9: # Fleur géante au centre, visible au travers des arcades.
		_blade(parts, Vector3(0, 2, 0) + Vector3(cos(i * 0.7), 0, sin(i * 0.7)) * 14.0, i * 0.7, 16.0, 3.4, Color(0.9, 0.12, 0.22), 0.7)
	return parts.commit()


## Coque de la grande verrière qui couvre tout le circuit : nervures et liernes seulement.
static func great_vault(half: Vector2, height: float) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	for i: int in 20:
		var angle := PI * i / 20.0
		var out := Vector3(cos(angle) * half.x, 0, sin(angle) * half.y)
		var path: Array[Vector3] = []
		for k: int in 25:
			var t := PI * k / 24.0
			path.append(out * cos(t) + Vector3.UP * (sin(t) * height - 4.0))
		parts.tube(path, 2.0, FRAME, 5, 1)
	for level: int in range(1, 8):
		var t := PI / 2.0 * level / 8.0
		var ring: Array[Vector3] = []
		for k: int in 41:
			ring.append(Vector3(cos(TAU * k / 40.0) * half.x * cos(t), sin(t) * height - 4.0, sin(TAU * k / 40.0) * half.y * cos(t)))
		parts.tube(ring, 1.1 if level % 2 else 1.9, FRAME.lightened(0.05), 5, 1)
	return parts.commit()


static func pipe_stand() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.cylinder(0.85, 0.85, 1.0, Vector3(0, 0.5, 0), COPPER, Vector3.ZERO, 10)
	parts.cylinder(1.3, 1.3, 0.05, Vector3(0, 0.03, 0), COPPER.darkened(0.2), Vector3.ZERO, 10)
	parts.cylinder(1.15, 1.15, 0.05, Vector3(0, 0.88, 0), COPPER.darkened(0.2), Vector3.ZERO, 10)
	return parts.commit()


static func copper_pipe(parts: PartMesh, from: Vector3, to: Vector3) -> void:
	pipe(parts, from, to, COPPER, 0.9)


## Rocher moussu.
static func mossy_rock() -> Mesh:
	return begin(0.35).blob(Vector3(2.6, 1.9, 2.1), Vector3(0, 0.6, 0), Color(0.32, 0.36, 0.33), 0.2, 9, 6) \
			.blob(Vector3(2.2, 0.8, 1.8), Vector3(0.1, 1.75, 0), Color(0.36, 0.6, 0.18), 0.2, 8, 4, 1.0).commit()


## Reine de la serre : dionée géante sur une tige torse, 40 m de haut, gueule vers -Z.
static func queen() -> Mesh:
	var parts := begin(0.1)
	parts.tube([Vector3(0, -2, 6), Vector3(3, 7, 4), Vector3(-2.4, 16, 3), Vector3(0, 27, 0)] as Array[Vector3], 1.9, LEAF, 10, 6)
	for i: int in 9: # Rosette.
		var angle := TAU * i / 9.0
		var out := Vector3(cos(angle), 0, sin(angle))
		parts.loft([[0.0, 0.0, 0.8, 0.4], [-6.0, 3.4, 3.2, 0.3], [-13.0, 4.0, 3.6, 0.25], [-19.0, 0.6, 0.3, 0.12]], LEAF.lightened(0.07 * (i % 3)), out, Vector3(0, -angle - PI / 2.0, 0), 2.2, 8, 3)
	for lip: float in [-1.0, 1.0]: # Deux lobes bordés d'épines.
		var tilt := Vector3(lip * 0.42 + 0.1, 0, 0)
		var basis := Basis.from_euler(tilt)
		var hinge := Vector3(0, 29.0, 3.0)
		parts.loft([[1.0, 0.0, 4.0, 1.0], [-3.0, lip * 1.4, 8.6, 1.6], [-9.0, lip * 1.6, 9.4, 1.5], [-14.0, lip * 0.6, 5.4, 0.8], [-15.6, 0.0, 2.0, 0.3]], LEAF.lightened(0.1), hinge, tilt, 2.3, 16, 3)
		parts.finish = F.PAINT
		parts.loft([[-1.0, lip * 0.2, 3.4, 0.6], [-4.0, lip * 0.5, 7.4, 1.0], [-9.0, lip * 0.5, 8.0, 0.9], [-13.4, lip * 0.1, 4.2, 0.4]], WINE.lightened(0.12), hinge, tilt, 2.3, 14, 3)
		parts.finish = F.MATTE
		for i: int in 15:
			var angle := lerpf(-1.25, 1.25, i / 14.0)
			var edge := Vector3(sin(angle) * 9.2, 0, -6.4 - cos(angle) * 9.0)
			parts.cylinder(0.5, 0.04, 4.2, hinge + basis * (edge + Vector3(0, -lip * 1.6, 0)), IVORY, Vector3(tilt.x + (PI if lip > 0.0 else 0.0), 0, 0), 6)
	parts.finish = F.LAMP
	for i: int in 7:
		parts.sphere(0.7, 1.4, Vector3((i - 3) * 1.8, 25.6 + 0.6 * (i % 2), -4.0 - (i * 5) % 7), Color(0.5, 1.0, 0.4), 8)
	return parts.commit()


## Gueule qui mord la route : tige enracinée au bord, à droite. Zone de morsure centrée sur l'origine.
static func biter() -> Mesh:
	var parts := begin()
	parts.tube([Vector3(9.4, -9, 0.4), Vector3(9.6, 1, 0.4), Vector3(7.6, 6.4, 0.2), Vector3(3.2, 7.4, 0), Vector3(0.2, 5.4, 0), Vector3(0, 3.4, 0)] as Array[Vector3], 0.55, LEAF, 8, 4)
	for side: float in [-1.0, 1.0]:
		parts.loft([[-2.4, 0.9, 0.5, 0.5], [-1.4, 1.5, 1.2, 1.2], [1.4, 1.5, 1.2, 1.2], [2.4, 0.9, 0.5, 0.5]], LEAF.lightened(0.12), Vector3(side * 1.5, 0.9, 0), Vector3(0, 0, side * 0.32), 2.2, 12, 2)
		parts.finish = F.PAINT
		parts.loft([[-2.0, 1.3, 0.4, 0.6], [0.0, 1.5, 0.8, 1.0], [2.0, 1.3, 0.4, 0.6]], WINE.lightened(0.15), Vector3(side * 0.9, 0.7, 0), Vector3(0, 0, side * 0.32), 2.2, 10, 2)
		parts.finish = F.MATTE
		for i: int in 6:
			parts.cylinder(0.05, 0.24, 1.3, Vector3(side * (2.2 - 0.25 * absf(i - 2.5)), 0.75, (i - 2.5) * 0.85), IVORY, Vector3.ZERO, 5)
	return parts.commit()


## Deux feuilles géantes qui se rejoignent au-dessus de la route et s'égouttent. `variant` change les fleurs du pied.
static func leaf_arch(half: float, variant: int = 0) -> Mesh:
	var parts := begin(0.15, 0.05)
	for side: float in [-1.0, 1.0]:
		for k: int in 3: # Une grande lame et deux petites, décalées le long de la route.
			var size: float = [1.0, 0.72, 0.6][k]
			var z: float = [0.0, 2.6, -2.8][k]
			var rings: Array[PackedVector3Array] = []
			for i: int in 9:
				var t := i / 8.0
				var angle := t * PI * 0.56
				var at := Vector3(side * (cos(angle) * (half + 2.6)), sin(angle) * 15.0 * size, z)
				var w := 4.6 * size * sin(PI * clampf(t * 0.9 + 0.06, 0.0, 1.0))
				var up := Vector3(side * cos(angle), sin(angle), 0)
				rings.append(PackedVector3Array([at + Vector3(0, 0, w) + up * w * 0.3, at + up * 0.12, at + Vector3(0, 0, -w) + up * w * 0.3, at - up * 0.12]))
			parts.skin(rings, LEAF.lightened(0.09 * ((k + variant) % 3)))
		parts.finish = F.LAMP
		for i: int in 3:
			parts.sphere(0.2, 0.7, Vector3(side * (2.0 + i * 1.8), 12.6 - i * 0.7, (i - 1) * 1.2), Color(0.4, 0.85, 0.5), 6)
		parts.finish = F.MATTE
		for i: int in 5:
			_orchid(parts, Vector3(side * (half + 1.6 + 0.6 * (i % 2)), 1.5 + 0.5 * (i % 3), (i - 2) * 1.1), 0.8, [Color(0.92, 0.3, 0.65), LILY, Color(1.0, 0.66, 0.2)][variant % 3], side)
	return parts.commit()


# --- Intérieurs : le mobilier regarde vers -Z, la route ; le mur est derrière


## Fleur d'orchidée de face (vers -Z) : cinq pétales et un labelle.
static func _orchid(parts: PartMesh, at: Vector3, size: float, color: Color, lean: float = 0.0) -> void:
	parts.cylinder(0.05, 0.04, at.y, Vector3(at.x, at.y / 2.0, at.z + 0.1), LEAF.darkened(0.1), Vector3.ZERO, 4)
	for i: int in 5:
		var angle := PI / 2.0 + TAU * i / 5.0 + lean * 0.2
		parts.blob(Vector3(0.34, 0.2, 0.07) * size, at + Vector3(cos(angle), sin(angle), 0) * 0.34 * size, color.lightened(0.12 * (i % 2)), 0.05, 6, 4, i) if i % 5 else parts.blob(Vector3(0.2, 0.36, 0.07) * size, at + Vector3(0, 0.36, 0) * size, color, 0.05, 6, 4)
	parts.sphere(0.13 * size, 0.24 * size, at + Vector3(0, -0.05, -0.12) * size, GOLD, 5)


## Repli charnu du gosier, d'un pied à l'autre.
static func flesh_rib(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.3, 0.0), 2.4, 1.5, Color(0.86, 0.3, 0.42), 0.0, 2.2)
	rib(parts, room.outline(-0.1, 0.0), 1.3, 1.1, WINE.lightened(0.05), 3.4, 2.2)
	parts.finish = F.LAMP
	for i: int in 7:
		var x := cos(PI * (i + 0.5) / 7.0) * room.half * 0.86
		parts.sphere(0.28, 0.5, Vector3(x, room.ceiling_at(x) - 1.7, 0), ACID, 7)
	return parts.commit()


## Vrilles qui pendent du palais, gouttes de suc lumineuses au bout.
static func tendrils(room: Interiors.Room) -> Mesh:
	var parts := begin()
	for i: int in 6:
		var x := (i - 2.5) * room.span * 0.33
		var top := room.ceiling_at(x) - 0.3
		var low := maxf(top - 2.6 - 1.6 * fposmod(i * 0.618, 1.0), 7.4)
		var z := sin(i * 2.4) * 2.4
		parts.finish = F.PAINT
		parts.tube([Vector3(x, top, z), Vector3(x + 0.5, lerpf(top, low, 0.5), z + 0.3), Vector3(x, low, z)] as Array[Vector3], 0.17, Color(0.9, 0.4, 0.5), 6, 3)
		parts.finish = F.LAMP
		parts.lathe([Vector2(-0.95, 0.0), Vector2(-0.6, 0.42), Vector2(-0.2, 0.34), Vector2(0.15, 0.0)], ACID, Vector3(x, low, z), STAND, 9)
	return parts.commit()


## Mare de suc digestif, os et volant de kart à moitié dissous.
static func acid_pool() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.lathe([Vector2(0.0, 3.0), Vector2(0.7, 2.7), Vector2(0.9, 2.2), Vector2(0.55, 1.9)], WINE.lightened(0.18), Vector3(0, 0, 0.2), STAND, 14)
	parts.finish = F.LAMP
	parts.cylinder(2.1, 2.1, 0.1, Vector3(0, 0.66, 0.2), ACID, Vector3.ZERO, 14)
	for i: int in 5:
		parts.sphere(0.22 + 0.08 * (i % 3), 0.4, Vector3(cos(i * 2.4) * 1.2, 0.8, 0.2 + sin(i * 2.4) * 1.2), ACID.lightened(0.2), 7)
	parts.finish = F.MATTE
	for i: int in 3:
		var turn := Vector3(0.2, i * 1.3, 0.7 - 0.5 * i)
		parts.box(Vector3(1.7, 0.2, 0.2), Vector3(-0.9 + i * 0.7, 1.2 + 0.15 * i, 0.4 * sin(i * 2.0)), IVORY, turn)
		for side: float in [-1.0, 1.0]:
			parts.sphere(0.2, 0.36, Vector3(-0.9 + i * 0.7, 1.2 + 0.15 * i, 0.4 * sin(i * 2.0)) + Basis.from_euler(turn) * Vector3(side * 0.85, 0, 0), IVORY, 6)
	parts.finish = F.PAINT
	parts.torus(0.62, 0.13, IRON, Vector3(1.3, 1.25, -0.3), ACROSS + Vector3(0.5, 0.4, 0), 14)
	return parts.commit()


## Papilles dressées, du plus haut au plus bas.
static func villi() -> Mesh:
	var parts := begin(0.35)
	parts.finish = F.PAINT
	for i: int in 13:
		var x := (i - 6) * 0.52
		var z := 1.0 * sin(i * 2.4) + 0.4
		var tall := 2.0 + 1.6 * fposmod(i * 0.618, 1.0)
		parts.tube([Vector3(x, 0, z), Vector3(x + 0.15, tall * 0.6, z), Vector3(x - 0.1, tall, z - 0.5)] as Array[Vector3], 0.2, Color(0.9, 0.36, 0.48).lightened(0.06 * (i % 3)), 6, 2)
		parts.finish = F.LAMP if i % 3 == 0 else F.PAINT
		parts.sphere(0.32, 0.6, Vector3(x - 0.1, tall + 0.1, z - 0.5), Color(0.95, 0.3, 0.5) if i % 3 == 0 else Color(0.95, 0.55, 0.6), 7)
		parts.finish = F.PAINT
	return parts.commit()


## Grappe d'œufs translucides.
static func egg_nest() -> Mesh:
	var parts := begin(0.2)
	parts.finish = F.PAINT
	for i: int in 6:
		parts.blob(Vector3(1.4, 0.6, 1.1), Vector3(cos(i * 1.05) * 1.8, 0.3, 0.4 + sin(i * 1.05) * 1.1), WINE.lightened(0.12), 0.2, 7, 4, i)
	parts.finish = F.LAMP
	for i: int in 6:
		var size := 1.0 - 0.09 * i
		parts.lathe([Vector2(0.0, 0.3), Vector2(0.5, 0.72), Vector2(1.1, 0.7), Vector2(1.7, 0.4), Vector2(1.95, 0.0)].map(func(p: Vector2) -> Vector2: return p * size), Color(0.55, 0.62, 0.1).lerp(ACID, 0.2 * (i % 3)), Vector3(cos(i * 2.4) * 0.36 * i, 0.5, 0.4 + sin(i * 2.4) * 0.26 * i), STAND, 10)
	return parts.commit()


## Ferme ogivale de la serre : fonte ouvragée, colonnettes, fleuron.
static func conservatory_rib(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var outer := room.outline(-0.2, 0.0)
	rib(parts, outer, 0.5, 0.4, FRAME)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.5)
		var high := room.ceiling_at(room.span + 0.5)
		parts.lathe([Vector2(0.0, 0.6), Vector2(0.9, 0.6), Vector2(1.1, 0.28), Vector2(high - 1.4, 0.22), Vector2(high - 0.6, 0.5), Vector2(high - 0.3, 0.5)], FRAME.lightened(0.05), Vector3(x, 0, 0), STAND, 10)
		for i: int in 3: # Volutes entre la colonnette et l'arc.
			parts.torus(0.95 - 0.2 * i, 0.12, FRAME.lightened(0.12), Vector3(x - side * (1.1 + i * 1.5), high - 0.6 + i * 1.15, 0), ACROSS, 12)
	parts.finish = F.METAL
	parts.sphere(0.45, 0.9, Vector3(0, room.top() - 0.9, 0), GOLD, 8)
	return parts.commit()


## Jardin suspendu : trois vasques d'orchidées, liernes de la verrière, lampes.
static func hanging_garden(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var path := room.outline(-0.1, 0.0)
	for i: int in range(5, path.size() - 5, 2):
		parts.box(Vector3(0.14, 0.14, room.bay * 0.96), Vector3(path[i].x, path[i].y, 0), FRAME)
	for k: int in 3:
		var x := (k - 1) * room.span * 0.68
		var y := room.wall_height + (4.2 if k == 1 else 1.7)
		parts.finish = F.METAL
		parts.lathe([Vector2(-0.7, 0.0), Vector2(-0.5, 0.7), Vector2(0.0, 1.15), Vector2(0.12, 1.15)], COPPER, Vector3(x, y, 0), STAND, 12)
		for i: int in 3:
			var angle := TAU * i / 3.0
			beam(parts, Vector3(x + cos(angle) * 1.1, y, sin(angle) * 1.1), Vector3(x, room.ceiling_at(x) - 0.3, 0), 0.07, IRON)
		parts.finish = F.MATTE
		for i: int in 6:
			_blade(parts, Vector3(x, y, 0), i * 1.05 + k, 2.0, 0.24, LEAF.lightened(0.08 * (i % 3)), 0.15, 3)
		var color: Color = [Color(0.92, 0.3, 0.65), Color(1.0, 0.66, 0.2), LILY.lightened(0.15)][k]
		for i: int in 7:
			var angle := i * 0.9
			parts.blob(Vector3(0.42, 0.34, 0.42), Vector3(x + cos(angle) * 1.05, y + 0.25 + 0.3 * (i % 2), sin(angle) * 1.05), color.lightened(0.1 * (i % 2)), 0.3, 6, 4, i)
	return parts.commit()


## Grande orchidée au-dessus de l'entrée de la serre.
static func orchid_front(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.top() + 1.2
	parts.finish = F.PAINT
	for i: int in 5:
		var angle := PI / 2.0 + TAU * i / 5.0
		var petal := Basis(Vector3.BACK, angle) * Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, PI / 2.0) # Z vers le bout, plat face à la route.
		parts.loft([[-0.5, 0.0, 0.2, 0.1], [0.4, 0.0, 1.5, 0.22], [2.2, 0.0, 1.7, 0.22], [3.2, 0.0, 0.3, 0.1]], Color(0.92, 0.3, 0.65).lightened(0.12 * (i % 2)), Vector3(0, y, -1.0 - 0.1 * (i % 2)), petal.get_euler(), 2.2, 10, 3)
	parts.sphere(0.9, 1.6, Vector3(0, y - 0.2, -1.5), GOLD, 10)
	parts.sphere(0.45, 0.8, Vector3(0, y - 0.6, -2.1), WINE, 8)
	return parts.commit()


## Gradin fleuri : pots de terre et orchidées sur trois marches.
static func orchid_steps(color: Color) -> Mesh:
	var parts := begin(0.12)
	for row: int in 3:
		parts.box(Vector3(7.6, 0.18, 1.2), Vector3(0, 0.75 + row * 0.85, -0.7 + row * 1.15), FRAME.lightened(0.25))
		for x: float in [-3.6, 0.0, 3.6]:
			parts.box(Vector3(0.14, 0.75 + row * 0.85, 1.0), Vector3(x, (0.75 + row * 0.85) / 2.0, -0.7 + row * 1.15), FRAME.lightened(0.1))
		for i: int in 5:
			var at := Vector3((i - 2) * 1.5 + 0.4 * (row % 2), 0.84 + row * 0.85, -0.7 + row * 1.15)
			parts.cylinder(0.26, 0.38, 0.55, at + Vector3.UP * 0.27, BRICK.lightened(0.12), Vector3.ZERO, 8)
			for k: int in 3:
				_blade(parts, at + Vector3.UP * 0.5, k * 2.1 + i, 0.9, 0.13, LEAF.lightened(0.08 * k), 0.6, 2)
			var bloom := color.lerp(Color.WHITE, 0.16 * ((i + row) % 3))
			for k: int in 3:
				parts.blob(Vector3(0.34, 0.3, 0.16), at + Vector3(0.28 * sin(k * 2.4), 1.15 + 0.34 * k, -0.1 * k), bloom, 0.32, 6, 4, i + k)
	return parts.commit()


## Fontaine de cuivre à deux vasques, nénuphars.
static func fountain() -> Mesh:
	var parts := begin(0.1)
	parts.lathe([Vector2(0.0, 2.6), Vector2(1.0, 2.5), Vector2(1.0, 2.1), Vector2(0.6, 2.0)], Color(0.62, 0.62, 0.55), Vector3(0, 0, 0.2), STAND, 16)
	parts.finish = F.METAL
	parts.lathe([Vector2(0.4, 0.5), Vector2(1.8, 0.3), Vector2(2.4, 1.4), Vector2(2.5, 1.4), Vector2(2.2, 0.3), Vector2(3.6, 0.22), Vector2(4.0, 0.8), Vector2(4.1, 0.0)], COPPER, Vector3(0, 0, 0.2), STAND, 14)
	parts.finish = F.FLOW
	parts.cylinder(2.1, 2.1, 0.1, Vector3(0, 0.8, 0.2), Color(0.6, 0.9, 0.85), Vector3.ZERO, 16)
	parts.cylinder(1.5, 1.35, 1.6, Vector3(0, 1.65, 0.2), Color(0.7, 0.95, 0.92), Vector3.ZERO, 14)
	parts.cylinder(0.95, 0.75, 1.6, Vector3(0, 3.2, 0.2), Color(0.7, 0.95, 0.92), Vector3.ZERO, 12)
	parts.finish = F.MATTE
	for i: int in 5:
		parts.cylinder(0.4, 0.45, 0.06, Vector3(cos(i * 1.4 + 0.5) * 1.75, 0.9, 0.2 + sin(i * 1.4 + 0.5) * 1.75), LEAF.lightened(0.1), Vector3.ZERO, 8)
	return parts.commit()


## Ferme de la salle des pompes : poteaux de fonte, gros collecteurs de cuivre au plafond.
static func pipe_frame(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	var y := room.wall_height - 0.2
	parts.box(Vector3(room.half * 1.98, 0.6, 0.5), Vector3(0, y, 0), FRAME.lightened(0.05))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.45)
		parts.box(Vector3(0.7, y, 0.7), Vector3(x, y / 2.0, 0), FRAME.lightened(0.05))
		parts.box(Vector3(1.1, 1.0, 1.1), Vector3(x, 0.4, 0), COPPER.darkened(0.2))
		beam(parts, Vector3(x, y - 1.9, 0), Vector3(x - side * 1.9, y, 0), 0.35, FRAME.lightened(0.12))
		beam(parts, Vector3(room.half * 0.5 * side, y, 0), Vector3(room.half * 0.5 * side, room.ceiling_at(room.half * 0.5) - 0.2, 0), 0.35, FRAME.lightened(0.12))
		parts.finish = F.METAL
		pipe(parts, Vector3(side * (room.span + 1.5), 0, -0.9), Vector3(side * (room.span + 1.5), y + 0.6, -0.9), COPPER, 0.32)
		parts.finish = F.PAINT
	return parts.commit()


## Rampe d'arrosage : tuyaux longs, pommes qui coulent sur les bas-côtés, lanternes.
static func sprinkler(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.wall_height + 0.9
	parts.finish = F.METAL
	for x: float in [-0.62, 0.0, 0.62]:
		var size := 0.55 if x == 0.0 else 0.32
		parts.cylinder(size, size, room.bay * 1.02, Vector3(x * room.span, y, 0), COPPER.lightened(0.06 if x == 0.0 else 0.0), Vector3(PI / 2.0, 0, 0), 10)
		parts.torus(size + 0.06, 0.12, BRASS, Vector3(x * room.span, y, 1.5), Vector3(0, PI / 2.0, 0), 12)
	for side: float in [-1.0, 1.0]:
		var out := side * (room.span + 2.2)
		parts.cylinder(0.14, 0.14, room.span * 0.38 + 2.2, Vector3((side * 0.62 * room.span + out) / 2.0, y - 0.1, 0), COPPER, Vector3(0, 0, PI / 2.0), 7)
		parts.lathe([Vector2(-1.1, 0.5), Vector2(-0.8, 0.45), Vector2(-0.5, 0.14), Vector2(0.0, 0.14)], BRASS, Vector3(out, y - 0.1, 0), STAND, 10)
		parts.finish = F.FLOW
		parts.cylinder(0.75, 0.4, y - 1.3, Vector3(out, (y - 1.3) / 2.0, 0), Color(0.72, 0.95, 0.92), Vector3.ZERO, 8)
		parts.finish = F.METAL
		parts.cylinder(0.04, 0.04, 1.6, Vector3(side * room.span * 0.34, y - 0.8, 0), IRON, Vector3.ZERO, 4)
		_lantern(parts, Vector3(side * room.span * 0.34, y - 2.0, 0), 0.8, COPPER, FLAME)
		parts.finish = F.METAL
	return parts.commit()


## Manomètre géant et tuyaux au-dessus de la porte.
static func pump_front(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.door + 1.7
	parts.finish = F.METAL
	parts.torus(1.7, 0.3, BRASS, Vector3(0, y, -0.9), ACROSS, 22)
	for side: float in [-1.0, 1.0]:
		pipe(parts, Vector3(side * 1.8, y, -0.9), Vector3(side * (room.span + 1.8), y, -0.9), COPPER, 0.42)
		pipe(parts, Vector3(side * (room.span + 1.8), y, -0.9), Vector3(side * (room.span + 1.8), 0, -0.9), COPPER, 0.42)
		parts.sphere(0.6, 1.2, Vector3(side * (room.span + 1.8), y, -0.9), COPPER, 10)
	parts.finish = F.LAMP
	parts.cylinder(1.6, 1.6, 0.2, Vector3(0, y, -0.85), IVORY.darkened(0.25), Vector3(PI / 2.0, 0, 0), 22)
	parts.finish = F.MATTE
	for i: int in 9:
		var angle := -0.6 + (PI + 1.2) * i / 8.0
		parts.box(Vector3(0.36, 0.1, 0.06), Vector3(cos(angle) * 1.28, y + sin(angle) * 1.28, -1.0), IRON if i > 2 else WINE, Vector3(0, 0, angle))
	parts.box(Vector3(1.3, 0.16, 0.08), Vector3(0.4, y + 0.4, -1.05), WINE, Vector3(0, 0, 0.8))
	return parts.commit()


## Chaudière de cuivre couchée, manomètre, foyer.
static func boiler() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.lathe([Vector2(-3.2, 0.0), Vector2(-3.0, 1.0), Vector2(-2.5, 1.5), Vector2(2.5, 1.5), Vector2(3.0, 1.0), Vector2(3.2, 0.0)], COPPER, Vector3(0, 2.4, 0.6), Vector3.ZERO, 18)
	for x: float in [-2.0, 0.0, 2.0]:
		parts.torus(1.53, 0.13, BRASS, Vector3(x, 2.4, 0.6), Vector3.ZERO, 18)
	parts.cylinder(0.45, 0.6, 3.2, Vector3(1.2, 5.2, 0.6), COPPER.darkened(0.1), Vector3.ZERO, 10)
	parts.torus(0.5, 0.1, BRASS, Vector3(-1.0, 3.0, -0.95), ACROSS, 14)
	parts.finish = F.MATTE
	for x: float in [-2.2, 2.2]:
		parts.box(Vector3(0.7, 1.2, 2.4), Vector3(x, 0.6, 0.6), BRICK.darkened(0.15))
	parts.finish = F.LAMP
	parts.cylinder(0.46, 0.46, 0.1, Vector3(-1.0, 3.0, -0.95), IVORY.darkened(0.25), Vector3(PI / 2.0, 0, 0), 14)
	parts.box(Vector3(1.3, 0.6, 0.1), Vector3(0.9, 2.0, -0.9), Color(0.95, 0.4, 0.1))
	return parts.commit()


## Pompe à balancier : corps de cuivre et bâti. Le balancier est à part, voir pump_beam().
static func pump() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(6.4, 0.6, 2.6), Vector3(0, 0.3, 0.4), Color(0.45, 0.47, 0.42))
	parts.finish = F.PAINT
	for z: float in [-0.35, 1.15]:
		beam(parts, Vector3(-0.9, 0.5, z), Vector3(0, 4.3, z), 0.35, FRAME.lightened(0.1))
		beam(parts, Vector3(0.9, 0.5, z), Vector3(0, 4.3, z), 0.35, FRAME.lightened(0.1))
	parts.finish = F.METAL
	parts.cylinder(0.18, 0.18, 2.0, PUMP_AXLE, BRASS, Vector3(PI / 2.0, 0, 0), 8)
	for x: float in [-2.3, 2.3]:
		parts.lathe([Vector2(0.5, 0.75), Vector2(2.0, 0.75), Vector2(2.2, 0.9), Vector2(2.4, 0.9), Vector2(2.4, 0.2)], COPPER, Vector3(x, 0, 0.4), STAND, 12)
	return parts.commit()


## Balancier et ses deux tiges, origine sur l'axe.
static func pump_beam() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.loft([[-3.0, 0.0, 0.16, 0.22], [0.0, 0.0, 0.2, 0.42], [3.0, 0.0, 0.16, 0.22]], WINE, Vector3.ZERO, Vector3(0, PI / 2.0, 0), 5.0, 8, 2)
	parts.finish = F.METAL
	for x: float in [-2.3, 2.3]:
		parts.cylinder(0.1, 0.1, 2.0, Vector3(x, -1.0, 0), IRON.lightened(0.3), Vector3.ZERO, 7)
	return parts.commit()


## Nourrice de tuyaux, vannes et fuites. Le grand volant est à part, voir valve_wheel().
static func manifold() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	for i: int in 5:
		var x := (i - 2) * 1.35
		pipe(parts, Vector3(x, 0, 1.3), Vector3(x, 6.4, 1.3), COPPER.darkened(0.07 * (i % 2)), 0.3 + 0.08 * (i % 2))
	for y: float in [1.2, 4.6]:
		pipe(parts, Vector3(-3.4, y, 0.9), Vector3(3.4, y, 0.9), COPPER.lightened(0.05), 0.4)
	parts.cylinder(0.16, 0.16, 1.6, Vector3(0, 2.4, 0.3), BRASS, Vector3(PI / 2.0, 0, 0), 8)
	for x: float in [-2.2, 2.2]:
		parts.torus(0.45, 0.09, WINE, Vector3(x, 3.4, 0.6), ACROSS, 12)
		parts.box(Vector3(0.85, 0.1, 0.1), Vector3(x, 3.4, 0.6), WINE)
	parts.finish = F.FLOW
	parts.box(Vector3(0.7, 1.4, 0.2), Vector3(2.9, 0.5, 0.3), Color(0.72, 0.95, 0.92), Vector3(0.3, 0, 0))
	return parts.commit()


static func valve_wheel() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.torus(1.15, 0.16, WINE.lightened(0.1), Vector3.ZERO, ACROSS, 18)
	for i: int in 3:
		parts.box(Vector3(2.2, 0.18, 0.14), Vector3.ZERO, WINE.lightened(0.1), Vector3(0, 0, TAU * i / 6.0))
	parts.finish = F.METAL
	parts.sphere(0.3, 0.5, Vector3.ZERO, BRASS, 8)
	return parts.commit()


## Ferme du laboratoire : montants de laiton, étagère de bocaux au-dessus des bas-côtés.
static func study_frame(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.25, 0.0), 0.5, 0.4, FRAME.lightened(0.05))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.5)
		parts.finish = F.METAL
		parts.lathe([Vector2(0.0, 0.55), Vector2(0.8, 0.55), Vector2(1.0, 0.26), Vector2(room.wall_height, 0.24)], BRASS, Vector3(x, 0, 0), STAND, 10)
		beam(parts, Vector3(x, room.wall_height - 0.1, 0), Vector3(side * room.half, room.wall_height - 0.1, 0), 0.35, BRASS)
		beam(parts, Vector3(x, room.wall_height, 0), Vector3(x, room.ceiling_at(room.span + 0.5) - 0.2, 0), 0.35, BRASS)
	return parts.commit()


## Rampes violettes de culture, fougères en pot suspendues.
static func grow_lights(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.wall_height + 0.9
	for side: float in [-1.0, 1.0]:
		var x := side * room.span * 0.5
		parts.finish = F.METAL
		parts.box(Vector3(1.4, 0.3, 5.6), Vector3(x, y, 0), BRASS)
		for z: float in [-2.2, 2.2]:
			parts.cylinder(0.05, 0.05, 1.8, Vector3(x, y + 1.0, z), IRON, Vector3.ZERO, 4)
		parts.finish = F.LAMP
		for k: float in [-0.35, 0.35]:
			parts.cylinder(0.16, 0.16, 5.2, Vector3(x + k, y - 0.25, 0), Color(0.6, 0.2, 0.95), Vector3(PI / 2.0, 0, 0), 8)
	parts.finish = F.METAL
	parts.cylinder(0.5, 0.75, 0.9, Vector3(0, y + 0.3, 0), COPPER, Vector3.ZERO, 10)
	parts.cylinder(0.05, 0.05, 2.0, Vector3(0, y + 1.6, 0), IRON, Vector3.ZERO, 4)
	parts.finish = F.MATTE
	for i: int in 9:
		_blade(parts, Vector3(0, y + 0.6, 0), i * 0.7, 2.2, 0.24, LEAF.lightened(0.1 * (i % 3)), 0.25, 3)
	return parts.commit()


## Fronton du laboratoire : fiole géante où pousse une jeune dionée.
static func study_front(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.door + 0.7
	parts.finish = F.METAL
	parts.torus(1.75, 0.18, BRASS, Vector3(0, y + 1.4, -1.6), STAND, 18)
	parts.finish = F.ICE
	parts.lathe([Vector2(0.0, 1.2), Vector2(0.6, 1.8), Vector2(1.6, 1.8), Vector2(2.4, 0.9), Vector2(2.7, 0.55), Vector2(4.0, 0.55), Vector2(4.1, 0.75), Vector2(4.3, 0.75)], Color(0.55, 0.9, 0.6), Vector3(0, y, -1.6), STAND, 16)
	parts.finish = F.MATTE
	for i: int in 6:
		_blade(parts, Vector3(0, y + 4.0, -1.6), i * 1.05, 2.4, 0.3, LEAF.lightened(0.1 * (i % 3)), 0.8, 3)
	parts.finish = F.PAINT
	parts.sphere(0.7, 0.9, Vector3(0, y + 5.6, -1.6), WINE.lightened(0.15), 9)
	return parts.commit()


## Bocal géant : liquide lumineux, plante en culture, base de laiton.
static func specimen(tint: Color) -> Mesh:
	var parts := begin()
	for x: float in [-1.9, 1.9]:
		var tall := 4.6 if x < 0.0 else 3.6
		parts.finish = F.METAL
		parts.cylinder(1.35, 1.2, 0.9, Vector3(x, 0.45, 0.5), BRASS, Vector3.ZERO, 16)
		parts.cylinder(1.2, 1.2, 0.5, Vector3(x, 1.0 + tall, 0.5), BRASS, Vector3.ZERO, 16)
		parts.sphere(0.4, 0.8, Vector3(x, 1.4 + tall, 0.5), COPPER, 8)
		for i: int in 4:
			var angle := TAU * i / 4.0 + PI / 4.0
			parts.cylinder(0.09, 0.09, tall, Vector3(x + cos(angle) * 1.15, 0.8 + tall / 2.0, 0.5 + sin(angle) * 1.15), BRASS, Vector3.ZERO, 6)
		parts.finish = F.LAMP
		parts.cylinder(0.72, 0.72, tall - 0.2, Vector3(x, 0.8 + tall / 2.0, 0.9), Color(0.06, 0.4, 0.12), Vector3.ZERO, 14)
		parts.finish = F.PAINT
		parts.tube([Vector3(x, 1.0, 0.0), Vector3(x + 0.3, 1.0 + tall * 0.35, -0.2), Vector3(x, 0.6 + tall * 0.7, 0.0)] as Array[Vector3], 0.13, LEAF.lightened(0.15), 6, 3)
		parts.sphere(0.5, 0.8, Vector3(x, 0.8 + tall * 0.74, 0.0), tint, 9)
		for i: int in 3:
			_blade(parts, Vector3(x, 1.0 + 0.6 * i, 0.0), i * 2.1 + 0.4, 0.9, 0.2, LEAF.lightened(0.1), 0.7, 2)
	return parts.commit()


## Paillasse : fioles, alambic, microscope de laiton, planches d'étude au mur.
static func workbench() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(6.8, 0.22, 1.8), Vector3(0, 1.7, 0.3), TIMBER.lightened(0.15))
	for x: float in [-2.6, 2.6]:
		parts.box(Vector3(1.4, 1.6, 1.5), Vector3(x, 0.8, 0.3), TIMBER)
	parts.finish = F.LAMP
	var colors: Array[Color] = [Color(0.25, 0.75, 0.15), Color(0.8, 0.2, 0.5), Color(0.2, 0.55, 0.85), Color(0.9, 0.5, 0.1), Color(0.55, 0.25, 0.85)]
	for i: int in 5:
		parts.lathe([Vector2(0.0, 0.34), Vector2(0.35, 0.4), Vector2(0.7, 0.14), Vector2(1.1, 0.13)], colors[i], Vector3(-2.8 + i * 0.9, 1.82, 0.1 + 0.3 * (i % 2)), STAND, 9)
	parts.finish = F.METAL
	parts.lathe([Vector2(0.0, 0.55), Vector2(0.7, 0.62), Vector2(1.2, 0.3), Vector2(1.5, 0.1)], COPPER, Vector3(2.2, 1.82, 0.3), STAND, 12)
	parts.tube([Vector3(2.2, 3.3, 0.3), Vector3(2.6, 3.7, 0.3), Vector3(3.3, 2.9, 0.3), Vector3(3.3, 1.9, 0.3)] as Array[Vector3], 0.09, COPPER, 6, 3)
	parts.finish = F.MATTE
	for x: float in [-1.9, 1.9]: # Planches botaniques encadrées.
		parts.box(Vector3(2.4, 2.0, 0.12), Vector3(x, 3.6 if x < 0.0 else 5.2, 2.2), TIMBER)
		parts.box(Vector3(2.1, 1.7, 0.14), Vector3(x, 3.6 if x < 0.0 else 5.2, 2.16), IVORY)
		parts.box(Vector3(0.1, 1.2, 0.1), Vector3(x, 3.4 if x < 0.0 else 5.0, 2.08), LEAF)
		parts.sphere(0.34, 0.6, Vector3(x, 4.0 if x < 0.0 else 5.6, 2.08), WINE, 7)
	return parts.commit()


## Semis en caissettes sous leur lampe.
static func seedlings() -> Mesh:
	var parts := begin(0.1)
	for y: int in 3:
		parts.box(Vector3(6.4, 0.5, 1.5), Vector3(0, 0.7 + y * 1.55, 0.9), TIMBER.lightened(0.1))
		parts.box(Vector3(6.1, 0.1, 1.3), Vector3(0, 0.96 + y * 1.55, 0.9), Color(0.25, 0.16, 0.1))
		for i: int in 8:
			_blade(parts, Vector3((i - 3.5) * 0.74, 0.95 + y * 1.55, 0.8), i * 2.4, 0.85, 0.17, LEAF.lightened(0.1 * (i % 3)), 0.9, 2)
			if (i + y) % 3 == 0:
				parts.sphere(0.2, 0.34, Vector3((i - 3.5) * 0.74, 1.65 + y * 1.55, 0.6), [WINE, URN, LILY][y], 6)
	parts.finish = F.METAL
	for x: float in [-3.2, 3.2]:
		parts.box(Vector3(0.14, 5.0, 1.4), Vector3(x, 2.5, 0.9), BRASS)
	parts.finish = F.LAMP
	for y: int in 2:
		parts.cylinder(0.1, 0.1, 6.0, Vector3(0, 1.95 + y * 1.55, 0.25), Color(0.6, 0.2, 0.95), Vector3(0, 0, PI / 2.0), 6)
	return parts.commit()


## Cerne du tronc creux, racines qui descendent.
static func root_ring(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	rib(parts, room.outline(-0.2, 0.0), 1.1, 0.7, BARK.lightened(0.1), 0.0, 2.2)
	for i: int in 5:
		var x := (i - 2) * room.half * 0.4
		var y := room.ceiling_at(x)
		parts.tube([Vector3(x, y, -1.5), Vector3(x + 0.6, y - 0.5, 0.2), Vector3(x - 0.3, y - 0.4, 2.2)] as Array[Vector3], 0.24, BARK.lightened(0.05 * i), 6, 2)
	return parts.commit()


## Mousses et lucioles sous l'écorce.
static func glow_moss(room: Interiors.Room) -> Mesh:
	var parts := begin()
	for i: int in 8:
		var x := sin(i * 2.4) * room.half * 0.72
		var y := room.ceiling_at(x) - 0.3
		parts.finish = F.MATTE
		parts.blob(Vector3(0.9, 0.7 + 0.4 * (i % 3), 0.8), Vector3(x, y, (i - 3.5) * 0.95), LEAF.lightened(0.05 * (i % 4)), 0.3, 7, 4, i)
		parts.finish = F.LAMP
		parts.sphere(0.13, 0.26, Vector3(x * 0.8, maxf(y - 1.5 - 0.3 * (i % 3), 6.0), (i - 3.5) * 0.95 + 0.4), Color(0.45, 0.85, 0.3), 5)
	return parts.commit()


## Champignons lumineux, en console contre l'écorce.
static func mushrooms(tint: Color) -> Mesh:
	var parts := begin(0.1)
	for i: int in 6:
		var at := Vector3((i - 2.5) * 1.15, 0.0, 0.2 * sin(i * 2.0))
		var tall := 0.9 + 1.5 * fposmod(i * 0.618, 1.0)
		parts.finish = F.MATTE
		parts.cylinder(0.2, 0.13, tall, at + Vector3.UP * tall / 2.0, IVORY, Vector3.ZERO, 7)
		parts.finish = F.LAMP
		parts.lathe([Vector2(-0.05, 0.0), Vector2(-0.08, 0.72), Vector2(0.2, 0.6), Vector2(0.5, 0.0)], tint.lightened(0.08 * (i % 3)), at + Vector3.UP * tall, STAND, 9)
	return parts.commit()


static func trunk_foliage(variant: int) -> Mesh:
	var parts := begin(0.3, 0.05)
	for i: int in 4:
		parts.blob(Vector3(3.0, 1.9, 2.8), Vector3(cos(i * 1.7 + variant) * 2.6, 0.4 * (i % 2), sin(i * 1.7 + variant) * 2.4), LEAF.darkened(0.08 * ((i + variant) % 3)), 0.22, 9, 5, i + variant)
	return parts.commit()
