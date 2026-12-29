class_name FonderieModels
extends ThemeModels
## Fonderie volcanique : volcan en éruption, poche de coulée, hauts fourneaux, colonnes de basalte, tuyaux orange.

const ROCK := Color(0.23, 0.17, 0.18)
const BASALT := Color(0.27, 0.24, 0.27)
const STEEL := Color(0.26, 0.21, 0.21)
const RUST := Color(0.46, 0.2, 0.12)
const PIPE := Color(0.92, 0.33, 0.08)
const SAFETY := Color(1.0, 0.68, 0.08)
const LAVA := Color(1.0, 0.45, 0.06)


## Cône raviné, cratère et coulées. Rayon 60, hauteur 58.
static func volcano() -> Mesh:
	var parts := begin(0.1)
	var rings: Array[PackedVector3Array] = []
	const SIDES := 36
	for point: Vector2 in [Vector2(60, -3), Vector2(47, 7), Vector2(34, 22), Vector2(23, 40), Vector2(15.5, 57), Vector2(13, 58), Vector2(9, 50), Vector2(0, 50)]:
		var ring: PackedVector3Array = []
		for j: int in SIDES:
			var angle := TAU * j / SIDES
			var gully := 1.0 + (0.1 * sin(angle * 9.0 + point.y * 0.04) + 0.09 * sin(angle * 4.0 + 1.0)) * clampf(point.x / 24.0, 0.0, 1.0)
			ring.append(Vector3(cos(angle) * point.x * gully, point.y + 1.6 * sin(angle * 5.0) * float(point.y > 45.0 and point.x > 10.0), -sin(angle) * point.x * gully))
		rings.append(ring)
	parts.skin(rings, ROCK)
	parts.shade = 0.0
	parts.finish = F.MOLTEN
	parts.lathe([Vector2(53.0, 13.0), Vector2(53.5, 0.0)], LAVA, Vector3.ZERO, STAND, 16)
	for i: int in 7: # Coulées.
		var angle := TAU * i / 7.0 + 0.3 * sin(i * 2.0)
		var path: Array[Vector3] = []
		for point: Vector2 in [Vector2(12, 56.5), Vector2(15.6, 57.6), Vector2(23.5, 40), Vector2(34.5, 22), Vector2(47, 7.5), Vector2(62, -2)]:
			angle += 0.07 * sin(point.y + i)
			var gully := 1.0 + (0.1 * sin(angle * 9.0 + point.y * 0.04) + 0.09 * sin(angle * 4.0 + 1.0)) * clampf(point.x / 24.0, 0.0, 1.0)
			path.append(Vector3(cos(angle) * point.x * gully, point.y, -sin(angle) * point.x * gully))
		parts.tube(path, 1.7 + 0.5 * (i % 3), LAVA, 7, 3)
	for i: int in 16: # Gerbe.
		var angle := i * 2.4
		var tall := 8.0 + 9.0 * fposmod(i * 0.618, 1.0)
		parts.cylinder(1.6, 0.2, tall, Vector3(cos(angle) * 5.0, 54.0 + tall / 2.0, sin(angle) * 5.0), LAVA, Vector3(sin(angle) * 0.35, 0, -cos(angle) * 0.35), 5)
	return parts.commit()


## Poche de coulée géante sur sa charpente ; le métal tombe dans une auge, face à la route.
static func ladle() -> Mesh:
	var parts := begin(0.12)
	for x: float in [-7.5, 7.5]:
		parts.box(Vector3(4.0, 6.0, 7.0), Vector3(x, 2.5, 2.0), Color(0.34, 0.28, 0.28))
		parts.finish = F.PAINT
		for z: float in [-0.6, 4.6]:
			parts.box(Vector3(1.1, 19.0, 1.1), Vector3(x, 12.0, z), STEEL)
		beam(parts, Vector3(x, 6, -0.6), Vector3(x, 20, 4.6), 0.6, STEEL)
		parts.box(Vector3(1.4, 1.4, 8.0), Vector3(x, 21.0, 2.0), STEEL.lightened(0.05))
		parts.finish = F.METAL
		parts.lathe([Vector2(-0.9, 0.0), Vector2(-0.9, 2.0), Vector2(0.9, 2.0), Vector2(0.9, 0.0)], SAFETY, Vector3(x * 0.82, 14.5, 1.0), Vector3.ZERO, 16)
		parts.finish = F.PAINT
		for y: float in [6.4, 7.4]:
			parts.box(Vector3(4.2, 0.18, 0.18), Vector3(x, y, -1.6), SAFETY)
		for k: int in 4:
			parts.box(Vector3(0.18, 1.6, 0.18), Vector3(x - 1.8 + k * 1.2, 6.6, -1.6), SAFETY)
	parts.finish = F.PAINT
	parts.box(Vector3(18.0, 1.6, 1.8), Vector3(0, 21.6, 2.0), STEEL)
	parts.box(Vector3(5.0, 2.4, 3.4), Vector3(2, 23.2, 2.0), SAFETY)
	var tilt := Vector3(-0.85, 0, 0)
	var basis := Basis.from_euler(tilt)
	var at := Vector3(0, 14.2, 1.2)
	parts.lathe([Vector2(-4.6, 0.0), Vector2(-4.6, 3.3), Vector2(3.4, 4.8), Vector2(3.4, 4.1), Vector2(2.4, 3.9), Vector2(2.4, 0.0)], RUST, at, (basis * Basis.from_euler(STAND)).get_euler(), 16)
	parts.finish = F.METAL
	for h: float in [-3.4, 0.0, 2.6]:
		parts.lathe([Vector2(h - 0.35, lerpf(3.3, 4.8, (h + 4.25) / 8.0) + 0.22), Vector2(h + 0.35, lerpf(3.3, 4.8, (h + 4.95) / 8.0) + 0.22)], IRON, at, (basis * Basis.from_euler(STAND)).get_euler(), 16)
	parts.finish = F.MOLTEN
	parts.shade = 0.0
	parts.lathe([Vector2(2.9, 4.0), Vector2(3.0, 0.0)], LAVA, at, (basis * Basis.from_euler(STAND)).get_euler(), 14)
	var lip := at + basis * Vector3(0, 3.3, -4.3)
	parts.tube([lip + Vector3(0, 0.7, 1.6), lip + Vector3(0, 0.2, -0.3), lip + Vector3(0, -3.0, -1.2), Vector3(0, 1.4, lip.z - 1.5)] as Array[Vector3], 1.25, LAVA, 9, 4)
	parts.finish = F.MATTE
	parts.box(Vector3(12.0, 2.2, 0.8), Vector3(0, 0.8, lip.z - 3.6), Color(0.38, 0.3, 0.29))
	parts.box(Vector3(12.0, 2.2, 0.8), Vector3(0, 0.8, lip.z + 0.9), Color(0.38, 0.3, 0.29))
	parts.finish = F.MOLTEN
	parts.box(Vector3(14.0, 1.4, 3.8), Vector3(0, 0.75, lip.z - 1.3), LAVA)
	return parts.commit()


## Haut fourneau : cuve cerclée, passerelles jaunes, gueulard, foyers allumés.
static func furnace() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(20, 5, 16), Vector3(0, 2, 0), Color(0.34, 0.28, 0.28))
	parts.finish = F.PAINT
	parts.lathe([Vector2(4.0, 5.0), Vector2(9.0, 6.6), Vector2(22.0, 4.6), Vector2(30.0, 3.2), Vector2(33.0, 3.4), Vector2(33.0, 0.0)], RUST, Vector3.ZERO, STAND, 16)
	parts.finish = F.METAL
	for y: float in [9.0, 15.0, 22.0, 28.0]:
		var r := lerpf(6.7, 3.3, clampf((y - 9.0) / 21.0, 0.0, 1.0))
		parts.torus(r, 0.35, IRON, Vector3(0, y, 0), STAND, 16)
	parts.finish = F.PAINT
	for y: float in [10.5, 20.5]:
		parts.lathe([Vector2(y - 0.2, 4.0), Vector2(y - 0.2, 8.4), Vector2(y + 0.1, 8.4), Vector2(y + 0.1, 4.0)], STEEL, Vector3.ZERO, STAND, 8)
		for h: float in [0.8, 1.5]:
			parts.torus(8.2, 0.11, SAFETY, Vector3(0, y + h, 0), STAND, 8)
	for x: float in [-9.0, 9.0]:
		parts.cylinder(1.5, 1.2, 34.0, Vector3(x, 17.0, 5.0), STEEL, Vector3.ZERO, 10)
		parts.lathe([Vector2(31.0, 1.45), Vector2(33.0, 1.45)], SAFETY, Vector3(x, 0, 5.0), STAND, 10)
	parts.finish = F.METAL
	parts.tube([Vector3(0, 32, 0), Vector3(0, 37, 0), Vector3(6, 37, 2), Vector3(9, 30, 5)] as Array[Vector3], 1.1, PIPE, 9, 3)
	parts.tube([Vector3(-10, 1, -7), Vector3(-10, 7, -7), Vector3(-4, 8, -5)] as Array[Vector3], 1.0, PIPE, 9, 3)
	parts.finish = F.MOLTEN
	for x: float in [-6.0, 0.0, 6.0]:
		parts.box(Vector3(3.2, 2.6, 0.4), Vector3(x, 2.6, -8.0), LAVA)
	parts.finish = F.LAMP
	for x: float in [-9.0, 9.0]:
		parts.box(Vector3(0.9, 0.6, 0.4), Vector3(x, 5.2, -8.1), FLAME)
	return parts.commit()


## Halle : toits en dents de scie, vitrages embrasés.
static func mill() -> Mesh:
	var parts := begin(0.15)
	parts.box(Vector3(26, 9, 13), Vector3(0, 4, 0), Color(0.36, 0.25, 0.24))
	parts.finish = F.PAINT
	for i: int in 4:
		parts.box(Vector3(7.0, 0.5, 13.6), Vector3(-9.6 + i * 6.5, 10.2, 0), STEEL, Vector3(0, 0, 0.42))
		parts.finish = F.LAMP
		parts.box(Vector3(0.4, 2.4, 12.0), Vector3(-6.4 + i * 6.5, 9.8, 0), FLAME.darkened(0.1))
		parts.finish = F.PAINT
	for i: int in 6:
		parts.box(Vector3(0.7, 9.4, 0.7), Vector3(-12.6 + i * 5.05, 4.2, -6.6), STEEL)
	parts.finish = F.MOLTEN
	for i: int in 5:
		parts.box(Vector3(3.0, 3.4, 0.3), Vector3(-10.1 + i * 5.05, 4.0, -6.6), LAVA)
	return parts.commit()


## Orgues de basalte. `lit` : la roche rougeoie au pied.
static func columns(count: int = 9, tall: float = 5.0) -> Mesh:
	var parts := begin(0.2)
	for i: int in count:
		var ring := 0.0 if i == 0 else (1.0 if i < 7 else 2.0)
		var angle := i * TAU / 6.0 + ring * 0.5
		var at := Vector3(cos(angle), 0, sin(angle)) * ring * 2.05
		var height := tall * (1.0 - 0.22 * ring) * (0.72 + 0.42 * fposmod(i * 0.618, 1.0))
		parts.cylinder(1.22, 1.12, height, at + Vector3.UP * (height / 2.0 - 0.4), BASALT.lightened(0.07 * (i % 3)), Vector3(0.05 * sin(i * 2.0), 0.5 * i, 0.05 * cos(i * 3.0)), 6)
	parts.finish = F.MOLTEN
	parts.shade = 0.0
	parts.lathe([Vector2(0.05, 2.7), Vector2(0.14, 0.0)], LAVA, Vector3.ZERO, STAND, 9)
	return parts.commit()


static func pipe_stand() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	for x: float in [-1.2, 1.2]:
		parts.box(Vector3(0.6, 1.0, 0.6), Vector3(x, 0.5, 0), STEEL)
	parts.box(Vector3(4.0, 0.05, 1.4), Vector3(0, 0.86, 0), SAFETY)
	return parts.commit()


static func orange_pipe(parts: PartMesh, from: Vector3, to: Vector3) -> void:
	pipe(parts, from, to, PIPE, 1.15)


## Portique de service, bandes de danger et projecteurs.
static func hazard_gate(half: float) -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(2.4, 13.0, 2.4), Vector3(side * (half + 1.6), 5.9, 0), STEEL)
		for i: int in 5:
			parts.box(Vector3(2.5, 0.42, 2.5), Vector3(side * (half + 1.6), 0.5 + i * 0.9, 0), SAFETY)
	parts.box(Vector3(half * 2.0 + 5.6, 2.0, 2.0), Vector3(0, 12.6, 0), STEEL)
	parts.box(Vector3(half * 2.0 + 5.6, 0.3, 0.3), Vector3(0, 14.3, -0.8), SAFETY)
	for i: int in roundi(half * 1.3):
		parts.box(Vector3(0.7, 1.7, 0.12), Vector3((i + 0.5) * 1.6 - half, 12.6, -1.05), SAFETY, Vector3(0, 0, -0.5))
	parts.finish = F.LAMP
	for x: float in [-0.6, 0.0, 0.6]:
		parts.box(Vector3(1.8, 0.7, 0.5), Vector3(x * half, 11.2, -0.6), FLAME)
	return parts.commit()


## Lingotière : piles de lingots encore chauds sur chariot.
static func ingots() -> Mesh:
	var parts := begin(0.1)
	parts.box(Vector3(4.6, 0.7, 2.2), Vector3(0, 0.6, 0), STEEL)
	for i: int in 6:
		parts.finish = F.MOLTEN if i < 3 else F.METAL
		parts.box(Vector3(1.1, 0.55, 1.8), Vector3((i % 3 - 1) * 1.4, 1.25 + 0.6 * (i / 3), 0), LAVA if i < 3 else IRON)
	return parts.commit()


## Marteau-pilon : la masse et sa tige, posées au sol sous la frappe.
static func press() -> Mesh:
	var parts := begin()
	parts.finish = F.PAINT
	parts.box(Vector3(6.4, 1.5, 4.6), Vector3(0, 0.75, 0), STEEL.darkened(0.2))
	for i: int in 7:
		parts.box(Vector3(0.5, 0.9, 4.7), Vector3((i - 3) * 0.95, 1.2, 0), SAFETY if i % 2 == 0 else IRON.darkened(0.4), Vector3(0, 0, 0.0))
	parts.box(Vector3(5.4, 1.4, 3.8), Vector3(0, 2.2, 0), PIPE.darkened(0.15))
	parts.finish = F.MOLTEN
	parts.box(Vector3(6.0, 0.24, 4.2), Vector3(0, 0.0, 0), LAVA)
	parts.finish = F.METAL
	parts.cylinder(0.85, 0.85, 14.0, Vector3(0, 9.6, 0), Color(0.75, 0.75, 0.78), Vector3.ZERO, 12)
	for x: float in [-2.2, 2.2]:
		parts.cylinder(0.3, 0.3, 14.0, Vector3(x, 9.6, 0), Color(0.6, 0.6, 0.64), Vector3.ZERO, 8)
	return parts.commit()


## Bâti du pilon, enjambe la route. `half` : demi-largeur libre.
static func press_frame(half: float) -> Mesh:
	var parts := begin(0.08)
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		for z: float in [-2.6, 2.6]:
			parts.box(Vector3(1.8, 17.0, 1.4), Vector3(side * (half + 1.8), 8.0, z), STEEL.lightened(0.12))
			beam(parts, Vector3(side * (half + 1.8), 9.5, z), Vector3(side * (half - 4.0), 15.5, z), 0.9, STEEL.lightened(0.05))
		parts.finish = F.LAMP
		parts.box(Vector3(0.4, 5.0, 2.0), Vector3(side * (half + 0.8), 6.0, 0), LAVA)
		parts.finish = F.PAINT
	parts.box(Vector3(half * 2.0 + 6.0, 3.0, 7.4), Vector3(0, 17.0, 0), STEEL)
	for i: int in 10:
		parts.box(Vector3(half * 0.2, 1.0, 0.2), Vector3((i - 4.5) * half * 0.2, 17.0, -3.8), SAFETY if i % 2 else IRON.darkened(0.4))
	parts.box(Vector3(7.0, 4.4, 6.0), Vector3(-half * 0.45, 20.0, 0), PIPE.darkened(0.1))
	parts.box(Vector3(7.0, 4.4, 6.0), Vector3(half * 0.45, 20.0, 0), PIPE.darkened(0.1))
	return parts.commit()


## Geyser de lave, 9 m de haut quand il jaillit.
static func geyser() -> Mesh:
	var parts := begin()
	parts.finish = F.MOLTEN
	parts.lathe([Vector2(0.0, 1.9), Vector2(0.8, 1.35), Vector2(4.0, 1.1), Vector2(7.0, 1.5), Vector2(8.4, 1.9), Vector2(9.2, 1.0), Vector2(9.4, 0.0)], LAVA, Vector3.ZERO, STAND, 14)
	for i: int in 9:
		var angle := i * 2.4
		parts.blob(Vector3.ONE * (0.45 + 0.1 * (i % 3)), Vector3(cos(angle) * (1.5 + 0.2 * i), 5.0 + i * 0.55, sin(angle) * (1.5 + 0.2 * i)), LAVA.lightened(0.12), 0.1, 6, 4)
	return parts.commit()


# --- Salles traversées par la route

const BRICK := Color(0.42, 0.2, 0.15)
const TIN := Color(0.4, 0.34, 0.34)
const HEAT := Color(0.8, 0.2, 0.02)


## Paroi en orgues de basalte, 9 m de large, fissures de lave entre les fûts. Dos contre la roche.
static func basalt_wall() -> Mesh:
	var parts := begin(0.16)
	for i: int in 13:
		var row := i % 2
		var tall := 5.2 + 5.4 * fposmod(i * 0.618, 1.0) + 1.6 * row
		parts.cylinder(0.92, 0.86, tall, Vector3((i - 6) * 0.78, tall / 2.0 - 1.2, 0.2 + 1.35 * row), BASALT.lightened(0.05 * (i % 4)), Vector3(0, 0.52 * (i % 2), 0), 6)
	for i: int in 4: # Marches cassées au premier rang.
		var tall := 1.6 + 1.1 * fposmod(i * 0.77, 1.0)
		parts.cylinder(0.86, 0.82, tall, Vector3(i * 2.3 - 3.6, tall / 2.0 - 1.0, -1.1), BASALT.darkened(0.06), Vector3.ZERO, 6)
	parts.finish = F.MOLTEN
	parts.shade = 0.0
	for i: int in 5:
		var x := (i - 2) * 1.86 + 0.3 * sin(i * 2.0)
		var tall := 3.0 + 3.0 * fposmod(i * 0.62, 1.0)
		var at := Vector3(x, 0.9, -0.62)
		for k: int in 4: # Éclair brisé, de plus en plus fin.
			var next := at + Vector3(0.34 * (1.0 if (i + k) % 2 else -1.0), tall / 4.0, 0.0)
			beam(parts, at, next, 0.24 - 0.045 * k, LAVA)
			at = next
	parts.box(Vector3(9.4, 0.2, 1.1), Vector3(0, 0.75, -2.0), LAVA)
	return parts.commit()


## Orgues pendues au plafond, origine sous la voûte ; `half` : demi-largeur couverte.
static func basalt_ceiling(half: float) -> Mesh:
	var parts := begin(0.16)
	var count := roundi(half * 1.2)
	for i: int in count:
		var x := lerpf(-half, half, i / float(count - 1))
		var tall := 1.4 + 1.8 * fposmod(i * 0.618, 1.0)
		parts.cylinder(0.84, 0.9, tall, Vector3(x, 0.6 - tall / 2.0 - 2.6 * pow(absf(x) / half, 3.0), 0.7 * sin(i * 2.4)), BASALT.darkened(0.04 * (i % 4)), Vector3(0, 0.5 * i, 0), 6)
	return parts.commit()


## Chute de lave le long d'une paroi, dans son bassin. Haute de 11 m.
static func lava_fall() -> Mesh:
	var parts := begin(0.14)
	for i: int in 6:
		var angle := TAU * i / 6.0
		parts.blob(Vector3(1.3, 1.0, 1.0), Vector3(cos(angle) * 3.0, 0.1, sin(angle) * 1.7 - 0.2), ROCK.lightened(0.05 * (i % 3)), 0.22, 7, 4, i)
	for side: float in [-1.0, 1.0]:
		parts.blob(Vector3(1.3, 5.6, 1.4), Vector3(side * 2.7, 4.2, 1.9), ROCK.lightened(0.06), 0.2, 8, 6, side)
	parts.finish = F.MOLTEN
	parts.shade = 0.0
	parts.box(Vector3(3.6, 11.0, 0.7), Vector3(0, 5.2, 1.9), LAVA)
	parts.box(Vector3(2.2, 10.0, 0.5), Vector3(0.3, 4.8, 1.4), LAVA.lightened(0.08))
	parts.cylinder(2.9, 2.9, 0.3, Vector3(0, 0.4, -0.2), LAVA, Vector3.ZERO, 12)
	return parts.commit()


## Coulée figée et champ de braises au bord du tunnel de lave.
static func ember_bed() -> Mesh:
	var parts := begin(0.14)
	for i: int in 8:
		var x := (i - 3.5) * 1.15
		parts.blob(Vector3(1.0, 0.7 + 0.8 * fposmod(i * 0.618, 1.0), 1.0), Vector3(x, 0.2, 1.4 + 0.8 * sin(i * 2.0)), ROCK.lightened(0.04 * (i % 3)), 0.24, 7, 4, i)
	parts.finish = F.MOLTEN
	parts.shade = 0.0
	parts.box(Vector3(8.6, 0.24, 1.5), Vector3(0, 0.1, -0.8), LAVA)
	for i: int in 5:
		parts.box(Vector3(0.24, 2.6, 0.24), Vector3((i - 2) * 1.8, 0.9, 1.1 + 0.6 * sin(i * 2.4)), LAVA, Vector3(0.5, 0, 0.5 * sin(i * 1.7)))
	return parts.commit()


## Stalactites incandescentes, origine sous la voûte.
static func lava_drips() -> Mesh:
	var parts := begin(0.1)
	for i: int in 7:
		var angle := i * 2.4
		var tall := 1.2 + 1.8 * fposmod(i * 0.618, 1.0)
		parts.finish = F.MOLTEN if i % 3 == 0 else F.MATTE
		parts.cylinder(0.06, 0.62, tall, Vector3(cos(angle) * 1.8, 0.4 - tall / 2.0, sin(angle) * 1.8), LAVA if i % 3 == 0 else ROCK.lightened(0.05), Vector3.ZERO, 6)
	return parts.commit()


## Bouche de caverne : fronton d'orgues de basalte ou de roche, coulées qui encadrent l'entrée.
## `foot` : hauteur (m) de la route au-dessus du sol, que les fûts rattrapent.
static func cavern_mouth(half: float, height: float, foot: float = 0.0) -> Mesh:
	var parts := begin(0.16)
	for side: float in [-1.0, 1.0]:
		for i: int in 9:
			var tall := height * (1.25 - 0.09 * i) * (0.86 + 0.24 * fposmod(i * 0.618, 1.0))
			parts.cylinder(1.25, 1.15, tall + foot, Vector3(side * (half + 1.6 + 1.25 * i), (tall - foot) / 2.0 - 2.4, -0.8 + 1.2 * (i % 2)), BASALT.lightened(0.05 * (i % 4)), Vector3(0, 0.5 * i, 0), 6)
	var count := roundi(half * 0.9)
	for i: int in count:
		var x := lerpf(-half, half, i / float(count - 1))
		var tall := 4.6 + 2.4 * fposmod(i * 0.618, 1.0)
		parts.cylinder(1.2, 1.25, tall, Vector3(x, height - 1.0 + tall / 2.0 + 1.6 * (1.0 - absf(x) / half), -0.5 + 0.9 * (i % 2)), BASALT.lightened(0.05 * (i % 4)), Vector3(0, 0.5 * i, 0), 6)
	parts.finish = F.MOLTEN
	parts.shade = 0.0
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(side * (half + 3.4), height + 1.4, -1.6), Vector3(side * (half + 3.0), height * 0.6, -2.3), Vector3(side * (half + 3.8), height * 0.25, -2.3), Vector3(side * (half + 3.4), -0.6, -2.6)] as Array[Vector3], 0.55, LAVA, 7, 4)
		if foot < 2.0:
			parts.cylinder(2.0, 2.0, 0.3, Vector3(side * (half + 3.4), 0.1, -3.0), LAVA, Vector3.ZERO, 10)
	return parts.commit()


## Haut fourneau : anneau de briques cerclé de fer et tuyères qui rougeoient.
static func furnace_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.METAL
	rib(parts, room.outline(-0.3, 0.0), 1.5, 0.7, IRON)
	var path := room.outline(-0.75, 0.0)
	for i: int in range(3, path.size() - 3):
		parts.sphere(0.3, 0.46, Vector3(path[i].x, path[i].y, -0.6), IRON.lightened(0.2), 6)
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.7)
		parts.box(Vector3(1.2, room.wall_height + 1.4, 1.3), Vector3(x, room.wall_height / 2.0, 0), STEEL.lightened(0.06))
		for i: int in 3:
			parts.box(Vector3(1.26, 0.4, 1.36), Vector3(x, 1.4 + 0.85 * i, 0), SAFETY)
	return parts.commit()


## Grosse conduite de vent chaud au plafond, de part et d'autre, et lampe grillagée.
static func furnace_bay(room: Interiors.Room, long: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		var x := side * room.half * 0.62
		var y := room.ceiling_at(x) - 1.3
		parts.cylinder(0.85, 0.85, long * 1.02, Vector3(x, y, 0), PIPE, Vector3(PI / 2.0, 0, 0), 12)
		parts.torus(0.9, 0.16, IRON, Vector3(x, y, 0), ACROSS, 12)
		parts.tube([Vector3(x, y - 0.4, 0), Vector3(side * (room.half - 1.8), y - 1.6, 0), Vector3(side * (room.half - 0.6), 4.4, 0)] as Array[Vector3], 0.42, PIPE.darkened(0.12), 8, 4)
	parts.cylinder(0.5, 0.8, 0.5, Vector3(0, room.top() - 0.7, 0), IRON, Vector3.ZERO, 10)
	parts.finish = F.LAMP
	parts.sphere(0.62, 0.9, Vector3(0, room.top() - 1.1, 0), Color(0.8, 0.42, 0.06), 9)
	return parts.commit()


## Creuset ouvert dans la paroi : gueule de feu, briques et rigole où coule la fonte.
static func hearth() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(8.4, 6.2, 1.8), Vector3(0, 2.8, 2.0), BRICK)
	for i: int in 9: # Claveaux de l'arc.
		var angle := PI * i / 8.0
		parts.box(Vector3(0.9, 1.1, 0.8), Vector3(cos(angle) * 2.7, 2.0 + sin(angle) * 2.7, 1.0), BRICK.lightened(0.08 + 0.05 * (i % 2)), Vector3(0, 0, angle - PI / 2.0))
	parts.finish = F.MOLTEN
	parts.cylinder(2.3, 2.3, 0.3, Vector3(0, 2.0, 1.05), LAVA, Vector3(PI / 2.0, 0, 0), 16)
	parts.box(Vector3(4.6, 2.0, 0.3), Vector3(0, 1.0, 1.05), LAVA)
	parts.box(Vector3(1.5, 0.3, 4.0), Vector3(0, 0.6, -0.8), LAVA)
	parts.finish = F.METAL
	for x: float in [-1.0, 1.0]:
		parts.box(Vector3(0.4, 0.8, 4.0), Vector3(x, 0.5, -0.8), IRON)
	for x: float in [-3.6, 3.6]:
		parts.box(Vector3(0.5, 6.6, 0.5), Vector3(x, 3.0, 0.9), IRON.lightened(0.08))
	return parts.commit()


## Wagonnet de coke sous sa trémie.
static func coke_hopper() -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.PAINT
	parts.lathe([Vector2(4.4, 0.7), Vector2(6.0, 2.2), Vector2(8.0, 2.2), Vector2(8.0, 0.0)], RUST, Vector3(0, 0, 1.0), Vector3(0, PI / 4.0, PI / 2.0), 4)
	for x: float in [-2.2, 2.2]:
		for z: float in [-0.7, 2.4]:
			parts.box(Vector3(0.3, 8.0, 0.3), Vector3(x, 3.8, z), STEEL)
	parts.box(Vector3(3.6, 1.6, 2.2), Vector3(0, 1.6, 0.8), PIPE.darkened(0.2))
	parts.finish = F.METAL
	for x: float in [-1.2, 1.2]:
		parts.cylinder(0.5, 0.5, 2.5, Vector3(x, 0.55, 0.8), IRON, Vector3(PI / 2.0, 0, 0), 12)
	parts.finish = F.MATTE
	for i: int in 9:
		parts.blob(Vector3(0.55, 0.45, 0.5), Vector3((i % 3 - 1) * 1.05, 2.5 + 0.2 * (i % 2), 0.1 + 0.7 * (i / 3)), Color(0.12, 0.1, 0.12), 0.25, 6, 4, i)
	return parts.commit()


## Portail du haut fourneau : bouclier de fonte rivé, deux colonnes de vent, enseigne de feu.
static func furnace_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half + 1.8)
		parts.finish = F.PAINT
		parts.cylinder(1.9, 1.7, room.top() + 7.0, Vector3(x, room.top() / 2.0 + 1.0, -0.6), RUST, Vector3.ZERO, 14)
		parts.finish = F.METAL
		for i: int in 5:
			parts.torus(1.95, 0.24, IRON, Vector3(x, 1.0 + 3.4 * i, -0.6), STAND, 14)
		parts.finish = F.MOLTEN
		parts.cylinder(1.3, 0.2, 2.6, Vector3(x, room.top() + 5.7, -0.6), LAVA, Vector3.ZERO, 8)
	parts.finish = F.METAL
	var y := room.top() + 0.8
	parts.tube([Vector3(-room.half - 1.8, y - 1.0, -0.8), Vector3(-room.half * 0.5, y + 2.0, -0.8), Vector3(room.half * 0.5, y + 2.0, -0.8), Vector3(room.half + 1.8, y - 1.0, -0.8)] as Array[Vector3], 0.9, PIPE, 10, 5)
	plate(parts, star(12, 1.9, 2.8, 0.5), 0.6, Vector3(0, y + 1.9, -1.8), IRON.lightened(0.1))
	parts.finish = F.MOLTEN
	plate(parts, PackedVector2Array([Vector2(0, -1.3), Vector2(1.0, -0.7), Vector2(0.9, 0.3), Vector2(0.35, 0.0), Vector2(0.1, 1.5), Vector2(-0.5, 0.4), Vector2(-0.85, 0.6), Vector2(-1.0, -0.6)]), 0.3, Vector3(0, y + 1.9, -2.2), LAVA)
	return parts.commit()


## Rez-de-chaussée du haut fourneau, vu du dehors : arcade de brique et foyer.
static func furnace_base() -> Mesh:
	var parts := begin(0.12)
	parts.box(Vector3(8.6, 6.4, 0.6), Vector3(0, 3.0, 0.2), BRICK)
	for x: float in [-4.2, 4.2]:
		parts.box(Vector3(0.9, 8.4, 1.4), Vector3(x, 4.0, 0), BRICK.lightened(0.1))
	parts.finish = F.MOLTEN
	parts.cylinder(1.9, 1.9, 0.3, Vector3(0, 2.6, -0.2), LAVA, Vector3(PI / 2.0, 0, 0), 14)
	parts.box(Vector3(3.8, 2.6, 0.3), Vector3(0, 1.3, -0.2), LAVA)
	parts.finish = F.METAL
	parts.torus(2.2, 0.32, IRON, Vector3(0, 2.6, -0.3), ACROSS, 16)
	return parts.commit()


## Halle de coulée : portique d'acier en treillis et chemin de roulement du pont.
static func hall_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.35, 0.0), 1.0, 0.8, STEEL)
	for side: float in [-1.0, 1.0]:
		var near := side * (room.span + 0.6)
		var far := side * (room.half - 0.5)
		var high := room.wall_height - 1.6
		parts.box(Vector3(0.8, high, 0.8), Vector3(near, high / 2.0, 0), STEEL.lightened(0.08))
		for i: int in 5: # Treillis entre le montant et le mur.
			var y := high * i / 5.0 + 0.8
			beam(parts, Vector3(near, y, 0), Vector3(far, y + high / 5.0, 0), 0.34, STEEL.lightened(0.04))
			beam(parts, Vector3(far, y, 0), Vector3(near, y + high / 5.0, 0), 0.34, STEEL.lightened(0.04))
		for i: int in 3:
			parts.box(Vector3(0.9, 0.42, 0.9), Vector3(near, 1.5 + 0.9 * i, 0), SAFETY)
		parts.box(Vector3(2.0, 0.6, 1.4), Vector3(near + side * 0.2, high + 0.2, 0), SAFETY)
	return parts.commit()


## Travée : rails du pont roulant et rampes de lampes.
static func hall_bay(room: Interiors.Room, long: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.6, 0.8, long * 1.02), Vector3(side * (room.span + 0.6), room.wall_height - 0.8, 0), IRON.lightened(0.1))
		parts.finish = F.LAMP
		parts.box(Vector3(0.5, 0.3, long * 0.5), Vector3(side * room.half * 0.5, room.ceiling_at(room.half * 0.5) - 0.5, 0), Color(0.75, 0.42, 0.1))
		parts.finish = F.METAL
	return parts.commit()


## Poste de coulée : chevalets et moules pleins de métal. La poche bascule à (0 ; 7.4 ; 0.9).
static func pouring_stand() -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.PAINT
	for x: float in [-3.4, 3.4]:
		beam(parts, Vector3(x, 0, -0.8), Vector3(x, 7.4, 0.9), 0.6, STEEL.lightened(0.06))
		beam(parts, Vector3(x, 0, 2.6), Vector3(x, 7.4, 0.9), 0.6, STEEL.lightened(0.06))
		parts.box(Vector3(0.9, 0.9, 0.9), Vector3(x, 7.4, 0.9), SAFETY)
	parts.finish = F.MATTE
	parts.box(Vector3(7.6, 1.5, 3.0), Vector3(0, 0.6, -0.7), ROCK.lightened(0.1))
	parts.finish = F.MOLTEN
	for i: int in 3:
		parts.box(Vector3(1.9, 0.16, 2.2), Vector3((i - 1) * 2.4, 1.4, -0.7), LAVA)
	parts.tube([Vector3(0, 7.3, -1.2), Vector3(0, 6.2, -1.7), Vector3(0, 1.4, -1.6)] as Array[Vector3], 0.5, LAVA, 8, 3)
	return parts.commit()


## Poche de coulée basculante, tourillons à l'origine, bec vers -Z.
static func tipping_ladle() -> Mesh:
	var parts := begin(0.08)
	parts.finish = F.PAINT
	var tilt := Basis(Vector3.RIGHT, -0.55)
	parts.lathe([Vector2(-2.4, 0.0), Vector2(-2.4, 1.7), Vector2(1.5, 2.4), Vector2(1.5, 2.1), Vector2(1.0, 2.0), Vector2(1.0, 0.0)], RUST, Vector3.ZERO, (tilt * Basis.from_euler(STAND)).get_euler(), 14)
	parts.finish = F.METAL
	for h: float in [-1.7, 0.9]:
		parts.torus(lerpf(1.75, 2.4, (h + 2.4) / 3.9), 0.2, IRON, tilt * Vector3(0, h, 0), (tilt * Basis.from_euler(STAND)).get_euler(), 14)
	parts.cylinder(0.4, 0.4, 6.6, Vector3.ZERO, IRON.lightened(0.15), Vector3(0, 0, PI / 2.0), 10)
	parts.finish = F.MOLTEN
	parts.cylinder(2.05, 2.05, 0.2, tilt * Vector3(0, 1.1, 0), LAVA, tilt.get_euler(), 14)
	return parts.commit()


## Pont roulant en travers de la halle, son treuil au milieu. `half` : portée.
static func bridge_crane(half: float) -> Mesh:
	var parts := begin(0.08)
	parts.finish = F.PAINT
	for z: float in [-1.6, 1.6]:
		parts.box(Vector3(half * 2.0, 1.5, 0.7), Vector3(0, 0, z), SAFETY)
	for i: int in 12:
		parts.box(Vector3(0.7, 1.56, 0.06), Vector3((i - 5.5) * half / 6.0, 0, -1.98), IRON.darkened(0.4), Vector3(0, 0, -0.5))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(1.4, 1.2, 5.4), Vector3(side * half, 0, 0), STEEL)
	parts.box(Vector3(4.4, 1.9, 4.2), Vector3(0, 1.3, 0), PIPE.darkened(0.1))
	return parts.commit()


## Poche pendue au pont roulant, origine au treuil.
static func crane_ladle(drop: float) -> Mesh:
	var parts := begin(0.08)
	parts.finish = F.METAL
	for x: float in [-1.7, 1.7]:
		parts.cylinder(0.12, 0.12, drop, Vector3(x, -drop / 2.0, 0), IRON, Vector3.ZERO, 6)
	parts.box(Vector3(4.6, 0.5, 0.6), Vector3(0, -drop, 0), IRON.lightened(0.1))
	parts.finish = F.PAINT
	for x: float in [-2.1, 2.1]:
		parts.box(Vector3(0.3, 1.6, 0.5), Vector3(x, -drop - 0.8, 0), IRON.lightened(0.1))
	parts.lathe([Vector2(-3.0, 0.0), Vector2(-3.0, 1.4), Vector2(0.0, 1.95), Vector2(0.0, 1.7), Vector2(-0.4, 1.6), Vector2(-0.4, 0.0)], RUST, Vector3(0, -drop - 0.7, 0), STAND, 14)
	parts.finish = F.MOLTEN
	parts.cylinder(1.7, 1.7, 0.2, Vector3(0, -drop - 0.95, 0), LAVA, Vector3.ZERO, 14)
	parts.box(Vector3(0.5, 2.0, 0.2), Vector3(0.6, -drop - 1.9, -1.75), LAVA, Vector3(0.12, 0, 0))
	return parts.commit()


## Rangée de moules et de lingots qui refroidissent, armoire de commande.
static func mould_rack() -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.PAINT
	for x: float in [-3.6, 0.0, 3.6]:
		parts.box(Vector3(0.4, 6.4, 3.0), Vector3(x, 3.0, 1.4), STEEL.lightened(0.05))
	for row: int in 3:
		var y := 0.8 + 2.0 * row
		parts.box(Vector3(7.6, 0.3, 3.0), Vector3(0, y, 1.4), STEEL.lightened(0.1))
		for i: int in 6:
			var hot := (i + row) % 3 != 1
			parts.finish = F.MOLTEN if hot and row < 2 else F.METAL
			parts.box(Vector3(0.9, 0.7, 2.2), Vector3((i - 2.5) * 1.18 + (0.25 if i > 2 else -0.25), y + 0.5, 1.2), LAVA if hot and row < 2 else IRON.lightened(0.12))
			parts.finish = F.PAINT
	return parts.commit()


## Fronton de la halle : pignon d'acier, engrenage et bandes de danger.
static func hall_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		var x := side * (room.half + 0.6)
		parts.box(Vector3(2.8, room.wall_height + 4.0, 2.8), Vector3(x, room.wall_height / 2.0, -0.4), STEEL)
		for i: int in 5:
			parts.box(Vector3(2.9, 0.55, 2.9), Vector3(x, 1.0 + 1.15 * i, -0.4), SAFETY if i % 2 == 0 else IRON.darkened(0.4))
	var y := room.door + 1.5
	parts.box(Vector3(room.span * 2.0, 1.5, 0.6), Vector3(0, y, -0.8), STEEL)
	for i: int in 14:
		parts.box(Vector3(0.8, 1.3, 0.1), Vector3((i - 6.5) * room.span / 7.0, y, -1.15), SAFETY, Vector3(0, 0, -0.5))
	parts.finish = F.METAL
	parts.torus(3.4, 0.75, IRON.lightened(0.15), Vector3(0, y + 5.0, -1.0), ACROSS, 24)
	for i: int in 12:
		var angle := TAU * i / 12.0
		parts.box(Vector3(1.0, 1.1, 1.0), Vector3(cos(angle) * 4.3, y + 5.0 + sin(angle) * 4.3, -1.0), IRON.lightened(0.18), Vector3(0, 0, angle))
	parts.finish = F.MOLTEN
	parts.cylinder(2.9, 2.9, 0.3, Vector3(0, y + 5.0, -0.8), LAVA, Vector3(PI / 2.0, 0, 0), 20)
	return parts.commit()


## Galerie du convoyeur : cadre léger de cornières.
static func conveyor_frame(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	rib(parts, room.outline(-0.15, 0.0), 0.5, 0.35, SAFETY.darkened(0.12))
	for side: float in [-1.0, 1.0]:
		beam(parts, Vector3(side * (room.half + 0.2), -0.8, 0), Vector3(side * (room.half - 2.0), -3.0, 0), 0.5, STEEL)
	parts.box(Vector3(room.half * 1.6, 0.3, 0.4), Vector3(0, room.top() - 0.9, 0), STEEL)
	return parts.commit()


## Travée du convoyeur : les deux rails d'où pendent les bennes, et une lampe.
static func conveyor_bay(room: Interiors.Room, long: float) -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	for x: float in [-3.0, 3.0]:
		parts.box(Vector3(0.24, 0.3, long * 1.03), Vector3(x, room.top() - 1.2, 0), IRON.lightened(0.15))
	parts.finish = F.LAMP
	parts.box(Vector3(0.4, 0.24, 2.6), Vector3(0, room.top() - 0.8, 0), Color(0.75, 0.42, 0.1))
	return parts.commit()


## Benne de métal en fusion, crochet à l'origine, 1,7 m de haut.
static func bucket() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.box(Vector3(0.14, 0.7, 0.14), Vector3(0, -0.35, 0), IRON)
	parts.finish = F.PAINT
	parts.lathe([Vector2(-1.7, 0.0), Vector2(-1.7, 0.5), Vector2(-0.7, 0.75), Vector2(-0.7, 0.62), Vector2(-0.85, 0.0)], RUST, Vector3.ZERO, STAND, 10)
	parts.finish = F.MOLTEN
	parts.cylinder(0.6, 0.6, 0.1, Vector3(0, -0.76, 0), LAVA, Vector3.ZERO, 10)
	return parts.commit()


## Bout de la galerie : montants rayés et feux rouges.
static func conveyor_front(room: Interiors.Room) -> Mesh:
	var parts := begin(0.1)
	parts.finish = F.PAINT
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			parts.box(Vector3(1.0, 0.7, 1.1), Vector3(side * (room.half + 0.3), 0.6 + 1.4 * i, -0.2), SAFETY if i % 2 == 0 else IRON.darkened(0.4))
	parts.finish = F.LAMP
	for x: float in [-1.0, 1.0]:
		parts.sphere(0.45, 0.8, Vector3(x * (room.half + 0.3), room.wall_height + 0.5, -0.2), HEAT, 8)
	return parts.commit()


## Laminoir : cage à deux cylindres. Ils tournent à (0 ; 1.35) et (0 ; 3.25), axe Z.
static func roll_stand() -> Mesh:
	var parts := begin(0.12)
	parts.finish = F.PAINT
	for z: float in [-2.3, 2.3]:
		for x: float in [-1.5, 1.5]:
			parts.box(Vector3(0.8, 6.0, 0.7), Vector3(x, 2.9, z), Color(0.12, 0.3, 0.32))
		parts.box(Vector3(4.2, 1.1, 0.9), Vector3(0, 5.9, z), Color(0.12, 0.3, 0.32).lightened(0.08))
		parts.box(Vector3(4.6, 0.7, 1.0), Vector3(0, 0.2, z), IRON)
	parts.box(Vector3(1.5, 1.4, 4.4), Vector3(0, 6.6, 0), SAFETY)
	parts.finish = F.METAL
	for z: float in [-2.3, 2.3]:
		parts.cylinder(0.3, 0.3, 2.4, Vector3(0, 4.9, z), IRON.lightened(0.25), Vector3.ZERO, 8)
	_rollers(parts, [-4.4, -3.6, -2.8, 2.8, 3.6, 4.4])
	return parts.commit()


## Table à rouleaux entre deux cages.
static func roller_table() -> Mesh:
	var parts := begin(0.12)
	var spots: Array[float] = []
	for i: int in 12:
		spots.append((i - 5.5) * 0.82)
	_rollers(parts, spots)
	return parts.commit()


static func _rollers(parts: PartMesh, places: Array) -> void:
	parts.finish = F.METAL
	for x: float in places:
		parts.cylinder(0.3, 0.3, 4.4, Vector3(x, 1.75, 0), IRON.lightened(0.18), Vector3(PI / 2.0, 0, 0), 8)
	parts.finish = F.PAINT
	for z: float in [-2.3, 2.3]:
		parts.box(Vector3(9.4 if places.size() > 6 else 2.6, 0.7, 0.24), Vector3(0.0 if places.size() > 6 else -3.6, 1.7, z), SAFETY.darkened(0.1))
		if places.size() <= 6:
			parts.box(Vector3(2.6, 0.7, 0.24), Vector3(3.6, 1.7, z), SAFETY.darkened(0.1))
	for x: float in [-3.8, 3.8]:
		parts.box(Vector3(0.5, 1.6, 4.4), Vector3(x, 0.6, 0), STEEL)


## Cylindre de laminoir, axe Z, cannelé pour qu'on le voie tourner.
static func roll() -> Mesh:
	var parts := begin()
	parts.finish = F.METAL
	parts.cylinder(0.92, 0.92, 3.8, Vector3.ZERO, Color(0.55, 0.5, 0.52), Vector3(PI / 2.0, 0, 0), 16)
	for i: int in 6:
		var angle := TAU * i / 6.0
		parts.box(Vector3(0.16, 0.3, 3.7), Vector3(cos(angle), sin(angle), 0) * 0.88, IRON, Vector3(0, 0, angle))
	for z: float in [-2.1, 2.1]:
		parts.cylinder(0.55, 0.55, 0.6, Vector3(0, 0, z), BRASS, Vector3(PI / 2.0, 0, 0), 12)
	return parts.commit()


## Brame rougie qui file sur les rouleaux, avance vers -Z.
static func slab() -> Mesh:
	var parts := begin()
	parts.finish = F.MOLTEN
	parts.box(Vector3(1.5, 0.34, 5.0), Vector3.ZERO, LAVA)
	return parts.commit()


## Volant de la machine à vapeur, axe Z.
static func flywheel(radius: float) -> Mesh:
	var parts := begin(0.05)
	parts.finish = F.PAINT
	parts.torus(radius, radius * 0.13, Color(0.6, 0.1, 0.07), Vector3.ZERO, ACROSS, 28)
	for i: int in 6:
		var angle := TAU * i / 6.0
		parts.box(Vector3(radius * 0.9, radius * 0.12, radius * 0.12), Vector3(cos(angle), sin(angle), 0) * radius * 0.5, Color(0.6, 0.1, 0.07).lightened(0.08), Vector3(0, 0, angle))
	parts.finish = F.METAL
	parts.cylinder(radius * 0.18, radius * 0.18, radius * 0.4, Vector3.ZERO, BRASS, Vector3(PI / 2.0, 0, 0), 14)
	return parts.commit()
