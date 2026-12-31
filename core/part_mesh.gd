class_name PartMesh
extends RefCounted
## Fusionne des pièces colorées en un seul mesh : un appel de rendu au lieu de dizaines.
## Les surfaces lisses (loft, tube, lathe, arch) sont des suites d'anneaux reliés par skin().

## Matière des pièces ajoutées ensuite. Lue par material(true) ; sans effet avec material().
## Les cinq dernières, animées, n'existent que dans le décor (scenery.gdshader) : fenêtres allumées, glace, cristal
## parcouru d'éclairs, eau qui tombe, métal en fusion.
enum Finish { MATTE, PAINT, METAL, LAMP, STOP, FACADE, ICE, BOLT, FLOW, MOLTEN }
const ROUGHNESS: Array[float] = [0.8, 0.38, 0.22, 0.25, 0.25, 0.6, 0.15, 0.15, 0.3, 0.6]
const METALLIC: Array[float] = [0.0, 0.0, 0.85, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## Couche de vernis, qui reflète le ciel par-dessus la couleur.
const VARNISH: Array[float] = [0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 1.0, 0.0, 0.0]
const GLOW: Array[Color] = [Color.BLACK, Color.BLACK, Color.BLACK, Color(0.55, 0.5, 0.36), Color(0.75, 0.03, 0.02),
	Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK, Color(0.9, 0.35, 0.05)]

var finish: Finish = Finish.MATTE
## Assombrit le bas de chaque pièce ajoutée ensuite (0 à 1) : fausse ombre propre.
var shade: float = 0.0
## Balancement au vent en mètres, lu par scenery.gdshader ; négatif : saut vertical.
var sway: float = 0.0

## Os de chaque anneau des pièces ajoutées ensuite, une seule valeur pour une pièce rigide ; 6,3 = 70 % de l'os 6 et 30 % du 7.
## Vide : mesh sans squelette. À fixer avant la première pièce : le format doit rester commun.
var bones: PackedFloat32Array = []

var _tool := SurfaceTool.new()


func add(mesh: PrimitiveMesh, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> PartMesh:
	return _append(mesh.get_mesh_arrays(), color, at, turn)


func box(size: Vector3, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> PartMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(mesh, at, color, turn)


func cylinder(bottom: float, top: float, height: float, at: Vector3, color: Color, turn: Vector3 = Vector3.ZERO, sides: int = 7) -> PartMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return add(mesh, at, color, turn)


func sphere(radius: float, height: float, at: Vector3, color: Color, sides: int = 8) -> PartMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = sides / 2
	return add(mesh, at, color)


## Coque galbée le long de Z. Chaque section : [z, y, demi-largeur, demi-hauteur].
## `square` : 2 = ellipse, 5 et plus = presque rectangulaire.
func loft(sections: Array, color: Color, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO, square: float = 2.8, sides: int = 14, steps: int = 2) -> PartMesh:
	var rings: Array[PackedVector3Array] = []
	for i: int in sections.size():
		for step: int in (steps if i < sections.size() - 1 else 1):
			var s: Array[float] = []
			for k: int in 4:
				s.append(cubic_interpolate(sections[i][k], sections[mini(i + 1, sections.size() - 1)][k],
						sections[maxi(i - 1, 0)][k], sections[mini(i + 2, sections.size() - 1)][k], float(step) / steps))
			var ring: PackedVector3Array = []
			for j: int in sides:
				var point := _oval(TAU * (j + 0.5) / sides, s[2], s[3], square)
				ring.append(Vector3(point.x, s[1] + point.y, s[0]))
			rings.append(ring)
	return skin(_capped(rings), color, at, turn)


## Tube lisse passant par tous les points.
func tube(points: Array[Vector3], radius: float, color: Color, sides: int = 7, steps: int = 3) -> PartMesh:
	var path: Array[Vector3] = []
	var last := points.size() - 1
	for i: int in last:
		for step: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, last)], float(step) / steps))
	path.append(points[last])
	var rings: Array[PackedVector3Array] = []
	var side := Vector3.ZERO
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		side = (side - along * side.dot(along)).normalized() # Transporte le repère sans le vriller.
		var up := along.cross(side)
		var ring: PackedVector3Array = []
		for j: int in sides:
			ring.append(path[i] + (side * cos(TAU * j / sides) + up * sin(TAU * j / sides)) * radius)
		rings.append(ring)
	return skin(_capped(rings), color)


## Pièce tournée autour de X. `profile` : (x, rayon), de gauche à droite ; un point doublé marque une arête.
func lathe(profile: PackedVector2Array, color: Color, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO, sides: int = 20) -> PartMesh:
	var rings: Array[PackedVector3Array] = []
	for point: Vector2 in profile:
		var ring: PackedVector3Array = []
		for j: int in sides:
			ring.append(Vector3(point.x, point.y * cos(TAU * j / sides), point.y * sin(TAU * j / sides)))
		rings.append(ring)
	return skin(rings, color, at, turn)


## Anneau d'axe X.
func torus(radius: float, thickness: float, color: Color, at: Vector3, turn: Vector3 = Vector3.ZERO, sides: int = 16) -> PartMesh:
	var profile: PackedVector2Array = []
	for i: int in 7:
		profile.append(Vector2(0, radius) + Vector2.from_angle(PI * 1.5 - TAU * i / 6.0) * thickness)
	return lathe(profile, color, at, turn, sides)


## Bande cintrée dans le plan YZ (garde-boue, visière). Angles en degrés : 0 devant, 90 en haut, 180 derrière.
func arch(at: Vector3, radius: float, width: float, thickness: float, from: float, to: float, color: Color, turn: Vector3 = Vector3.ZERO, steps: int = 8) -> PartMesh:
	var rings: Array[PackedVector3Array] = []
	for i: int in steps + 1:
		var angle := deg_to_rad(lerpf(from, to, float(i) / steps))
		var out := Vector3(0, sin(angle), -cos(angle))
		var ring: PackedVector3Array = []
		for j: int in 10:
			var point := _oval(TAU * (j + 0.5) / 10.0, width / 2.0, thickness / 2.0, 4.0)
			ring.append(Vector3(point.x, 0, 0) + out * (radius + point.y))
		rings.append(ring)
	return skin(_capped(rings), color, at, turn)


## Boule irrégulière : feuillage, rocher, colline. `size` : demi-axes ; `bump` : relief de 0 à 0,3.
func blob(size: Vector3, at: Vector3, color: Color, bump: float = 0.1, sides: int = 9, rows: int = 5, variant: float = 0.0) -> PartMesh:
	var rings: Array[PackedVector3Array] = []
	for i: int in rows + 1:
		var tilt := PI * (float(i) / rows - 0.5)
		var ring: PackedVector3Array = []
		for j: int in sides:
			var angle := TAU * j / sides
			var out := Vector3(cos(angle) * cos(tilt), sin(tilt), -sin(angle) * cos(tilt))
			var relief := 1.0 + bump * (sin(angle * 3.0 + tilt * 2.0 + variant) + 0.6 * sin(angle * 2.0 - tilt * 4.0 + variant * 2.3)) * cos(tilt)
			ring.append(out * size * relief)
		rings.append(ring)
	return skin(rings, color, at)


## Ajoute une pièce déjà composée, avec ses couleurs.
func join(mesh: Mesh, place: Transform3D) -> PartMesh:
	_tool.append_from(mesh, 0, place)
	return self


func commit() -> ArrayMesh:
	return _tool.commit()


## Ajoute des niveaux de détail à un modèle : au loin, Godot dessine moins de triangles sans que cela se voie.
static func with_lods(mesh: Mesh) -> ArrayMesh:
	var importer := ImporterMesh.new()
	for surface: int in mesh.get_surface_count():
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(surface), [], {}, mesh.surface_get_material(surface),
				"", (mesh as ArrayMesh).surface_get_format(surface) if mesh is ArrayMesh else 0)
	importer.generate_lods(60.0, 25.0, [])
	return importer.get_mesh()


## Aspect, vernis et lueur de chaque Finish, partagés par tous les matériaux : une colonne de pixels par matière, désignée par l'UV.
static var _finishes: Array[ImageTexture] = []


## `finishes` : applique la matière de chaque pièce au lieu d'un aspect mat uniforme.
static func material(finishes: bool = false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.vertex_color_use_as_albedo = true
	result.vertex_color_is_srgb = true
	result.roughness = 0.8
	if finishes:
		if _finishes.is_empty():
			_finishes = _finish_textures()
		result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		result.roughness = 1.0
		result.roughness_texture = _finishes[0]
		result.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		result.metallic = 1.0
		result.metallic_texture = _finishes[0]
		result.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		result.clearcoat_enabled = true
		result.clearcoat = 1.0
		result.clearcoat_roughness = 0.06
		result.clearcoat_texture = _finishes[1]
		# Liseré clair : détache les karts du bitume.
		result.rim_enabled = true
		result.rim = 0.15
		result.rim_tint = 0.4
		result.emission_enabled = true
		result.emission_texture = _finishes[2]
	return result


static func _finish_textures() -> Array[ImageTexture]:
	var surface := Image.create_empty(Finish.size(), 1, false, Image.FORMAT_RGB8)
	var varnish := Image.create_empty(Finish.size(), 1, false, Image.FORMAT_RGB8)
	var glow := Image.create_empty(Finish.size(), 1, false, Image.FORMAT_RGB8)
	for i: int in Finish.size():
		surface.set_pixel(i, 0, Color(0, ROUGHNESS[i], METALLIC[i]))
		varnish.set_pixel(i, 0, Color(VARNISH[i], 1.0, 0))
		glow.set_pixel(i, 0, GLOW[i])
	return [ImageTexture.create_from_image(surface), ImageTexture.create_from_image(varnish), ImageTexture.create_from_image(glow)]


static func _oval(angle: float, half_width: float, half_height: float, square: float) -> Vector2:
	var x := cos(angle)
	var y := sin(angle)
	return Vector2(signf(x) * pow(absf(x), 2.0 / square) * half_width, signf(y) * pow(absf(y), 2.0 / square) * half_height)


## Ferme les deux bouts par une face plate à arête vive.
static func _capped(rings: Array[PackedVector3Array]) -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = rings.duplicate()
	for end: int in 2:
		var ring := rings[0] if end == 0 else rings[-1]
		var center := Vector3.ZERO
		for point: Vector3 in ring:
			center += point / ring.size()
		var tip: PackedVector3Array = []
		tip.resize(ring.size())
		tip.fill(center)
		if end == 0:
			result.push_front(ring)
			result.push_front(tip)
		else:
			result.append(ring)
			result.append(tip)
	return result


## Relie des anneaux de même taille. Deux anneaux confondus gardent des normales distinctes : arête vive.
func skin(rings: Array[PackedVector3Array], color: Color, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO) -> PartMesh:
	var count := rings[0].size()
	var vertices: PackedVector3Array = []
	for ring: PackedVector3Array in rings:
		vertices.append_array(ring)
	var normals: PackedVector3Array = []
	normals.resize(vertices.size())
	var indices: PackedInt32Array = []
	for i: int in rings.size() - 1:
		for j: int in count:
			var a := i * count + j
			var b := i * count + (j + 1) % count
			var c := a + count
			var d := b + count
			var normal := (vertices[d] - vertices[a]).cross(vertices[c] - vertices[b])
			if normal.length_squared() < 1e-14:
				continue
			for corner: int in [a, b, c, d]:
				normals[corner] += normal
			if vertices[a] != vertices[b]:
				indices.append_array([a, c, b])
			if vertices[c] != vertices[d]:
				indices.append_array([b, c, d])
	for i: int in normals.size():
		normals[i] = normals[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return _append(arrays, color, at, turn)


func _append(arrays: Array, color: Color, at: Vector3, turn: Vector3) -> PartMesh:
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var colors: PackedColorArray = []
	colors.resize(count)
	colors.fill(color)
	if shade > 0.0:
		var basis := Basis.from_euler(turn)
		var heights: PackedFloat32Array = []
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			heights.append((basis * vertex).y)
		var sorted := heights.duplicate()
		sorted.sort()
		for i: int in count:
			colors[i] = color.darkened(shade * (1.0 - inverse_lerp(sorted[0], sorted[-1] + 0.001, heights[i])))
	var uvs: PackedVector2Array = []
	uvs.resize(count)
	uvs.fill(Vector2((finish + 0.5) / Finish.size(), sway))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if not bones.is_empty():
		var indices: PackedInt32Array = []
		var weights: PackedFloat32Array = []
		for i: int in count:
			var bone := bones[i * bones.size() / count]
			indices.append_array([floori(bone), ceili(bone), 0, 0])
			weights.append_array([1.0 - fmod(bone, 1.0), fmod(bone, 1.0), 0.0, 0.0])
		arrays[Mesh.ARRAY_BONES] = indices
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_TANGENT] = null # Inutile sans relief, et le format doit rester commun.
	var part := ArrayMesh.new()
	part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_tool.append_from(part, 0, Transform3D(Basis.from_euler(turn), at))
	return self
