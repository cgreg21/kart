class_name Interiors
extends RefCounted
## Salles que la route traverse : halle, nef, gare, hangar, cale de navire. Vrais murs, vrai toit, baies ouvertes au soleil,
## bas-côtés meublés derrière les barrières. La salle suit la route en plan mais reste d'aplomb.

enum Roof { FLAT, GABLE, BARREL, GOTHIC, CHAMFER }

## Pas (échantillons) entre deux anneaux de la coque.
const PITCH := 1
## Largeur (part de travée) d'une fenêtre.
const WINDOW := Vector2(0.28, 0.72)


class Room:
	var section: String
	var from: float
	var to: float
	## Bas-côté (m) entre la barrière et le mur.
	var aisle := 5.0
	var wall_height := 7.0
	## Montée du toit (m) au-dessus des murs.
	var rise := 4.0
	var roof := Roof.GABLE
	var thickness := 0.7
	var bay := 9.0
	## Couleur et finition : murs, plafond, toit vu du dehors, sol des bas-côtés, encadrements.
	var wall := Color.WHITE
	var wall_finish := PartMesh.Finish.MATTE
	var ceiling := Color.WHITE
	var ceiling_finish := PartMesh.Finish.MATTE
	var cover := Color.WHITE
	var cover_finish := PartMesh.Finish.MATTE
	var floor := Color.WHITE
	var floor_finish := PartMesh.Finish.MATTE
	var trim := Color.WHITE
	var trim_finish := PartMesh.Finish.MATTE
	## Bas et haut (m) des fenêtres ; égaux : mur plein.
	var window := Vector2(2.2, 5.4)
	## Vitre ; transparente : baie ouverte.
	var pane := Color.TRANSPARENT
	## Ouvre le faîte au milieu de chaque travée.
	var skylight := false
	## Porte : hauteur (m) et forme, 0 plein cintre, vers 1 ogive ; `square` : porte de hangar.
	var door := 7.0
	var sharp := 0.0
	var square := false
	## Bouts ouverts sur toute la hauteur : un simple encadrement au lieu d'un mur percé.
	var open_ends := false
	## Conduit suspendu : la salle a un dessous et ne descend pas jusqu'au sol.
	var floating := false
	## Verrière : toit laissé à une surface vitrée de ce matériau.
	var glass: Material
	## Matière des murs, du toit et des façades, au lieu de celle du décor : voir carved_shell.gdshader.
	var skin: Material
	## Lampes sans ombre, une travée sur deux.
	var light := Color(1.0, 0.85, 0.6)
	var energy := 2.0
	## Structure répétée à chaque limite de travée (repère : axe de la route, -Z vers les karts qui arrivent).
	var frame: Mesh
	## Pendu au milieu de chaque travée, même repère.
	var hanging: Mesh
	## Mobilier des bas-côtés, tourné vers la route, un modèle par travée et par côté.
	var stock: Array[Mesh] = []
	## Places de chaque modèle du mobilier, remplies par build() : pour y poser les pièces mobiles.
	var stocked: Array[Array] = []
	## Façade du rez-de-chaussée quand la salle est à l'étage : un modèle par travée et par côté, tourné vers le dehors, posé au sol.
	var lower: Mesh
	## Décor de façade posé aux deux bouts, même repère que la structure.
	var front: Mesh
	## Demi-largeur libre de la route, barrières comprises ; demi-largeur intérieure de la salle.
	var span := 0.0
	var half := 0.0

	func _init(at: String, start: float = 0.0, end: float = 1.0) -> void:
		section = at
		from = start
		to = end

	func top() -> float:
		return wall_height + rise

	## Pied des murs (m), sous la route.
	func foot(frame: Transform3D) -> float:
		return -1.5 if floating else RibbonBuilder.GROUND - 1.8 - frame.origin.y # Jusque sous la mer pour un ponton.

	## Hauteur du plafond (m) à l'écart `x` de l'axe.
	func ceiling_at(x: float) -> float:
		return wall_height + rise * _curve(clampf(absf(x) / half, 0.0, 1.0))

	func _curve(t: float) -> float:
		match roof:
			Roof.GABLE:
				return 1.0 - t
			Roof.BARREL:
				return sqrt(1.0 - t * t)
			Roof.GOTHIC:
				return pow(1.0 - t, 0.62)
			Roof.CHAMFER:
				return clampf((1.0 - t) / 0.45, 0.0, 1.0)
		return 1.0 if t < 1.0 else 0.0

	## Contour intérieur ou extérieur, de la droite vers la gauche, du sol au sol.
	func outline(grow: float, foot: float) -> PackedVector2Array:
		var out := half + grow
		var points: PackedVector2Array = [Vector2(out, foot), Vector2(out, 1.1), Vector2(out, maxf(window.x, 1.2)), Vector2(out, maxf(window.y, 1.3)), Vector2(out, wall_height)]
		var steps := 2 if roof == Roof.GABLE else 12
		if roof == Roof.FLAT or roof == Roof.CHAMFER:
			var flat := 0.4 if roof == Roof.FLAT else 0.55
			if roof == Roof.FLAT:
				points[4].y += grow + rise
			points.append_array([Vector2(out * flat, wall_height + rise + grow), Vector2(-out * flat, wall_height + rise + grow)])
		else:
			for i: int in range(1, steps):
				var x := cos(PI * i / steps) if steps > 2 else 0.0
				points.append(Vector2(x * out, wall_height + rise * _curve(absf(x)) + grow * lerpf(1.25, 0.6, absf(x))))
		for i: int in range(4, -1, -1):
			points.append(Vector2(-points[i].x, points[i].y))
		return points


## Construit la salle et réserve sa place : le décor semé ensuite l'évite. À appeler avant lui.
## Rend un repère par limite de travée (axe de la route, -Z vers les karts qui arrivent).
static func build(scenery: Scenery, builder: RibbonBuilder, room: Room) -> Array[Transform3D]:
	var ribbon := builder.ribbon_of(room.section)
	var first := ribbon.index_at(room.section, room.from)
	var last := ribbon.index_at(room.section, room.to)
	measure(scenery, room)
	var frames: Array[Transform3D] = []
	for i: int in range(first, last + 1):
		frames.append(upright(ribbon.samples[i]))
	if OS.has_environment("DECOR"):
		_report(scenery, room, frames)
	var bays := maxi(roundi((last - first) * RibbonBuilder.STEP / room.bay), 1)
	scenery.occupy_room(frames, room.half + room.thickness + 0.6, room.top() + 1.5)
	scenery.shell(_shell(room, frames, bays), room.skin)
	if room.glass:
		var roof := room.outline(0.0, 0.0)
		scenery.sweep(room.section, roof.slice(4, roof.size() - 4), room.glass, room.from, room.to)
	for end: int in [0, frames.size() - 1]:
		scenery.shell(_facade(room, frames[end], 1.0 if end == 0 else -1.0), room.skin)

	var edges: Array[Transform3D] = []
	var middles: Array[Transform3D] = []
	for k: int in bays + 1:
		edges.append(frames[clampi(roundi(float(k) / bays * (frames.size() - 1)), 0, frames.size() - 1)])
		if k < bays:
			middles.append(frames[roundi((k + 0.5) / bays * (frames.size() - 1))])
	if room.frame:
		var inner := edges.duplicate() as Array[Transform3D]
		inner[0] = frames[1]
		inner[bays] = frames[frames.size() - 2]
		scenery.plant(room.frame, inner, true, 0.0, true)
	if room.hanging:
		scenery.plant(room.hanging, middles, false, 0.0, true)
	if room.front:
		scenery.plant(room.front, [frames[0], frames[-1].rotated_local(Vector3.UP, PI)] as Array[Transform3D], true, 0.0, true)
	if room.window.y > room.window.x:
		var holes: Array[Transform3D] = []
		for middle: Transform3D in middles:
			for side: float in [-1.0, 1.0]:
				holes.append(middle * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (room.half + room.thickness / 2.0), 0, 0)))
		scenery.plant(_window(room, (last - first) * RibbonBuilder.STEP / bays), holes, false, 0.0, true)
	if room.lower:
		var feet: Array[Transform3D] = []
		for middle: Transform3D in middles:
			for side: float in [-1.0, 1.0]:
				var place := middle * Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * (room.half + room.thickness), 0, 0))
				place.origin.y = RibbonBuilder.GROUND
				feet.append(place)
		scenery.plant(room.lower, feet, false, 0.0, true)
	for kind: int in room.stock.size():
		var places: Array[Transform3D] = []
		for k: int in bays:
			for side: int in 2:
				if (k + side * (room.stock.size() / 2 + 1)) % room.stock.size() == kind:
					places.append(aisle_place(room, middles[k], -1.0 if side == 0 else 1.0))
		scenery.plant(room.stock[kind], places, false, 0.0, true)
		room.stocked.append(places)
	for k: int in range(0, bays, 2):
		if room.energy <= 0.0:
			break
		var lamp := OmniLight3D.new()
		lamp.light_color = room.light
		lamp.light_energy = room.energy
		lamp.omni_range = room.half * 1.7
		lamp.omni_attenuation = 1.2
		lamp.position = (middles[k] if k + 1 >= bays else edges[k + 1]) * Vector3(0, room.wall_height * 0.85, 0)
		scenery.parent().add_child(lamp)
	return edges


## Mise au point (DECOR=1) : portions où un mur ou le toit couperait une autre route.
static func _report(scenery: Scenery, room: Room, frames: Array[Transform3D]) -> void:
	for i: int in range(0, frames.size(), 3):
		for side: float in [-1.0, 1.0]:
			for height: float in range(room.foot(frames[i]) + 0.4, room.top() + 1.0, 1.5):
				if scenery._in_the_way(frames[i] * Vector3(side * (room.half + room.thickness), height, 0), 0.6):
					print("salle « %s » gênée à %.2f, côté %.0f, hauteur %.1f" % [room.section, lerpf(room.from, room.to, float(i) / frames.size()), side, height])
					break


## Largeurs de la salle, nécessaires pour dessiner sa structure avant de la construire.
static func measure(scenery: Scenery, room: Room) -> void:
	room.span = scenery.span_of(room.section)
	room.half = room.span + room.aisle


## Repère d'aplomb, -Z vers les karts qui arrivent.
static func upright(sample: Transform3D) -> Transform3D:
	return Transform3D(Basis.looking_at(Vector3(sample.basis.z.x, 0, sample.basis.z.z).normalized()), sample.origin)


## Milieu d'un bas-côté, face à la route.
static func aisle_place(room: Room, frame: Transform3D, side: float) -> Transform3D:
	return frame * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(side * (room.span + room.half) / 2.0, 0, 0))


static func _shell(room: Room, frames: Array[Transform3D], bays: int) -> Mesh:
	var tool := _begin()
	var inner: Array[PackedVector3Array] = []
	var outer: Array[PackedVector3Array] = []
	for i: int in range(0, frames.size(), PITCH):
		var foot := room.foot(frames[i])
		inner.append(_ring(frames[i], room.outline(0.0, foot)))
		outer.append(_ring(frames[i], room.outline(room.thickness, foot)))
	var spans := inner[0].size() - 1
	var middle := spans / 2
	for i: int in inner.size() - 1:
		var phase := fposmod((i + 0.5) / (inner.size() - 1) * bays, 1.0)
		var opened := phase > WINDOW.x and phase < WINDOW.y
		var edge := [not _opened(i - 1, inner.size(), bays) and opened, not _opened(i + 1, inner.size(), bays) and opened]
		for j: int in spans:
			var is_wall := j < 4 or j >= spans - 4
			var ridge := (absi(j - middle) <= 1 if spans % 2 == 1 else (j == middle or j == middle - 1)) and not is_wall
			var hole := opened and ((is_wall and (j == 2 or j == spans - 3) and room.window.y > room.window.x) or (ridge and room.skylight))
			if room.glass and not is_wall:
				continue
			if hole:
				for side: Array in [[i, j, i + 1, j], [i, j + 1, i + 1, j + 1]] + ([[i, j, i, j + 1]] if edge[0] else []) + ([[i + 1, j, i + 1, j + 1]] if edge[1] else []):
					var a := inner[side[0]][side[1]]
					var b := inner[side[2]][side[3]]
					var c := outer[side[0]][side[1]]
					var d := outer[side[2]][side[3]]
					_face(tool, [a, b, c, d], room.trim, room.trim_finish)
					_face(tool, [a, c, b, d], room.trim, room.trim_finish)
				continue
			var shade := 0.05 * (i % 2) + 0.03 * ((i / 2 + j) % 3)
			var inside := room.wall if is_wall else room.ceiling
			var outside := room.wall if is_wall else room.cover
			if j == 0 or j == spans - 1: # Soubassement.
				inside = inside.darkened(0.22)
				outside = outside.darkened(0.16)
			_face(tool, [inner[i][j], inner[i][j + 1], inner[i + 1][j], inner[i + 1][j + 1]], inside.darkened(0.06 + shade * 0.5), room.wall_finish if is_wall else room.ceiling_finish)
			_face(tool, [outer[i][j], outer[i + 1][j], outer[i][j + 1], outer[i + 1][j + 1]], outside.darkened(shade * (1.0 if is_wall else 2.0)), room.wall_finish if is_wall else room.cover_finish)
		if room.floating:
			var last := outer[i].size() - 1
			_face(tool, [outer[i][last], outer[i + 1][last], outer[i][0], outer[i + 1][0]], room.wall.darkened(0.3), room.wall_finish)
		for side: float in [-1.0, 1.0]: # Sol dallé, un carreau sur deux plus sombre.
			for k: int in 2:
				var near := lerpf(room.span - 0.5, room.half, k / 2.0) * side
				var far := lerpf(room.span - 0.5, room.half, (k + 1) / 2.0) * side
				var corners := [frames[i * PITCH] * Vector3(near, 0.02, 0), frames[i * PITCH] * Vector3(far, 0.02, 0), frames[(i + 1) * PITCH] * Vector3(near, 0.02, 0), frames[(i + 1) * PITCH] * Vector3(far, 0.02, 0)]
				_face(tool, corners if side > 0.0 else [corners[1], corners[0], corners[3], corners[2]], room.floor.darkened(0.14 * ((i / 2 + k) % 2)), room.floor_finish)
	tool.generate_normals()
	return tool.commit()


static func _opened(i: int, rows: int, bays: int) -> bool:
	var phase := fposmod((i + 0.5) / (rows - 1) * bays, 1.0)
	return i >= 0 and i < rows - 1 and phase > WINDOW.x and phase < WINDOW.y


## Mur du bout, percé de la porte. `out` : +1 à l'entrée, -1 à la sortie.
static func _facade(room: Room, frame: Transform3D, out: float) -> Mesh:
	var foot := room.foot(frame)
	var opening := door_path(room)
	var skin := room.outline(room.thickness, -0.4)
	var angles: Array[float] = []
	for path: PackedVector2Array in [opening, skin]:
		for point: Vector2 in path:
			var angle := point.angle()
			if angle >= 0.0:
				angles.append(angle)
	angles.append_array([0.0, PI])
	angles.sort()
	var tool := _begin()
	for face: float in ([] if room.open_ends else [1.0, -1.0]):
		var depth := (0.35 if face > 0.0 else -0.35) * -out
		for i: int in angles.size() - 1:
			if angles[i + 1] - angles[i] < 0.002:
				continue
			var ring: Array[Vector3] = []
			for angle: float in [angles[i] + 0.0005, angles[i + 1] - 0.0005]:
				var ray := Vector2.from_angle(angle)
				var near := _reach(opening, ray)
				var far := maxf(_reach(skin, ray), near)
				ring.append(frame * Vector3(ray.x * near, ray.y * near, depth))
				ring.append(frame * Vector3(ray.x * far, ray.y * far, depth))
			var tint := room.wall.darkened(0.04 * (i % 2)) if face > 0.0 else room.wall.darkened(0.12)
			_face(tool, [ring[0], ring[1], ring[2], ring[3]] if face * out > 0.0 else [ring[0], ring[2], ring[1], ring[3]], tint, room.wall_finish)
		# Sous la route quand la salle est en hauteur, sinon seulement les deux pieds.
		for part: Vector2 in ([Vector2(-room.half - room.thickness, room.half + room.thickness)] if foot < -4.5 else [Vector2(-room.half - room.thickness, -room.span), Vector2(room.span, room.half + room.thickness)]):
			var top := -0.9 if foot < -4.5 else 0.01
			var corners := [frame * Vector3(part.x, foot, depth), frame * Vector3(part.y, foot, depth), frame * Vector3(part.x, top, depth), frame * Vector3(part.y, top, depth)]
			_face(tool, corners if face * out < 0.0 else [corners[1], corners[0], corners[3], corners[2]], room.wall.darkened(0.16), room.wall_finish)
		if foot < -4.5:
			for side: float in [-1.0, 1.0]:
				var part := Vector2(room.span, room.half + room.thickness) if side > 0.0 else Vector2(-room.half - room.thickness, -room.span)
				var corners := [frame * Vector3(part.x, -0.9, depth), frame * Vector3(part.y, -0.9, depth), frame * Vector3(part.x, 0.01, depth), frame * Vector3(part.y, 0.01, depth)]
				_face(tool, corners if face * out < 0.0 else [corners[1], corners[0], corners[3], corners[2]], room.wall.darkened(0.16), room.wall_finish)
	tool.generate_normals()
	var parts := PartMesh.new()
	parts.shade = 0.1
	parts.finish = room.trim_finish
	if not room.open_ends:
		ThemeModels.rib(parts, opening, 1.3, 0.8, room.trim, 0.0)
	var crown := room.outline(room.thickness, -0.4)
	ThemeModels.rib(parts, crown if room.open_ends else crown.slice(4, crown.size() - 4), 1.2, 1.0 if room.open_ends else 0.6, room.trim)
	var both := _begin()
	if not room.open_ends:
		both.append_from(tool.commit(), 0, Transform3D.IDENTITY)
	both.append_from(parts.commit(), 0, frame)
	return both.commit()


## Contour de la porte, de la gauche vers la droite.
static func door_path(room: Room) -> PackedVector2Array:
	var half := room.span + 0.45
	if room.square:
		return [Vector2(-half, -0.4), Vector2(-half, room.door - 1.0), Vector2(-half + 1.0, room.door), Vector2(half - 1.0, room.door), Vector2(half, room.door - 1.0), Vector2(half, -0.4)]
	return ThemeModels.vault(half, room.door, room.sharp, -0.4, 18, minf(3.6, room.door * 0.5))


## Distance de l'origine au contour dans une direction.
static func _reach(path: PackedVector2Array, ray: Vector2) -> float:
	var best := 0.0
	for i: int in path.size() - 1:
		var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, ray * 200.0, path[i], path[i + 1])
		if hit != null:
			best = maxf(best, (hit as Vector2).length())
	return best


static func _window(room: Room, bay: float) -> Mesh:
	var parts := PartMesh.new()
	parts.shade = 0.1
	parts.finish = room.trim_finish
	var width := bay * (WINDOW.y - WINDOW.x)
	var height := room.window.y - room.window.x
	var middle := (room.window.x + room.window.y) / 2.0
	var depth := room.thickness + 0.4
	if room.trim_finish == PartMesh.Finish.LAMP: # Un néon suffit.
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(0.16, height + 0.16, depth), Vector3(side * width / 2.0, middle, 0), room.trim)
			parts.box(Vector3(width, 0.16, depth), Vector3(0, middle + side * height / 2.0, 0), room.trim)
		return parts.commit()
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0.45, height + 0.8, depth), Vector3(side * width / 2.0, middle, 0), room.trim)
		parts.box(Vector3(width + 1.2, 0.4, depth + (0.4 if side < 0.0 else 0.1)), Vector3(0, middle + side * height / 2.0, 0), room.trim)
	parts.box(Vector3(0.16, height, 0.2), Vector3(0, middle, 0), room.trim.darkened(0.2))
	parts.box(Vector3(width, 0.16, 0.2), Vector3(0, middle, 0), room.trim.darkened(0.2))
	if room.pane.a > 0.0:
		parts.finish = PartMesh.Finish.LAMP
		parts.box(Vector3(width, height, 0.1), Vector3(0, middle, 0), room.pane)
	return parts.commit()


static func _ring(frame: Transform3D, outline: PackedVector2Array) -> PackedVector3Array:
	var ring: PackedVector3Array = []
	for point: Vector2 in outline:
		ring.append(frame * Vector3(point.x, point.y, 0))
	return ring


static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	return tool


static func _face(tool: SurfaceTool, corners: Array, color: Color, finish: PartMesh.Finish) -> void:
	for index: int in [0, 1, 2, 2, 1, 3]:
		tool.set_color(color)
		tool.set_uv(Vector2((finish + 0.5) / PartMesh.Finish.size(), 0))
		tool.add_vertex(corners[index])


# --- Structures communes : appeler measure() d'abord

## Charpente : poteaux contre la barrière sur un dé de pierre, entrait, poinçon, arbalétriers et aisseliers.
static func timber_frame(room: Room, wood: Color, stone: Color, size: float = 0.55) -> Mesh:
	var parts := ThemeModels.begin(0.15)
	var high := room.wall_height - 0.3
	ThemeModels.beam(parts, Vector3(-room.half, high, 0), Vector3(room.half, high, 0), size, wood)
	ThemeModels.beam(parts, Vector3(0, high, 0), Vector3(0, room.top() - 0.2, 0), size * 0.8, wood.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + 0.35)
		parts.box(Vector3(1.0, 1.5, 1.0), Vector3(x, 0.4, 0), stone)
		parts.box(Vector3(1.15, 0.22, 1.15), Vector3(x, 1.2, 0), stone.lightened(0.1))
		parts.box(Vector3(size, high, size), Vector3(x, high / 2.0, 0), wood)
		parts.box(Vector3(size * 1.7, 0.3, size * 1.7), Vector3(x, high - size / 2.0 - 0.1, 0), wood.darkened(0.15))
		ThemeModels.beam(parts, Vector3(x, high - 2.0, 0), Vector3(x - side * 1.9, high, 0), size * 0.6, wood.darkened(0.1))
		ThemeModels.beam(parts, Vector3(x, high - 2.0, 0), Vector3(x + side * 1.9, high, 0), size * 0.6, wood.darkened(0.1))
		ThemeModels.beam(parts, Vector3(side * room.half * 0.97, room.ceiling_at(room.half * 0.97) - 0.15, 0), Vector3(0, room.top() - 0.25, 0), size * 0.8, wood.darkened(0.05))
		ThemeModels.beam(parts, Vector3(0, high + 0.4, 0), Vector3(side * room.half * 0.5, room.ceiling_at(room.half * 0.5) - 0.3, 0), size * 0.55, wood.darkened(0.12))
		ThemeModels.beam(parts, Vector3(side * room.half * 0.5, high, 0), Vector3(side * room.half * 0.5, room.ceiling_at(room.half * 0.5) - 0.3, 0), size * 0.55, wood.darkened(0.12))
	return parts.commit()


## Colonnes de pierre et doubleau qui suit la voûte.
static func stone_frame(room: Room, stone: Color, capital: Color, radius: float = 0.55, finish: PartMesh.Finish = PartMesh.Finish.MATTE) -> Mesh:
	var parts := ThemeModels.begin(0.15)
	var path := room.outline(-0.25, 0.0)
	ThemeModels.rib(parts, path, 0.9, 0.7, stone.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		var x := side * (room.span + radius + 0.05)
		var high := room.ceiling_at(room.span) - 0.6
		parts.finish = finish
		parts.lathe([Vector2(0.0, radius * 1.45), Vector2(0.9, radius * 1.45), Vector2(1.1, radius * 1.05), Vector2(1.3, radius), Vector2(high - 1.2, radius * 0.88)], stone, Vector3(x, 0, 0), ThemeModels.STAND, 14)
		parts.finish = room.trim_finish
		parts.lathe([Vector2(0.0, radius * 0.9), Vector2(0.15, radius * 1.15), Vector2(0.35, radius * 1.0), Vector2(1.1, radius * 1.6), Vector2(1.6, radius * 1.6)], capital, Vector3(x, high - 1.2, 0), ThemeModels.STAND, 14)
		parts.finish = PartMesh.Finish.MATTE
	return parts.commit()
