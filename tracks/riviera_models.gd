class_name RivieraModels
## Décor méditerranéen du premier circuit, d'après la planche fournie pour le projet.
## Mêmes conventions que SceneryModels : avant vers -Z, origine au sol, 1 unité = 1 m.

const SANDSTONE := Color(0.86, 0.73, 0.54)
const TILE := Color(0.85, 0.4, 0.2)
const TERRACOTTA := Color(0.76, 0.36, 0.2)
const SHUTTER := Color(0.12, 0.36, 0.22)
const MAGENTA := Color(0.93, 0.13, 0.5)
const LEAF := Color(0.27, 0.5, 0.14)
const LEMON := Color(1.0, 0.82, 0.1)
const ROPE := Color(0.8, 0.62, 0.36)
const IRON := Color(0.2, 0.21, 0.24)
const STAND := SceneryModels.STAND


static func _parts(shade: float = 0.0, sway: float = 0.0) -> PartMesh:
	var parts := PartMesh.new()
	parts.shade = shade
	parts.sway = sway
	return parts


## Massif fleuri dans l'ellipsoïde `size` : feuillage dessous, grappes magenta dessus.
static func _blooms(parts: PartMesh, center: Vector3, size: Vector3, count: int, variant: int = 0) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11 + variant
	var sway := parts.sway
	parts.sway = 0.03
	parts.blob(size * 0.72, center + Vector3(0, -size.y * 0.15, 0), LEAF, 0.25, 7, 4, variant)
	for i: int in count:
		var out := Vector3(random.randf_range(-1, 1), random.randf_range(-0.8, 1), random.randf_range(-1, 0.6)).normalized()
		var radius := random.randf_range(0.3, 0.5) * minf(size.length() * 0.6, 1.3)
		parts.blob(Vector3(radius, radius * 0.8, radius * 0.9), center + out * size * 0.85, MAGENTA.lerp(Color(1.0, 0.4, 0.75), random.randf() * 0.5), 0.2, 6, 4, i)
	parts.sway = sway


# --- Végétation

static func cypress() -> Mesh:
	var parts := _parts(0.2).cylinder(0.22, 0.18, 1.4, Vector3(0, 0.6, 0), SceneryModels.BARK, Vector3.ZERO, 6)
	parts.shade = 0.5
	parts.sway = 0.1
	parts.blob(Vector3(1.0, 3.2, 1.0), Vector3(0, 3.8, 0), Color(0.13, 0.33, 0.17), 0.14, 9, 7)
	return parts.blob(Vector3(0.62, 3.0, 0.62), Vector3(0.05, 6.4, 0), Color(0.17, 0.39, 0.19), 0.12, 8, 6, 1.0).commit()


static func lemon_tree() -> Mesh:
	var parts := _parts(0.25)
	parts.tube([Vector3(0.3, -0.2, 0), Vector3(-0.15, 0.9, 0.1), Vector3(0.15, 1.9, 0), Vector3(0.0, 2.7, 0)] as Array[Vector3], 0.24, SceneryModels.BARK, 7, 2)
	parts.tube([Vector3(0.1, 1.7, 0), Vector3(0.9, 2.5, -0.2)] as Array[Vector3], 0.13, SceneryModels.BARK, 6, 1)
	parts.shade = 0.45
	parts.sway = 0.05
	parts.blob(Vector3(1.7, 1.25, 1.6), Vector3(-0.1, 3.4, 0), Color(0.2, 0.46, 0.13), 0.16, 10, 6)
	parts.blob(Vector3(1.1, 0.9, 1.1), Vector3(1.2, 2.9, -0.3), Color(0.26, 0.54, 0.15), 0.16, 8, 5, 1.0)
	parts.blob(Vector3(1.0, 0.8, 1.0), Vector3(-1.2, 2.9, 0.4), Color(0.23, 0.5, 0.14), 0.16, 8, 5, 2.0)
	parts.shade = 0.0
	for i: int in 16:
		var angle := i * 2.4
		var y := 2.3 + (i % 5) * 0.42
		var reach := 1.75 - absf(y - 3.0) * 0.45
		parts.blob(Vector3(0.17, 0.22, 0.17), Vector3(cos(angle) * reach, y, sin(angle) * reach * 0.95), LEMON, 0.0, 6, 4)
	return parts.commit()


## Buisson de bougainvillier, environ 2,5 m de large.
static func bougainvillea() -> Mesh:
	var parts := _parts(0.3)
	_blooms(parts, Vector3(0, 0.7, 0), Vector3(1.2, 0.8, 0.9), 14)
	return parts.commit()


# --- Bord de route

## Muret de pierre de 6 m, débordant de fleurs.
static func garden_wall() -> Mesh:
	var parts := _parts(0.2)
	for row: int in 3:
		for i: int in 5:
			var tint := fposmod(sin(row * 12.9 + i * 78.2) * 437.5, 1.0)
			var shift := 0.6 * (row % 2) - 0.3
			parts.box(Vector3(1.16, 0.46, 0.7), Vector3((i - 2.0) * 1.2 + shift * 0.6, 0.2 + row * 0.48, tint * 0.05), SANDSTONE.darkened(0.04 + tint * 0.2))
	parts.box(Vector3(6.0, 0.16, 0.9), Vector3(0, 1.48, 0), SANDSTONE.lightened(0.15))
	parts.shade = 0.0
	_blooms(parts, Vector3(-1.4, 1.75, 0.0), Vector3(1.5, 0.55, 0.6), 14, 1)
	_blooms(parts, Vector3(-1.9, 1.1, -0.4), Vector3(0.75, 0.65, 0.3), 7, 2)
	_pot(parts, Vector3(1.7, 1.56, 0), 0.75)
	return parts.commit()


static func _pot(parts: PartMesh, at: Vector3, size: float) -> void:
	parts.lathe([Vector2(0, 0), Vector2(0, 0.3), Vector2(0.35, 0.5), Vector2(0.65, 0.48), Vector2(0.85, 0.32), Vector2(0.92, 0.42), Vector2(1.0, 0.42), Vector2(1.0, 0.0)].map(
			func(point: Vector2) -> Vector2: return point * size) as PackedVector2Array, TERRACOTTA, at, STAND, 10)
	parts.sphere(0.45 * size, 0.6 * size, at + Vector3(0, 1.12 * size, 0), LEAF, 7)
	for i: int in 7:
		var angle := i * 2.4
		parts.sphere(0.13 * size, 0.2 * size, at + Vector3(cos(angle) * 0.36, 1.25 + 0.12 * (i % 3), sin(angle) * 0.36) * size, Color(1.0, 0.98, 0.94) if i % 4 != 0 else LEMON, 5)


static func pots() -> Mesh:
	var parts := _parts(0.15)
	_pot(parts, Vector3(-0.5, 0, 0), 1.15)
	_pot(parts, Vector3(0.75, 0, -0.2), 0.75)
	return parts.commit()


static func lemon_crate() -> Mesh:
	var parts := _parts(0.15)
	parts.box(Vector3(1.5, 0.9, 1.1), Vector3(0, 0.45, 0), SceneryModels.WOOD.darkened(0.25))
	for face: float in [-1.0, 1.0]:
		for y: float in [0.16, 0.45, 0.74]:
			parts.box(Vector3(1.56, 0.24, 0.05), Vector3(0, y, face * 0.56), SceneryModels.PLANK)
			parts.box(Vector3(0.05, 0.24, 1.14), Vector3(face * 0.77, y, 0), SceneryModels.PLANK.darkened(0.08))
		for x: float in [-0.7, 0.7]:
			parts.box(Vector3(0.14, 0.94, 0.08), Vector3(x, 0.47, face * 0.59), SceneryModels.WOOD)
	parts.box(Vector3(0.7, 0.5, 0.03), Vector3(0, 0.47, -0.6), Color(0.97, 0.93, 0.82))
	parts.shade = 0.0
	parts.blob(Vector3(0.13, 0.17, 0.03), Vector3(0, 0.47, -0.62), LEMON, 0.0, 7, 4)
	for i: int in 12:
		var place := Vector3((i % 4 - 1.5) * 0.36, 0.95 + 0.14 * (i % 2), (i / 4 - 1.0) * 0.32)
		parts.blob(Vector3(0.2, 0.17, 0.17), place, LEMON, 0.0, 7, 4)
		if i % 3 == 0:
			parts.sphere(0.16, 0.08, place + Vector3(0.1, 0.18, 0), LEAF, 5)
	parts.blob(Vector3(0.2, 0.17, 0.17), Vector3(1.1, 0.17, -0.5), LEMON, 0.0, 7, 4)
	return parts.commit()


## Anneau d'amarrage et son cordage, contre la face de la barrière (origine au pied du mur).
static func mooring() -> Mesh:
	var parts := _parts()
	parts.sphere(0.13, 0.26, Vector3(0, 0.62, -0.05), IRON, 8)
	parts.torus(0.12, 0.045, IRON, Vector3(0, 0.6, -0.12), Vector3(0, PI / 2.0, 0), 10)
	for i: int in 2:
		parts.torus(0.19, 0.045, ROPE.darkened(0.12 * i), Vector3(0.03 * i, 0.38, -0.13 - 0.05 * i), Vector3(0, PI / 2.0 + 0.2 * i, 0), 12)
	return parts.commit()


## Table de café sous un parasol écru.
static func cafe_table() -> Mesh:
	var parts := _parts().cylinder(0.05, 0.05, 2.9, Vector3(0, 1.45, 0), SceneryModels.WOOD, Vector3.ZERO, 5)
	parts.lathe([Vector2(2.35, 1.75), Vector2(2.6, 1.7), Vector2(3.2, 0.1), Vector2(3.35, 0.0)], Color(0.98, 0.92, 0.78), Vector3.ZERO, STAND, 8)
	parts.cylinder(0.6, 0.6, 0.07, Vector3(0, 0.95, 0), SceneryModels.PLANK, Vector3.ZERO, 12)
	parts.cylinder(0.3, 0.1, 0.9, Vector3(0, 0.45, 0), IRON, Vector3.ZERO, 6)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.5, 0.07, 0.5), Vector3(side * 1.05, 0.55, 0), SceneryModels.WOOD)
		parts.box(Vector3(0.07, 0.7, 0.5), Vector3(side * 1.3, 0.9, 0), SceneryModels.WOOD)
		for z: float in [-0.2, 0.2]:
			parts.box(Vector3(0.45, 0.55, 0.05), Vector3(side * 1.05, 0.27, z), SceneryModels.WOOD.darkened(0.2))
	return parts.commit()


# --- Village

## Maison à étage : tuiles rondes, volets verts, balcon fleuri et store rayé. `awning` : rayures du store.
static func villa(wall: Color, awning: Color = Color(0.86, 0.16, 0.13)) -> Mesh:
	const W := 8.0
	const D := 6.6
	const H := 6.6
	const PITCH := 0.42
	var parts := _parts(0.12)
	parts.box(Vector3(W + 1.4, 0.4, D + 1.4), Vector3(0, 0.1, 0), SANDSTONE.lightened(0.1))
	parts.box(Vector3(W, H, D), Vector3(0, H / 2.0, 0), wall)
	parts.shade = 0.0
	var rise := (D / 2.0) * tan(PITCH)
	var end := PrismMesh.new()
	end.size = Vector3(D, rise, W)
	parts.add(end, Vector3(0, H + rise / 2.0, 0), wall, Vector3(0, PI / 2.0, 0))
	for x: float in [-1.0, 1.0]: # Chaînage d'angle.
		for i: int in 8:
			parts.box(Vector3(0.7 if i % 2 == 0 else 0.45, 0.62, 0.16), Vector3(x * (W / 2.0 - (0.35 if i % 2 == 0 else 0.22)), 0.7 + i * 0.8, -D / 2.0 - 0.03), SANDSTONE.lightened(0.05 * (i % 3)))
	var slope := (D / 2.0 + 0.7) / cos(PITCH)
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(0, H + rise - sin(PITCH) * slope / 2.0 + 0.1, side * cos(PITCH) * slope / 2.0)
		parts.box(Vector3(W + 1.2, 0.16, slope), middle, TILE.darkened(0.25), Vector3(side * PITCH, 0, 0))
		for i: int in 14:
			var tint := fposmod(sin(i * 12.9 + side) * 437.5, 1.0)
			parts.cylinder(0.21, 0.19, slope, middle + Vector3((i - 6.5) * (W + 1.0) / 14.0, 0.12, 0), TILE.lerp(Color(0.95, 0.6, 0.34), tint * 0.5), Vector3(side * (PITCH + PI / 2.0), 0, 0), 5)
	parts.cylinder(0.22, 0.22, W + 1.3, Vector3(0, H + rise + 0.2, 0), TILE, STAND, 6)
	parts.box(Vector3(0.8, 1.7, 0.8), Vector3(2.4, H + rise + 0.2, 0.9), wall.lightened(0.1))
	parts.box(Vector3(1.1, 0.2, 1.1), Vector3(2.4, H + rise + 1.1, 0.9), TILE)

	var front := -D / 2.0
	for x: float in [-2.5, 0.9, 2.9]: # Étage.
		_shutters(parts, Vector3(x, 4.7, front - 0.02), 0.0)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.4, 1.4]:
			_shutters(parts, Vector3(side * (W / 2.0 + 0.02), 4.7, z), -side * PI / 2.0)
			_shutters(parts, Vector3(side * (W / 2.0 + 0.02), 1.9, z), -side * PI / 2.0)
	parts.box(Vector3(1.7, 2.5, 0.2), Vector3(-2.5, 1.35, front - 0.02), SANDSTONE.lightened(0.12)) # Porte cintrée.
	parts.cylinder(0.85, 0.85, 0.2, Vector3(-2.5, 2.6, front - 0.02), SANDSTONE.lightened(0.12), Vector3(PI / 2.0, 0, 0), 14)
	parts.box(Vector3(1.2, 2.4, 0.2), Vector3(-2.5, 1.3, front - 0.08), SHUTTER)
	parts.cylinder(0.6, 0.6, 0.2, Vector3(-2.5, 2.5, front - 0.08), SHUTTER, Vector3(PI / 2.0, 0, 0), 14)
	parts.box(Vector3(3.8, 2.2, 0.16), Vector3(1.6, 1.4, front - 0.02), Color(0.28, 0.16, 0.1)) # Vitrine.
	for i: int in 4:
		parts.box(Vector3(0.74, 1.6, 0.18), Vector3(0.2 + i * 0.93, 1.6, front - 0.04), SceneryModels.GLASS.darkened(0.45))
	for i: int in 8: # Store.
		parts.box(Vector3(0.54, 0.08, 1.7), Vector3(-0.3 + i * 0.54, 2.75, front - 0.8), awning if i % 2 == 0 else Color(0.98, 0.96, 0.92), Vector3(-0.42, 0, 0))
		parts.box(Vector3(0.54, 0.3, 0.06), Vector3(-0.3 + i * 0.54, 2.28, front - 1.57), awning if i % 2 == 0 else Color(0.98, 0.96, 0.92))
	parts.box(Vector3(4.9, 0.18, 1.1), Vector3(1.8, 3.5, front - 0.55), SANDSTONE.lightened(0.1)) # Balcon.
	parts.box(Vector3(4.9, 0.07, 0.07), Vector3(1.8, 4.35, front - 1.05), IRON)
	for i: int in 11:
		parts.box(Vector3(0.05, 0.8, 0.05), Vector3(-0.6 + i * 0.48, 3.95, front - 1.05), IRON)
	for i: int in 3:
		_blooms(parts, Vector3(0.2 + i * 1.6, 4.2, front - 1.1), Vector3(0.7, 0.32, 0.3), 8, 3 + i)
	_blooms(parts, Vector3(-3.7, 2.6, front - 0.25), Vector3(0.6, 1.5, 0.4), 16, 8)
	_pot(parts, Vector3(-1.3, 0.3, front - 0.6), 0.75)
	parts.tube([Vector3(3.95, 3.2, front), Vector3(4.1, 3.55, front - 0.5), Vector3(4.1, 3.3, front - 0.85)] as Array[Vector3], 0.04, IRON, 5, 2) # Lanterne.
	parts.cylinder(0.12, 0.2, 0.42, Vector3(4.1, 3.0, front - 0.85), Color(1.0, 0.86, 0.5), Vector3.ZERO, 6)
	return parts.commit()


static func _shutters(parts: PartMesh, at: Vector3, yaw: float) -> void:
	var turn := Vector3(0, yaw, 0)
	var basis := Basis.from_euler(turn)
	parts.box(Vector3(1.1, 1.6, 0.1), at, SANDSTONE.lightened(0.2), turn)
	parts.box(Vector3(0.84, 1.34, 0.12), at + basis * Vector3(0, 0, -0.02), SceneryModels.GLASS.darkened(0.55), turn)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.42, 1.46, 0.12), at + basis * Vector3(side * 0.72, 0, -0.06), SHUTTER.lightened(0.04), turn)


static func bell_tower() -> Mesh:
	var parts := _parts(0.15)
	parts.box(Vector3(5.6, 0.8, 5.6), Vector3(0, 0.3, 0), SANDSTONE.darkened(0.1))
	parts.box(Vector3(4.6, 15.0, 4.6), Vector3(0, 7.8, 0), SANDSTONE)
	parts.shade = 0.0
	for y: float in [6.0, 11.0, 15.4]:
		parts.box(Vector3(5.1, 0.4, 5.1), Vector3(0, y, 0), SANDSTONE.lightened(0.18))
	parts.box(Vector3(3.9, 4.4, 3.9), Vector3(0, 17.6, 0), SANDSTONE.lightened(0.05))
	for i: int in 4:
		var turn := Vector3(0, i * PI / 2.0, 0)
		var basis := Basis.from_euler(turn)
		parts.box(Vector3(1.5, 2.2, 0.2), basis * Vector3(0, 17.2, -1.92), Color(0.2, 0.15, 0.12), turn)
		parts.cylinder(0.75, 0.75, 0.2, basis * Vector3(0, 18.3, -1.92), Color(0.2, 0.15, 0.12), turn + Vector3(PI / 2.0, 0, 0), 12)
		parts.box(Vector3(0.7, 1.7, 0.2), basis * Vector3(0, 8.6, -2.28), Color(0.25, 0.18, 0.14), turn)
	parts.cylinder(0.95, 0.95, 0.24, Vector3(0, 13.2, -2.3), Color(0.97, 0.95, 0.88), Vector3(PI / 2.0, 0, 0), 16) # Horloge.
	parts.box(Vector3(0.09, 0.7, 0.06), Vector3(0, 13.5, -2.45), IRON)
	parts.box(Vector3(0.5, 0.09, 0.06), Vector3(0.2, 13.2, -2.45), IRON)
	parts.box(Vector3(4.4, 0.4, 4.4), Vector3(0, 19.9, 0), SANDSTONE.lightened(0.18))
	parts.lathe([Vector2(0, 1.9), Vector2(0.7, 1.9), Vector2(1.5, 1.6), Vector2(2.2, 1.0), Vector2(2.5, 0.35), Vector2(3.3, 0.25), Vector2(3.6, 0.0)], Color(0.62, 0.6, 0.32), Vector3(0, 20.0, 0), STAND, 12)
	return parts.sphere(0.18, 0.36, Vector3(0, 23.9, 0), LEMON, 6).commit()


## Falaise calcaire coiffée de maquis, avec un hameau. Environ 130 m de large et 45 m de haut.
static func headland() -> Mesh:
	var parts := _parts(0.25)
	var chalk := Color(0.95, 0.83, 0.64)
	for lump: Array in [[Vector3(0, 0, 0), 1.0, 0.0], [Vector3(48, 0, 14), 0.66, 1.7], [Vector3(-46, 0, 10), 0.55, 3.1]]:
		var size: float = lump[1]
		var rings: Array[PackedVector3Array] = []
		var top: Array[PackedVector3Array] = []
		var layers := [Vector2(-3, 47), Vector2(8, 43), Vector2(20, 40), Vector2(31, 33), Vector2(38, 22), Vector2(43, 8), Vector2(44, 0.1)]
		for k: int in layers.size():
			var ring: PackedVector3Array = []
			for j: int in 18:
				var angle := TAU * j / 18.0
				var ridge := 1.0 + (0.1 if j % 2 == 0 else -0.07) * (1.0 if k < 4 else 0.4) + 0.13 * sin(angle * 3.0 + lump[2])
				ring.append(Vector3(cos(angle), 0, -sin(angle)) * layers[k].y * size * ridge + Vector3.UP * layers[k].x * (0.75 + 0.25 * size) * (1.0 + 0.06 * sin(angle * 4.0 + k)))
			rings.append(ring)
			if k >= 2:
				var over: PackedVector3Array = []
				for point: Vector3 in ring:
					over.append(Vector3(point.x * 1.03, point.y + (1.2 if k > 2 else -2.5 * absf(sin(point.x))), point.z * 1.03))
				top.append(over)
		parts.skin(rings, chalk.darkened(0.03 * size), lump[0])
		parts.sway = 0.001
		parts.skin(top, Color(0.3, 0.5, 0.15), lump[0])
		for i: int in 14: # Maquis accroché aux parois, puis pans de roche.
			var angle := i * 2.4 + float(lump[2])
			var y := 6.0 + (i * 7) % 24
			var wall := lerpf(46.0, 37.0, y / 30.0) * size
			var at := lump[0] + Vector3(cos(angle) * wall, y * (0.75 + 0.25 * size), sin(angle) * wall) as Vector3
			if i % 2 == 0:
				parts.blob(Vector3(6, 3.6, 6) * size, at, Color(0.27, 0.45, 0.15), 0.2, 7, 4, i)
			else:
				parts.sway = 0.0
				parts.blob(Vector3(7, 13, 7) * size, at, chalk.darkened(0.08 + 0.03 * (i % 5)), 0.22, 7, 5, i)
				parts.sway = 0.001
		parts.sway = 0.0
	for i: int in 13:
		var angle := i * 2.4
		var at := Vector3(cos(angle) * (10.0 + i * 1.8), 41.5 - i * 0.55, sin(angle) * (6.0 + i * 1.5))
		parts.box(Vector3(6, 9, 5), at, [Color(0.95, 0.72, 0.5), Color(0.96, 0.85, 0.62), Color(0.93, 0.62, 0.45)][i % 3])
		var roof := PrismMesh.new()
		roof.size = Vector3(7, 2.4, 6)
		parts.add(roof, at + Vector3(0, 5.2, 0), TILE)
	return parts.commit()


## Garde-corps, corniche et bougainvilliers d'un aqueduc. `half` : demi-longueur ; `top` : hauteur du tablier.
static func aqueduct_trim(half: float, top: float, depth: float, piers: Array[float]) -> Mesh:
	var parts := _parts()
	for face: float in [-1.0, 1.0]:
		parts.box(Vector3(half * 2.0 + 0.6, 0.5, 0.5), Vector3(0, top - 0.1, face * depth / 2.0), SANDSTONE.lightened(0.15))
		for y: float in [0.75, 1.25]:
			parts.box(Vector3(half * 2.0, 0.09, 0.09), Vector3(0, top + y, face * depth / 2.0), IRON)
		var count := floori(half * 2.0 / 5.5)
		for i: int in count + 1:
			var x := lerpf(-half, half, float(i) / count)
			parts.box(Vector3(0.8, 1.7, 0.8), Vector3(x, top + 0.75, face * depth / 2.0), SANDSTONE)
			parts.box(Vector3(1.0, 0.25, 1.0), Vector3(x, top + 1.65, face * depth / 2.0), SANDSTONE.lightened(0.2))
	for i: int in 9: # Guirlande le long du tablier.
		var x := (i - 4.0) * half * 0.2
		_blooms(parts, Vector3(x, top - 0.35 - 0.25 * (i % 2), -depth / 2.0 - 0.15), Vector3(2.6, 0.55 + 0.3 * (i % 3), 0.45), 12, 60 + i)
		_blooms(parts, Vector3(-x, top - 0.35 - 0.25 * (i % 2), depth / 2.0 + 0.15), Vector3(2.6, 0.55 + 0.3 * (i % 3), 0.45), 12, 80 + i)
	for i: int in piers.size():
		for face: float in [-1.0, 1.0]:
			var at := Vector3(piers[i], top - 0.3, face * (depth / 2.0 + 0.2))
			var variant := i * 2 + (1 if face > 0.0 else 0)
			_blooms(parts, at, Vector3(4.4, 1.1, 0.7), 34, variant)
			_blooms(parts, at + Vector3(0.6 if i % 2 == 0 else -0.6, -2.2, 0), Vector3(1.9, 1.7, 0.5), 22, variant + 20)
			_blooms(parts, at + Vector3(0.2, -4.4, 0), Vector3(0.9, 1.3, 0.35), 9, variant + 40)
	return parts.commit()
