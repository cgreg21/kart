class_name ThemeModels
extends RefCounted
## Pièces communes aux circuits à thème : nervures, plaques découpées, poteaux, tissus, bâtiments. Mêmes conventions que
## SceneryModels : avant vers -Z, origine au sol, 1 unité = 1 m.

const F := PartMesh.Finish
const STAND := SceneryModels.STAND
## Dresse dans le plan de la route (XY) une pièce dessinée dans le plan YZ.
const ACROSS := Vector3(0, PI / 2.0, 0)
const GOLD := Color(0.93, 0.68, 0.22)
const BRASS := Color(0.8, 0.58, 0.24)
const COPPER := Color(0.8, 0.42, 0.24)
const IRON := Color(0.24, 0.25, 0.3)
const ROPE := Color(0.83, 0.68, 0.42)
const TIMBER := Color(0.47, 0.29, 0.17)
const FLAME := Color(1.0, 0.72, 0.3)
const IVORY := Color(0.97, 0.92, 0.8)


static func begin(shade: float = 0.0, sway: float = 0.0) -> PartMesh:
	var parts := PartMesh.new()
	parts.shade = shade
	parts.sway = sway
	return parts


# --- Formes

## Poutre à section rectangulaire arrondie qui suit un chemin dessiné dans le plan XY. `depth` : épaisseur en Z.
static func rib(parts: PartMesh, path: PackedVector2Array, depth: float, thickness: float, color: Color, z: float = 0.0, square: float = 6.0) -> void:
	var rings: Array[PackedVector3Array] = []
	for i: int in path.size():
		var ahead := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var out := ahead.orthogonal()
		var ring: PackedVector3Array = []
		for j: int in 8:
			var point := PartMesh._oval(TAU * (j + 0.5) / 8.0, depth / 2.0, thickness / 2.0, square)
			ring.append(Vector3(path[i].x + out.x * point.y, path[i].y + out.y * point.y, z + point.x))
		rings.append(ring)
	parts.skin(PartMesh._capped(rings), color)


## Chemin d'une arche posée au sol. `sharp` : 0 plein cintre, vers 1 ogive.
static func vault(half: float, height: float, sharp: float = 0.0, foot: float = -0.6, steps: int = 16, legs: float = 0.0) -> PackedVector2Array:
	var path: PackedVector2Array = [Vector2(-half, foot)]
	for i: int in steps + 1:
		var angle := PI * i / steps
		var x := -cos(angle)
		var y := pow(sin(angle), lerpf(1.0, 0.85, sharp))
		y = lerpf(y, 1.0 - absf(x) * absf(x) * 0.55 - absf(x) * 0.45, sharp * 0.75)
		path.append(Vector2(x * half, legs + y * (height - legs)))
	path.append(Vector2(half, foot))
	return path


## Plaque découpée, face vers -Z. Contour étoilé autour de l'origine : engrenage, soleil, fleur, emblème.
static func plate(parts: PartMesh, outline: PackedVector2Array, depth: float, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> void:
	var area := 0.0
	for i: int in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()])
	var points := outline.duplicate()
	if area > 0.0: # Tout contour est ramené dans le même sens, sinon la plaque se verrait par derrière.
		points.reverse()
	var rings: Array[PackedVector3Array] = []
	for z: float in [-depth / 2.0, depth / 2.0]:
		var ring: PackedVector3Array = []
		for point: Vector2 in points:
			ring.append(Vector3(-point.x, point.y, z))
		rings.append(ring)
	parts.skin(PartMesh._capped(rings), color, at, turn)


## Poutre carrée d'un point à l'autre.
static func beam(parts: PartMesh, from: Vector3, to: Vector3, size: float, color: Color) -> void:
	var along := to - from
	if along.length_squared() < 0.0001:
		return
	var up := Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT
	parts.box(Vector3(size, size, along.length() + size * 0.3), (from + to) / 2.0, color, Basis.looking_at(along, up).get_euler())


## Tuyau à brides entre deux points : à passer à Scenery.railway(), après la couleur et le rayon.
static func pipe(parts: PartMesh, from: Vector3, to: Vector3, color: Color, radius: float) -> void:
	parts.finish = F.METAL
	parts.tube([from, to] as Array[Vector3], radius, color, 9, 1)
	parts.tube([from, from.lerp(to, 0.09)] as Array[Vector3], radius * 1.28, color.darkened(0.15), 9, 1)


## Colonne de fumée, immobile à part son balancement.
static func smoke(color: Color, height: float) -> Mesh:
	var parts := begin(0.25, 0.5)
	for i: int in 9:
		var t := i / 8.0
		var size := height * lerpf(0.07, 0.2, t)
		parts.blob(Vector3(size, size * 0.8, size), Vector3(height * 0.28 * t * t + sin(i * 2.3) * size * 0.4, height * t, cos(i * 1.7) * size * 0.4), color.lightened(0.05 * (i % 3)), 0.2, 9, 6, i)
	return parts.commit()


## Contour à `count` branches entre deux rayons. `flat` : largeur des dents, 0 pour des pointes.
static func star(count: int, inner: float, outer: float, flat: float = 0.0, phase: float = 0.0) -> PackedVector2Array:
	var outline: PackedVector2Array = []
	for i: int in count:
		var angle := TAU * i / count + phase
		var step := TAU / count
		if flat > 0.0:
			for corner: Vector2 in [Vector2(-0.5 * flat - 0.1, inner), Vector2(-0.5 * flat, outer), Vector2(0.5 * flat, outer), Vector2(0.5 * flat + 0.1, inner)]:
				outline.append(Vector2.from_angle(angle + corner.x * step) * corner.y)
		else:
			outline.append(Vector2.from_angle(angle) * outer)
			outline.append(Vector2.from_angle(angle + step / 2.0) * inner)
	return outline


## Fleur à cinq pétales ronds.
static func blossom(radius: float) -> PackedVector2Array:
	var outline: PackedVector2Array = []
	for i: int in 30:
		outline.append(Vector2.from_angle(TAU * i / 30.0 + PI / 2.0) * radius * (0.68 + 0.32 * absf(cos(i * PI / 6.0))))
	return outline


static func snowflake(parts: PartMesh, radius: float, at: Vector3, color: Color, depth: float = 0.25, turn: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(turn)
	for i: int in 6:
		var angle := TAU * i / 6.0
		var out := Vector3(cos(angle), sin(angle), 0)
		parts.box(Vector3(radius, radius * 0.13, depth), at + basis * (out * radius * 0.5), color, (basis * Basis(Vector3.BACK, angle)).get_euler())
		for side: float in [-1.0, 1.0]:
			var tilt := angle + side * 0.8
			var branch := Vector3(cos(tilt), sin(tilt), 0) * radius * 0.17
			parts.box(Vector3(radius * 0.36, radius * 0.1, depth), at + basis * (out * radius * 0.62 + branch), color, (basis * Basis(Vector3.BACK, tilt)).get_euler())


## Crâne sur deux sabres croisés, face vers -Z.
static func skull(parts: PartMesh, size: float, at: Vector3, color: Color, back: Color, turn: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(turn)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(size * 1.9, size * 0.13, 0.05), at + basis * Vector3(0, -size * 0.25, 0.01), color, (basis * Basis(Vector3.BACK, side * 0.7)).get_euler())
	var head: PackedVector2Array = []
	for i: int in 16:
		var angle := TAU * i / 16.0
		head.append(Vector2(cos(angle) * size * 0.52, sin(angle) * size * 0.5 + size * 0.14))
	plate(parts, head, 0.08, at, color, turn)
	parts.box(Vector3(size * 0.5, size * 0.36, 0.08), at + basis * Vector3(0, -size * 0.38, 0), color, turn)
	for x: float in [-0.21, 0.21]:
		parts.box(Vector3(size * 0.22, size * 0.24, 0.1), at + basis * Vector3(x * size, size * 0.1, -0.02), back, turn)
	parts.box(Vector3(size * 0.09, size * 0.14, 0.1), at + basis * Vector3(0, -size * 0.12, -0.02), back, turn)


# --- Mobilier

static func bollard(body: Color, cap: Color, band: Color) -> Mesh:
	var parts := begin(0.3)
	parts.lathe([Vector2(-0.4, 0.2), Vector2(0.85, 0.2)], body, Vector3.ZERO, STAND, 8)
	parts.finish = F.PAINT
	parts.lathe([Vector2(0.62, 0.235), Vector2(0.8, 0.235)], band, Vector3.ZERO, STAND, 8)
	parts.lathe([Vector2(0.8, 0.225), Vector2(1.08, 0.22), Vector2(1.16, 0.15), Vector2(1.16, 0.0)], cap, Vector3.ZERO, STAND, 8)
	return parts.commit()


## Poteau carré à chapeau : barrières de bois, de laiton ou de pierre.
static func post(body: Color, cap: Color, height: float, size: float, finish: PartMesh.Finish = F.MATTE, cap_finish: PartMesh.Finish = F.METAL) -> Mesh:
	var parts := begin(0.25)
	parts.finish = finish
	parts.box(Vector3(size, height + 0.4, size), Vector3(0, height / 2.0 - 0.2, 0), body)
	parts.shade = 0.0
	parts.finish = cap_finish
	parts.box(Vector3(size * 1.25, size * 0.3, size * 1.25), Vector3(0, height, 0), cap)
	parts.lathe([Vector2(0.0, size * 0.72), Vector2(size * 0.6, 0.0)], cap, Vector3(0, height + size * 0.15, 0), STAND, 4)
	return parts.commit()


## Pilastre à pomme de pin dorée.
static func finial(stone: Color) -> Mesh:
	var parts := begin(0.3).box(Vector3(0.62, 1.75, 0.62), Vector3(0, 0.45, 0), stone)
	parts.box(Vector3(0.78, 0.16, 0.78), Vector3(0, 1.35, 0), stone.lightened(0.15))
	parts.finish = F.METAL
	parts.shade = 0.0
	parts.lathe([Vector2(0.0, 0.3), Vector2(0.08, 0.14), Vector2(0.24, 0.3), Vector2(0.42, 0.24), Vector2(0.72, 0.0)], GOLD, Vector3(0, 1.42, 0), STAND, 8)
	return parts.commit()


static func crate(color: Color, trim: Color, size: float = 1.6) -> Mesh:
	var parts := begin(0.2)
	_crate(parts, Vector3(0, size / 2.0, 0), size, color, trim)
	_crate(parts, Vector3(size * 1.08, size * 0.4, 0.2), size * 0.8, color.darkened(0.08), trim)
	_crate(parts, Vector3(0.12, size * 1.36, 0.05), size * 0.72, color.lightened(0.06), trim)
	return parts.commit()


static func _crate(parts: PartMesh, at: Vector3, size: float, color: Color, trim: Color) -> void:
	parts.box(Vector3.ONE * size * 0.94, at, color)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.box(Vector3(size * 0.13, size, size * 0.13), at + Vector3(x, 0, z) * size * 0.45, trim)
		for y: float in [-1.0, 1.0]:
			parts.box(Vector3(size, size * 0.13, size * 0.13), at + Vector3(0, y, x) * size * 0.45, trim)
			parts.box(Vector3(size * 0.13, size * 0.13, size), at + Vector3(x, y, 0) * size * 0.45, trim)


static func barrels(wood: Color, hoop: Color) -> Mesh:
	var parts := begin(0.2)
	for at: Vector3 in [Vector3(0, 0, 0), Vector3(1.15, 0, 0.3), Vector3(0.5, 0, -1.0)]:
		parts.finish = F.MATTE
		parts.lathe([Vector2(0.0, 0.42), Vector2(0.35, 0.53), Vector2(0.75, 0.53), Vector2(1.1, 0.42), Vector2(1.1, 0.0)], wood, at, STAND, 10)
		parts.finish = F.METAL
		for y: float in [0.22, 0.88]:
			parts.lathe([Vector2(y - 0.05, 0.51), Vector2(y + 0.05, 0.52)], hoop, at, STAND, 10)
	return parts.commit()


## Oriflamme pendue à une potence, emblème doré. `emblem` : contour centré, dessiné sur les deux faces.
static func banner(wood: Color, cloth: Color, trim: Color, emblem: PackedVector2Array, finish: PartMesh.Finish = F.MATTE, height: float = 7.0) -> Mesh:
	var parts := begin(0.2)
	parts.finish = finish
	parts.cylinder(0.24, 0.2, height + 0.6, Vector3(0, height / 2.0 - 0.1, 0), wood, Vector3.ZERO, 8)
	parts.cylinder(0.12, 0.12, 2.9, Vector3(1.1, height - 0.5, 0), wood, Vector3(0, 0, PI / 2.0), 6)
	parts.finish = F.METAL
	for y: float in [height * 0.35, height - 0.9]:
		parts.lathe([Vector2(y, 0.28), Vector2(y + 0.3, 0.28)], trim, Vector3.ZERO, STAND, 8)
	parts.sphere(0.3, 0.6, Vector3(0, height + 0.35, 0), trim, 8)
	parts.finish = F.MATTE
	parts.shade = 0.1
	parts.sway = 0.05
	var long := height * 0.52
	for layer: int in 2:
		var w := 0.95 - layer * 0.1
		plate(parts, [Vector2(-w, long * 0.5), Vector2(-w, -long * 0.5 - layer * -0.1), Vector2(0, -long * 0.5 + 0.55 + layer * 0.12), Vector2(w, -long * 0.5 - layer * -0.1), Vector2(w, long * 0.5)],
				0.05 + layer * 0.03, Vector3(1.35, height - 0.65 - long * 0.5, 0), trim if layer == 0 else cloth)
	plate(parts, emblem, 0.13, Vector3(1.35, height - 0.4 - long * 0.5, 0), trim)
	return parts.commit()


## Drapeau à deux pointes sur son mât.
static func pennant(pole: Color, cloth: Color, height: float = 6.0, knob: Color = GOLD) -> Mesh:
	var parts := begin(0.15)
	parts.finish = F.PAINT
	parts.cylinder(0.12, 0.09, height + 0.4, Vector3(0, height / 2.0 - 0.2, 0), pole, Vector3.ZERO, 7)
	parts.finish = F.METAL
	parts.sphere(0.22, 0.44, Vector3(0, height, 0), knob, 8)
	parts.finish = F.MATTE
	parts.sway = 0.13
	plate(parts, [Vector2(-0.05, 0.75), Vector2(-0.05, -0.75), Vector2(-1.7, -0.7), Vector2(-3.0, -0.95), Vector2(-2.3, -0.05), Vector2(-3.0, 0.75), Vector2(-1.6, 0.8)], 0.05, Vector3(0.0, height - 1.1, 0), cloth)
	return parts.commit()


## Lanterne à cage sur un poteau. `emblem` vide : verre uni.
static func lamp_post(wood: Color, metal: Color, glass: Color, height: float = 4.6) -> Mesh:
	var parts := begin(0.2)
	parts.cylinder(0.17, 0.12, height + 0.5, Vector3(0, height / 2.0 - 0.2, 0), wood, Vector3.ZERO, 7)
	parts.box(Vector3(1.5, 0.14, 0.14), Vector3(0.6, height - 0.1, 0), wood)
	_lantern(parts, Vector3(1.15, height - 1.0, 0), 0.32, metal, glass)
	return parts.commit()


static func _lantern(parts: PartMesh, at: Vector3, size: float, metal: Color, glass: Color) -> void:
	parts.shade = 0.0
	parts.finish = F.LAMP
	parts.lathe([Vector2(-size, 0.0), Vector2(-size, size * 0.75), Vector2(size, size * 0.85), Vector2(size, 0.0)], glass, at, STAND, 6)
	parts.finish = F.METAL
	parts.lathe([Vector2(size, size * 1.15), Vector2(size * 1.7, size * 0.3), Vector2(size * 2.3, size * 0.12)], metal, at, STAND, 6)
	parts.lathe([Vector2(-size * 1.3, size * 0.4), Vector2(-size, size * 0.95)], metal, at, STAND, 6)
	for i: int in 6:
		var angle := TAU * i / 6.0
		parts.box(Vector3(size * 0.12, size * 2.0, size * 0.12), at + Vector3(cos(angle), 0, sin(angle)) * size * 0.85, metal)


# --- Relief

## Grappe de cristaux ou d'aiguilles.
static func spikes(color: Color, finish: PartMesh.Finish = F.ICE, tall: float = 6.0, count: int = 6) -> Mesh:
	var parts := begin(0.25)
	parts.finish = finish
	for i: int in count:
		var angle := i * 2.4
		var spread := 0.32 * i * tall / 6.0
		var height := tall * (1.0 - 0.11 * i)
		var width := tall * (0.17 - 0.012 * i)
		parts.lathe([Vector2(-0.6, width * 0.8), Vector2(height * 0.66, width), Vector2(height, 0.0)], color.lightened(0.07 * (i % 3)),
				Vector3(cos(angle), 0, sin(angle)) * spread, Vector3(sin(angle) * 0.09 * i, 0, PI / 2.0 - cos(angle) * 0.09 * i), 5)
	return parts.commit()


## Butte à strates : falaise de canyon, mesa.
static func mesa(color: Color, radius: float, height: float, variant: float = 0.0, cap: Color = Color.TRANSPARENT) -> Mesh:
	var parts := begin(0.12)
	var layers := 5
	for i: int in layers:
		var rings: Array[PackedVector3Array] = []
		for point: Vector2 in [Vector2(1.0, 0.0), Vector2(0.95, 0.72), Vector2(0.86, 1.0), Vector2(0.0, 1.0)]:
			var ring: PackedVector3Array = []
			for j: int in 18:
				var angle := TAU * j / 18.0
				var wave := 1.0 + 0.13 * sin(angle * 3.0 + variant) + 0.08 * sin(angle * 5.0 + variant * 2.0 + i) + 0.05 * sin(angle * 8.0 + i * 1.7)
				var r := radius * (1.0 - 0.11 * i) * point.x * wave
				ring.append(Vector3(cos(angle) * r, height * (i + point.y) / layers - 1.0, -sin(angle) * r))
			rings.append(ring)
		parts.skin(rings, cap if cap.a > 0.0 and i == layers - 1 else color.lightened(0.09 * (i % 2)).darkened(0.05 * (i % 3)))
	return parts.commit()


## Paroi rocheuse avec une chute d'eau (ou d'acide, ou de lave) en son milieu, face vers -Z.
static func cascade(rock: Color, water: Color, height: float, width: float, green: Color = Color.TRANSPARENT, finish: PartMesh.Finish = F.FLOW) -> Mesh:
	var parts := begin(0.3)
	for i: int in 7:
		var x := (i - 3) * width * 0.42
		var tall := height * (0.82 + 0.22 * sin(i * 2.1 + 0.6))
		if i == 3:
			tall = height * 0.94
		parts.blob(Vector3(width * 0.36, tall * 0.62, width * 0.4), Vector3(x, tall * 0.36, width * (0.22 if i == 3 else 0.02 + 0.05 * (i % 2))), rock.lightened(0.05 * (i % 3)), 0.18, 9, 7, i * 1.3)
		if green.a > 0.0 and i != 3:
			parts.blob(Vector3(width * 0.27, height * 0.07, width * 0.3), Vector3(x, tall * 0.97, width * 0.05), green, 0.15, 8, 4, i)
	parts.shade = 0.0
	parts.finish = finish
	parts.loft([[-width * 0.2, height * 0.9, width * 0.2, 0.25], [-width * 0.36, height * 0.8, width * 0.21, 0.3]], water, Vector3.ZERO, Vector3.ZERO, 5.0, 8, 2)
	parts.box(Vector3(width * 0.42, height * 0.84, 0.5), Vector3(0, height * 0.4, -width * 0.36), water)
	parts.finish = F.MATTE
	if finish == F.FLOW:
		for i: int in 6: # Écume au pied.
			parts.sphere(width * 0.09, width * 0.1, Vector3((i - 2.5) * width * 0.09, 0.2, -width * (0.4 + 0.03 * (i % 2))), Color(0.94, 0.99, 1.0), 7)
	return parts.commit()


## Île qui flotte : dessus herbeux, dessous en pointe.
static func sky_island(rock: Color, green: Color, radius: float) -> PartMesh:
	var parts := begin(0.35)
	parts.blob(Vector3(radius, radius * 0.75, radius * 0.9), Vector3(0, -radius * 0.42, 0), rock, 0.2, 12, 6)
	parts.blob(Vector3(radius * 0.55, radius * 0.7, radius * 0.5), Vector3(radius * 0.1, -radius * 0.95, 0), rock.darkened(0.12), 0.22, 9, 5, 2.0)
	parts.blob(Vector3(radius * 1.04, radius * 0.24, radius * 0.95), Vector3(0, radius * 0.06, 0), green, 0.12, 12, 5)
	return parts


# --- Bâti

## Immeuble à fenêtres allumées.
static func tower(wall: Color, trim: Color, width: float, height: float, steps: int = 2) -> Mesh:
	var parts := begin()
	var y := -0.5
	for i: int in steps:
		var tall := height * (0.62 if i == 0 else 0.38 / (steps - 1)) if steps > 1 else height
		var size := width * (1.0 - 0.24 * i)
		parts.finish = F.FACADE
		parts.box(Vector3(size, tall, size * 0.9), Vector3(0, y + tall / 2.0, 0), wall)
		parts.finish = F.LAMP
		parts.box(Vector3(size * 1.04, 0.5, size * 0.94), Vector3(0, y + tall, 0), trim)
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(0.35, tall * 0.9, 0.35), Vector3(side * size * 0.5, y + tall / 2.0, -size * 0.45), trim)
		y += tall
	parts.finish = F.METAL
	parts.cylinder(0.5, 0.05, height * 0.22, Vector3(0, y + height * 0.11, 0), IRON, Vector3.ZERO, 6)
	return parts.commit()


## Pan de toit incliné à deux versants, tuiles en relief. Largeur en X, faîte en X.
static func gable(parts: PartMesh, size: Vector3, at: Vector3, color: Color, yaw: float = 0.0) -> void:
	var slope := atan2(size.y, size.z / 2.0)
	var long := Vector2(size.y, size.z / 2.0).length()
	var basis := Basis(Vector3.UP, yaw)
	for side: float in [-1.0, 1.0]:
		var turn := (basis * Basis(Vector3.RIGHT, side * slope)).get_euler()
		parts.box(Vector3(size.x, 0.22, long), at + basis * Vector3(0, size.y / 2.0, side * size.z / 4.0), color, turn)
		for i: int in maxi(roundi(size.x / 1.1), 2):
			var x := (i + 0.5) / maxi(roundi(size.x / 1.1), 2) - 0.5
			parts.box(Vector3(0.3, 0.3, long), at + basis * Vector3(x * size.x, size.y / 2.0 + 0.1, side * size.z / 4.0), color.lightened(0.09), turn)
	parts.box(Vector3(size.x + 0.4, 0.4, 0.5), at + basis * Vector3(0, size.y + 0.1, 0), color.darkened(0.15), Vector3(0, yaw, 0))


## Auvent rayé qui descend vers -Z.
static func awning(parts: PartMesh, width: float, depth: float, at: Vector3, one: Color, two: Color, drop: float = 0.9, yaw: float = 0.0) -> void:
	var count := maxi(roundi(width / 0.8), 2)
	var basis := Basis(Vector3.UP, yaw)
	for i: int in count:
		var x := ((i + 0.5) / count - 0.5) * width
		var color := one if i % 2 == 0 else two
		parts.box(Vector3(width / count, 0.08, Vector2(depth, drop).length()), at + basis * Vector3(x, -drop / 2.0, -depth / 2.0), color, (basis * Basis(Vector3.RIGHT, atan2(-drop, depth) * -1.0)).get_euler())
		parts.box(Vector3(width / count, 0.4, 0.07), at + basis * Vector3(x, -drop - 0.18, -depth), color, Vector3(0, yaw, 0))


static func crane_hook(parts: PartMesh, at: Vector3, length: float) -> void:
	for x: float in [-0.5, 0.5]:
		parts.cylinder(0.06, 0.06, length, at + Vector3(x, -length / 2.0, 0), IRON, Vector3.ZERO, 5)


## Bosquet dense à fleurs, pour les arbres en fleur.
static func bloom_tree(petals: Color, bark: Color = Color(0.3, 0.18, 0.15)) -> Mesh:
	var parts := begin(0.2)
	parts.tube([Vector3(0, -0.3, 0), Vector3(0.25, 1.6, 0), Vector3(-0.15, 3.0, 0.2), Vector3(0.2, 4.4, 0.1)] as Array[Vector3], 0.34, bark, 7, 1)
	parts.tube([Vector3(0.1, 2.1, 0), Vector3(1.3, 3.5, 0.3), Vector3(2.6, 4.2, 0.4)] as Array[Vector3], 0.19, bark, 5, 1)
	parts.tube([Vector3(-0.1, 2.4, 0), Vector3(-1.4, 3.6, -0.3), Vector3(-2.5, 4.4, -0.2)] as Array[Vector3], 0.17, bark, 5, 1)
	parts.shade = 0.38
	parts.sway = 0.07
	for i: int in 7:
		var at: Vector3 = [Vector3(0, 5.5, 0), Vector3(2.6, 4.7, 0.4), Vector3(-2.5, 4.9, -0.2), Vector3(0.9, 5.0, 1.7), Vector3(-0.8, 5.1, -1.7), Vector3(1.4, 6.3, -0.6), Vector3(-1.3, 6.2, 0.7)][i]
		var size := 1.9 - 0.12 * i
		parts.blob(Vector3(size, size * 0.68, size), at, petals.lightened(0.09 * (i % 3)).darkened(0.05 * (i % 2)), 0.16, 9, 5, i * 1.1)
	return parts.commit()


## Sapin chargé de neige.
static func snowy_pine() -> Mesh:
	var parts := begin(0.3).cylinder(0.42, 0.26, 2.2, Vector3(0, 1.0, 0), SceneryModels.BARK, Vector3.ZERO, 7)
	parts.shade = 0.35
	for i: int in 4:
		parts.sway = 0.02 + i * 0.02
		var r := 2.6 - i * 0.55
		var y := 1.6 + i * 1.7
		parts.lathe([Vector2(0.35, r * 0.3), Vector2(-0.15, r), Vector2(0.3, r * 0.9)], Color(0.12, 0.34, 0.33), Vector3(0, y, 0), STAND, 9)
		parts.lathe([Vector2(0.18, r * 0.99), Vector2(0.5, r * 0.86), Vector2(1.5, r * 0.42), Vector2(2.6, 0.03)], Color(0.9, 0.95, 1.0), Vector3(0, y, 0), STAND, 9)
	return parts.commit()


## Pilier sous un pont, haut d'un mètre : Scenery.supports() l'étire.
static func pier(color: Color, width: float = 7.0) -> Mesh:
	var parts := begin(0.3)
	for x: float in [-width / 2.0, width / 2.0]:
		parts.cylinder(0.75, 0.62, 1.0, Vector3(x, 0.5, 0), color, Vector3.ZERO, 8)
	parts.box(Vector3(width + 2.4, 0.09, 1.5), Vector3(0, 0.95, 0), color.lightened(0.1))
	return parts.commit()
