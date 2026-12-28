class_name Landmarks
extends RefCounted
## Ouvrages d'art posés sur le tracé : lacs, tranchées inondées, ponts et tunnels. Visuels seulement ;
## la route et ses barrières (RibbonBuilder) suffisent à retenir les karts.

const GROUND := RibbonBuilder.GROUND
## Surface et fond des lacs (m).
const WATER := -1.3
const BED := -3.4
## Largeur de la berge en pente (m).
const BANK := 5.0
const STONE := Color(0.72, 0.68, 0.6)
const TUNNEL_HEIGHT := 7.5

var _parent: Node3D
var _builder: RibbonBuilder
var _scenery: Scenery


func _init(parent: Node3D, builder: RibbonBuilder, scenery: Scenery) -> void:
	_parent = parent
	_builder = builder
	_scenery = scenery


## Fond, berges et surface de tous les lacs et de toutes les tranchées du tracé.
func water(color: Color = Color(0.08, 0.5, 0.68)) -> void:
	for lake: Rect2 in _builder.lakes:
		_lake_bed(lake)
	var tool := _begin()
	for i: int in _builder.lakes.size(): # Deux lacs qui se recouvrent n'ont qu'une surface.
		for piece: Rect2 in _builder.carve(_builder.lakes[i], _builder.lakes.slice(0, i)):
			_flat(tool, piece, WATER)
	for trench: Rect2 in _builder.trenches:
		for piece: Rect2 in _builder.carve(trench, _builder.lakes):
			_flat(tool, piece, WATER)
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/water_surface.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("water_color", color)
	_place(tool, material, false)


## Parois d'une section creusée avec la même marge, et fond de chaque côté de la route.
func trench(section: String, margin: float, color: Color) -> void:
	var segment := _builder.segment_named(section)
	var inner := segment.style.width / 2.0 + RibbonBuilder.WALL_DEPTH
	var outer := inner + margin
	var stone := _begin()
	var bed := _begin()
	var samples := _builder.buried(section)
	for side: float in [-1.0, 1.0]:
		for i: int in samples.size() - 1:
			var corners: Array[Vector3] = []
			var along := i * RibbonBuilder.STEP
			for k: int in 2:
				var sample := samples[i + k]
				var low := sample * Vector3(side * outer, -0.3, 0)
				var high := Vector3(low.x, maxf(_terrain(low, side * sample.basis.x), low.y), low.z)
				corners.append_array([low, high, high + sample.basis.x * side * 1.2 + Vector3.UP * 0.05])
				if margin > 0.0 and k == 0:
					var next := samples[i + 1]
					_quad(bed, [sample * Vector3(side * inner, -0.05, 0), next * Vector3(side * inner, -0.05, 0), sample * Vector3(side * outer, -0.05, 0), next * Vector3(side * outer, -0.05, 0)],
							Vector3.UP, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
			var heights := [corners[0].y, corners[1].y, corners[3].y, corners[4].y]
			_quad(stone, [corners[0], corners[3], corners[1], corners[4]], samples[i].basis.x * -side,
					[Vector2(along, heights[0]), Vector2(along + RibbonBuilder.STEP, heights[2]), Vector2(along, heights[1]), Vector2(along + RibbonBuilder.STEP, heights[3])])
			_quad(stone, [corners[1], corners[4], corners[2], corners[5]], Vector3.UP,
					[Vector2(along, 0.2), Vector2(along + RibbonBuilder.STEP, 0.2), Vector2(along, 0.7), Vector2(along + RibbonBuilder.STEP, 0.7)])
	_place(stone, _stone(color), false)
	if margin > 0.0:
		_place(bed, _builder.ground_material(_builder.offroad_color.darkened(0.1)), false)


## Coraux et algues sur le fond, entre la barrière et la paroi.
func reef(section: String, margin: float, meshes: Array[Mesh]) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var half := _builder.segment_named(section).style.width / 2.0
	var samples := _builder.buried(section)
	for k: int in meshes.size():
		var places: Array[Transform3D] = []
		var size := meshes[k].get_aabb().size
		var near := half + 1.2 + Vector2(size.x, size.z).length() * 0.6
		for i: int in range(k, samples.size(), meshes.size() + 1):
			for side: float in [-1.0, 1.0]:
				var at := samples[i] * Vector3(side * random.randf_range(near, maxf(half + margin - 1.0, near)), -0.1, 0)
				places.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.7, 1.3)), at))
		_scenery.plant(meshes[k], places, false, 160.0)


## Pont de pierre à arches sous une section bombée.
func stone_bridge(section: String, color: Color = STONE) -> void:
	const PIER := 3.0
	const DECK := 1.0
	const FINE := 3
	var segment := _builder.segment_named(section)
	var half := segment.style.width / 2.0 + RibbonBuilder.WALL_DEPTH
	var length := _builder.distances[segment.last] - _builder.distances[segment.first]
	var span := length / roundf(length / 15.0)
	var tool := _begin()
	var count := (segment.last - segment.first) * FINE
	var previous: Array[Vector3] = []
	var previous_along := 0.0
	for i: int in count + 1:
		var index := mini(segment.first + i / FINE, segment.last - 1)
		var sample := _builder.samples[index].interpolate_with(_builder.samples[index + 1], float(i) / FINE - (index - segment.first))
		var along := length * i / count
		var ground := _terrain(sample.origin) - 0.4
		var low := ground
		var reach := absf(fposmod(along / span, 1.0) - 0.5) * span / ((span - PIER) / 2.0)
		if reach < 1.0: # Dans l'ouverture : voûte en demi-ellipse.
			var spring := maxf(ground, sample.origin.y - DECK - 6.0)
			low = maxf(ground, lerpf(spring, sample.origin.y - DECK, sqrt(1.0 - reach * reach)))
		var top := sample.origin.y - 0.02
		var row: Array[Vector3] = []
		for side: float in [-half, half]:
			var at := sample * Vector3(side, 0, 0)
			row.append_array([Vector3(at.x, minf(low, top), at.z), Vector3(at.x, top, at.z)])
		if i > 0:
			for face: int in 2:
				var out := sample.basis.x * (1.0 if face == 1 else -1.0)
				var a := face * 2
				_quad(tool, [previous[a], row[a], previous[a + 1], row[a + 1]], out,
						[Vector2(previous_along, previous[a].y), Vector2(along, row[a].y), Vector2(previous_along, previous[a + 1].y), Vector2(along, row[a + 1].y)])
			_quad(tool, [previous[0], row[0], previous[2], row[2]], Vector3.DOWN,
					[Vector2(previous_along, 0), Vector2(along, 0), Vector2(previous_along, half * 2.0), Vector2(along, half * 2.0)])
		previous = row
		previous_along = along
	_place(tool, _stone(color))


## Quai pavé, au ras du sol ; purement visuel.
func quay(area: Rect2, color: Color = STONE) -> void:
	var tool := _begin()
	var a := area.position
	var b := area.end
	var height := GROUND + 0.04
	_quad(tool, [Vector3(a.x, height, a.y), Vector3(b.x, height, a.y), Vector3(a.x, height, b.y), Vector3(b.x, height, b.y)], Vector3.UP,
			[a, Vector2(b.x, a.y), Vector2(a.x, b.y), b])
	_quad(tool, [Vector3(b.x, BED, a.y), Vector3(b.x, BED, b.y), Vector3(b.x, height, a.y), Vector3(b.x, height, b.y)], Vector3.RIGHT,
			[Vector2(a.y, BED), Vector2(b.y, BED), Vector2(a.y, height), Vector2(b.y, height)])
	var paving := _stone(color)
	paving.set_shader_parameter("fringe", Vector4(a.x, a.y, b.x, b.y)) # L'herbe gagne les dalles, sauf côté eau.
	paving.set_shader_parameter("turf_color", _builder.offroad_color)
	paving.set_shader_parameter("turf_dry", _builder.patch_color)
	_place(tool, paving, false)


## Aqueduc en travers de la route : une grande arche au-dessus de la chaussée, deux petites de chaque côté. Sans collision.
func aqueduct(section: String, place: float, color: Color = STONE) -> void:
	const TOP := 15.0
	const DEPTH := 4.6
	const PIER := 3.4
	const FINE := 0.5
	var sample := _builder.at(section, place)
	var frame := Transform3D(Basis.looking_at(-Vector3(sample.basis.z.x, 0, sample.basis.z.z).normalized()), Vector3(sample.origin.x, 0, sample.origin.z))
	var main := _builder.segment_named(section).style.width / 2.0 + _builder.segment_named(section).style.shoulder + 1.6
	# Arches : centre, demi-ouverture, hauteur de la clé.
	var arches: Array[Vector3] = [Vector3(0, main, 12.8)]
	var piers: Array[float] = []
	for side: float in [-1.0, 1.0]:
		piers.append(side * (main + PIER / 2.0))
		for i: int in 2:
			arches.append(Vector3(side * (main + PIER + 5.0 + i * (10.0 + PIER * 0.8)), 5.0, 10.5))
	var half := main + PIER * 2.6 + 20.0
	var tool := _begin()
	var previous: Array[Vector3] = []
	var count := ceili(half * 2.0 / FINE)
	for i: int in count + 1:
		var x := lerpf(-half, half, float(i) / count)
		var ground := _terrain(frame * Vector3(x, 0, 0)) - 0.5
		var low := ground
		for arch: Vector3 in arches:
			var reach := absf(x - arch.x) / arch.y
			if reach < 1.0:
				var spring := arch.z - minf(arch.y, 8.5)
				low = maxf(ground, lerpf(spring, arch.z, sqrt(1.0 - reach * reach))) if reach < 0.985 else ground
		var row: Array[Vector3] = []
		for face: float in [-1.0, 1.0]:
			row.append_array([frame * Vector3(x, low, face * DEPTH / 2.0), frame * Vector3(x, TOP, face * DEPTH / 2.0)])
		if i > 0:
			var from := x - half * 2.0 / count
			for face: int in 2:
				var a := face * 2
				_quad(tool, [previous[a], row[a], previous[a + 1], row[a + 1]], frame.basis.z * (face * 2.0 - 1.0),
						[Vector2(from, previous[a].y), Vector2(x, row[a].y), Vector2(from, TOP), Vector2(x, TOP)])
			_quad(tool, [previous[0], row[0], previous[2], row[2]], Vector3.DOWN,
					[Vector2(from + previous[0].y, 0), Vector2(x + row[0].y, 0), Vector2(from + previous[0].y, DEPTH), Vector2(x + row[0].y, DEPTH)])
			_quad(tool, [previous[1], row[1], previous[3], row[3]], Vector3.UP,
					[Vector2(from, 0), Vector2(x, 0), Vector2(from, DEPTH), Vector2(x, DEPTH)])
		previous = row
	_place(tool, _stone(color))
	_scenery.single(RivieraModels.aqueduct_trim(half, TOP, DEPTH, piers), frame)


## Pont suspendu : deux pylônes, câbles porteurs et suspentes, tablier mince.
func suspension_bridge(section: String, color: Color) -> void:
	const TOWER := 13.0
	var segment := _builder.segment_named(section)
	var half := segment.style.width / 2.0 + 0.9
	var parts := PartMesh.new()
	parts.finish = PartMesh.Finish.PAINT
	var towers: Array[float] = [0.24, 0.76]
	for place: float in towers:
		var sample := _builder.at(section, place)
		var floor_height := _terrain(sample.origin) - 0.5
		for side: float in [-half, half]:
			var at := sample * Vector3(side, 0, 0)
			var height := sample.origin.y + TOWER - floor_height
			parts.box(Vector3(1.3, height, 1.6), Vector3(at.x, floor_height + height / 2.0, at.z), color, sample.basis.get_euler())
			parts.box(Vector3(1.7, 0.7, 2.0), Vector3(at.x, floor_height + height, at.z), color.lightened(0.4), sample.basis.get_euler())
		for level: float in [7.5, TOWER - 1.6]:
			parts.box(Vector3(half * 2.0, 0.9, 0.9), sample.origin + Vector3.UP * level, color, sample.basis.get_euler())
	var count := segment.last - segment.first
	for side: float in [-half, half]:
		var cable: Array[Vector3] = []
		for i: int in range(0, count + 1, 3):
			var t := float(i) / count
			var sample := _builder.samples[segment.first + i]
			var foot := sample * Vector3(side, 0, 0)
			cable.append(foot + Vector3.UP * _cable_height(t, towers, TOWER))
			parts.finish = PartMesh.Finish.METAL
			if i > 0 and i < count - 2:
				parts.tube([foot + Vector3.DOWN * 0.4, cable[-1]] as Array[Vector3], 0.06, KartBody.METAL, 4, 1)
		parts.tube(cable, 0.17, KartBody.METAL, 6, 1)
	var mesh := MeshInstance3D.new()
	mesh.mesh = parts.commit()
	mesh.material_override = PartMesh.material(true)
	_parent.add_child(mesh)
	_deck(segment, half, color)


## Tunnel sous une butte. `cover` : couleur du terrain au-dessus ; `masonry` : 0 pour une grotte.
func tunnel(section: String, cover: Color, stone: Color = STONE, bushes: Array[Mesh] = [], masonry: float = 1.0) -> void:
	const SIDES := 14
	const THICKNESS := 12.0
	var segment := _builder.segment_named(section)
	var half := segment.style.width / 2.0 + 0.7
	var vault := _begin()
	var hill := _begin()
	var faces := _begin()
	var noise := (preload("res://tracks/noise.tres") as NoiseTexture2D).noise
	var rings: Array[Array] = []
	var count := segment.last - segment.first
	for i: int in range(0, count + 1, 2):
		var t := float(i) / count
		var swell := lerpf(0.55, 1.0, pow(sin(PI * t), 0.6))
		var sample := _builder.samples[mini(segment.first + i, segment.last)]
		var inner: Array[Vector3] = []
		var outer: Array[Vector3] = []
		for j: int in SIDES + 1:
			var angle := PI * j / SIDES
			var arch := Vector2(-cos(angle), pow(sin(angle), 0.75))
			inner.append(sample * Vector3(arch.x * half, arch.y * TUNNEL_HEIGHT - 0.35, 0))
			var bump := 1.0 + 0.5 * noise.get_noise_2d(i * 9.0, j * 13.0) * sin(angle)
			var out := sample * Vector3(arch.x * (half + THICKNESS * swell), 0, 0)
			out.y = GROUND - 0.3 + arch.y * (TUNNEL_HEIGHT + 5.5 * swell) * bump
			outer.append(out)
		rings.append([inner, outer, sample])
	for i: int in rings.size() - 1:
		for j: int in SIDES:
			var inner: Array = rings[i][0]
			var inner_next: Array = rings[i + 1][0]
			var outer: Array = rings[i][1]
			var outer_next: Array = rings[i + 1][1]
			var center: Vector3 = rings[i][2].origin + Vector3.UP * 2.0
			var along := i * RibbonBuilder.STEP * 2.0
			var v := [j * 1.7, (j + 1) * 1.7]
			_quad(vault, [inner[j], inner_next[j], inner[j + 1], inner_next[j + 1]], center - inner[j],
					[Vector2(along, v[0]), Vector2(along + RibbonBuilder.STEP * 2.0, v[0]), Vector2(along, v[1]), Vector2(along + RibbonBuilder.STEP * 2.0, v[1])])
			_quad(hill, [outer[j], outer_next[j], outer[j + 1], outer_next[j + 1]], outer[j] - center, [])
	for end: int in [0, rings.size() - 1]:
		var ring: Array = rings[end]
		var out: Vector3 = ring[2].basis.z * (1.0 if end == 0 else -1.0)
		for j: int in SIDES:
			_quad(faces, [ring[0][j], ring[0][j + 1], ring[1][j], ring[1][j + 1]], out,
					[_facade_uv(ring[2], ring[0][j]), _facade_uv(ring[2], ring[0][j + 1]), _facade_uv(ring[2], ring[1][j]), _facade_uv(ring[2], ring[1][j + 1])])
	_place(vault, _stone(stone.darkened(0.35), masonry))
	hill.index()
	hill.generate_normals()
	_place(hill, _builder.ground_material(cover))
	_place(faces, _stone(stone, masonry))
	_tunnel_fittings(rings, stone)
	if not bushes.is_empty():
		_overgrow(rings, bushes)


## Encadrements de pierre aux entrées et lampes au plafond.
func _tunnel_fittings(rings: Array[Array], stone: Color) -> void:
	var parts := PartMesh.new()
	for end: int in [0, rings.size() - 1]:
		var arch: Array[Vector3] = []
		arch.assign(rings[end][0])
		parts.tube(arch, 0.55, stone.lightened(0.25), 6, 1)
	for i: int in range(1, rings.size() - 1, 3):
		var sample: Transform3D = rings[i][2]
		for j: int in [4, 10]:
			parts.finish = PartMesh.Finish.LAMP
			var at: Vector3 = (rings[i][0][j] as Vector3).lerp(sample.origin + Vector3.UP * 2.0, 0.06)
			parts.box(Vector3(0.7, 0.16, 2.2), at, Color(1.0, 0.93, 0.7), Vector3(0, sample.basis.get_euler().y, 0))
	var instance := MeshInstance3D.new()
	instance.mesh = parts.commit()
	instance.material_override = PartMesh.material(true)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(instance)


func _overgrow(rings: Array[Array], meshes: Array[Mesh]) -> void:
	for k: int in meshes.size():
		var places: Array[Transform3D] = []
		for i: int in range(1 + k, rings.size() - 1, meshes.size() + 1):
			var at: Vector3 = rings[i][1][5 + (i * 3 + k) % 5]
			places.append(Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * (0.6 + 0.1 * (i % 4))), at + Vector3.DOWN * 0.3))
		_scenery.plant(meshes[k], places, false)


## Altitude du terrain, lacs compris. `outward` : regarde un peu plus loin dans cette direction.
func _terrain(at: Vector3, outward: Vector3 = Vector3.ZERO) -> float:
	var point := Vector2(at.x + outward.x * 0.1, at.z + outward.z * 0.1)
	var shore := 0.0
	for lake: Rect2 in _builder.lakes:
		if lake.has_point(point):
			shore = maxf(shore, minf(minf(point.x - lake.position.x, lake.end.x - point.x), minf(point.y - lake.position.y, lake.end.y - point.y)))
	return lerpf(GROUND, BED, smoothstep(0.0, BANK, shore))


## Grille calée sur les bords du lac, de ses berges et des tranchées qui le traversent.
func _lake_bed(lake: Rect2) -> void:
	var columns := _cuts(lake.position.x, lake.end.x, 0)
	var rows := _cuts(lake.position.y, lake.end.y, 1)
	var tool := _begin()
	for i: int in columns.size() - 1:
		for j: int in rows.size() - 1:
			var cell := Rect2(columns[i], rows[j], columns[i + 1] - columns[i], rows[j + 1] - rows[j])
			if _builder.trenches.any(func(hole: Rect2) -> bool: return hole.has_point(cell.get_center())):
				continue
			var corners: Array[Vector3] = []
			for corner: Vector2 in [cell.position, Vector2(cell.end.x, cell.position.y), Vector2(cell.position.x, cell.end.y), cell.end]:
				var at := Vector3(corner.x, 0, corner.y)
				at.y = _terrain(at)
				if is_equal_approx(at.y, GROUND): # Au ras de l'île (Scenery.island) : sinon un jour laisse voir la mer.
					at.y += 0.02
				corners.append(at)
			_quad(tool, corners, Vector3.UP, [])
	tool.index()
	tool.generate_normals()
	var material := _builder.ground_material(_builder.offroad_color.lerp(Color(0.62, 0.55, 0.38), 0.7))
	_builder.blend_shore(material, GROUND - 0.25)
	material.set_shader_parameter("patch_color", Color(0.5, 0.45, 0.32))
	material.set_shader_parameter("wet_below", WATER)
	_place(tool, material, false)


func _cuts(from: float, to: float, axis: int) -> Array[float]:
	var result: Array[float] = [from, to]
	var edges: Array[float] = []
	for lake: Rect2 in _builder.lakes: # Berges des lacs qui se recouvrent.
		for step: int in 4:
			edges.append_array([lake.position[axis] + BANK * step / 3.0, lake.end[axis] - BANK * step / 3.0])
	for hole: Rect2 in _builder.trenches:
		edges.append_array([hole.position[axis], hole.end[axis]])
	for edge: float in edges:
		if edge > from and edge < to and edge not in result:
			result.append(edge)
	result.sort()
	return result


## Hauteur du câble au-dessus du tablier : sommet aux pylônes, bas au milieu et aux extrémités.
func _cable_height(t: float, towers: Array[float], top: float) -> float:
	if t < towers[0]:
		return lerpf(0.6, top, pow(t / towers[0], 1.3))
	if t > towers[1]:
		return lerpf(0.6, top, pow((1.0 - t) / (1.0 - towers[1]), 1.3))
	var middle := absf(t - 0.5) / (0.5 - towers[0])
	return lerpf(1.6, top, middle * middle)


## Dessous et chants d'un tablier.
func _deck(segment: RibbonBuilder.Segment, half: float, color: Color) -> void:
	var tool := _begin()
	for i: int in range(segment.first, segment.last):
		var a := _builder.samples[i]
		var b := _builder.samples[i + 1]
		_quad(tool, [a * Vector3(-half, -0.8, 0), b * Vector3(-half, -0.8, 0), a * Vector3(half, -0.8, 0), b * Vector3(half, -0.8, 0)], Vector3.DOWN, [])
		for side: float in [-1.0, 1.0]:
			_quad(tool, [a * Vector3(side * half, -0.8, 0), b * Vector3(side * half, -0.8, 0), a * Vector3(side * half, -0.02, 0), b * Vector3(side * half, -0.02, 0)], a.basis.x * side, [])
			_quad(tool, [a * Vector3(side * half, -0.02, 0), b * Vector3(side * half, -0.02, 0), a * Vector3(side * (half - 0.6), -0.02, 0), b * Vector3(side * (half - 0.6), -0.02, 0)], Vector3.UP, [])
	var material := StandardMaterial3D.new()
	material.albedo_color = color.darkened(0.15)
	material.roughness = 0.6
	_place(tool, material)


func _facade_uv(sample: Transform3D, at: Vector3) -> Vector2:
	var local := sample.affine_inverse() * at
	return Vector2(local.x, local.y)


func _stone(color: Color, masonry: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/stone.gdshader")
	material.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("masonry", masonry)
	material.set_shader_parameter("base_color", color)
	return material


func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


func _flat(tool: SurfaceTool, area: Rect2, height: float) -> void:
	var a := area.position
	var b := area.end
	_quad(tool, [Vector3(a.x, height, a.y), Vector3(b.x, height, a.y), Vector3(a.x, height, b.y), Vector3(b.x, height, b.y)], Vector3.UP, [])


## Panneau (bas gauche, bas droite, haut gauche, haut droite) dont la face visible regarde vers `facing`.
func _quad(tool: SurfaceTool, corners: Array, facing: Vector3, uvs: Array) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]) as Vector3
	if normal.length_squared() < 0.000001:
		normal = (corners[3] - corners[1]).cross(corners[1] - corners[0])
	var order := [0, 1, 2, 2, 1, 3] if normal.dot(facing) > 0.0 else [0, 2, 1, 1, 2, 3]
	for index: int in order:
		tool.set_normal(facing.normalized())
		if not uvs.is_empty():
			tool.set_uv(uvs[index])
		tool.add_vertex(corners[index])


func _place(tool: SurfaceTool, material: Material, shadows: bool = true) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = material
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(instance)
