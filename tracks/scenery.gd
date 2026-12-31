class_name Scenery
extends RefCounted
## Place le décor sans collision hors de la piste (modèles : SceneryModels), un MultiMesh par modèle et par zone.

const GROUND := RibbonBuilder.GROUND
## Côté (m) des carrés qui regroupent les exemplaires : ce qui est hors champ n'est pas dessiné.
const CELL := 130.0

var _parent: Node3D
var _builder: RibbonBuilder
var _random := RandomNumberGenerator.new()
## Écarts d'un exemplaire à l'autre, tirés à part pour ne pas déplacer le reste du décor.
var _luck := RandomNumberGenerator.new()
## Points à éviter, vus de dessus : tracé, raccourcis, décors déjà posés.
var _occupied: PackedVector2Array = []
var _bounds: Rect2
## Largeur de plage de l'île ; 0 : pas de rivage.
var _beach: float = 0.0
var _material := ShaderMaterial.new()
## Modèle -> le même avec ses niveaux de détail.
var _detailed: Dictionary[Mesh, Mesh] = {}
## Salles traversées par la route (Interiors) : le décor n'y entre pas.
var _rooms: Array[RoomSpace] = []
## Flèches propres au circuit : [virage à gauche, à droite] et [raccourci à gauche, à droite] ; vides, celles de SceneryModels.
var turn_arrows: Array[Mesh] = []
var shortcut_arrows: Array[Mesh] = []
## Altitude du sol en un point (x, z), sur un circuit qui a du relief ; vide : sol plat à GROUND.
var relief: Callable
## Pose des modèles construits dans Blender, partagée par tout le circuit.
var _sculpt: DecorSculpt


class RoomSpace:
	var inverses: Array[Transform3D] = []
	var half: float
	var height: float
	var box: AABB

	func holds(at: Vector3, top: float) -> bool:
		if at.x < box.position.x or at.x > box.end.x or at.z < box.position.z or at.z > box.end.z or top < box.position.y or at.y > box.end.y:
			return false
		for i: int in range(0, inverses.size(), 2):
			var local := inverses[i] * at
			if absf(local.z) < 2.0 and absf(local.x) < half:
				return true
		return false


func _init(parent: Node3D, builder: RibbonBuilder) -> void:
	_parent = parent
	_builder = builder
	_material.shader = preload("res://tracks/scenery.gdshader")
	_material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	_material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	builder.look.dress_scenery(_material)
	_random.seed = 7 # Même décor à chaque course.
	_luck.seed = 11
	_occupy(builder.samples)
	_bounds = Rect2(_occupied[0], Vector2.ZERO)
	for point: Vector2 in _occupied:
		_bounds = _bounds.expand(point)
	for shortcut: RibbonBuilder.Cut in builder.detours():
		_occupy(shortcut.path.samples)


## Altitude du sol à l'aplomb d'un point.
func ground(at: Vector2) -> float:
	return relief.call(at) if relief.is_valid() else GROUND


func parent() -> Node3D:
	return _parent


func sculpt() -> DecorSculpt:
	if _sculpt == null:
		_sculpt = DecorSculpt.new(self)
	return _sculpt


## Vrai si un modèle posé là n'empiète sur aucune route, ni sur le tracé ni ailleurs, à la hauteur où il se trouve.
## Avec DECOR=1, écrit ce qui a été écarté : les circuits se croisent, un alignement peut rencontrer une autre portion.
func fits(mesh: Mesh, place: Transform3D, margin: float = 1.2) -> bool:
	var box := mesh.get_aabb()
	for x: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		for z: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var foot := place * (box.position + box.size * Vector3(x, 0, z))
			var top := (place * (box.position + box.size * Vector3(x, 1, z))).y
			for ribbon: RibbonBuilder in _builder.ribbons():
				if ribbon.passes_near(foot, top, margin):
					if OS.has_environment("DECOR"):
						print("décor écarté : %s en %s" % [box.size.snappedf(0.1), place.origin.snappedf(1.0)])
					return false
			for room: RoomSpace in _rooms:
				if room.holds(foot, top):
					return false
			for shortcut: RibbonBuilder.Cut in _builder.shortcuts:
				if shortcut.path.passes_near(foot, top, 0.3):
					return false
	return true


## Réserve le volume d'une salle. `frames` : repères d'aplomb le long de la route.
func occupy_room(frames: Array[Transform3D], half: float, height: float) -> void:
	var room := RoomSpace.new()
	room.half = half
	room.height = height
	room.box = AABB(frames[0].origin, Vector3.ZERO)
	for frame: Transform3D in frames:
		room.inverses.append(frame.affine_inverse())
		room.box = room.box.expand(frame.origin + Vector3.UP * height)
		room.box = room.box.expand(Vector3(frame.origin.x, GROUND, frame.origin.z))
	room.box = AABB(room.box.position - Vector3(half, 0, half), room.box.size + Vector3(half, 0, half) * 2.0)
	_rooms.append(room)


## Coque d'une salle : porte ombre, vérifiée comme toute grande pièce.
func shell(mesh: Mesh, skin: Material = null) -> void:
	var instance := _add_flat(mesh, skin if skin else _material, Vector3.ZERO)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	instance.add_to_group("set_pieces")


## Danger animé sur une section, du tracé ou d'une autre route. Voir TrackHazard. `flipped` : demi-tour sur place.
func hazard(mesh: Mesh, section: String, along: float, side: float, motion: TrackHazard.Motion, period: float, reach: float, danger: Array[AABB],
		phase: float = 0.0, height: float = 0.0, flipped: bool = false) -> TrackHazard:
	var instance := MeshInstance3D.new()
	instance.mesh = _with_lods(mesh)
	instance.material_override = _material
	var hazard := TrackHazard.new(instance, motion, period, reach, danger, phase)
	hazard.transform = _builder.at(section, along).translated_local(Vector3(side, height, 0))
	if flipped: # Racine du côté gauche.
		hazard.transform = hazard.transform.rotated_local(Vector3.UP, PI)
	_parent.add_child(hazard)
	return hazard


## Centre d'un virage, au sol : là où tourne une spirale.
func heart(section: String) -> Vector3:
	var ribbon := _builder.ribbon_of(section)
	var segment := ribbon.segment_named(section)
	var points: Array[Vector2] = []
	var turned := 0.0
	for i: int in range(segment.first, segment.last): # Trois points répartis sur moins d'un tour.
		if points.is_empty() or turned > 1.6 * points.size():
			points.append(Vector2(ribbon.samples[i].origin.x, ribbon.samples[i].origin.z))
		var ahead := ribbon.samples[i + 1].basis.z
		turned += absf(Vector2(ribbon.samples[i].basis.z.x, ribbon.samples[i].basis.z.z).angle_to(Vector2(ahead.x, ahead.z)))
		if points.size() == 3:
			break
	if points.size() < 3:
		points = [points[0], Vector2(ribbon.at(section, 0.5).origin.x, ribbon.at(section, 0.5).origin.z), Vector2(ribbon.at(section, 1.0).origin.x, ribbon.at(section, 1.0).origin.z)]
	var a := points[1] - points[0]
	var b := points[2] - points[0]
	var center := points[0] + Vector2(b.y * a.length_squared() - a.y * b.length_squared(), a.x * b.length_squared() - b.x * a.length_squared()) / (2.0 * a.cross(b))
	return Vector3(center.x, ground(center), center.y)


## Grande pièce qui fait l'identité d'une portion, posée exactement là, même sous ou autour de la route. Les tests vérifient
## que les sommets de toute pièce unique laissent le passage. `radius` : rayon (m) à garder sans autre décor.
func set_piece(mesh: Mesh, place: Transform3D, radius: float = 0.0) -> MeshInstance3D:
	var piece := single(mesh, place)
	for i: int in 24 if radius > 0.0 else 0:
		for ring: float in [0.35, 0.7, 1.0]:
			_occupied.append(Vector2(place.origin.x, place.origin.z) + Vector2.from_angle(TAU * i / 24.0) * radius * ring)
	return piece


## Balancier décoratif : cloche, lanterne. `axis` local, `angle` en degrés de chaque côté.
func swaying(mesh: Mesh, place: Transform3D, axis: Vector3, angle: float, seconds: float) -> void:
	var pivot := Node3D.new()
	pivot.transform = place
	_parent.add_child(pivot)
	var instance := _moving(mesh)
	pivot.add_child(instance)
	var swing := axis.normalized() * deg_to_rad(angle)
	SunShade.moves(instance)
	var tween := instance.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(instance, "rotation", swing, seconds / 2.0).from(-swing)
	tween.tween_property(instance, "rotation", -swing, seconds / 2.0)


## Mur plein du bord d'une route en hauteur jusqu'au sol : la route court sur un rempart, un temple ou une falaise.
## `flare` : fruit du mur (m par mètre de haut) ; `rough` : relief de la paroi (m) ; `courses` : hauteur d'une assise (m), 0 sans.
func bastion(section: String, color: Color, flare: float = 0.12, rough: float = 0.0, courses: float = 3.0, finish: PartMesh.Finish = PartMesh.Finish.MATTE, from: float = 0.0, to: float = 1.0) -> void:
	var ribbon := _builder.ribbon_of(section)
	var first := ribbon.index_at(section, from)
	var last := ribbon.index_at(section, to)
	var edge := ribbon.segment_named(section).style.width / 2.0 + ribbon.segment_named(section).style.shoulder + RibbonBuilder.WALL_DEPTH + 0.1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1) # Pierre taillée : faces planes.
	for side: float in [-1.0, 1.0]:
		for i: int in range(first, last, 3):
			var ends: Array[Transform3D] = [ribbon.samples[i], ribbon.samples[mini(i + 3, last)]]
			var middle := ribbon.samples[mini(i + 1, last)]
			if _crosses_below(middle):
				continue
			var high := maxf(ends[0].origin.y, ends[1].origin.y) - GROUND
			var rows := maxi(ceili(high / (courses if courses > 0.0 else 4.0)), 1)
			var step := 0.55 if courses > 0.0 else 0.0
			for row: int in rows:
				var quad: Array[Vector3] = []
				for corner: Vector2 in [Vector2(0, row), Vector2(1, row), Vector2(1, row + 1), Vector2(0, row + 1)]:
					var sample := ends[int(corner.x)]
					var top := sample * Vector3(side * edge, -0.35, 0)
					var out := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized() * side
					var fall := (top.y - GROUND) * corner.y / rows
					var bump := rough * sin(top.x * 0.7 + fall * 1.3) * cos(top.z * 0.6 - fall) if corner.y > 0.0 else 0.0
					quad.append(top + out * (fall * flare + row * step + bump) + Vector3.DOWN * fall)
				var tint := color.darkened(0.06 * ((i / 3 + row) % 2) + 0.12 * float(row) / rows)
				var faces: Array = [[quad[0], quad[1], quad[2], quad[3]]]
				if step > 0.0 and row > 0:
					var out_a := Vector3(ends[0].basis.x.x, 0, ends[0].basis.x.z).normalized() * side * step
					var out_b := Vector3(ends[1].basis.x.x, 0, ends[1].basis.x.z).normalized() * side * step
					faces.append([quad[0] - out_a, quad[1] - out_b, quad[1], quad[0]])
				for face: Array in faces:
					for index: int in ([0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]):
						tool.set_color(tint)
						tool.set_uv(Vector2((finish + 0.5) / PartMesh.Finish.size(), 0))
						tool.add_vertex(face[index])
	for end: int in [first, last]: # Murs de bout, visibles entre deux plateformes.
		var sample := ribbon.samples[end]
		if sample.origin.y - GROUND < 1.5 or _crosses_below(sample):
			continue
		var a := sample * Vector3(-edge, -0.35, 0)
		var b := sample * Vector3(edge, -0.35, 0)
		var corners: Array[Vector3] = [a, b, Vector3(b.x, GROUND, b.z), Vector3(a.x, GROUND, a.z)]
		for index: int in ([0, 1, 2, 0, 2, 3] if end == last else [0, 2, 1, 0, 3, 2]):
			tool.set_color(color.darkened(0.1))
			tool.set_uv(Vector2((finish + 0.5) / PartMesh.Finish.size(), 0))
			tool.add_vertex(corners[index])
	tool.generate_normals()
	_add_flat(tool.commit(), _material, Vector3.ZERO)


## Coque galbée sous une section : la route court sur le pont d'un navire ou le dos d'un dirigeable.
## `shape` : [place de 0 à 1, demi-largeur, dessus, dessous], hauteurs (m) mesurées depuis la route. `square` : 2 ovale, 5 carré.
func hull(section: String, shape: Array, color: Color, finish: PartMesh.Finish = PartMesh.Finish.PAINT, square: float = 2.4, band: Color = color) -> void:
	const SIDES := 24
	const STEPS := 5
	var rings: Array[PackedVector3Array] = []
	for i: int in shape.size() - 1:
		for step: int in STEPS + (1 if i == shape.size() - 2 else 0):
			var s: Array[float] = []
			for k: int in 4:
				s.append(cubic_interpolate(shape[i][k], shape[i + 1][k], shape[maxi(i - 1, 0)][k], shape[mini(i + 2, shape.size() - 1)][k], float(step) / STEPS))
			var sample := _builder.at(section, clampf(s[0], 0.0, 1.0))
			var across := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
			var ring: PackedVector3Array = []
			for j: int in SIDES:
				var point := PartMesh._oval(TAU * (j + 0.5) / SIDES, maxf(s[1], 0.05), maxf((s[2] - s[3]) / 2.0, 0.05), square)
				ring.append(sample.origin + across * point.x + Vector3.UP * ((s[2] + s[3]) / 2.0 + point.y))
			rings.append(ring)
	var parts := PartMesh.new()
	parts.finish = finish
	parts.skin(PartMesh._capped(rings), color)
	if band != color:
		for side: int in [0, SIDES / 2 - 1]: # Liseré à mi-hauteur.
			var path: Array[Vector3] = []
			for ring: PackedVector3Array in rings:
				path.append(ring[side])
			parts.tube(path, 0.45, band, 6, 1)
	set_piece(parts.commit(), Transform3D.IDENTITY)


## Chevalet de poutres sous une route haute, comme des montagnes russes en bois : pieds écartés, traverses et croix.
func trestle(section: String, color: Color, bay: float = 9.0, size: float = 0.5, floor: float = GROUND) -> void:
	var ribbon := _builder.ribbon_of(section)
	var segment := ribbon.segment_named(section)
	var parts := PartMesh.new()
	var count := maxi(roundi((ribbon.distances[segment.last] - ribbon.distances[segment.first]) / bay), 1)
	var edge := segment.style.width / 2.0
	var before: Array[Vector3] = []
	for i: int in count + 1:
		var sample := _builder.at(section, float(i) / count)
		var high := sample.origin.y - floor
		if high < 3.0 or sample.basis.y.y < 0.9 or _crosses_below(sample):
			before.clear()
			continue
		var across := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
		var levels := maxi(roundi(high / 5.0), 1)
		var row: Array[Vector3] = []
		for level: int in levels + 1:
			var fall := high * level / levels
			for side: float in [-1.0, 1.0]:
				row.append(sample * Vector3(side * edge, -0.5, 0) + across * side * fall * 0.16 + Vector3.DOWN * maxf(fall - 0.5, 0.0))
		for level: int in levels:
			var k := level * 2
			for side: int in 2:
				ThemeModels.beam(parts, row[k + side], row[k + 2 + side], size, color.darkened(0.08 * side))
			ThemeModels.beam(parts, row[k + 2], row[k + 3], size * 0.8, color.lightened(0.06))
			ThemeModels.beam(parts, row[k], row[k + 3], size * 0.6, color)
			if level % 2 == 0:
				ThemeModels.beam(parts, row[k + 1], row[k + 2], size * 0.6, color)
		if before.size() == row.size():
			for side: int in 2:
				ThemeModels.beam(parts, before[side], row[side + 2], size * 0.6, color)
				ThemeModels.beam(parts, before[side + 2], row[side + 2], size * 0.7, color.lightened(0.06))
		before = row
	set_piece(parts.commit(), Transform3D.IDENTITY)


## Tunnel creusé dans une masse : voûte rugueuse au-dessus de la route, ouverte aux deux bouts, avec un dehors arrondi.
## `aside` : place (m) gagnée de chaque côté de la route pour meubler la grotte.
func cave(section: String, color: Color, height: float, from: float = 0.0, to: float = 1.0, rough: float = 0.9, finish: PartMesh.Finish = PartMesh.Finish.MATTE, thick: float = 5.0, aside: float = 0.0) -> void:
	const SIDES := 14
	var ribbon := _builder.ribbon_of(section)
	var first := ribbon.index_at(section, from)
	var last := ribbon.index_at(section, to)
	var half := span_of(section) + 0.8 + rough + aside
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var rows: Array[PackedVector3Array] = [] # Un anneau par rangée : dedans puis dehors.
	for i: int in range(first, last + 1, 5):
		var sample := ribbon.samples[i]
		var ring: PackedVector3Array = []
		for shell: int in 2:
			for j: int in SIDES + 1:
				var angle := PI * (j if shell == 0 else SIDES - j) / SIDES
				var noise := sin(i * 0.31 + j * 1.9 + shell * 2.0) * cos(i * 0.17 - j * 1.1)
				var reach := Vector2(half, height) + Vector2.ONE * (rough * absf(noise) if shell == 0 else thick + rough * 2.0 * noise)
				var bend := Vector2(signf(cos(angle)) * pow(absf(cos(angle)), 0.6), pow(sin(angle), 0.6)) # Voûte carrée aux épaules.
				var point := sample * Vector3(bend.x * reach.x, 0, 0) + Vector3.UP * bend.y * reach.y
				if j == 0 or j == SIDES:
					point.y = minf(point.y - 2.5, GROUND)
				ring.append(point)
		rows.append(ring)
	var width := rows[0].size()
	for i: int in rows.size() - 1:
		for j: int in width - 1:
			if j == SIDES:
				continue
			var tint := color.darkened(0.1 * ((i + j) % 3) / 2.0 + (0.12 if j < SIDES else 0.0))
			for point: Vector3 in [rows[i][j], rows[i][j + 1], rows[i + 1][j], rows[i + 1][j], rows[i][j + 1], rows[i + 1][j + 1]]:
				tool.set_color(tint)
				tool.set_uv(Vector2((finish + 0.5) / PartMesh.Finish.size(), 0))
				tool.add_vertex(point)
	for end: int in [0, rows.size() - 1]:
		for j: int in SIDES:
			var a := rows[end][j]
			var b := rows[end][j + 1]
			var c := rows[end][width - 1 - j]
			var d := rows[end][width - 2 - j]
			for point: Vector3 in ([a, c, b, b, c, d] if end == 0 else [a, b, c, b, d, c]):
				tool.set_color(color.lightened(0.05))
				tool.set_uv(Vector2((finish + 0.5) / PartMesh.Finish.size(), 0))
				tool.add_vertex(point)
	tool.generate_normals()
	_add_flat(tool.commit(), _material, Vector3.ZERO).add_to_group("set_pieces")


## Un modèle unique, à une place exacte.
func single(mesh: Mesh, place: Transform3D) -> MeshInstance3D:
	var instance: MeshInstance3D
	if DecorSculpt.is_model(mesh):
		instance = sculpt().piece(mesh, place)
	else:
		instance = MeshInstance3D.new()
		instance.mesh = _with_lods(mesh)
		instance.material_override = _material
		instance.transform = place
	instance.add_to_group("set_pieces")
	_parent.add_child(instance)
	return instance


## Portique, arche ou lustre au-dessus de la route. `make` reçoit la demi-largeur à enjamber et rend le modèle, centré sur la chaussée.
## Si une autre route gêne à cet endroit, il glisse le long de la section jusqu'à la place libre la plus proche. Rend sa place, -1 sans place.
func gate(section: String, place: float, make: Callable) -> float:
	var mesh := make.call(span_of(section)) as Mesh
	for shift: float in [0.0, 0.04, -0.04, 0.08, -0.08, 0.12, -0.12, 0.17, -0.17, 0.22, -0.22, 0.28, -0.28, 0.35, -0.35, 0.45, -0.45]:
		if place + shift < 0.0 or place + shift > 1.0:
			continue
		var sample := _builder.at(section, place + shift)
		var ahead := Vector3(sample.basis.z.x, 0, sample.basis.z.z).normalized()
		var stand := Transform3D(Basis.looking_at(ahead), sample.origin) # Façade vers les karts qui arrivent.
		if blocks(mesh, stand) or _rooms.any(func(room: RoomSpace) -> bool: return room.holds(stand.origin + Vector3.UP, stand.origin.y + 2.0)):
			continue
		single(mesh, stand)
		for side: float in [-1.0, 1.0]:
			var foot := sample * Vector3(side * (span_of(section) + 2.0), 0, 0)
			_occupied.append(Vector2(foot.x, foot.z))
		return place + shift
	if OS.has_environment("DECOR"):
		print("portique sans place : %s %.2f" % [section, place])
	return -1.0


## Vrai si la matière d'un modèle (et non sa seule boîte) entre dans le passage d'une route : jusqu'à 5 m au-dessus d'elle.
func blocks(mesh: Mesh, place: Transform3D) -> bool:
	for surface: int in mesh.get_surface_count():
		var vertices: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for i: int in vertices.size():
			if _in_the_way(place * vertices[i], -0.2):
				return true
	return false


func _in_the_way(at: Vector3, margin: float) -> bool:
	for ribbon: RibbonBuilder in _builder.ribbons():
		if ribbon.passes_near(at - Vector3.UP * 2.0, at.y - 0.8, margin):
			return true
	return false


## Le même parcours, relevé d'un bloc s'il le faut pour passer au-dessus des routes.
func _above_roads(points: Array[Vector3]) -> Array[Vector3]:
	for step: int in 8:
		var raised: Array[Vector3] = []
		for point: Vector3 in points:
			raised.append(point + Vector3.UP * step * 3.0)
		var curve := loop_curve(raised)
		var length := curve.get_baked_length()
		var free := true
		for i: int in int(length / 4.0):
			var at := curve.sample_baked(i * 4.0, true)
			free = free and not _in_the_way(at, 2.0) and not _in_the_way(at - Vector3.UP * 1.6, 2.0)
		if free:
			return raised
	return points


## Demi-largeur libre d'une section, barrières comprises.
func span_of(section: String) -> float:
	var style := _builder.segment_named(section).style
	return style.width / 2.0 + style.shoulder + RibbonBuilder.WALL_DEPTH + 0.4


## Cerceaux qui suivent la route, inclinés avec elle, tous les `spacing` mètres.
func hoops(mesh: Mesh, section: String, spacing: float, from: float = 0.0, to: float = 1.0) -> void:
	var places: Array[Transform3D] = []
	var step := maxi(roundi(spacing / RibbonBuilder.STEP), 1)
	for i: int in range(_builder.index_at(section, from), _builder.index_at(section, to) + 1, step):
		places.append(_builder.ribbon_of(section).samples[i])
	plant(mesh, places, false, 0.0, true)


## Poteaux sur les barrières, un tous les TrackLook.BAY mètres, calés sur leur dessin.
func posts(mesh: Mesh, every: int = 1) -> void:
	var places: Array[Transform3D] = []
	var spacing := TrackLook.BAY * every
	for ribbon: RibbonBuilder in _builder.ribbons():
		for segment: RibbonBuilder.Segment in ribbon.segments:
			if not segment.style.walls or segment.style.antigravity:
				continue
			var edge := segment.style.width / 2.0 + segment.style.shoulder + RibbonBuilder.WALL_DEPTH / 2.0
			var next := ceilf(ribbon.distances[segment.first] / spacing) * spacing
			for i: int in range(segment.first, segment.last):
				var from := ribbon.distances[i]
				var to := ribbon.distances[i + 1]
				while next >= from and next < to:
					var sample := ribbon.samples[i].interpolate_with(ribbon.samples[i + 1], (next - from) / (to - from))
					for side: float in [-1.0, 1.0]:
						var at := sample * Vector3(side * edge, 0, 0)
						var wall := sample * Vector3(side * (edge - RibbonBuilder.WALL_DEPTH / 2.0), 0, 0)
						if not (_builder.on_shortcut(wall) if ribbon == _builder else _builder.covers(at, 0.4)):
							places.append(Transform3D(sample.basis.rotated(sample.basis.y, 0.0 if side < 0.0 else PI), at))
					next += spacing
	plant(mesh, places, false, 170.0, true)


## Pieux ou consoles sous toute la route quand elle survole l'eau ou le vide. `floor` : altitude du pied.
func piles(mesh: Mesh, every: float, floor: float) -> void:
	var places: Array[Transform3D] = []
	var step := maxi(roundi(every / RibbonBuilder.STEP), 1)
	var reach := mesh.get_aabb().end.x
	for ribbon: RibbonBuilder in _builder.ribbons():
		var narrow := ribbon.segments[0].style.width / _builder.segments[0].style.width # Une autre route a des pieux plus serrés.
		for i: int in range(0, ribbon.samples.size(), step):
			var sample := ribbon.samples[i]
			if sample.basis.y.y < 0.95 or _crosses_below(sample):
				continue
			if ribbon != _builder and (_builder.covers(sample * Vector3(reach * narrow, 0, 0), 0.6) or _builder.covers(sample * Vector3(-reach * narrow, 0, 0), 0.6)):
				continue # Encore collée au tracé, qui a les siens.
			var height := _under(sample, mesh) - floor
			if height < 1.0: # Route posée au fond.
				continue
			places.append(Transform3D(Basis(Vector3.UP, sample.basis.get_euler().y) * Basis.from_scale(Vector3(narrow, height, 1)), Vector3(sample.origin.x, floor, sample.origin.z)))
	plant(mesh, places, false, 260.0, true)


## Altitude sous le tablier où arrêter un pilier : dans un virage relevé, sous le bord le plus bas.
func _under(sample: Transform3D, pillar: Mesh) -> float:
	return sample.origin.y - 0.25 - absf(sample.basis.x.y) * pillar.get_aabb().size.x / 2.0


func _crosses_below(sample: Transform3D) -> bool:
	return _builder.ribbons().any(func(ribbon: RibbonBuilder) -> bool: return ribbon.samples.any(func(other: Transform3D) -> bool:
		return other.origin.y < sample.origin.y - 3.0 and Vector2(other.origin.x - sample.origin.x, other.origin.z - sample.origin.z).length() < 15.0))


## Chant du tablier : une bande verticale sous chaque bord, là où la route n'a pas de bas-côté.
func fascia(color: Color, depth: float, finish: PartMesh.Finish = PartMesh.Finish.MATTE) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	var uv := Vector2((finish + 0.5) / PartMesh.Finish.size(), 0)
	for ribbon: RibbonBuilder in _builder.ribbons():
		for segment: RibbonBuilder.Segment in ribbon.segments:
			if segment.style.antigravity or segment.style.shoulder > 0.0:
				continue
			var edge := segment.style.width / 2.0 + RibbonBuilder.WALL_DEPTH + 0.05
			for side: float in [-1.0, 1.0]:
				var count := segment.last - segment.first + 1
				for i: int in count:
					var sample := ribbon.samples[segment.first + i]
					for point: Array in [[Vector3(side * edge, 0.12, 0), sample.basis.x * side], [Vector3(side * edge, -depth, 0), sample.basis.x * side],
							[Vector3(side * edge, -depth, 0), -sample.basis.y], [Vector3(side * (edge - 1.2), -depth, 0), -sample.basis.y]]:
						tool.set_color(color)
						tool.set_uv(uv)
						tool.set_normal(point[1])
						tool.add_vertex(sample * (point[0] as Vector3))
				for i: int in count - 1:
					for strip: int in [0, 2]:
						var a := base + i * 4 + strip
						var order := [a, a + 4, a + 1, a + 1, a + 4, a + 5] if side > 0.0 else [a, a + 1, a + 4, a + 4, a + 1, a + 5]
						for index: int in order:
							tool.add_index(index)
				base += count * 4
	_add_flat(tool.commit(), _material, Vector3.ZERO)


## Épaisseur de la route en l'air : flancs, liseré et dessous, dos des parois et des plafonds compris. `depths` : route ordinaire, antigravité (m).
func casing(color: Color, band: Color, depths: Vector2, finish: PartMesh.Finish = PartMesh.Finish.MATTE, band_finish: PartMesh.Finish = PartMesh.Finish.METAL) -> void:
	for ribbon: RibbonBuilder in _builder.ribbons():
		for segment: RibbonBuilder.Segment in ribbon.segments:
			if segment.style.shoulder > 0.0 or segment.style.width <= 0.0 or segment.name.is_empty():
				continue
			var depth := depths.y if segment.style.antigravity else depths.x
			var edge := segment.style.width / 2.0 + RibbonBuilder.WALL_DEPTH + 0.05
			# Bandes du profil : [de, à, normale, couleur, matière], côté droit puis dessous.
			var strips: Array[Array] = [[Vector2(edge, -0.08), Vector2(edge + 0.12, -0.2), Vector2(1, 0.3), band, band_finish], [Vector2(edge + 0.12, -0.2), Vector2(edge + 0.12, -0.55), Vector2(1, 0), band, band_finish],
					[Vector2(edge, -0.55), Vector2(edge - 0.5, -depth), Vector2(1, -0.25), color, finish], [Vector2(edge - 0.5, -depth), Vector2(-edge + 0.5, -depth), Vector2(0, -1), color.darkened(0.12), finish]]
			for i: int in 3:
				strips.append([strips[i][0] * Vector2(-1, 1), strips[i][1] * Vector2(-1, 1), strips[i][2] * Vector2(-1, 1), strips[i][3], strips[i][4]])
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i: int in range(segment.first, segment.last, 2):
				var ends: Array[Transform3D] = [ribbon.samples[i], ribbon.samples[mini(i + 2, segment.last)]]
				for strip: Array in strips:
					var a: Vector2 = strip[0]
					var b: Vector2 = strip[1]
					var out: Vector2 = strip[2].normalized()
					var corners: Array[Vector3] = [ends[0] * Vector3(a.x, a.y, 0), ends[0] * Vector3(b.x, b.y, 0), ends[1] * Vector3(b.x, b.y, 0), ends[1] * Vector3(a.x, a.y, 0)]
					var seen := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(ends[0].basis * Vector3(out.x, out.y, 0)) < 0.0
					for k: int in ([0, 1, 2, 0, 2, 3] if seen else [0, 2, 1, 0, 3, 2]):
						tool.set_color(strip[3])
						tool.set_uv(Vector2((strip[4] + 0.5) / PartMesh.Finish.size(), 0))
						tool.set_normal(ends[0 if k < 2 else 1].basis * Vector3(out.x, out.y, 0))
						tool.add_vertex(corners[k])
			for end: int in [segment.first, segment.last]: # Bouts, visibles au bord d'un saut.
				var sample := ribbon.samples[end]
				var out := 1.0 if end == segment.first else -1.0
				var corners: Array[Vector3] = [sample * Vector3(-edge, -0.08, 0), sample * Vector3(edge, -0.08, 0), sample * Vector3(edge - 0.5, -depth, 0), sample * Vector3(-edge + 0.5, -depth, 0)]
				for k: int in ([0, 1, 2, 0, 2, 3] if out > 0.0 else [0, 2, 1, 0, 3, 2]):
					tool.set_color(color)
					tool.set_uv(Vector2((finish + 0.5) / PartMesh.Finish.size(), 0))
					tool.set_normal(sample.basis.z * out)
					tool.add_vertex(corners[k])
			_add_flat(tool.commit(), _material, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Paroi ou tube continu le long d'une section. `profile` : points (écart à l'axe, hauteur) ; UV : (tour, mètres).
func sweep(section: String, profile: PackedVector2Array, material: Material, from: float = 0.0, to: float = 1.0) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := _builder.index_at(section, from)
	var rows := _builder.index_at(section, to) - first + 1
	var center := Vector2.ZERO
	for point: Vector2 in profile:
		center += point / profile.size()
	for i: int in rows:
		var sample := _builder.ribbon_of(section).samples[first + i]
		for j: int in profile.size():
			var out := (profile[j] - center).normalized()
			tool.set_normal(sample.basis * Vector3(out.x, out.y, 0))
			tool.set_uv(Vector2(float(j) / (profile.size() - 1), _builder.ribbon_of(section).distances[first + i]))
			tool.add_vertex(sample * Vector3(profile[j].x, profile[j].y, 0))
	for i: int in rows - 1:
		for j: int in profile.size() - 1:
			var a := i * profile.size() + j
			for index: int in [a, a + 1, a + profile.size(), a + profile.size(), a + 1, a + profile.size() + 1]:
				tool.add_index(index)
	_add_flat(tool.commit(), material, Vector3.ZERO)


## Modèle qui parcourt une boucle fermée à vitesse constante : train, raie, dirigeable. `gap` : écart entre deux copies (m).
func travel(mesh: Mesh, points: Array[Vector3], seconds: float, copies: int = 1, gap: float = 12.0) -> void:
	var path := Path3D.new()
	path.curve = loop_curve(_above_roads(points))
	_parent.add_child(path)
	for i: int in copies:
		var follower := PathFollow3D.new()
		follower.rotation_mode = PathFollow3D.ROTATION_Y
		path.add_child(follower)
		var instance := _moving(mesh)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		follower.add_child(instance)
		var start := fposmod(-i * gap / path.curve.get_baked_length(), 1.0)
		follower.create_tween().set_loops().tween_property(follower, "progress_ratio", start + 1.0, seconds).from(start)


func _moving(mesh: Mesh) -> MeshInstance3D:
	if DecorSculpt.is_model(mesh):
		return sculpt().piece(mesh, Transform3D.IDENTITY)
	var instance := MeshInstance3D.new()
	instance.mesh = _with_lods(mesh)
	instance.material_override = _material
	return instance


static func loop_curve(points: Array[Vector3]) -> Curve3D:
	var curve := Curve3D.new()
	for i: int in points.size() + 1:
		var tangent := (points[(i + 1) % points.size()] - points[posmod(i - 1, points.size())]) / 6.0
		curve.add_point(points[i % points.size()], -tangent, tangent)
	return curve


## Voie ferrée ou poutre suspendue : le parcours de travel(), posé sur des piles qui évitent la route.
func railway(points: Array[Vector3], deck: Callable, pier: Mesh, spacing: float = 24.0) -> void:
	var curve := loop_curve(_above_roads(points))
	var length := curve.get_baked_length()
	var parts := PartMesh.new()
	var count := ceili(length / 8.0)
	var previous := curve.sample_baked(0.0, true)
	for i: int in range(1, count + 1):
		var next := curve.sample_baked(length * i / count, true)
		deck.call(parts, previous, next)
		previous = next
	single(parts.commit(), Transform3D.IDENTITY)
	var places: Array[Transform3D] = []
	for i: int in floori(length / spacing):
		var at := curve.sample_baked(i * spacing, true)
		if _is_free(Vector2(at.x, at.z), 17.0):
			var ahead := curve.sample_baked(fmod(i * spacing + 1.0, length), true) - at
			places.append(Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z)) * Basis.from_scale(Vector3(1, at.y - GROUND, 1)), Vector3(at.x, GROUND, at.z)))
	plant(pier, places, false, 0.0, true)


## Tube translucide suspendu, bouclé, cerclé d'anneaux.
func glass_line(points: Array[Vector3], radius: float, material: Material, ring: Mesh, spacing: float = 26.0) -> void:
	const SIDES := 14
	var curve := loop_curve(_above_roads(points))
	var length := curve.get_baked_length()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := ceili(length / 6.0)
	for i: int in count + 1:
		var frame := curve.sample_baked_with_rotation(length * i / count, true)
		for j: int in SIDES + 1:
			var angle := TAU * j / SIDES
			var out := frame.basis * Vector3(cos(angle), sin(angle), 0)
			tool.set_normal(out)
			tool.set_uv(Vector2(float(j) / SIDES, length * i / count))
			tool.add_vertex(frame.origin + out * radius)
	for i: int in count:
		for j: int in SIDES:
			var a := i * (SIDES + 1) + j
			for index: int in [a, a + 1, a + SIDES + 1, a + SIDES + 1, a + 1, a + SIDES + 2]:
				tool.add_index(index)
	_add_flat(tool.commit(), material, Vector3.ZERO)
	var rings: Array[Transform3D] = []
	for i: int in floori(length / spacing):
		rings.append(curve.sample_baked_with_rotation(i * spacing, true))
	plant(ring, rings, false, 0.0, true)


## Vrai si aucun tracé ni décor n'est à moins de `clearance` mètres, vu de dessus.
func is_free(at: Vector2, clearance: float) -> bool:
	return _is_free(at, clearance)


## Pose au plus une fois par point libre d'une grille : rues, forêts denses, îlots.
func scatter(meshes: Array[Mesh], spacing: float, clearance: float, around: float, scales: Vector2 = Vector2(0.8, 1.25), height: float = 0.0, square: bool = false) -> void:
	var area := _bounds.grow(around)
	var places: Dictionary[int, Array] = {}
	var turn := 0
	var x := area.position.x
	while x < area.end.x:
		var z := area.position.y
		while z < area.end.y:
			var at := Vector2(x, z) + Vector2(_random.randf_range(-0.3, 0.3), _random.randf_range(-0.3, 0.3)) * spacing
			if _is_free(at, clearance):
				var place := _standing(at, _random.randi_range(0, 3) * PI / 2.0 if square else _random.randf() * TAU, _random.randf_range(scales.x, scales.y))
				place.origin.y += height
				if fits(meshes[turn % meshes.size()], place):
					places.get_or_add(turn % meshes.size(), []).append(place)
				turn += _random.randi_range(1, 2)
			z += spacing
		x += spacing
	for index: int in places:
		var list: Array[Transform3D] = []
		list.assign(places[index])
		plant(meshes[index], list, false)


## Modèle qui flotte sur place : ballon, île volante, bateau au mouillage. Rien si une route passe là.
func hover(mesh: Mesh, place: Transform3D, height: float = 1.0, seconds: float = 6.0) -> void:
	if not fits(mesh, place):
		return
	var instance := single(mesh, place)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SunShade.moves(instance)
	var tween := instance.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(instance, "position:y", place.origin.y + height, seconds / 2.0).from(place.origin.y)
	tween.tween_property(instance, "position:y", place.origin.y, seconds / 2.0)


## Modèle qui tourne sur un axe local : roue à aubes, engrenage, hélice.
func spinning(mesh: Mesh, place: Transform3D, axis: Vector3, seconds: float) -> void:
	var pivot := Node3D.new()
	pivot.transform = place
	_parent.add_child(pivot)
	var instance := _moving(mesh)
	pivot.add_child(instance)
	SunShade.moves(instance)
	instance.create_tween().set_loops().tween_property(instance, "rotation", axis.normalized() * TAU, seconds).from(Vector3.ZERO)


## Repère au bord de la route, tourné vers elle : pour composer un ensemble à une place précise.
func beside(section: String, side: float, place: float, height: float = 0.0) -> Transform3D:
	var facing := _facing(section, side, place)
	facing.origin.y += height
	_occupied.append(Vector2(facing.origin.x, facing.origin.z))
	return facing


func center() -> Vector2:
	return _bounds.get_center()


func bounds() -> Rect2:
	return _bounds


## Relief posé hors de la piste : le reste du décor l'évite.
func landform(mesh: Mesh, at: Vector2, size: float, radius: float, yaw: float = 0.0) -> void:
	if not fits(mesh, _standing(at, yaw, size)):
		return
	single(mesh, _standing(at, yaw, size))
	for x: int in range(-5, 6):
		for z: int in range(-5, 6):
			if Vector2(x, z).length() <= 5.0:
				_occupied.append(at + Vector2(x, z) * radius / 5.0)


## Bosquets : `count` groupes de `size` exemplaires dans un rayon de `radius` mètres.
func groves(mesh: Mesh, count: int, size: int, radius: float, clearance: float = 20.0, around: float = 70.0) -> void:
	var area := _bounds.grow(around)
	var places: Array[Transform3D] = []
	for group: int in count:
		var center := Vector2(_random.randf_range(area.position.x, area.end.x), _random.randf_range(area.position.y, area.end.y))
		for i: int in size:
			var at := center + Vector2.from_angle(_random.randf() * TAU) * radius * sqrt(_random.randf())
			var place := _uneven(_standing(at, _random.randf() * TAU, _random.randf_range(0.65, 1.35)))
			if _is_free(at, clearance) and fits(mesh, place):
				places.append(place)
	plant(mesh, places, false) # Trop loin de la route pour que leur ombre compte.


## Petits éléments le long de tout le tracé, des deux côtés, entre `near` et `far` mètres de l'axe.
func border(mesh: Mesh, spacing: float, near: float, far: float, visible_to: float = 0.0) -> void:
	var places: Array[Transform3D] = []
	var step := maxi(roundi(spacing / RibbonBuilder.STEP), 1)
	for i: int in range(_random.randi_range(0, step), _builder.samples.size(), step):
		for side: float in [-1.0, 1.0]:
			var sample := _builder.samples[i]
			var right := Vector2(sample.basis.x.x, sample.basis.x.z).normalized()
			var at := Vector2(sample.origin.x, sample.origin.z) + right * side * _random.randf_range(near, far)
			var place := _uneven(_standing(at, _random.randf() * TAU, _random.randf_range(0.65, 1.4)))
			if _is_free(at, near - 0.6) and fits(mesh, place, 0.2):
				places.append(place)
	plant(mesh, places, false, visible_to)


## Alignement régulier d'un bout à l'autre d'une section : clôture, arbres, panneaux.
## `rail` : fixé à la barrière elle-même.
func line(mesh: Mesh, section: String, side: float, spacing: float, from: float = 0.0, to: float = 1.0, rail: bool = false, variety: Variety = null) -> void:
	along(mesh, section, side, _spread(section, spacing, from, to), 0.0, rail, variety)


## Alignement où plusieurs modèles se succèdent sans ordre ; un modèle cité deux fois revient deux fois plus souvent, null laisse un vide.
func mixed(meshes: Array[Mesh], section: String, side: float, spacing: float, from: float, to: float, variety: Variety) -> void:
	var shares: Dictionary[Mesh, Array] = {}
	var before := -1
	for place: float in _spread(section, spacing, from, to):
		var pick := _luck.randi_range(0, meshes.size() - 1)
		if pick == before: # Le même deux fois de suite : on retire.
			pick = _luck.randi_range(0, meshes.size() - 1)
		before = pick
		if meshes[pick]:
			shares.get_or_add(meshes[pick], []).append(place)
	for mesh: Mesh in shares:
		along(mesh, section, side, Array(shares[mesh], TYPE_FLOAT, "", null), 0.0, false, variety)


func _spread(section: String, spacing: float, from: float, to: float) -> Array[float]:
	var distances := _builder.ribbon_of(section).distances
	var length := absf(distances[_builder.index_at(section, to)] - distances[_builder.index_at(section, from)])
	var places: Array[float] = []
	var count := maxi(floori(length / spacing), 1)
	for i: int in count:
		places.append(lerpf(from, to, (i + 0.5) / count))
	return places


## Garde libre une bande de `reach` mètres de chaque côté d'une section.
func reserve(section: String, reach: float) -> void:
	var segment := _builder.segment_named(section)
	for i: int in range(segment.first, segment.last + 1, 4):
		for side: float in [-reach, reach]:
			var at := _builder.ribbon_of(section).samples[i] * Vector3(side, 0, 0)
			_occupied.append(Vector2(at.x, at.z))


## Piliers sous les parties en hauteur, sauf au-dessus d'une autre portion de piste ou sur un pont.
func supports(bridges: Array[String] = [], pylon: Mesh = SceneryModels.pylon()) -> void:
	var places: Array[Transform3D] = []
	for ribbon: RibbonBuilder in _builder.ribbons():
		for i: int in range(0, ribbon.samples.size(), 14):
			var sample := ribbon.samples[i]
			if sample.origin.y < 2.5 or sample.basis.y.y < 0.95 or _crosses_below(sample):
				continue
			if ribbon.segments.any(func(segment: RibbonBuilder.Segment) -> bool: return segment.first <= i and segment.last >= i and segment.name in bridges):
				continue
			var at := Vector2(sample.origin.x, sample.origin.z)
			var foot := -3.5 if _builder.lakes.any(func(lake: Rect2) -> bool: return lake.has_point(at)) else ground(at)
			if _under(sample, pylon) - foot < 1.5:
				continue
			places.append(Transform3D(Basis(Vector3.UP, sample.basis.get_euler().y) * Basis.from_scale(Vector3(1, _under(sample, pylon) - foot, 1)), Vector3(at.x, foot, at.y)))
	if DecorSculpt.is_model(pylon): # Tronçons entiers empilés, à peine étirés.
		var high := pylon.get_aabb().size.y
		var stacked: Array[Transform3D] = []
		for place: Transform3D in places:
			var count := maxi(roundi(place.basis.y.length() / high), 1)
			for k: int in count:
				stacked.append(Transform3D(place.basis * Basis.from_scale(Vector3(1, 1.0 / (high * count), 1)), place.origin + place.basis.y * k / count))
		places = stacked
	plant(pylon, places, true, 0.0, true)


## Poutres en treillis de chaque côté d'un pont : membrures, montants et diagonales. `height` négatif : sous le tablier.
func truss(section: String, height: float, color: Color, bay: float = 6.0, size: float = 0.45, finish: PartMesh.Finish = PartMesh.Finish.PAINT) -> void:
	var segment := _builder.segment_named(section)
	var parts := PartMesh.new()
	parts.finish = finish
	var count := maxi(roundi((_builder.ribbon_of(section).distances[segment.last] - _builder.ribbon_of(section).distances[segment.first]) / bay), 2)
	for side: float in [-1.0, 1.0]:
		var edge := side * (segment.style.width / 2.0 + segment.style.shoulder + RibbonBuilder.WALL_DEPTH + size)
		var feet: Array[Vector3] = []
		var heads: Array[Vector3] = []
		for i: int in count + 1:
			var sample := _builder.at(section, float(i) / count)
			feet.append(sample * Vector3(edge, -0.2, 0))
			heads.append(feet[-1] + Vector3.UP * height)
		for i: int in count + 1:
			if minf(feet[i].y, feet[mini(i + 1, count)].y) < maxf(1.6, 0.6 - height): # Au ras du sol, la route voisine est plus large.
				continue
			if _in_the_way(heads[i], 0.3) or _in_the_way(heads[mini(i + 1, count)], 0.3): # Une autre route s'y raccorde.
				continue
			ThemeModels.beam(parts, feet[i], heads[i], size, color)
			if i == count:
				break
			ThemeModels.beam(parts, feet[i], feet[i + 1], size * 1.5, color.darkened(0.1))
			ThemeModels.beam(parts, heads[i], heads[i + 1], size * 1.5, color.lightened(0.08))
			var rising := i < count / 2
			ThemeModels.beam(parts, feet[i] if rising else heads[i], heads[i + 1] if rising else feet[i + 1], size * 0.8, color)
	single(parts.commit(), Transform3D.IDENTITY)


## Moulins dont les ailes tournent.
func windmills(section: String, side: float, places: Array[float]) -> void:
	along(SceneryModels.windmill(), section, side, places)
	var sails := SceneryModels.windmill_sails()
	for i: int in places.size():
		var rotor := MeshInstance3D.new()
		rotor.mesh = _with_lods(sails)
		rotor.material_override = _material
		var axis := Node3D.new()
		axis.transform = _facing(section, side, places[i]).translated_local(Vector3(0, 11.4, -3.3))
		axis.add_child(rotor)
		_parent.add_child(axis)
		SunShade.moves(rotor)
		rotor.create_tween().set_loops().tween_property(rotor, "rotation:z", TAU, 11.0 + i * 2.0).from(0.0)


## Exemplaires tournés vers la piste, le long d'une section. `side` en mètres depuis l'axe, positif à droite.
## `variety` : rotation, taille et décalage propres à chaque exemplaire.
func along(mesh: Mesh, section: String, side: float, places: Array[float], height: float = 0.0, rail: bool = false, variety: Variety = null) -> void:
	var transforms: Array[Transform3D] = []
	for place: float in places:
		var facing := _facing(section, side, place)
		facing.origin.y += height
		if variety:
			var varied := variety.vary(facing, _luck)
			facing = varied if fits(mesh, varied) else variety.calm().vary(facing, _luck)
		if not fits(mesh, facing, -0.6 if rail else 1.2):
			continue
		transforms.append(facing)
		_occupied.append(Vector2(facing.origin.x, facing.origin.z))
	plant(mesh, transforms, true, 0.0, rail)


## Exemplaires en cercle autour du circuit : horizon, îles, ballons.
func around(mesh: Mesh, count: int, distance: float, height: float = 0.0, scales: Vector2 = Vector2(0.7, 1.4), base: float = 0.0) -> void:
	var center := _bounds.get_center()
	var radius := _bounds.size.length() / 2.0 + distance
	var transforms: Array[Transform3D] = []
	for i: int in count:
		var angle := TAU * (i + _random.randf_range(-0.3, 0.3)) / count
		var place := _standing(center + Vector2.from_angle(angle) * radius * _random.randf_range(0.9, 1.25), _random.randf() * TAU, _random.randf_range(scales.x, scales.y))
		place.origin.y += base + height * _random.randf_range(0.6, 1.2)
		transforms.append(place)
	plant(mesh, transforms, false)


## Eau libre jusqu'à l'horizon, sous une route sur pilotis ou autour d'un port.
func open_sea(deep: Color, shallow: Color, height: float = -1.42) -> void:
	var sea := _sea_material(deep, shallow)
	var near := _bounds.grow(90.0) # Vraies vagues autour du circuit ; au-delà, elles ne sont plus que dessinées.
	_add_flat(WaterSheet.build(_builder.carve(near), height, WaterSheet.inside([near], 60.0), 4.0), sea, Vector3.ZERO)
	_plane(sea, height, [near])


## Mer de nuages, loin sous la route.
func cloud_floor(light: Color, shade: Color, height: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/cloud_floor.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("light_color", light)
	material.set_shader_parameter("shade_color", shade)
	_plane(material, height)


## Prairie jusqu'à l'horizon.
func meadow() -> void:
	_plane(_builder.ground_material(_builder.offroad_color), -0.7)


## Île au contour irrégulier, lagon et pleine mer. `margin` : plage (m) au-delà du tracé ; `beach` : couleur du rivage.
func island(margin: float, beach: Color = _builder.offroad_color, deep: Color = Color(0.04, 0.4, 0.62), shallow: Color = Color(0.2, 0.78, 0.78)) -> void:
	_beach = margin
	var sand := _builder.ground_material(beach)
	sand.set_shader_parameter("wet_below", -1.35)
	_builder.blend_shore(sand, GROUND - 0.2)
	_disc(margin, 0.9, GROUND + 0.02, _builder.ground_material(_builder.offroad_color))
	_ring_mesh(margin, [Vector2(0.9, GROUND + 0.02), Vector2(0.96, -0.9), Vector2(1.03, -2.4)], sand)
	var rows: Array[Vector2] = []
	for k: int in 25:
		rows.append(Vector2(lerpf(0.97, 1.45, k / 24.0), -1.3))
	_ring_mesh(margin, rows, _sea_material(deep, shallow), 480)
	_plane(_sea_material(deep, shallow), -2.3) # Sous le creux des vagues du lagon.


## Point du rivage dans une direction, tourné vers le large.
func shore(mesh: Mesh, margin: float, angles: Array[float]) -> void:
	var transforms: Array[Transform3D] = []
	for degrees: float in angles:
		var angle := deg_to_rad(degrees)
		var out := Vector2.from_angle(angle)
		var at := _bounds.get_center() + out * _shore_radius(angle, margin) * 0.93
		transforms.append(Transform3D(Basis.looking_at(Vector3(out.x, 0, out.y)), Vector3(at.x, GROUND - 0.6, at.y)))
	plant(mesh, transforms)


func _shore_radius(angle: float, margin: float) -> float:
	var half := _bounds.size / 2.0
	var ellipse := (half.x * half.y * 2.0) / Vector2(half.y * cos(angle), half.x * sin(angle)).length() / sqrt(2.0)
	return ellipse + margin * (1.0 + 0.16 * sin(angle * 3.0 + 1.0) + 0.1 * sin(angle * 7.0) + 0.06 * sin(angle * 11.0 + 2.0))


## Intérieur de l'île, percé là où la piste s'enfonce.
func _disc(margin: float, part: float, height: float, material: Material) -> void:
	const SIDES := 96
	var center := _bounds.get_center()
	var shape: PackedVector2Array = []
	for j: int in SIDES:
		var angle := TAU * j / SIDES
		shape.append(center + Vector2.from_angle(angle) * _shore_radius(angle, margin) * part)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for piece: Rect2 in _builder.carve(_bounds.grow(margin * 3.0 + _bounds.size.length() * 0.2)): # L'ellipse déborde du rectangle.
		var corners: PackedVector2Array = [piece.position, Vector2(piece.end.x, piece.position.y), piece.end, Vector2(piece.position.x, piece.end.y)]
		for part_shape: PackedVector2Array in Geometry2D.intersect_polygons(shape, corners):
			var indices := Geometry2D.triangulate_polygon(part_shape)
			if not indices.is_empty() and not _faces_up(part_shape, indices):
				indices.reverse()
			for index: int in indices:
				tool.add_vertex(Vector3(part_shape[index].x, height, part_shape[index].y))
	_add_flat(tool.commit(), material, Vector3.ZERO)


## Godot affiche les triangles horaires ; (x, z) vu de dessus garde le sens de (x, y) à l'écran.
func _faces_up(points: PackedVector2Array, indices: PackedInt32Array) -> bool:
	var a := points[indices[0]]
	return (points[indices[1]] - a).cross(points[indices[2]] - a) > 0.0


## Anneaux concentriques suivant le rivage. `profile` : (fraction du rayon, altitude).
func _ring_mesh(margin: float, profile: Array[Vector2], material: Material, sides: int = 96) -> void:
	var center := _bounds.get_center()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in profile.size():
		for j: int in sides + 1:
			var angle := TAU * j / sides
			var at := center + Vector2.from_angle(angle) * _shore_radius(angle, margin) * profile[k].x
			tool.set_normal(Vector3.UP)
			var out := inverse_lerp(profile[0].x, profile[-1].x, profile[k].x)
			tool.set_uv2(Vector2(out, smoothstep(0.03, 0.2, out) * smoothstep(1.0, 0.85, out))) # y : part de la houle, voir sea.gdshader.
			tool.add_vertex(Vector3(at.x, profile[k].y, at.y))
	for k: int in profile.size() - 1:
		for j: int in sides:
			var a := k * (sides + 1) + j
			var b := a + sides + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	_add_flat(tool.commit(), material, Vector3.ZERO)


func _sea_material(deep: Color, shallow: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/sea.gdshader")
	material.render_priority = 5 # Après la côte qui la cache, voir KartSculpt.DRAW_ORDER.
	material.set_shader_parameter("deep_color", deep)
	material.set_shader_parameter("shallow_color", shallow)
	material.set_shader_parameter("ripples", preload("res://tracks/grain.tres"))
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	return material


func _plane(material: Material, height: float, holes: Array[Rect2] = []) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Rect2 in _builder.carve(Rect2(_bounds.get_center(), Vector2.ZERO).grow(2500.0), _builder.trenches + _builder.lakes + holes):
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			var at := piece.position + piece.size * corner
			tool.set_normal(Vector3.UP)
			tool.set_uv2(Vector2(1, 0))
			tool.add_vertex(Vector3(at.x, height, at.y))
	_add_flat(tool.commit(), material, Vector3.ZERO)


func _add_flat(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	_parent.add_child(instance)
	return instance


## Panneaux fléchés derrière le rail extérieur d'un virage. `turn` : +1 à droite, -1 à gauche.
func turn_signs(section: String, turn: float) -> void:
	along(turn_arrows[int(turn > 0.0)] if turn_arrows else SceneryModels.chevron(turn, Color(0.85, 0.12, 0.1), Color.WHITE), section, -turn * 14.5, [0.25, 0.4, 0.55, 0.7])


## Grande pancarte en bois dans le coin entre la route et chaque raccourci, face au pilote.
func shortcut_signs() -> void:
	for shortcut: RibbonBuilder.Cut in _builder.shortcuts:
		var path := shortcut.path.samples
		var sign := shortcut_arrows[int(shortcut.side > 0.0)] if shortcut_arrows else SceneryModels.chevron(shortcut.side, Color(0.45, 0.28, 0.13), Color(1.0, 0.85, 0.3))
		var facing := Basis.looking_at(_builder.samples[shortcut.first].basis.z).scaled(Vector3.ONE * 1.5)
		for i: int in range(path.size() / 4, path.size() * 2 / 3): # Là où le coin est assez large pour elle.
			var on_road := _builder.samples[shortcut.main_index(i)] * Vector3(shortcut.side * 13.0, 0, 0)
			var origin := path[i].origin.lerp(on_road, 0.5)
			origin.y = ground(Vector2(origin.x, origin.z))
			if fits(sign, Transform3D(facing, origin), 0.4):
				plant(sign, [Transform3D(facing, origin)] as Array[Transform3D])
				break


func _facing(section: String, side: float, place: float) -> Transform3D:
	var sample := _builder.at(section, place)
	var right := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
	var origin := sample.origin + right * side
	origin.y = ground(Vector2(origin.x, origin.z))
	return Transform3D(Basis.looking_at(-right * signf(side)), origin)


func _occupy(samples: Array[Transform3D]) -> void:
	for i: int in range(0, samples.size(), 4):
		_occupied.append(Vector2(samples[i].origin.x, samples[i].origin.z))


func _is_free(at: Vector2, clearance: float) -> bool:
	var from_center := at - _bounds.get_center()
	if _beach > 0.0 and from_center.length() > _shore_radius(from_center.angle(), _beach) * 0.88:
		return false
	for hole: Rect2 in _builder.trenches + _builder.lakes:
		if hole.grow(3.0).has_point(at):
			return false
	for point: Vector2 in _occupied:
		if point.distance_squared_to(at) < clearance * clearance:
			return false
	return true


func _standing(at: Vector2, yaw: float, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(at.x, ground(at), at.y))


## Un peu plus haut ou plus trapu que son voisin.
func _uneven(place: Transform3D) -> Transform3D:
	var high := _luck.randf_range(0.86, 1.18)
	return place.scaled_local(Vector3(_luck.randf_range(0.92, 1.08), high, _luck.randf_range(0.92, 1.08)))


func _with_lods(mesh: Mesh) -> Mesh:
	if mesh not in _detailed:
		_detailed[mesh] = PartMesh.with_lods(mesh)
	return _detailed[mesh]


## `visible_to` : distance (m) au-delà de laquelle les petits éléments disparaissent ; 0 = toujours visibles.
## `rail` : pièces de la route elle-même (poteaux, cerceaux, pieux), que les tests contrôlent autrement.
func plant(mesh: Mesh, places: Array[Transform3D], shadows: bool = true, visible_to: float = 0.0, rail: bool = false) -> void:
	if DecorSculpt.is_model(mesh):
		sculpt().plant_model(mesh, places, visible_to, shadows, rail)
		return
	var cells: Dictionary[Vector2i, Array] = {}
	for place: Transform3D in places:
		var cell := Vector2i((Vector2(place.origin.x, place.origin.z) / CELL).floor())
		cells.get_or_add(cell, []).append(place)
	for cell: Vector2i in cells:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = _with_lods(mesh)
		multimesh.instance_count = cells[cell].size()
		for i: int in multimesh.instance_count:
			multimesh.set_instance_transform(i, cells[cell][i])
			var tint := _random.randf_range(0.9, 1.05)
			multimesh.set_instance_color(i, Color(tint * _random.randf_range(0.97, 1.03), tint, tint * _random.randf_range(0.94, 1.03)))
		var instance := MultiMeshInstance3D.new()
		instance.set_meta(&"places", cells[cell]) # Sans affichage, un MultiMesh ne retient pas ses positions (tests).
		instance.set_meta(&"rail", rail)
		instance.multimesh = multimesh
		instance.material_override = _material
		instance.visibility_range_end = visible_to
		if not shadows:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parent.add_child(instance)
