class_name MineModels
extends ThemeModels
## Mine de cuivre alpine : porte aux cornes de bélier, engrenages, chevalements, wagonnets, bennes suspendues, viaduc.

const STONE := Color(0.5, 0.53, 0.57)
const MOSS := Color(0.42, 0.66, 0.22)
const RED_ROOF := Color(0.72, 0.3, 0.17)
const WALL := Color(0.52, 0.31, 0.18)
const BRICK := Color(0.66, 0.37, 0.27)
const PINE_WOOD := Color(0.72, 0.5, 0.29)
const EMBER := Color(0.86, 0.17, 0.02)
const COAL := Color(0.13, 0.12, 0.14)
## Axe du martinet, dans le repère de son bâti.
const HAMMER_AXLE := Vector3(1.6, 2.3, 0.2)


static func _gear(parts: PartMesh, at: Vector3, radius: float, depth: float, color: Color, teeth: int = 14, turn: Vector3 = Vector3.ZERO) -> void:
	# Couronne dentée, moyeu et rayons : le jour passe au travers.
	var basis := Basis.from_euler(turn)
	parts.finish = F.METAL
	parts.lathe([Vector2(-depth / 2.0, radius * 0.68), Vector2(-depth / 2.0, radius * 0.9), Vector2(depth / 2.0, radius * 0.9), Vector2(depth / 2.0, radius * 0.68), Vector2(-depth / 2.0, radius * 0.68)], color, at, (basis * Basis.from_euler(ACROSS)).get_euler(), 28)
	parts.lathe([Vector2(-depth * 0.7, 0.0), Vector2(-depth * 0.7, radius * 0.2), Vector2(depth * 0.7, radius * 0.2), Vector2(depth * 0.7, 0.0)], color.lightened(0.15), at, (basis * Basis.from_euler(ACROSS)).get_euler(), 14)
	for i: int in teeth:
		var angle := TAU * i / teeth
		parts.box(Vector3(radius * 0.24, radius * 0.2, depth), at + basis * (Vector3(cos(angle), sin(angle), 0) * radius * 0.95), color, (basis * Basis(Vector3.BACK, angle)).get_euler())
	for i: int in 6:
		var angle := TAU * i / 6.0
		parts.box(Vector3(radius * 0.62, radius * 0.12, depth * 0.7), at + basis * (Vector3(cos(angle), sin(angle), 0) * radius * 0.45), color.darkened(0.08), (basis * Basis(Vector3.BACK, angle)).get_euler())


## Engrenage seul, centré, à faire tourner.
static func gear(radius: float = 9.0, color: Color = BRASS) -> Mesh:
	var parts := begin()
	_gear(parts, Vector3.ZERO, radius, radius * 0.16, color, 18)
	return parts.commit()


## Paire de cornes de bélier en cuivre, enroulées de part et d'autre de l'axe, à 15 m de haut.
static func _horns(parts: PartMesh, at: Vector3) -> void:
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		var path: Array[Vector3] = []
		for i: int in 17: # Corne en spirale, cerclée.
			var t := i / 16.0
			var angle := PI * 0.95 - t * PI * 1.95
			var r := lerpf(5.0, 1.7, t)
			path.append(at + Vector3(side * (6.6 + cos(angle) * -r * -1.0 + t * 1.2), 15.2 + sin(angle) * r, -4.8 - t * 1.4))
		var rings: Array[PackedVector3Array] = []
		for i: int in path.size():
			var ahead := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
			var across := ahead.cross(Vector3.FORWARD).normalized()
			var up := across.cross(ahead)
			var thick := lerpf(1.9, 0.35, i / 16.0) * (1.0 if i % 2 == 0 else 0.93)
			var ring: PackedVector3Array = []
			for j: int in 10:
				ring.append(path[i] + (across * cos(TAU * j / 10.0) + up * sin(TAU * j / 10.0)) * thick)
			rings.append(ring)
		parts.skin(PartMesh._capped(rings), COPPER.lightened(0.05))


## Porte de mine : voûte de bois et cuivre, cornes enroulées, engrenage au fronton.
static func ram_gate(half: float) -> Mesh:
	var parts := begin(0.15)
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			parts.blob(Vector3(4.6, 3.6, 4.2), Vector3(side * (half + 6.0 + sin(i * 2.0)), 0.8 + i * 3.1, cos(i * 1.7) * 0.8), STONE.lightened(0.05 * (i % 3)), 0.2, 9, 6, i + side)
	for i: int in 7:
		parts.blob(Vector3(4.4, 3.0, 4.0), Vector3((i - 3) * 5.0, 17.6 + 1.2 * sin(i * 1.9), 0.4), STONE.lightened(0.05 * (i % 3)), 0.2, 9, 6, i)
		parts.blob(Vector3(3.6, 0.9, 3.2), Vector3((i - 3) * 5.0, 20.3 + 1.2 * sin(i * 1.9), 0.2), MOSS, 0.2, 8, 4, i)
	parts.shade = 0.0
	for z: float in [-3.4, 3.4]:
		rib(parts, vault(half + 1.3, 13.6, 0.0, -0.4, 16, 3.0), 1.6, 2.0, TIMBER.lightened(0.06), z)
	parts.finish = F.METAL
	rib(parts, vault(half + 1.5, 14.0, 0.0, -0.4, 16, 3.0), 0.5, 2.3, COPPER, -4.2)
	for i: int in 9:
		var angle := PI * i / 8.0
		parts.sphere(0.35, 0.5, Vector3(-cos(angle) * (half + 1.4), 3.0 + sin(angle) * 10.8, -4.6), GOLD, 7)
	_horns(parts, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_lantern(parts, Vector3(side * (half - 1.2), 7.4, -4.6), 0.55, BRASS, FLAME)
	_gear(parts, Vector3(0, 15.6, -5.2), 3.0, 0.9, GOLD, 12)
	return parts.commit()


## Bâtiment de la mine : étage en encorbellement, pignons, cheminée qui fume.
static func workshop(tall: float = 9.0) -> Mesh:
	var parts := begin(0.15)
	parts.box(Vector3(12.0, 4.0, 9.0), Vector3(0, 1.4, 0), STONE)
	parts.box(Vector3(13.0, tall - 3.4, 9.6), Vector3(0, 3.4 + (tall - 3.4) / 2.0, 0), WALL)
	for i: int in 6:
		parts.box(Vector3(0.45, tall - 3.2, 0.3), Vector3((i - 2.5) * 2.5, 3.4 + (tall - 3.4) / 2.0, -4.85), TIMBER.darkened(0.15))
	parts.box(Vector3(13.4, 0.5, 10.0), Vector3(0, 3.4, 0), TIMBER.darkened(0.1))
	gable(parts, Vector3(14.6, 3.8, 11.4), Vector3(0, tall, 0), RED_ROOF)
	var roof := PrismMesh.new()
	roof.size = Vector3(9.0, 3.4, 12.8)
	parts.add(roof, Vector3(0, tall + 1.7, 0), WALL, ACROSS)
	parts.shade = 0.0
	parts.finish = F.LAMP
	for x: float in [-3.75, -1.25, 1.25, 3.75]:
		parts.box(Vector3(1.2, 1.7, 0.2), Vector3(x, 3.4 + (tall - 3.4) * 0.55, -4.9), Color(1.0, 0.78, 0.4))
	parts.finish = F.MATTE
	parts.box(Vector3(2.6, 3.0, 0.2), Vector3(-2.4, 1.6, -4.55), TIMBER.darkened(0.2))
	parts.shade = 0.15
	parts.cylinder(1.15, 0.9, tall + 6.0, Vector3(4.4, (tall + 6.0) / 2.0 + 1.0, 1.6), Color(0.6, 0.35, 0.26), Vector3.ZERO, 10)
	parts.finish = F.METAL
	parts.lathe([Vector2(tall + 5.6, 1.0), Vector2(tall + 5.8, 1.3), Vector2(tall + 7.0, 1.3), Vector2(tall + 7.0, 0.7)], COPPER, Vector3(4.4, 0, 1.6), STAND, 10)
	parts.finish = F.MATTE
	parts.shade = 0.0
	parts.sway = 0.4
	for i: int in 5:
		var size := 1.1 + 0.55 * i
		parts.blob(Vector3(size, size * 0.8, size), Vector3(4.4 + i * i * 0.35, tall + 8.6 + i * 2.1, 1.6 + sin(i * 2.0)), Color(0.93, 0.94, 0.96), 0.18, 8, 5, i)
	return parts.commit()


## Falaise de la mine : gradins rocheux, chute d'eau, ateliers accrochés et charpentes.
static func cliff() -> Mesh:
	var parts := begin(0.25)
	for i: int in 9:
		var x := (i - 4) * 9.0
		var tall := 30.0 + 9.0 * sin(i * 1.7)
		for k: int in 5: # Assises superposées, de plus en plus étroites.
			var r := 9.6 - 0.9 * k
			parts.blob(Vector3(r, tall * 0.17, r * 0.95), Vector3(x + 1.3 * sin(i * 2.0 + k * 1.9), tall * (0.06 + 0.2 * k), 5.0 + 0.9 * k + 1.6 * cos(i + k * 2.1)), STONE.darkened(0.06 * ((i + k) % 3)), 0.22, 9, 5, i * 1.3 + k)
		parts.blob(Vector3(6.6, 2.2, 7.4), Vector3(x, tall * 0.92, 5.4), MOSS.darkened(0.08 * (i % 2)), 0.2, 9, 5, i)
		parts.blob(Vector3(5.0, 6.4, 4.6), Vector3(x + 3.0, 2.4, -4.2 + sin(i) * 1.4), STONE.lightened(0.07) if i % 3 else COPPER.darkened(0.15), 0.22, 9, 6, i * 2.0)
	parts.shade = 0.0
	parts.finish = F.FLOW
	parts.box(Vector3(6.6, 13.0, 0.8), Vector3(-9.0, 27.0, -4.4), Color(0.62, 0.86, 0.98))
	parts.box(Vector3(7.4, 20.5, 0.8), Vector3(-9.0, 10.0, -8.4), Color(0.62, 0.86, 0.98))
	parts.box(Vector3(7.0, 0.8, 5.0), Vector3(-9.0, 20.4, -6.4), Color(0.7, 0.9, 1.0))
	parts.finish = F.MATTE
	for i: int in 9:
		parts.sphere(1.8, 2.2, Vector3(-9.0 + sin(i * 2.4) * 4.2, 0.4, -9.6 + cos(i * 2.4) * 2.0), Color(0.95, 0.99, 1.0), 7)
	for x: float in [8.0, 20.0]: # Ateliers sur consoles.
		parts.box(Vector3(9.5, 0.6, 8.0), Vector3(x, 18.0, -4.6), TIMBER)
		for k: float in [-4.0, 0.0, 4.0]:
			beam(parts, Vector3(x + k, 8.0, -2.4), Vector3(x + k, 18.0, -8.0), 0.6, TIMBER.darkened(0.1))
		parts.box(Vector3(7.6, 5.0, 5.6), Vector3(x, 20.8, -4.0), WALL)
		gable(parts, Vector3(9.0, 2.8, 7.4), Vector3(x, 23.2, -4.0), RED_ROOF)
		parts.finish = F.LAMP
		for k: float in [-2.0, 0.0, 2.0]:
			parts.box(Vector3(1.0, 1.5, 0.2), Vector3(x + k, 21.0, -6.9), Color(1.0, 0.78, 0.4))
		parts.finish = F.MATTE
		parts.cylinder(0.8, 0.65, 7.0, Vector3(x + 2.8, 27.0, -3.0), COPPER.darkened(0.1), Vector3.ZERO, 9)
	return parts.commit()


## Mur de soutènement moussu, bardé de cuivre.
static func rubble_wall(length: float = 12.0) -> Mesh:
	var parts := begin(0.25)
	for row: int in 4:
		for i: int in 6:
			var x := (i + 0.5 * (row % 2) - 2.75) * length / 6.0
			parts.blob(Vector3(length / 10.5, 0.85, 1.1), Vector3(x, 0.3 + row * 1.25, 0.12 * row), STONE.lightened(0.09 * ((i + row) % 3)), 0.12, 7, 4, i * 1.7 + row)
	for i: int in 5:
		parts.blob(Vector3(length / 8.0, 0.5, 1.2), Vector3((i - 2) * length / 5.0, 5.0 + 0.2 * (i % 2), 0.4), MOSS, 0.2, 7, 4, i)
	parts.finish = F.METAL
	for x: float in [-length / 2.0, length / 2.0]:
		parts.box(Vector3(0.8, 5.8, 0.4), Vector3(x, 2.5, -0.9), COPPER, Vector3(0.05, 0, 0))
		for y: float in [0.8, 2.6, 4.4]:
			parts.sphere(0.2, 0.3, Vector3(x, y, -1.15), GOLD, 6)
	return parts.commit()


static func viaduct_deck(parts: PartMesh, from: Vector3, to: Vector3) -> void:
	var side := (to - from).cross(Vector3.UP).normalized()
	parts.finish = F.MATTE
	for x: float in [-1.7, 1.7]:
		beam(parts, from + side * x + Vector3.DOWN * 0.5, to + side * x + Vector3.DOWN * 0.5, 0.7, TIMBER)
		beam(parts, from + side * x + Vector3.UP * 1.0, to + side * x + Vector3.UP * 1.0, 0.18, TIMBER.lightened(0.1))
		beam(parts, from + side * x + Vector3.DOWN * 0.4, from + side * x + Vector3.UP, 0.22, TIMBER)
	for i: int in 5:
		var at := from.lerp(to, (i + 0.5) / 5.0)
		beam(parts, at - side * 1.9 + Vector3.DOWN * 0.1, at + side * 1.9 + Vector3.DOWN * 0.1, 0.35, TIMBER.lightened(0.14))
	parts.finish = F.METAL
	for x: float in [-0.75, 0.75]:
		beam(parts, from + side * x + Vector3.UP * 0.16, to + side * x + Vector3.UP * 0.16, 0.16, IRON.lightened(0.2))


## Palée du viaduc, haute d'un mètre : étirée par Scenery.railway().
static func trestle() -> Mesh:
	var parts := begin(0.15)
	for side: float in [-1.0, 1.0]:
		beam(parts, Vector3(side * 3.4, 0, 0), Vector3(side * 1.5, 0.97, 0), 0.6, TIMBER)
	for y: float in [0.2, 0.45, 0.7]:
		parts.box(Vector3(6.6 - y * 3.6, 0.035, 0.5), Vector3(0, y, 0), TIMBER.lightened(0.08))
	return parts.commit()


static func railcar() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.box(Vector3(2.8, 1.5, 6.4), Vector3(0, 1.4, 0), Color(0.68, 0.16, 0.12))
	parts.box(Vector3(2.7, 1.5, 6.2), Vector3(0, 2.8, 0), Color(0.93, 0.8, 0.5))
	parts.loft([[-3.6, 3.75, 1.6, 0.35], [3.6, 3.75, 1.6, 0.35]], Color(0.45, 0.16, 0.12), Vector3.ZERO, Vector3.ZERO, 3.0, 10, 1)
	parts.finish = F.LAMP
	for i: int in 4:
		for x: float in [-1.38, 1.38]:
			parts.box(Vector3(0.1, 1.0, 1.0), Vector3(x, 2.85, (i - 1.5) * 1.45), Color(1.0, 0.85, 0.5))
	parts.sphere(0.35, 0.5, Vector3(0, 1.9, -3.3), FLAME, 8)
	parts.finish = F.METAL
	for x: float in [-1.0, 1.0]:
		for z: float in [-2.2, 2.2]:
			parts.cylinder(0.55, 0.55, 0.3, Vector3(x, 0.6, z), IRON, Vector3(0, 0, PI / 2.0), 12)
	parts.box(Vector3(2.9, 0.18, 6.6), Vector3(0, 2.1, 0), BRASS)
	return parts.commit()


## Benne suspendue à son câble ; origine sur le câble.
static func bucket() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.METAL
	for z: float in [-0.7, 0.7]:
		parts.cylinder(0.5, 0.5, 0.35, Vector3(0, 0.45, z), IRON.lightened(0.15), Vector3(0, 0, PI / 2.0), 10)
	for z: float in [-1.0, 1.0]:
		beam(parts, Vector3(0, 0.2, 0), Vector3(0, -3.0, z * 1.4), 0.2, IRON)
	parts.finish = F.MATTE
	parts.loft([[-1.0, 0.0, 1.9, 1.7], [1.0, 0.0, 1.5, 1.3]], TIMBER.lightened(0.05), Vector3(0, -4.2, 0), Vector3(PI / 2.0, 0, 0), 9.0, 12, 1)
	parts.finish = F.METAL
	for y: float in [-3.3, -5.0]:
		parts.box(Vector3(3.9 - (y + 3.3) * -0.35, 0.3, 3.5 - (y + 3.3) * -0.35), Vector3(0, y, 0), BRASS)
	for i: int in 7:
		parts.blob(Vector3(0.65, 0.5, 0.6), Vector3(sin(i * 2.4) * 1.1, -2.95 + 0.2 * (i % 2), cos(i * 2.4) * 0.9), COPPER, 0.25, 6, 4, i)
	return parts.commit()


static func cable(parts: PartMesh, from: Vector3, to: Vector3) -> void:
	parts.finish = F.METAL
	parts.tube([from, to] as Array[Vector3], 0.12, IRON, 4, 1)


## Pylône du téléphérique, haut d'un mètre : étiré.
static func cable_mast() -> Mesh:
	var parts := begin()
	for side: float in [-1.0, 1.0]:
		beam(parts, Vector3(side * 1.8, 0, 0), Vector3(side * 0.5, 0.98, 0), 0.5, TIMBER)
	parts.finish = F.METAL
	parts.box(Vector3(4.0, 0.03, 0.8), Vector3(0, 0.99, 0), COPPER)
	return parts.commit()


static func lupin(petals: Color = Color(0.48, 0.3, 0.85)) -> Mesh:
	var parts := begin(0.3, 0.06)
	for i: int in 9:
		var angle := i * 2.4
		var at := Vector3(cos(angle), 0, sin(angle)) * (0.25 + 0.09 * i)
		parts.cylinder(0.24, 0.05, 0.6, at + Vector3.UP * 0.2, Color(0.3, 0.6, 0.2), Vector3(sin(angle) * 0.6, 0, -cos(angle) * 0.6), 4)
		if i % 2 == 0:
			var tall := 1.1 + 0.4 * fposmod(i * 0.618, 1.0)
			for k: int in 3: # Étages de l'épi, de plus en plus fins et clairs.
				parts.lathe([Vector2(-0.12, 0.05), Vector2(0.06, 0.21 - 0.05 * k), Vector2(0.34, 0.03)], petals.lightened(0.12 * k), at + Vector3.UP * tall * (0.45 + 0.25 * k), Vector3(0, 0, PI / 2.0), 5)
	return parts.commit()


## Tas de minerai cuivré.
static func ore() -> Mesh:
	var parts := begin(0.3)
	for i: int in 8:
		var angle := i * 2.4
		parts.finish = F.METAL if i % 3 == 0 else F.MATTE
		parts.blob(Vector3(1.2, 0.95, 1.1) * (1.0 - 0.06 * i), Vector3(cos(angle), 0, sin(angle)) * 0.33 * i + Vector3.UP * (1.5 - 0.17 * i), COPPER.darkened(0.08 * (i % 3)), 0.25, 7, 5, i)
	return parts.commit()


## Tour du grand engrenage : fût de pierre et charpente de cuivre. Rayon au sol : 11 m.
static func gear_tower() -> Mesh:
	var parts := begin(0.12)
	parts.lathe([Vector2(-2, 11.0), Vector2(3, 10.0), Vector2(3, 8.4), Vector2(17, 6.4), Vector2(17, 7.6), Vector2(19, 7.6), Vector2(19, 5.0), Vector2(33, 3.6), Vector2(33, 5.4), Vector2(35, 5.4), Vector2(35, 0.0)], STONE, Vector3.ZERO, STAND, 10)
	parts.finish = F.METAL
	for y: float in [8.0, 13.0, 26.0]:
		parts.torus(8.1 - y * 0.13, 0.4, COPPER, Vector3(0, y, 0), STAND, 20)
	parts.cylinder(5.8, 0.4, 8.0, Vector3(0, 39, 0), COPPER, Vector3.ZERO, 10)
	parts.cylinder(0.3, 0.05, 5.0, Vector3(0, 45, 0), GOLD, Vector3.ZERO, 6)
	parts.finish = F.LAMP
	for i: int in 5:
		var angle := TAU * i / 5.0
		parts.box(Vector3(1.6, 2.6, 1.6), Vector3(cos(angle) * 5.2, 23.0, sin(angle) * 5.2), FLAME, Vector3(0, -angle, 0))
	return parts.commit()


## Roue dentée couchée, axe vertical, à faire tourner autour de sa tour.
static func flat_gear(radius: float, color: Color) -> Mesh:
	var parts := begin()
	_gear(parts, Vector3.ZERO, radius, radius * 0.11, color, 20, Vector3(PI / 2.0, 0, 0))
	return parts.commit()


## Chevalement : la tour de fer qui remonte les cages, avec ses deux molettes. 34 m de haut.
static func headframe() -> Mesh:
	var parts := begin(0.08)
	parts.finish = F.PAINT
	var paint := RED_ROOF
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			beam(parts, Vector3(x * 6.0, -1, z * 6.0), Vector3(x * 2.6, 29, z * 2.6), 1.0, paint)
		beam(parts, Vector3(x * 4.6, -1, 19), Vector3(x * 2.4, 28, 2.6), 1.0, paint)
	for level: int in 5:
		var y := 3.0 + level * 5.4
		var w := lerpf(5.8, 2.8, (y + 1.0) / 30.0)
		var up := lerpf(5.8, 2.8, (y + 6.4) / 30.0)
		for turn: int in 4:
			var basis := Basis(Vector3.UP, turn * PI / 2.0)
			beam(parts, basis * Vector3(-w, y, w), basis * Vector3(w, y, w), 0.5, paint.lightened(0.08))
			if level < 4:
				beam(parts, basis * Vector3(-w, y, w), basis * Vector3(up, y + 5.4, up), 0.35, paint)
				beam(parts, basis * Vector3(w, y, w), basis * Vector3(-up, y + 5.4, up), 0.35, paint)
	parts.box(Vector3(8.0, 0.8, 8.0), Vector3(0, 29.2, 0), TIMBER)
	parts.finish = F.METAL
	for x: float in [-1.5, 1.5]:
		parts.torus(3.4, 0.4, BRASS, Vector3(x, 33.2, 0), Vector3.ZERO, 22)
		for i: int in 4:
			parts.box(Vector3(0.25, 6.6, 0.3), Vector3(x, 33.2, 0), BRASS, Vector3(PI * i / 4.0, 0, 0))
		beam(parts, Vector3(x, 33.0, 3.4), Vector3(x, 0.0, 22), 0.14, IRON)
		beam(parts, Vector3(x, 33.0, -3.4), Vector3(x, 0.0, -1.0), 0.14, IRON)
	return parts.commit()


## Rame de deux wagonnets chargés, roule le long de X.
static func ore_train() -> Mesh:
	var parts := begin()
	for x: float in [-2.5, 2.5]:
		parts.finish = F.PAINT
		parts.loft([[-1.5, 1.5, 1.95, 0.9], [1.5, 1.5, 1.95, 0.9]], RED_ROOF, Vector3(x, 0, 0), Vector3.ZERO, 6.0, 10, 1)
		parts.finish = F.METAL
		parts.box(Vector3(4.2, 0.25, 3.3), Vector3(x, 2.4, 0), BRASS)
		for wheel: float in [-1.2, 1.2]:
			for z: float in [-1.5, 1.5]:
				parts.cylinder(0.55, 0.55, 0.3, Vector3(x + wheel, 0.55, z), IRON, Vector3(PI / 2.0, 0, 0), 12)
		parts.finish = F.MATTE
		parts.blob(Vector3(1.6, 0.8, 1.3), Vector3(x, 2.6, 0), STONE.darkened(0.3), 0.2, 8, 5)
		parts.finish = F.LAMP
		parts.blob(Vector3(0.45, 0.4, 0.4), Vector3(x + 0.6, 3.2, 0.3), Color(0.35, 0.95, 1.0), 0.2, 6, 4)
	parts.finish = F.METAL
	parts.box(Vector3(1.2, 0.2, 0.2), Vector3(0, 1.1, 0), IRON)
	return parts.commit()


## Rails à plat en travers de la route.
static func level_crossing(half: float) -> Mesh:
	var parts := begin()
	for i: int in int(half * 1.6):
		parts.box(Vector3(0.7, 0.04, 4.2), Vector3((i + 0.5) * 1.25 - half, 0.03, 0), TIMBER)
	parts.finish = F.METAL
	for z: float in [-1.5, 1.5]:
		parts.box(Vector3(half * 2.0, 0.06, 0.2), Vector3(0, 0.05, z), Color(0.7, 0.72, 0.76))
	return parts.commit()


# --- Intérieurs : le mobilier regarde vers -Z, la route ; le mur est derrière


## Cercle de cuivre riveté sur ses montants de bois, sous la voûte de la porte.
static func copper_rib(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	rib(parts, room.outline(-0.3, 0.0), 1.2, 0.7, TIMBER)
	parts.finish = F.METAL
	rib(parts, room.outline(-0.55, 0.0), 0.5, 0.35, COPPER)
	for i: int in 13:
		var x := cos(PI * (i + 0.5) / 13.0) * room.half * 0.94
		parts.sphere(0.24, 0.4, Vector3(x, room.ceiling_at(x) - 0.75, 0), GOLD, 7)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.9, 1.4, 1.5), Vector3(side * (room.half - 0.5), 0.6, 0), COPPER.darkened(0.15))
	return parts.commit()


## Tête de bélier au-dessus de la voûte : cornes de cuivre, engrenage, rochers moussus aux pieds.
static func ram_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.15)
	var high := room.top() - 13.4
	parts.finish = F.METAL
	rib(parts, vault(room.span + 1.0, room.door + 0.5, 0.0, -0.4, 16, 3.6), 0.7, 0.6, COPPER, -1.0)
	_horns(parts, Vector3(0, high, 3.4))
	_gear(parts, Vector3(0, high + 14.2, -1.9), 2.7, 0.9, GOLD, 12)
	parts.finish = F.MATTE
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			parts.blob(Vector3(1.9, 1.7, 1.9) * (1.0 - 0.2 * i), Vector3(side * (room.half + 0.6), 0.6 + i * 1.8, -1.6 + 0.4 * i), STONE.lightened(0.06 * i), 0.2, 8, 5, i + side)
		parts.blob(Vector3(1.3, 0.5, 1.2), Vector3(side * (room.half + 0.6), 5.2, -0.9), MOSS, 0.2, 7, 4, side)
	return parts.commit()


## Roue dentée pendue à plat, garnie de lanternes.
static func lamp_wheel(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.top() - 3.2
	_gear(parts, Vector3(0, y, 0), 2.3, 0.3, BRASS, 12, Vector3(PI / 2.0, 0, 0))
	parts.cylinder(0.1, 0.1, 3.2, Vector3(0, y + 1.6, 0), IRON, Vector3.ZERO, 5)
	for i: int in 6:
		var at := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 2.1 + Vector3(0, y - 0.8, 0)
		_lantern(parts, at, 0.55, IRON, FLAME)
	return parts.commit()


## Cadre de mine en rondins : montants, chapeau, garnissage de planches et lanterne. `span` : demi-largeur de la route.
static func timber_set(span: float) -> Mesh:
	var parts := begin(0.15)
	var y := 8.6
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.5, 0.42, y + 0.6, Vector3(side * (span + 0.75), y / 2.0 - 0.3, 0), TIMBER, Vector3(0, 0, side * 0.03), 9)
		beam(parts, Vector3(side * (span + 0.7), y - 2.6, 0), Vector3(side * (span - 2.6), y, 0), 0.5, TIMBER.darkened(0.1))
		beam(parts, Vector3(side * (span + 0.7), y, 0), Vector3(side * (span + 4.2), y - 1.4, 0), 0.5, TIMBER.darkened(0.1))
		parts.finish = F.METAL
		parts.cylinder(0.56, 0.56, 0.35, Vector3(side * (span + 0.75), 2.0, 0), IRON, Vector3.ZERO, 9)
		parts.cylinder(0.05, 0.05, 1.2, Vector3(side * span * 0.5, y - 0.7, 0), IRON, Vector3.ZERO, 4)
		parts.finish = F.MATTE
		_lantern(parts, Vector3(side * span * 0.5, y - 1.7, 0), 0.75, IRON, FLAME)
	parts.finish = F.MATTE
	parts.cylinder(0.5, 0.5, span * 2.0 + 2.6, Vector3(0, y + 0.2, 0), TIMBER.lightened(0.05), Vector3(0, 0, PI / 2.0), 9)
	for i: int in 7:
		parts.box(Vector3(0.5, 0.16, 4.4), Vector3((i - 3) * span * 0.3, y + 0.8 + 0.1 * (i % 2), 0), TIMBER.lightened(0.12), Vector3(0, 0.06 * sin(i * 2.0), 0))
	return parts.commit()


## Sol de la galerie entre la barrière et la roche.
static func ballast(length: float) -> Mesh:
	var parts := begin()
	parts.box(Vector3(6.4, 0.3, length + 0.9), Vector3(0.6, -0.12, 0), STONE.lerp(TIMBER, 0.4).darkened(0.35))
	return parts.commit()


## Portion de voie étroite, le long de Z.
static func rail_bed(length: float) -> Mesh:
	var parts := begin()
	parts.join(ballast(length), Transform3D.IDENTITY)
	for i: int in 4:
		parts.box(Vector3(2.5, 0.16, 0.42), Vector3(0, 0.18, (i - 1.5) * length / 4.0), TIMBER.lightened(0.08))
	parts.finish = F.METAL
	for x: float in [-0.8, 0.8]:
		parts.box(Vector3(0.16, 0.2, length + 0.3), Vector3(x, 0.34, 0), Color(0.6, 0.62, 0.66))
	return parts.commit()


## Wagonnet à quai, plein de cristaux, le long de Z.
static func ore_wagon() -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	parts.loft([[-1.5, 1.65, 1.15, 0.75], [1.5, 1.65, 1.15, 0.75]], RED_ROOF, Vector3.ZERO, Vector3.ZERO, 6.0, 10, 1)
	parts.finish = F.METAL
	parts.box(Vector3(2.5, 0.2, 3.2), Vector3(0, 2.35, 0), BRASS)
	for z: float in [-0.95, 0.95]:
		for x: float in [-0.85, 0.85]:
			parts.cylinder(0.42, 0.42, 0.22, Vector3(x, 0.8, z), IRON, Vector3(0, 0, PI / 2.0), 10)
	parts.finish = F.LAMP
	for i: int in 7:
		parts.cylinder(0.3, 0.0, 1.2, Vector3(sin(i * 2.4) * 0.7, 2.7, cos(i * 2.4) * 1.0), EMBER.lightened(0.06 * (i % 3)), Vector3(sin(i * 1.7) * 0.5, 0, cos(i * 2.1) * 0.5), 5)
	return parts.commit()


## Massif de cristaux de cuivre incandescents sur son socle de roche.
static func crystals(kind: int) -> Mesh:
	var parts := begin(0.2)
	for i: int in 4:
		parts.blob(Vector3(1.5, 0.9, 1.4), Vector3(cos(i * 1.6 + kind), 0.2, sin(i * 1.6 + kind)) * 1.1, STONE.darkened(0.25 + 0.06 * (i % 2)), 0.25, 7, 4, i + kind)
	parts.shade = 0.35
	parts.finish = F.LAMP
	for i: int in 7:
		var angle := i * 2.4 + kind
		var tall := 3.4 - 0.32 * i + 0.5 * sin(kind * 2.0 + i)
		var lean := Vector3(sin(angle) * (0.1 + 0.07 * i), 0, -cos(angle) * (0.1 + 0.07 * i))
		var at := Vector3(cos(angle), 0, sin(angle)) * 0.24 * i
		var basis := Basis.from_euler(lean)
		var tint := EMBER.lerp(Color(0.95, 0.36, 0.04), fposmod(i * 0.37 + kind * 0.2, 1.0))
		parts.cylinder(0.34, 0.42, tall * 0.75, at + basis * Vector3(0, tall * 0.4 + 0.3, 0), tint, lean, 6)
		parts.cylinder(0.42, 0.0, tall * 0.3, at + basis * Vector3(0, tall * 0.925 + 0.3, 0), tint.lightened(0.1), lean, 6)
	return parts.commit()


## Fourneau de brique : gueule rougeoyante, hotte cerclée de cuivre, tas de charbon.
static func furnace() -> Mesh:
	var parts := begin(0.2)
	parts.box(Vector3(5.6, 3.6, 2.8), Vector3(0, 1.8, 0.9), BRICK.darkened(0.12))
	parts.box(Vector3(6.1, 0.4, 3.2), Vector3(0, 3.7, 0.9), STONE)
	parts.box(Vector3(6.1, 0.5, 3.2), Vector3(0, 0.25, 0.9), STONE)
	parts.cylinder(3.2, 1.2, 3.0, Vector3(0, 5.3, 1.0), BRICK, Vector3(0, PI / 4.0, 0), 4)
	parts.cylinder(1.1, 1.0, 5.0, Vector3(0, 9.0, 1.2), BRICK.darkened(0.1), Vector3.ZERO, 8)
	parts.finish = F.METAL
	parts.box(Vector3(3.7, 0.3, 3.0), Vector3(0, 4.7, 1.0), COPPER)
	parts.arch(Vector3(0, 1.5, -0.55), 1.3, 0.35, 0.4, 0.0, PI, COPPER, Vector3.ZERO, 10)
	for x: float in [-1.45, 1.45]:
		parts.box(Vector3(0.4, 1.4, 0.4), Vector3(x, 0.85, -0.55), COPPER)
	parts.shade = 0.0
	parts.finish = F.MOLTEN
	parts.box(Vector3(2.5, 1.5, 0.2), Vector3(0, 1.1, -0.5), Color(1.0, 0.5, 0.12))
	parts.cylinder(1.25, 1.25, 0.2, Vector3(0, 1.8, -0.5), Color(1.0, 0.5, 0.12), Vector3(PI / 2.0, 0, 0), 14)
	parts.finish = F.MATTE
	for i: int in 6:
		parts.blob(Vector3(0.55, 0.42, 0.5), Vector3(2.7 + sin(i * 2.4) * 0.6, 0.3 + 0.25 * (i % 2), -1.1 + cos(i * 2.4) * 0.5), COAL, 0.25, 6, 4, i)
	return parts.commit()


## Bâti du martinet : jumelles, enclume et lingot rougi. Le marteau est à part, voir trip_hammer().
static func hammer_bed() -> Mesh:
	var parts := begin(0.15)
	for z: float in [-0.55, 0.95]:
		beam(parts, Vector3(1.6, 0, z), Vector3(1.6, 3.4, z), 0.6, TIMBER)
		beam(parts, Vector3(3.0, 0, z), Vector3(1.7, 2.6, z), 0.4, TIMBER.darkened(0.1))
	parts.box(Vector3(0.8, 0.5, 2.6), Vector3(1.6, 3.5, 0.2), TIMBER.lightened(0.1))
	parts.box(Vector3(2.2, 0.7, 2.0), Vector3(-2.0, 0.35, 0.2), STONE)
	parts.finish = F.METAL
	parts.box(Vector3(1.4, 0.6, 1.2), Vector3(-2.0, 0.95, 0.2), IRON.lightened(0.12))
	parts.cylinder(0.2, 0.2, 2.2, HAMMER_AXLE, IRON, Vector3(PI / 2.0, 0, 0), 9)
	parts.finish = F.MOLTEN
	parts.box(Vector3(1.0, 0.18, 0.5), Vector3(-2.0, 1.32, 0.2), Color(1.0, 0.55, 0.15))
	return parts.commit()


## Marteau du martinet, origine sur son axe.
static func trip_hammer() -> Mesh:
	var parts := begin()
	parts.box(Vector3(5.4, 0.5, 0.5), Vector3(-1.4, 0, 0), TIMBER.lightened(0.15))
	parts.finish = F.METAL
	parts.box(Vector3(1.0, 1.5, 0.9), Vector3(-3.6, -0.05, 0), IRON.lightened(0.18))
	for x: float in [-2.9, -0.5, 1.1]:
		parts.box(Vector3(0.25, 0.6, 0.6), Vector3(x, 0, 0), COPPER)
	return parts.commit()


## Lingots de cuivre empilés, couronnes dentées contre le mur.
static func copper_stack() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(3.4, 0.3, 1.7), Vector3(-1.6, 0.15, -0.3), TIMBER)
	parts.finish = F.METAL
	for row: int in 4:
		for i: int in 4 - row:
			parts.box(Vector3(0.72, 0.36, 1.4), Vector3(-1.6 + (i - (3 - row) / 2.0) * 0.8, 0.5 + row * 0.4, -0.3), COPPER.lightened(0.08 * ((i + row) % 3)))
	_gear(parts, Vector3(1.9, 1.75, 1.3), 1.7, 0.35, BRASS, 14, Vector3(-0.16, 0, 0))
	_gear(parts, Vector3(-1.5, 4.0, 1.9), 1.3, 0.3, COPPER, 12)
	return parts.commit()


## Enclume, bac de trempe et râtelier d'outils.
static func anvil() -> Mesh:
	var parts := begin(0.15)
	parts.cylinder(0.75, 0.65, 0.95, Vector3(-1.2, 0.47, -0.5), TIMBER, Vector3.ZERO, 10)
	parts.finish = F.METAL
	parts.box(Vector3(0.9, 0.35, 0.6), Vector3(-1.2, 1.1, -0.5), IRON)
	parts.box(Vector3(1.6, 0.4, 0.75), Vector3(-1.2, 1.45, -0.5), IRON.lightened(0.15))
	parts.cylinder(0.32, 0.0, 0.9, Vector3(-2.4, 1.48, -0.5), IRON.lightened(0.15), Vector3(0, 0, PI / 2.0), 8)
	parts.finish = F.MATTE
	parts.cylinder(0.85, 0.95, 1.1, Vector3(1.6, 0.55, -0.4), WALL, Vector3.ZERO, 12)
	parts.finish = F.METAL
	parts.torus(0.95, 0.1, BRASS, Vector3(1.6, 0.95, -0.4), STAND, 14)
	parts.cylinder(0.82, 0.82, 0.06, Vector3(1.6, 1.08, -0.4), Color(0.3, 0.6, 0.75), Vector3.ZERO, 12)
	parts.finish = F.MATTE
	parts.box(Vector3(6.4, 0.3, 0.3), Vector3(0, 3.0, 2.1), TIMBER)
	for i: int in 6: # Pics, masses et pinces au râtelier.
		var x := (i - 2.5) * 1.05
		parts.box(Vector3(0.16, 2.2, 0.16), Vector3(x, 2.0, 1.9), PINE_WOOD)
		parts.finish = F.METAL
		if i % 2 == 0:
			parts.arch(Vector3(x, 2.2, 1.9), 0.9, 0.2, 0.22, PI * 0.25, PI * 0.75, IRON.lightened(0.2), Vector3.ZERO, 6)
		else:
			parts.box(Vector3(0.75, 0.42, 0.42), Vector3(x, 3.1, 1.9), COPPER)
		parts.finish = F.MATTE
	return parts.commit()


## Pont roulant de la forge : poche de cuivre en fusion pendue au-dessus de la route, lanternes de part et d'autre.
static func forge_crane(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.wall_height + 0.3
	parts.finish = F.PAINT
	parts.box(Vector3(room.half * 1.5, 0.7, 0.5), Vector3(0, y + 0.8, 0), BRASS)
	parts.box(Vector3(1.8, 0.9, 1.4), Vector3(0, y + 1.0, 0), RED_ROOF)
	parts.finish = F.METAL
	parts.cylinder(0.95, 1.2, 1.5, Vector3(0, y - 0.6, 0), IRON.lightened(0.08), Vector3.ZERO, 14)
	parts.torus(1.2, 0.14, COPPER, Vector3(0, y + 0.1, 0), STAND, 16)
	for x: float in [-1.25, 1.25]:
		beam(parts, Vector3(x, y - 0.2, 0), Vector3(x * 0.4, y + 0.9, 0), 0.14, IRON)
		parts.cylinder(0.04, 0.04, 1.2, Vector3(x * room.span * 0.45, room.wall_height + 0.2, 0), IRON, Vector3.ZERO, 4)
		_lantern(parts, Vector3(x * room.span * 0.45, room.wall_height - 0.9, 0), 0.85, IRON, FLAME)
	parts.finish = F.MOLTEN
	parts.cylinder(1.12, 1.12, 0.1, Vector3(0, y + 0.14, 0), Color(1.0, 0.55, 0.15), Vector3.ZERO, 14)
	return parts.commit()


## Fronton de la forge : enclume, deux marteaux croisés, braseros. Origine : axe de la route.
static func forge_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	var y := (room.door + room.top()) / 2.0 - 0.1
	parts.finish = F.METAL
	parts.cylinder(2.1, 2.1, 0.3, Vector3(0, y, -0.6), COPPER.darkened(0.1), Vector3(PI / 2.0, 0, 0), 20)
	parts.torus(2.1, 0.25, BRASS, Vector3(0, y, -0.75), ACROSS, 22)
	for side: float in [-1.0, 1.0]:
		var turn := Vector3(0, 0, side * 0.75)
		var basis := Basis.from_euler(turn)
		parts.box(Vector3(0.3, 3.8, 0.25), Vector3(0, y, -0.95 - side * 0.12), PINE_WOOD, turn)
		parts.box(Vector3(1.5, 0.75, 0.5), basis * Vector3(0, 1.7, 0) + Vector3(0, y, -0.95 - side * 0.12), IRON.lightened(0.2), turn)
		var x := side * (room.span + 2.7)
		parts.lathe([Vector2(-0.4, 0.8), Vector2(0.4, 0.5), Vector2(1.7, 0.35), Vector2(2.1, 1.0), Vector2(2.6, 1.15)], IRON, Vector3(x, 0, -1.9), STAND, 12)
		parts.finish = F.MOLTEN
		parts.blob(Vector3(0.95, 0.55, 0.95), Vector3(x, 2.65, -1.9), Color(1.0, 0.55, 0.15), 0.25, 9, 5)
		parts.finish = F.METAL
	return parts.commit()


## Rez-de-chaussée d'un atelier perché : arcade aveugle, fenêtres éclairées, tuyaux de cuivre. Tourné vers le dehors, posé au sol.
static func arcade(wall: Color, trim: Color) -> Mesh:
	var parts := begin(0.12)
	for x: float in [-4.3, 4.3]:
		parts.box(Vector3(1.2, 9.4, 0.9), Vector3(x, 4.7, -0.3), trim)
	parts.box(Vector3(9.6, 0.6, 1.1), Vector3(0, 9.2, -0.35), trim.lightened(0.08))
	for x: float in [-1.9, 1.9]:
		parts.box(Vector3(2.7, 4.6, 0.3), Vector3(x, 5.0, -0.1), wall.darkened(0.25))
		parts.finish = F.LAMP
		parts.box(Vector3(2.1, 3.9, 0.2), Vector3(x, 5.0, -0.2), Color(1.0, 0.7, 0.34))
		parts.finish = F.MATTE
		parts.box(Vector3(0.18, 4.0, 0.2), Vector3(x, 5.0, -0.32), TIMBER)
		for y: float in [4.0, 5.9]:
			parts.box(Vector3(2.2, 0.18, 0.2), Vector3(x, y, -0.32), TIMBER)
	parts.finish = F.METAL
	parts.cylinder(0.3, 0.3, 9.0, Vector3(3.4, 4.5, -0.6), COPPER, Vector3.ZERO, 8)
	return parts.commit()


## Lame de scie circulaire, centrée, à faire tourner sur Z.
static func saw_blade(radius: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.cylinder(radius * 0.92, radius * 0.92, 0.1, Vector3.ZERO, Color(0.74, 0.77, 0.82), Vector3(PI / 2.0, 0, 0), 28)
	parts.cylinder(radius * 0.25, radius * 0.25, 0.24, Vector3.ZERO, COPPER, Vector3(PI / 2.0, 0, 0), 12)
	for i: int in 18:
		var angle := TAU * i / 18.0
		parts.box(Vector3(radius * 0.17, radius * 0.17, 0.1), Vector3(cos(angle), sin(angle), 0) * radius * 0.92, Color(0.66, 0.69, 0.74), Vector3(0, 0, angle + 0.6))
	return parts.commit()


static func _log(parts: PartMesh, at: Vector3, radius: float, length: float) -> void:
	parts.cylinder(radius, radius * 0.94, length, at, TIMBER.darkened(0.08), Vector3(0, 0, PI / 2.0), 10)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(radius * 0.86, radius * 0.86, 0.06, at + Vector3(side * length / 2.0, 0, 0), PINE_WOOD.lightened(0.2), Vector3(0, 0, PI / 2.0), 10)


## Banc de scie, grume engagée, sciure. La lame est à part, voir saw_blade().
static func saw_bench() -> Mesh:
	var parts := begin(0.15)
	parts.box(Vector3(6.4, 0.35, 1.9), Vector3(0, 1.2, 0.1), PINE_WOOD)
	for x: float in [-2.8, 0.0, 2.8]:
		for z: float in [-0.7, 0.9]:
			parts.box(Vector3(0.35, 1.2, 0.35), Vector3(x, 0.6, z), TIMBER)
	_log(parts, Vector3(-2.5, 1.85, 0.1), 0.55, 2.6)
	parts.box(Vector3(2.4, 0.9, 0.3), Vector3(2.4, 1.8, 0.35), PINE_WOOD.lightened(0.18))
	parts.box(Vector3(2.4, 0.9, 0.3), Vector3(2.4, 1.8, -0.15), PINE_WOOD.lightened(0.24))
	for i: int in 3:
		parts.blob(Vector3(1.1, 0.4, 0.7), Vector3(-0.8 + i * 0.9, 0.1, -0.6 + 0.3 * (i % 2)), PINE_WOOD.lightened(0.35), 0.2, 8, 4, i)
	return parts.commit()


## Pile de grumes calées contre le mur.
static func log_pile() -> Mesh:
	var parts := begin(0.15)
	for row: int in 3:
		for i: int in 3 - row:
			_log(parts, Vector3(0.15 * sin(i + row * 2.0), 0.65 + row * 1.08, 1.5 - i * 1.25 - row * 0.62), 0.62, 6.6 - 0.3 * ((i + row) % 2))
	parts.finish = F.METAL
	parts.box(Vector3(0.2, 1.4, 0.2), Vector3(-2.6, 0.7, -1.8), IRON)
	parts.box(Vector3(0.2, 1.4, 0.2), Vector3(2.6, 0.7, -1.8), IRON)
	return parts.commit()


## Planches en piles croisées et tas de sciure.
static func plank_pile() -> Mesh:
	var parts := begin(0.1)
	for row: int in 7:
		parts.box(Vector3(5.6, 0.22, 2.0), Vector3(-0.4, 0.3 + row * 0.42, 0.7), PINE_WOOD.lightened(0.08 + 0.06 * (row % 3)), Vector3(0, 0.02 * sin(row * 2.0), 0))
		for x: float in [-2.0, 0.0, 2.0]:
			parts.box(Vector3(0.25, 0.2, 2.0), Vector3(x - 0.4, 0.5 + row * 0.42, 0.7), TIMBER)
	parts.blob(Vector3(1.4, 1.0, 1.0), Vector3(2.9, 0.1, -0.7), PINE_WOOD.lightened(0.35), 0.2, 9, 5)
	return parts.commit()


## Grume pendue à ses chaînes au-dessus de la route.
static func hung_log(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.wall_height + 0.8
	_log(parts, Vector3(0, y, 0), 0.7, 6.5)
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		parts.torus(0.72, 0.12, IRON, Vector3(side * 1.9, y, 0), Vector3.ZERO, 12)
		beam(parts, Vector3(side * 1.9, y + 0.7, 0), Vector3(side * 0.7, room.top() - 0.3, 0), 0.12, IRON)
		parts.cylinder(0.04, 0.04, 1.0, Vector3(side * room.span * 0.55, room.wall_height - 0.2, 0), IRON, Vector3.ZERO, 4)
		_lantern(parts, Vector3(side * room.span * 0.55, room.wall_height - 1.1, 0), 0.85, IRON, FLAME)
	return parts.commit()


## Fronton de la scierie : grande lame à demi sortie du pignon. Origine : axe de la route.
static func saw_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	var y := room.door + 0.9
	parts.join(saw_blade(2.5), Transform3D(Basis.IDENTITY, Vector3(0, y + 0.2, -0.7)))
	parts.box(Vector3(7.0, 1.2, 0.5), Vector3(0, y - 0.5, -0.95), PINE_WOOD.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.5, 1.6, 0.6), Vector3(side * 3.3, y - 0.5, -1.0), TIMBER)
	return parts.commit()


## Portique de fer riveté de la passerelle couverte.
static func iron_frame(room: Interiors.Room) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.18, 0.0), 0.45, 0.35, STONE.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		beam(parts, Vector3(side * (room.half - 0.2), room.wall_height - 1.6, 0), Vector3(side * (room.half - 2.0), room.ceiling_at(room.half - 2.0) - 0.2, 0), 0.28, STONE.darkened(0.3))
	return parts.commit()


## Tapis à minerai suspendu sous le faîte, long d'une travée.
static func ore_belt(room: Interiors.Room) -> Mesh:
	var parts := begin()
	var y := room.wall_height + 0.6
	parts.finish = F.METAL
	parts.box(Vector3(1.5, 0.14, room.bay), Vector3(0, y, 0), IRON)
	for x: float in [-0.85, 0.85]:
		parts.box(Vector3(0.18, 0.4, room.bay), Vector3(x, y + 0.05, 0), BRASS)
		parts.cylinder(0.04, 0.04, 0.8, Vector3(x * 2.6, room.wall_height + 0.2, 0), IRON, Vector3.ZERO, 4)
		_lantern(parts, Vector3(x * 2.6, room.wall_height - 0.5, 0), 0.6, IRON, FLAME)
	for i: int in 7:
		parts.finish = F.LAMP if i % 3 == 0 else F.MATTE
		parts.blob(Vector3(0.5, 0.4, 0.5), Vector3(0.2 * sin(i * 2.0), y + 0.3, (i - 3) * room.bay / 7.0), EMBER if i % 3 == 0 else STONE.darkened(0.3), 0.25, 6, 4, i)
	return parts.commit()
