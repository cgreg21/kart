class_name SceneryModels
extends RefCounted
## Modèles de décor procéduraux. Avant vers -Z, origine au sol, 1 unité = 1 m.

const BARK := Color(0.4, 0.27, 0.17)
const WOOD := Color(0.62, 0.43, 0.25)
const PLANK := Color(0.78, 0.6, 0.38)
const STEEL := Color(0.62, 0.66, 0.72)
const CREAM := Color(0.97, 0.93, 0.83)
const GLASS := Color(0.35, 0.6, 0.78)
const SKIN: Array[Color] = [Color(0.96, 0.78, 0.62), Color(0.76, 0.54, 0.38), Color(0.45, 0.3, 0.2)]
const VIVID: Array[Color] = [Color(0.9, 0.2, 0.2), Color(0.2, 0.45, 0.9), Color(0.98, 0.8, 0.2), Color(0.96, 0.96, 0.96), Color(0.25, 0.7, 0.35), Color(0.9, 0.5, 0.75)]
## Tourne une pièce d'axe X (PartMesh.lathe, torus) pour la dresser.
const STAND := Vector3(0, 0, PI / 2.0)


static func _parts(shade: float = 0.0, sway: float = 0.0) -> PartMesh:
	var parts := PartMesh.new()
	parts.shade = shade
	parts.sway = sway
	return parts


# --- Végétation

static func pine() -> Mesh:
	var parts := _parts(0.3).cylinder(0.42, 0.26, 2.2, Vector3(0, 1.0, 0), BARK, Vector3.ZERO, 7)
	parts.shade = 0.5
	for i: int in 4:
		parts.sway = 0.03 + i * 0.03
		var r := 2.7 - i * 0.58
		var y := 1.7 + i * 1.75
		parts.lathe([Vector2(0.35, r * 0.3), Vector2(-0.15, r), Vector2(0.25, r * 0.93), Vector2(1.5, r * 0.42), Vector2(2.7, 0.03)],
				Color(0.12, 0.42, 0.24).lightened(i * 0.06), Vector3(0, y, 0), STAND, 9)
	return parts.commit()


static func round_tree(leaf: Color = Color(0.36, 0.66, 0.24)) -> Mesh:
	var parts := _parts(0.25)
	parts.tube([Vector3(0, -0.2, 0), Vector3(0.1, 1.4, 0), Vector3(-0.05, 3.0, 0.1)] as Array[Vector3], 0.32, BARK, 7, 1)
	parts.shade = 0.5
	parts.sway = 0.07
	parts.blob(Vector3(2.3, 1.9, 2.2), Vector3(0, 4.3, 0), leaf.darkened(0.08), 0.1, 10, 6)
	parts.blob(Vector3(1.5, 1.3, 1.4), Vector3(1.5, 3.7, 0.5), leaf, 0.12, 8, 5, 1.0)
	parts.blob(Vector3(1.4, 1.2, 1.4), Vector3(-1.3, 3.8, -0.6), leaf.darkened(0.04), 0.12, 8, 5, 2.0)
	parts.blob(Vector3(1.6, 1.3, 1.5), Vector3(0.2, 5.6, -0.2), leaf.lightened(0.1), 0.1, 8, 5, 3.0)
	return parts.commit()


## Peuplier : haut et étroit, pour les alignements au bord des routes.
static func poplar() -> Mesh:
	var parts := _parts(0.2).cylinder(0.3, 0.2, 2.0, Vector3(0, 0.9, 0), BARK, Vector3.ZERO, 6)
	parts.shade = 0.55
	parts.sway = 0.12
	return parts.blob(Vector3(1.25, 4.6, 1.25), Vector3(0, 5.8, 0), Color(0.42, 0.68, 0.24), 0.1, 9, 8).commit()


static func bush(leaf: Color, dots: Color) -> Mesh:
	var parts := _parts(0.5, 0.03)
	parts.blob(Vector3(1.1, 0.8, 0.9), Vector3(0, 0.5, 0), leaf, 0.12, 8, 5)
	parts.blob(Vector3(0.8, 0.6, 0.7), Vector3(0.95, 0.35, 0.2), leaf.lightened(0.08), 0.12, 7, 4, 1.0)
	parts.blob(Vector3(0.7, 0.55, 0.7), Vector3(-0.85, 0.35, -0.1), leaf.darkened(0.06), 0.12, 7, 4, 2.0)
	parts.shade = 0.0
	for i: int in 7:
		var angle := i * 2.4
		var spread := 0.35 + 0.11 * i
		parts.sphere(0.1, 0.18, Vector3(cos(angle) * spread, 1.25 - spread * 0.62, sin(angle) * spread * 0.75), dots, 4)
	return parts.commit()


## Massif de fleurs et d'herbes, environ 2 m de large.
static func flowers(petals: Color) -> Mesh:
	var parts := _parts(0.35, 0.05)
	for i: int in 9:
		var angle := i * 2.4
		var at := Vector3(cos(angle), 0, sin(angle)) * sqrt(i / 9.0) * 1.2
		var height := 0.35 + 0.12 * (i % 3)
		parts.cylinder(0.07, 0.01, height + 0.15, at + Vector3(0.12, height * 0.5, 0), Color(0.35, 0.62, 0.22), Vector3(0.2, angle, 0.25), 3)
		parts.cylinder(0.06, 0.21, 0.13, at + Vector3(0, height, 0), petals if i % 3 != 0 else petals.lightened(0.45), Vector3(0.25, 0, 0.15), 5)
		parts.cylinder(0.08, 0.05, 0.06, at + Vector3(0, height + 0.08, 0), Color(1.0, 0.85, 0.3), Vector3(0.25, 0, 0.15), 3)
	return parts.commit()


static func tuft(blade: Color) -> Mesh:
	var parts := _parts(0.45, 0.06)
	for i: int in 7:
		var angle := i * 2.4
		parts.cylinder(0.09, 0.0, 0.75 + 0.12 * (i % 3), Vector3(cos(angle) * 0.2, 0.33, sin(angle) * 0.2), blade.lightened(0.05 * (i % 3)), Vector3(sin(angle) * 0.4, 0, -cos(angle) * 0.4), 3)
	return parts.commit()


static func palm() -> Mesh:
	var parts := _parts(0.35, 0.02)
	parts.tube([Vector3(0, -0.2, 0), Vector3(0.12, 2.0, 0), Vector3(0.55, 4.4, 0), Vector3(1.3, 6.6, 0)] as Array[Vector3], 0.24, Color(0.62, 0.48, 0.32), 6, 1)
	parts.shade = 0.3
	for i: int in 3:
		parts.torus(0.27, 0.07, Color(0.5, 0.37, 0.24), Vector3([0.04, 0.24, 0.62][i], 0.8 + i * 1.9, 0), STAND + Vector3(0, 0, -0.12 * i), 6)
	parts.sway = 0.16
	for i: int in 9:
		var yaw := TAU * i / 9.0
		var drop := 0.35 * (i % 2)
		parts.loft([[0.0, 0.0, 0.08, 0.05], [1.1, 0.5 - drop * 0.4, 0.42, 0.04], [2.5, 0.25 - drop, 0.46, 0.04], [3.7, -0.95 - drop, 0.05, 0.02]],
				Color(0.2, 0.6, 0.25).lightened(0.12 * (i % 2)), Vector3(1.3, 6.65, 0), Vector3(0, yaw, 0), 2.0, 4, 2)
	parts.sway = 0.02
	for i: int in 3:
		parts.sphere(0.2, 0.42, Vector3(1.3 + cos(i * 2.1) * 0.28, 6.4, sin(i * 2.1) * 0.28), Color(0.42, 0.26, 0.14), 5)
	return parts.commit()


## Corail branchu, environ 2 m de haut.
static func coral(color: Color) -> Mesh:
	var parts := _parts(0.45)
	for i: int in 6:
		var angle := i * 2.4
		var lean := Vector3(cos(angle), 0, sin(angle))
		var tall := 1.1 + 0.25 * (i % 4)
		parts.tube([lean * 0.12, lean * 0.4 + Vector3.UP * tall * 0.5, lean * (0.5 + 0.1 * (i % 3)) + Vector3.UP * tall] as Array[Vector3], 0.13, color.lightened(0.06 * (i % 3)), 5, 1)
		parts.sphere(0.2, 0.36, lean * (0.5 + 0.1 * (i % 3)) + Vector3.UP * tall, color.lightened(0.3), 6)
	return parts.commit()


static func rock(color: Color) -> Mesh:
	return _parts(0.4).blob(Vector3(1.6, 1.1, 1.3), Vector3(0, 0.45, 0), color, 0.2, 7, 4) \
			.blob(Vector3(0.9, 0.7, 0.8), Vector3(1.5, 0.25, 0.5), color.lightened(0.07), 0.2, 6, 4, 1.7) \
			.blob(Vector3(0.5, 0.4, 0.5), Vector3(-1.3, 0.12, 0.8), color.darkened(0.05), 0.2, 6, 3, 3.1).commit()


# --- Horizon

static func hill(color: Color) -> Mesh:
	return _parts(0.35).blob(Vector3(150, 62, 120), Vector3(0, -4, 0), color, 0.12, 18, 8) \
			.blob(Vector3(95, 42, 85), Vector3(125, -4, 25), color.lightened(0.08), 0.12, 16, 7, 1.3) \
			.blob(Vector3(80, 30, 70), Vector3(-120, -4, 40), color.lightened(0.04), 0.12, 14, 6, 2.6).commit()


## Montagne à crêtes ; le sommet reçoit une calotte.
static func mountain(color: Color, cap: Color) -> Mesh:
	var parts := _parts(0.25)
	_peak(parts, Vector3.ZERO, 170.0, 190.0, color, cap, 0.0)
	_peak(parts, Vector3(140, 0, 40), 120.0, 125.0, color.lightened(0.05), cap, 2.0)
	return parts.commit()


static func _peak(parts: PartMesh, at: Vector3, radius: float, height: float, color: Color, cap: Color, variant: float) -> void:
	for layer: int in 2:
		var rings: Array[PackedVector3Array] = []
		for i: int in 7:
			var t := lerpf(0.0 if layer == 0 else 0.62, 1.0, i / 6.0)
			var ring: PackedVector3Array = []
			for j: int in 16:
				var angle := TAU * j / 16.0
				var ridge := 1.0 + (0.2 if j % 2 == 0 else -0.12) * (1.0 - t * 0.5) + 0.12 * sin(angle * 3.0 + variant)
				var y := t * height
				if layer == 1:
					ridge += 0.06
					if i == 0: # Bord de neige en dents de scie.
						y -= height * (0.09 if j % 2 == 0 else -0.03)
				ring.append(Vector3(cos(angle), 0, -sin(angle)) * radius * pow(1.0 - t, 1.15) * ridge + Vector3.UP * y)
			rings.append(ring)
		parts.skin(rings, color if layer == 0 else cap, at)


static func balloon(color: Color, stripe: Color) -> Mesh:
	var parts := _parts(0.25)
	parts.lathe([Vector2(7.4, 1.1), Vector2(9.0, 2.6), Vector2(12.0, 5.8), Vector2(15.0, 7.8), Vector2(18.0, 8.3), Vector2(21.0, 7.5), Vector2(23.4, 5.0), Vector2(24.8, 1.6), Vector2(25.0, 0.0)], color, Vector3.ZERO, STAND, 18)
	parts.shade = 0.0
	for i: int in 6:
		parts.arch(Vector3(0, 17.2, 0), 8.3, 2.0, 0.5, -32.0, 72.0, stripe, Vector3(0, TAU * i / 6.0, 0), 7)
	parts.torus(1.2, 0.18, stripe, Vector3(0, 7.4, 0), STAND, 12)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.cylinder(0.05, 0.05, 3.6, Vector3(x * 0.95, 5.6, z * 0.95), BARK, Vector3.ZERO, 4)
	parts.shade = 0.3
	parts.lathe([Vector2(2.2, 0.0), Vector2(2.2, 1.1), Vector2(4.0, 1.35), Vector2(4.0, 1.2), Vector2(3.2, 0.0)], WOOD, Vector3.ZERO, STAND, 10)
	return parts.commit()


# --- Bord de piste

static func grandstand(roof: Color) -> Mesh:
	var parts := _parts()
	for row: int in 5:
		parts.box(Vector3(23, 0.9 * (row + 1), 1.6), Vector3(0, 0.45 * (row + 1), row * 1.6), Color(0.78, 0.8, 0.85).darkened(0.06 * (row % 2)))
	for row: int in 5:
		for seat: int in 15:
			if (seat * 7 + row * 5) % 11 == 0:
				continue # Quelques places vides.
			var at := Vector3((seat - 7) * 1.5, 0.9 * (row + 1), row * 1.6)
			var color := VIVID[(seat * 5 + row * 3) % VIVID.size()]
			var skin := SKIN[(seat * 3 + row) % 3]
			parts.sway = -0.3 if (seat + row * 2) % 3 != 0 else 0.0
			parts.shade = 0.25
			parts.cylinder(0.32, 0.2, 0.85, at + Vector3(0, 0.45, 0), color, Vector3.ZERO, 6)
			parts.shade = 0.0
			parts.sphere(0.24, 0.48, at + Vector3(0, 1.1, 0), skin, 7)
			if (seat + row) % 2 == 0: # Casquette.
				parts.cylinder(0.26, 0.16, 0.18, at + Vector3(0, 1.3, 0), VIVID[(seat + row * 2) % VIVID.size()], Vector3.ZERO, 7)
			if parts.sway < 0.0: # Bras levés.
				for side: float in [-1.0, 1.0]:
					parts.cylinder(0.07, 0.07, 0.7, at + Vector3(side * 0.4, 1.05, 0), color, Vector3(0, 0, -side * 0.5), 4)
	parts.sway = 0.0
	parts.box(Vector3(23.4, 1.1, 0.2), Vector3(0, 0.55, -0.95), roof) # Garde-corps.
	for i: int in 8:
		parts.box(Vector3(1.4, 0.7, 0.06), Vector3((i - 3.5) * 2.9, 0.58, -1.08), CREAM, Vector3(0, 0, 0.0))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.25, 5.6, 8.4), Vector3(side * 11.7, 2.6, 3.4), Color(0.7, 0.73, 0.8))
		parts.tube([Vector3(side * 11.4, 0, 7.6), Vector3(side * 11.4, 6.5, 7.8), Vector3(side * 11.4, 8.3, 6.4), Vector3(side * 11.4, 8.7, -1.6)] as Array[Vector3], 0.2, STEEL, 6, 3)
	for i: int in 6: # Toile de toit rayée, bombée.
		parts.arch(Vector3((i - 2.5) * 3.95, -3.4, 3.0), 12.0, 3.95, 0.16, 68.0, 114.0, roof if i % 2 == 0 else CREAM, Vector3.ZERO, 6)
	for i: int in 4:
		var x := (i - 1.5) * 7.0
		parts.cylinder(0.05, 0.05, 2.2, Vector3(x, 9.4, 3.0), STEEL, Vector3.ZERO, 4)
		parts.sway = 0.08
		parts.box(Vector3(1.5, 0.8, 0.04), Vector3(x + 0.75, 10.0, 3.0), VIVID[i])
		parts.sway = 0.0
	return parts.commit()


static func flag(color: Color) -> Mesh:
	var parts := _parts().cylinder(0.1, 0.07, 7.2, Vector3(0, 3.6, 0), STEEL, Vector3.ZERO, 6).sphere(0.16, 0.32, Vector3(0, 7.25, 0), Color(1.0, 0.8, 0.3), 7)
	parts.sway = 0.1
	for i: int in 4: # Voile effilée, bandes en biais.
		parts.loft([[0.0, 0.0, 0.42 - i * 0.02, 0.03], [0.95, 0.0, 0.46 - i * 0.03, 0.03]], color if i % 2 == 0 else CREAM, Vector3(0.55, 3.2 + i * 0.95, 0), KartBody.UPRIGHT, 6.0, 8, 1)
	return parts.commit()


static func tyres() -> Mesh:
	var parts := _parts()
	for x: int in 4:
		for y: int in 3:
			parts.torus(0.34, 0.17, Color(0.13, 0.13, 0.15) if (x + y) % 2 == 0 else [Color(0.9, 0.18, 0.15), CREAM][y % 2], Vector3(x * 1.03 - 1.55, 0.17 + y * 0.33, 0), STAND, 10)
	return parts.commit()


static func fence() -> Mesh:
	var parts := _parts(0.25)
	for i: int in 3:
		parts.box(Vector3(0.2, 1.3, 0.2), Vector3((i - 1) * 2.0, 0.6, 0), CREAM)
		parts.sphere(0.13, 0.22, Vector3((i - 1) * 2.0, 1.3, 0), CREAM, 5)
	for y: float in [0.5, 0.95]:
		parts.box(Vector3(7.4, 0.16, 0.08), Vector3(0, y, -0.1), CREAM)
	return parts.commit()


## Panneau publicitaire abstrait, sans marque.
static func billboard(back: Color, front: Color, motif: int) -> Mesh:
	var parts := _parts()
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.14, 0.14, 3.0, Vector3(side * 2.6, 1.3, 0.12), STEEL, Vector3.ZERO, 6)
	parts.box(Vector3(7.4, 2.7, 0.2), Vector3(0, 3.0, 0), CREAM)
	parts.box(Vector3(7.0, 2.3, 0.1), Vector3(0, 3.0, -0.1), back)
	match motif:
		0:
			for i: int in 5:
				parts.box(Vector3(0.45, 2.3, 0.05), Vector3((i - 2) * 1.1, 3.0, -0.16), front, Vector3(0, 0, 0.0))
			parts.cylinder(0.85, 0.85, 0.08, Vector3(0, 3.0, -0.2), CREAM, Vector3(PI / 2.0, 0, 0), 18)
			parts.cylinder(0.55, 0.55, 0.08, Vector3(0, 3.0, -0.24), back, Vector3(PI / 2.0, 0, 0), 18)
		1:
			for i: int in 3:
				for y: float in [-1.0, 1.0]:
					parts.box(Vector3(1.25, 0.36, 0.05), Vector3((i - 1) * 1.7, 3.0 + y * 0.36, -0.17), front.lightened(i * 0.15), Vector3(0, 0, y * 0.75))
		_:
			for x: int in 8:
				for y: int in 3:
					if (x + y) % 2 == 0:
						parts.box(Vector3(0.87, 0.76, 0.05), Vector3((x - 3.5) * 0.87, 3.0 + (y - 1) * 0.76, -0.16), front)
	return parts.commit()


## Flèche horizontale lue face au panneau ; `direction` : +1 vers la droite du pilote.
static func chevron(direction: float, back: Color, arrow: Color) -> Mesh:
	var parts := _parts()
	for x: float in [-0.9, 0.9]:
		parts.cylinder(0.08, 0.08, 1.5, Vector3(x, 0.6, 0.12), STEEL, Vector3.ZERO, 5)
	parts.box(Vector3(2.9, 1.8, 0.1), Vector3(0, 2.0, 0.03), arrow)
	parts.box(Vector3(2.66, 1.56, 0.12), Vector3(0, 2.0, 0), back)
	for y: float in [-1.0, 1.0]:
		# Vu depuis la piste (-Z), la droite du pilote est -X.
		parts.box(Vector3(1.1, 0.32, 0.1), Vector3(0, 2.0 + y * 0.33, -0.08), arrow, Vector3(0, 0, y * direction * 0.7))
	return parts.commit()


## À un embranchement : deux flèches opposées au-dessus d'un amortisseur rayé. `side` : côté de l'autre route, en jaune.
static func fork_sign(side: float) -> Mesh:
	var parts := _parts()
	for i: int in 5:
		parts.cylinder(0.62, 0.62, 0.26, Vector3(0, -0.05 + i * 0.26, 0), Color(1.0, 0.82, 0.2) if i % 2 == 0 else Color(0.12, 0.13, 0.18), Vector3.ZERO, 12)
	parts.cylinder(0.09, 0.09, 3.4, Vector3(0, 2.0, 0.1), STEEL, Vector3.ZERO, 6)
	for way: float in [-1.0, 1.0]:
		var other := way == side
		parts.box(Vector3(1.7, 1.2, 0.12), Vector3(-way * 0.95, 3.0, 0), Color(1.0, 0.82, 0.2) if other else Color(0.94, 0.95, 0.98))
		for y: float in [-1.0, 1.0]:
			parts.box(Vector3(0.8, 0.22, 0.1), Vector3(-way * 0.95, 3.0 + y * 0.23, -0.08), Color(0.12, 0.13, 0.18), Vector3(0, 0, y * way * 0.7))
	return parts.commit()


## Pilier de 1 m, étiré par Scenery.supports() jusqu'au tablier.
static func pylon() -> Mesh:
	var parts := _parts(0.35).cylinder(1.1, 0.95, 1.0, Vector3(0, 0.5, 0), Color(0.8, 0.8, 0.84), Vector3.ZERO, 10)
	parts.shade = 0.0
	return parts.box(Vector3(9.0, 0.06, 1.8), Vector3(0, 0.97, 0), Color(0.68, 0.69, 0.75)).commit()


# --- Campagne

static func windmill() -> Mesh:
	var parts := _parts(0.25)
	parts.lathe([Vector2(-0.3, 3.7), Vector2(1.2, 3.5), Vector2(1.2, 3.3), Vector2(6.0, 2.6), Vector2(10.6, 2.1), Vector2(10.6, 0.0)], CREAM, Vector3.ZERO, STAND, 14)
	parts.lathe([Vector2(10.4, 2.6), Vector2(10.7, 2.6), Vector2(11.8, 2.2), Vector2(13.0, 1.2), Vector2(13.5, 0.0)], Color(0.74, 0.28, 0.2), Vector3.ZERO, STAND, 14)
	parts.lathe([Vector2(3.9, 2.8), Vector2(3.9, 4.0), Vector2(4.15, 4.0), Vector2(4.15, 2.7)], WOOD, Vector3.ZERO, STAND, 14) # Galerie.
	for i: int in 14:
		var angle := TAU * i / 14.0
		parts.box(Vector3(0.1, 0.9, 0.1), Vector3(cos(angle) * 3.85, 4.5, sin(angle) * 3.85), CREAM)
	parts.torus(3.85, 0.06, CREAM, Vector3(0, 4.95, 0), STAND, 14)
	parts.shade = 0.0
	parts.box(Vector3(1.3, 2.3, 0.3), Vector3(0, 1.2, -3.4), Color(0.35, 0.22, 0.14))
	for y: float in [5.9, 8.4]:
		parts.box(Vector3(0.8, 1.0, 0.3), Vector3(0, y, -2.62 + (y - 5.9) * 0.11), GLASS.darkened(0.3))
	parts.cylinder(0.3, 0.3, 1.6, Vector3(0, 11.4, -2.4), WOOD, Vector3(PI / 2.0, 0, 0), 8)
	return parts.commit()


## Ailes du moulin, centrées sur leur axe (voir Scenery.windmills).
static func windmill_sails() -> Mesh:
	var parts := _parts()
	for i: int in 4:
		var turn := Vector3(0, 0, i * PI / 2.0)
		var spin := Basis.from_euler(turn)
		parts.box(Vector3(0.22, 7.6, 0.18), spin * Vector3(0, 3.8, 0), WOOD, turn)
		parts.box(Vector3(1.5, 5.6, 0.06), spin * Vector3(0.85, 4.6, 0), CREAM, turn)
		for k: int in 5:
			parts.box(Vector3(1.6, 0.1, 0.12), spin * Vector3(0.8, 2.0 + k * 1.3, 0), WOOD, turn)
	parts.sphere(0.5, 0.8, Vector3.ZERO, Color(0.74, 0.28, 0.2), 10)
	return parts.commit()


static func _gable(parts: PartMesh, width: float, height: float, depth: float, at: Vector3, color: Color) -> void:
	var roof := PrismMesh.new()
	roof.size = Vector3(width, height, depth)
	parts.add(roof, at + Vector3.UP * height / 2.0, color)


static func cottage(wall: Color, roof: Color) -> Mesh:
	var parts := _parts(0.12)
	parts.box(Vector3(8, 0.6, 6.4), Vector3(0, 0.2, 0), Color(0.6, 0.58, 0.56))
	parts.box(Vector3(7.6, 3.6, 6.0), Vector3(0, 2.2, 0), wall)
	_gable(parts, 7.6, 3.2, 6.0, Vector3(0, 4.0, 0), wall)
	for side: float in [-1.0, 1.0]: # Pans de toit débordants.
		parts.box(Vector3(5.9, 0.3, 7.4), Vector3(side * 2.2, 5.45, 0), roof, Vector3(0, 0, -side * 0.7))
	parts.box(Vector3(0.9, 2.4, 0.9), Vector3(2.2, 7.0, 1.2), Color(0.66, 0.36, 0.28))
	parts.box(Vector3(1.1, 0.3, 1.1), Vector3(2.2, 8.2, 1.2), Color(0.6, 0.58, 0.56))
	parts.shade = 0.0
	parts.box(Vector3(1.4, 2.4, 0.15), Vector3(0, 1.65, -3.05), roof.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		_window(parts, Vector3(side * 2.4, 2.5, -3.05))
		parts.box(Vector3(1.6, 0.35, 0.45), Vector3(side * 2.4, 1.65, -3.2), WOOD)
		for i: int in 4:
			parts.sphere(0.2, 0.36, Vector3(side * 2.4 + (i - 1.5) * 0.4, 1.95, -3.2), VIVID[(i * 2 + 5) % 6], 5)
	_window(parts, Vector3(0, 5.2, -3.05))
	return parts.commit()


static func _window(parts: PartMesh, at: Vector3) -> void:
	parts.box(Vector3(1.4, 1.4, 0.12), at, CREAM)
	parts.box(Vector3(1.1, 1.1, 0.14), at + Vector3(0, 0, -0.03), GLASS)
	parts.box(Vector3(0.1, 1.1, 0.16), at + Vector3(0, 0, -0.04), CREAM)
	parts.box(Vector3(1.1, 0.1, 0.16), at + Vector3(0, 0, -0.04), CREAM)


## Grange rouge et son silo.
static func barn() -> Mesh:
	var red := Color(0.76, 0.2, 0.16)
	var parts := _parts(0.15)
	parts.box(Vector3(10, 5, 14), Vector3(0, 2.2, 0), red)
	_gable(parts, 10, 3.6, 14, Vector3(0, 4.7, 0), red)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(6.9, 0.35, 15.4), Vector3(side * 2.85, 6.55, 0), Color(0.36, 0.37, 0.43), Vector3(0, 0, -side * 0.62))
		parts.box(Vector3(0.3, 5, 0.3), Vector3(side * 4.95, 2.2, -7.0), CREAM)
		parts.box(Vector3(2.0, 3.6, 0.2), Vector3(side * 1.05, 1.7, -7.05), CREAM)
		parts.box(Vector3(1.7, 3.3, 0.24), Vector3(side * 1.05, 1.7, -7.07), red.darkened(0.15))
		for tilt: float in [-1.0, 1.0]:
			parts.box(Vector3(0.2, 3.5, 0.26), Vector3(side * 1.05, 1.7, -7.1), CREAM, Vector3(0, 0, tilt * 0.48))
	parts.box(Vector3(1.7, 1.7, 0.2), Vector3(0, 5.7, -7.05), CREAM)
	parts.box(Vector3(1.35, 1.35, 0.24), Vector3(0, 5.7, -7.07), Color(0.2, 0.14, 0.12))
	parts.lathe([Vector2(-0.3, 2.2), Vector2(9.0, 2.2), Vector2(9.0, 2.2), Vector2(10.3, 1.6), Vector2(11.0, 0.0)], STEEL.lightened(0.2), Vector3(8.2, 0, 2.0), STAND, 14)
	for y: float in [2.0, 4.5, 7.0]:
		parts.torus(2.22, 0.1, STEEL.darkened(0.15), Vector3(8.2, y, 2.0), STAND, 14)
	return parts.commit()


static func hay() -> Mesh:
	var gold := Color(0.9, 0.74, 0.34)
	var parts := _parts(0.3).lathe([Vector2(-0.75, 0.0), Vector2(-0.75, 0.85), Vector2(-0.65, 0.98), Vector2(0.65, 0.98), Vector2(0.75, 0.85), Vector2(0.75, 0.0)], gold, Vector3(0, 0.95, 0), Vector3.ZERO, 14)
	parts.shade = 0.0
	for side: float in [-1.0, 1.0]:
		for r: float in [0.3, 0.6]:
			parts.torus(r, 0.05, gold.darkened(0.2), Vector3(side * 0.75, 0.95, 0), Vector3.ZERO, 12)
	return parts.commit()


static func cow() -> Mesh:
	var white := Color(0.96, 0.95, 0.92)
	var spot := Color(0.25, 0.18, 0.16)
	var parts := _parts(0.2)
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.65, 0.65]:
			parts.cylinder(0.13, 0.15, 0.9, Vector3(x, 0.45, z), white, Vector3.ZERO, 6)
	parts.loft([[-0.95, 1.25, 0.32, 0.36], [-0.5, 1.25, 0.52, 0.5], [0.5, 1.25, 0.55, 0.5], [1.0, 1.28, 0.35, 0.38]], white, Vector3.ZERO, Vector3.ZERO, 2.4, 12)
	parts.loft([[-1.75, 1.45, 0.16, 0.14], [-1.6, 1.5, 0.22, 0.2], [-1.2, 1.7, 0.27, 0.28], [-0.9, 1.65, 0.2, 0.2]], white, Vector3.ZERO, Vector3.ZERO, 2.4, 10)
	parts.shade = 0.0
	parts.blob(Vector3(0.3, 0.34, 0.4), Vector3(0.38, 1.45, 0.2), spot, 0.15, 8, 5).blob(Vector3(0.3, 0.3, 0.3), Vector3(-0.36, 1.4, -0.35), spot, 0.15, 8, 5, 1.0)
	parts.blob(Vector3(0.3, 0.2, 0.35), Vector3(-0.1, 1.68, 0.6), spot, 0.15, 8, 5, 2.0)
	parts.sphere(0.19, 0.26, Vector3(0, 1.42, -1.72), Color(0.95, 0.66, 0.66), 8)
	for side: float in [-1.0, 1.0]:
		parts.sphere(0.13, 0.14, Vector3(side * 0.38, 1.82, -1.05), spot, 6)
		parts.cylinder(0.06, 0.02, 0.24, Vector3(side * 0.17, 2.02, -1.1), CREAM, Vector3(0, 0, -side * 0.4), 5)
	return parts.commit()


# --- Bord de mer

static func parasol(color: Color) -> Mesh:
	var parts := _parts().cylinder(0.06, 0.06, 2.9, Vector3(0, 1.4, 0), CREAM, Vector3.ZERO, 5)
	for i: int in 8: # Quartiers alternés.
		parts.loft([[0.0, 0.0, 0.03, 0.03], [1.0, -0.28, 0.42, 0.03], [1.95, -0.8, 0.8, 0.03]], color if i % 2 == 0 else CREAM, Vector3(0, 3.2, 0), Vector3(0, TAU * i / 8.0, 0), 5.0, 6, 1)
	parts.sphere(0.12, 0.24, Vector3(0, 3.28, 0), color, 6)
	for side: float in [-1.0, 1.0]: # Transats.
		parts.box(Vector3(0.8, 0.1, 1.5), Vector3(side * 1.3, 0.4, -0.2), CREAM)
		parts.box(Vector3(0.8, 0.1, 0.9), Vector3(side * 1.3, 0.72, 0.85), CREAM, Vector3(-0.75, 0, 0))
		parts.box(Vector3(0.5, 0.06, 1.45), Vector3(side * 1.3, 0.47, -0.2), color)
		for z: float in [-0.8, 0.4]:
			parts.box(Vector3(0.7, 0.4, 0.07), Vector3(side * 1.3, 0.2, z), WOOD)
	return parts.commit()


## Cabane sur pilotis au toit de palme.
static func hut() -> Mesh:
	var thatch := Color(0.86, 0.7, 0.38)
	var parts := _parts(0.15)
	for x: float in [-2.6, 2.6]:
		for z: float in [-3.4, -1.8, 1.8]:
			parts.cylinder(0.16, 0.16, 2.0, Vector3(x, 0.4, z), BARK, Vector3.ZERO, 6)
	parts.box(Vector3(6.4, 0.25, 6.2), Vector3(0, 1.3, -0.8), PLANK)
	parts.box(Vector3(5.2, 2.7, 3.8), Vector3(0, 2.75, 0.2), WOOD)
	for i: int in 9:
		parts.box(Vector3(0.08, 2.7, 0.06), Vector3((i - 4) * 0.62, 2.75, -1.72), WOOD.darkened(0.25))
	parts.shade = 0.4
	parts.cylinder(5.0, 1.7, 1.7, Vector3(0, 4.7, -0.3), thatch, Vector3(0, PI / 4.0, 0), 4)
	parts.cylinder(2.6, 0.2, 1.7, Vector3(0, 6.0, -0.3), thatch.lightened(0.1), Vector3(0, PI / 4.0, 0), 4)
	parts.shade = 0.0
	parts.box(Vector3(1.2, 2.0, 0.1), Vector3(-1.0, 2.4, -1.76), Color(0.2, 0.55, 0.62))
	_window(parts, Vector3(1.2, 2.8, -1.75))
	for i: int in 7:
		parts.cylinder(0.04, 0.04, 0.9, Vector3((i - 3) * 1.0, 1.85, -3.8), PLANK, Vector3.ZERO, 4)
	parts.box(Vector3(6.4, 0.1, 0.12), Vector3(0, 2.3, -3.8), PLANK)
	for i: int in 3:
		parts.box(Vector3(1.4, 0.14, 0.45), Vector3(2.0, 0.95 - i * 0.4, -4.1 - i * 0.4), PLANK)
	return parts.commit()


## Cabine de plage rayée.
static func cabin(color: Color) -> Mesh:
	var parts := _parts(0.1)
	for i: int in 6:
		parts.box(Vector3(0.45, 2.5, 2.4), Vector3((i - 2.5) * 0.45, 1.35, 0), color if i % 2 == 0 else CREAM)
	_gable(parts, 2.7, 1.1, 2.4, Vector3(0, 2.6, 0), CREAM)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(1.95, 0.14, 2.9), Vector3(side * 0.78, 3.14, 0), color.darkened(0.2), Vector3(0, 0, -side * 0.68))
	parts.shade = 0.0
	parts.box(Vector3(1.0, 1.9, 0.1), Vector3(0, 1.1, -1.22), color.darkened(0.3))
	parts.cylinder(0.22, 0.22, 0.1, Vector3(0, 3.0, -1.22), color, Vector3(PI / 2.0, 0, 0), 10)
	return parts.commit()


static func surfboards() -> Mesh:
	var parts := _parts()
	for i: int in 3:
		var color := VIVID[[0, 2, 1][i]]
		var lean := Vector3(-PI / 2.0 + 0.12, 0, 0)
		var at := Vector3((i - 1) * 1.0, -0.2, 0)
		parts.loft([[0.0, 0.0, 0.12, 0.04], [0.5, 0.0, 0.3, 0.06], [1.6, 0.0, 0.34, 0.06], [2.5, 0.0, 0.22, 0.05], [2.9, 0.0, 0.03, 0.02]], color, at, lean, 2.2, 10)
		parts.loft([[0.1, 0.03, 0.03, 0.05], [1.6, 0.03, 0.05, 0.055], [2.7, 0.02, 0.03, 0.045]], CREAM, at, lean, 3.0, 6)
	parts.box(Vector3(3.4, 0.12, 0.12), Vector3(0, 1.2, 0.28), WOOD)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(0.07, 0.07, 1.3, Vector3(side * 1.6, 0.6, 0.28), WOOD, Vector3.ZERO, 5)
	return parts.commit()


static func lighthouse() -> Mesh:
	var parts := _parts(0.35)
	parts.blob(Vector3(7.5, 2.6, 7.0), Vector3(0, 0.0, 0), Color(0.6, 0.55, 0.5), 0.16, 12, 5)
	parts.shade = 0.12
	for i: int in 5:
		var low := 3.0 - i * 0.32
		parts.lathe([Vector2(0, low), Vector2(4.6, low - 0.32)], Color(0.88, 0.2, 0.18) if i % 2 == 0 else Color.WHITE, Vector3(0, 1.6 + i * 4.6, 0), STAND, 18)
	parts.shade = 0.0
	parts.lathe([Vector2(24.4, 1.3), Vector2(24.5, 2.4), Vector2(24.9, 2.4), Vector2(24.9, 0.0)], CREAM, Vector3.ZERO, STAND, 18)
	parts.torus(2.3, 0.06, STEEL, Vector3(0, 25.9, 0), STAND, 18)
	for i: int in 10:
		parts.cylinder(0.04, 0.04, 1.0, Vector3(cos(TAU * i / 10.0) * 2.3, 25.4, sin(TAU * i / 10.0) * 2.3), STEEL, Vector3.ZERO, 4)
	parts.cylinder(1.25, 1.25, 2.4, Vector3(0, 26.1, 0), Color(1.0, 0.93, 0.55), Vector3.ZERO, 12)
	parts.lathe([Vector2(27.2, 1.7), Vector2(27.5, 1.7), Vector2(28.6, 0.9), Vector2(29.1, 0.2), Vector2(30.4, 0.05)], Color(0.3, 0.34, 0.42), Vector3.ZERO, STAND, 14)
	parts.box(Vector3(1.4, 2.4, 0.4), Vector3(0, 2.9, -2.9), Color(0.35, 0.22, 0.14))
	for y: float in [9.0, 14.0, 19.0]:
		parts.box(Vector3(0.8, 1.2, 0.4), Vector3(0, y, -3.0 + y * 0.062), GLASS.darkened(0.2))
	return parts.commit()


static func sailboat(color: Color) -> Mesh:
	var parts := _parts(0.15, -0.25)
	parts.loft([[-4.6, 1.35, 0.1, 0.25], [-3.4, 0.95, 0.8, 0.65], [0.0, 0.75, 1.35, 0.85], [2.6, 0.8, 1.2, 0.8], [3.6, 0.9, 0.95, 0.65]], Color.WHITE, Vector3.ZERO, Vector3.ZERO, 2.4, 12)
	parts.loft([[-4.55, 1.5, 0.14, 0.12], [-3.4, 1.4, 0.84, 0.12], [0.0, 1.35, 1.4, 0.12], [2.6, 1.35, 1.25, 0.12], [3.65, 1.35, 1.0, 0.12]], color, Vector3.ZERO, Vector3.ZERO, 4.0, 12)
	parts.shade = 0.0
	parts.loft([[-0.9, 1.9, 0.4, 0.3], [0.2, 2.0, 0.7, 0.45], [1.8, 1.9, 0.65, 0.4]], CREAM, Vector3.ZERO, Vector3.ZERO, 4.0, 10)
	parts.cylinder(0.12, 0.07, 11.5, Vector3(0, 7.0, -0.9), WOOD, Vector3.ZERO, 6)
	# Triangles (hauteur, base) : grand-voile puis foc.
	for i: int in 6:
		var t := i / 6.0
		var width := 4.4 * (1.0 - t)
		parts.box(Vector3(0.08, 1.52, maxf(width, 0.4)), Vector3(0.12, 3.4 + i * 1.5, -0.7 + width / 2.0), color if i in [1, 4] else Color.WHITE)
		parts.box(Vector3(0.06, 1.3, maxf(width * 0.65, 0.2)), Vector3(0.05, 3.0 + i * 1.28, -1.1 - width * 0.32), Color(0.95, 0.96, 1.0))
	return parts.commit()


## Ponton et canots, à poser perpendiculairement au rivage (avance vers -Z).
static func pier() -> Mesh:
	var parts := _parts(0.1)
	for i: int in 24:
		parts.box(Vector3(3.6, 0.18, 1.8), Vector3(0, 1.2, -i * 2.0), PLANK.darkened(0.08 * (i % 2)))
		if i % 3 == 0:
			for side: float in [-1.0, 1.0]:
				parts.cylinder(0.2, 0.2, 5.0, Vector3(side * 1.75, -0.4, -i * 2.0), BARK, Vector3.ZERO, 7)
				parts.sphere(0.24, 0.3, Vector3(side * 1.75, 2.1, -i * 2.0), CREAM, 7)
	for i: int in 3:
		var at := Vector3(3.6 if i % 2 == 0 else -3.6, -0.6, -20.0 - i * 9.0)
		parts.sway = -0.12
		parts.loft([[-2.6, 0.75, 0.1, 0.15], [-1.6, 0.5, 0.75, 0.45], [1.0, 0.45, 0.95, 0.5], [2.0, 0.5, 0.85, 0.42]], VIVID[i], at, Vector3.ZERO, 2.6, 10)
		parts.loft([[-1.5, 0.93, 0.5, 0.04], [1.0, 0.93, 0.74, 0.04], [1.8, 0.92, 0.6, 0.04]], WOOD.darkened(0.3), at, Vector3.ZERO, 3.0, 8)
		parts.sway = 0.0
	return parts.commit()


## Portique de départ : deux pylônes en treillis, poutre à damier et projecteurs. Origine au centre de la piste.
static func gantry(half: float, color: Color) -> Mesh:
	var parts := _parts()
	for side: float in [-1.0, 1.0]:
		for corner: Vector2 in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(-0.45, 0.45), Vector2(0.45, 0.45)]:
			parts.cylinder(0.09, 0.09, 8.4, Vector3(side * half + corner.x, 3.9, corner.y), STEEL, Vector3.ZERO, 6)
		for i: int in 7:
			for z: float in [-0.45, 0.45]:
				parts.box(Vector3(0.07, 1.42, 0.07), Vector3(side * half, 0.4 + i * 1.12, z), STEEL, Vector3(0, 0, (0.66 if i % 2 == 0 else -0.66)))
		parts.lathe([Vector2(-0.4, 1.1), Vector2(0.5, 1.0), Vector2(0.7, 0.75), Vector2(0.7, 0.0)], color, Vector3(side * half, 0, 0), STAND, 12)
		parts.sphere(0.35, 0.7, Vector3(side * half, 9.7, 0), Color(1.0, 0.8, 0.3), 12)
	var span := half * 2.0 + 1.2
	parts.loft([[-span / 2.0, 0.0, 0.6, 0.95], [span / 2.0, 0.0, 0.6, 0.95]], color, Vector3(0, 8.3, 0), Vector3(0, PI / 2.0, 0), 8.0, 16, 1)
	var cells := floori((span - 0.8) / 0.55)
	for face: float in [-1.0, 1.0]:
		parts.box(Vector3(cells * 0.55, 1.1, 0.06), Vector3(0, 8.3, face * 0.6), Color.WHITE)
		for x: int in cells:
			for y: int in 2:
				if (x + y) % 2 == 0:
					parts.box(Vector3(0.55, 0.55, 0.06), Vector3((x - (cells - 1) / 2.0) * 0.55, 8.3 + (y - 0.5) * 0.55, face * 0.63), Color(0.1, 0.1, 0.12))
	for i: int in 6:
		var x := (i - 2.5) * half * 0.32
		parts.cylinder(0.28, 0.2, 0.4, Vector3(x, 7.15, 0), Color(0.2, 0.22, 0.28), Vector3.ZERO, 10)
		parts.cylinder(0.24, 0.24, 0.06, Vector3(x, 6.94, 0), Color(1.0, 0.97, 0.8), Vector3.ZERO, 10)
	return parts.commit()
