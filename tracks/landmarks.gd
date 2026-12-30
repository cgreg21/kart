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
## Pierre de taille cuite (assets/decor/pierre_*) au lieu de la maçonnerie calculée.
var carved := false
var _bed_road: Array[Vector3] = []


func _init(parent: Node3D, builder: RibbonBuilder, scenery: Scenery) -> void:
	_parent = parent
	_builder = builder
	_scenery = scenery


## Fond, berges et surface de tous les lacs et de toutes les tranchées du tracé. `surface` : lave, acide… `beds` : faux si le relief du circuit creuse déjà les lacs.
func water(color: Color = Color(0.08, 0.5, 0.68), surface: Material = null, beds: bool = true) -> void:
	for lake: Rect2 in _builder.lakes if beds else ([] as Array[Rect2]):
		if lake != _builder.basin:
			_lake_bed(lake)
	var pieces: Array[Rect2] = []
	for i: int in _builder.lakes.size(): # Deux lacs qui se recouvrent n'ont qu'une surface.
		pieces.append_array(_builder.carve(_builder.lakes[i], _builder.lakes.slice(0, i)))
	for trench: Rect2 in _builder.trenches:
		pieces.append_array(_builder.carve(trench, _builder.lakes))
	if surface:
		var tool := _begin()
		for piece: Rect2 in pieces:
			_flat(tool, piece, WATER)
		_place(tool, surface, false)
		return
	if pieces.is_empty():
		return
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/water_surface.gdshader")
	material.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	material.set_shader_parameter("water_color", color)
	material.set_shader_parameter("ripples", preload("res://tracks/grain.tres"))
	material.set_shader_parameter("swell", 0.85)
	var basins: Array[Vector4] = []
	var holes := _builder.lakes + _builder.trenches
	for hole: Rect2 in holes.slice(0, 16):
		basins.append(Vector4(hole.position.x, hole.position.y, hole.end.x, hole.end.y))
	material.set_shader_parameter("basin_count", basins.size())
	basins.resize(16)
	material.set_shader_parameter("basins", basins)
	var instance := MeshInstance3D.new()
	instance.mesh = WaterSheet.build(pieces, WATER, WaterSheet.inside(holes, 7.0))
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(instance)


## Parois d'une section creusée avec la même marge, et fond de chaque côté de la route.
func trench(section: String, margin: float, color: Color, sand: Color = _builder.offroad_color.darkened(0.1)) -> void:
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
		_place(bed, _bed_material(sand), false)
	_sun_shafts(samples, inner)
	_bubbles(samples, inner, outer)


func _bed_material(sand: Color) -> ShaderMaterial:
	var material := _builder.ground_material(sand)
	material.set_shader_parameter("patch_color", sand.lightened(0.12))
	return material


## Rayons de soleil qui tombent dans une plongée : des lames inclinées comme la lumière, tournées vers la caméra par le shader.
func _sun_shafts(samples: Array[Transform3D], half: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var places: Array[Transform3D] = []
	for i: int in range(2, samples.size(), 4):
		if samples[i].origin.y > WATER - 2.0:
			continue
		var at := samples[i] * Vector3(random.randf_range(-half, half), 0, random.randf_range(-3.0, 3.0))
		var high := WATER - at.y
		places.append(Transform3D(Basis.from_scale(Vector3(random.randf_range(4.0, 9.0), high, 1.0)), at))
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/sun_shafts.gdshader")
	_blades(places, true, material, 12.0)


## Chapelets de bulles qui montent du fond, au bord de la route et parfois au milieu. Voir bubbles.gdshader.
func _bubbles(samples: Array[Transform3D], inner: float, outer: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var places: Array[Transform3D] = []
	for i: int in range(1, samples.size(), 2):
		if samples[i].origin.y > WATER - 1.5:
			continue
		var side := 1.0 if i % 2 == 0 else -1.0
		var x := side * random.randf_range(inner - 0.7, maxf(outer - 0.6, inner - 0.2)) if i % 5 != 0 else random.randf_range(-inner, inner) * 0.8
		var vent := samples[i] * Vector3(x, 0.1, random.randf_range(-2.0, 2.0))
		for k: int in random.randi_range(8, 15):
			var at := vent + Vector3(random.randf_range(-0.25, 0.25), 0.0, random.randf_range(-0.25, 0.25))
			var size := 0.1 + 0.42 * pow(random.randf(), 2.2) # Beaucoup de petites, quelques grosses.
			places.append(Transform3D(Basis.from_scale(Vector3(size, WATER - at.y, 1.0)), at))
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/bubbles.gdshader")
	_blades(places, false, material, 1.0)


## Rectangles que leur shader place et tourne vers la caméra. `foot` : posés sur leur base, sinon centrés.
func _blades(places: Array[Transform3D], foot: bool, material: ShaderMaterial, margin: float) -> void:
	if places.is_empty():
		return
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0) if foot else Vector3.ZERO
	var blade := ArrayMesh.new() # Comme tous les éléments du décor : les outils comptent leurs triangles.
	blade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, quad.get_mesh_arrays())
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = blade
	multimesh.instance_count = places.size()
	var box := AABB(places[0].origin, Vector3.ZERO)
	for i: int in places.size():
		multimesh.set_instance_transform(i, places[i])
		box = box.expand(places[i].origin).expand(places[i].origin + Vector3.UP * places[i].basis.get_scale().y)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	instance.custom_aabb = box.grow(margin)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta(&"places", places)
	instance.set_meta(&"rail", true)
	_parent.add_child(instance)


## Coraux et algues sur le fond, entre la barrière et la paroi.
func reef(section: String, margin: float, meshes: Array[Mesh], sparse: int = 1) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var half := _builder.segment_named(section).style.width / 2.0
	var samples := _builder.buried(section)
	for k: int in meshes.size():
		var places: Array[Transform3D] = []
		var size := meshes[k].get_aabb().size
		var near := half + 1.2 + Vector2(size.x, size.z).length() * 0.6
		for i: int in range(k * sparse, samples.size(), (meshes.size() + 1) * sparse):
			for side: float in [-1.0, 1.0]:
				var at := samples[i] * Vector3(side * random.randf_range(near, maxf(half + margin - 1.0, near)), -0.1, 0)
				places.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.7, 1.3)), at))
		_scenery.plant(meshes[k], places, false, 160.0)


## Vie d'une plongée, sur le fond creusé avec cette marge : herbiers, coquillages, bêtes posées, bancs de poissons et tortues.
## Chaque plante garde la pointe sous l'eau ; les poissons ne passent au-dessus de la route que plus haut qu'un kart.
func seabed(section: String, margin: float, walls: bool = true) -> void:
	const FISH: Array[Color] = [Color(1.0, 0.72, 0.1), Color(0.15, 0.5, 1.0), Color(1.0, 0.35, 0.25), Color(0.55, 0.3, 0.95)]
	# Modèle, espacement moyen (m), nombre par bouquet, écart du bouquet (m), tailles, enfoncement (m).
	const SOWN: Array[Array] = [["algue", 5.0, 2, 0.9, Vector2(0.65, 1.3)], ["posidonie", 3.4, 4, 1.1, Vector2(0.75, 1.5)], ["algue_rouge", 7.0, 2, 0.8, Vector2(0.7, 1.3)],
			["coquillages", 6.5, 2, 1.2, Vector2(0.9, 1.6)], ["etoile_mer", 9.0, 2, 1.4, Vector2(0.7, 1.2)], ["benitier", 16.0, 1, 0.0, Vector2(1.0, 1.5)], ["crabe", 14.0, 1, 0.0, Vector2(1.0, 1.5)]]
	var random := RandomNumberGenerator.new()
	random.seed = hash(section)
	var half := _builder.segment_named(section).style.width / 2.0 + RibbonBuilder.WALL_DEPTH
	var samples := _builder.buried(section).filter(func(sample: Transform3D) -> bool: return sample.origin.y < WATER - 1.0)
	for kind: Array in SOWN:
		var name: String = kind[0]
		var box := DecorSculpt.bounds(name)
		var places: Array[Transform3D] = []
		for side: float in [-1.0, 1.0]:
			var along := random.randf_range(0.0, kind[1])
			while along < samples.size() * RibbonBuilder.STEP:
				var sample: Transform3D = samples[int(along / RibbonBuilder.STEP)]
				var low := name not in ["algue", "posidonie"] # Les petites choses, loin de la barrière qui les cacherait.
				var middle := random.randf_range(half + (margin * 0.45 if low else 1.0), half + margin - 0.8)
				for i: int in random.randi_range(1, kind[2]):
					var size := random.randf_range(kind[4].x, kind[4].y)
					size = minf(size, (WATER - sample.origin.y - 0.5) / box.end.y)
					var wide := maxf(box.size.x, box.size.z) * 0.5 * size
					var x := clampf(middle + random.randf_range(-kind[3], kind[3]), half + wide + 0.1, maxf(half + margin - wide, half + wide + 0.1))
					var at := sample * Vector3(side * x, -0.06, random.randf_range(-kind[3], kind[3]))
					var yaw := random.randf() * TAU
					if name == "crabe": # Il trotte le long de la route, jamais à travers la barrière.
						yaw = atan2(-sample.basis.z.x, -sample.basis.z.z) + PI / 2.0 + random.randf_range(-0.2, 0.2)
					places.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))
				var foot := sample * Vector3(side * (half + margin), 0, 0)
				var high := random.randf_range(0.7, 5.0)
				if walls and name == "etoile_mer" and foot.y + high < minf(_terrain(foot, side * sample.basis.x), WATER) - 0.5: # Accrochée à la paroi, face à la route.
					var facing := Basis(sample.basis.z, -side * sample.basis.x, Vector3.UP).orthonormalized()
					if facing.determinant() < 0.0:
						facing.x = -facing.x
					var stuck := sample * Vector3(side * (half + margin - 0.04), 0, 0) + Vector3.UP * high
					places.append(Transform3D((facing * Basis(Vector3.UP, random.randf() * TAU)).scaled(Vector3.ONE * random.randf_range(0.8, 1.3)), stuck))
				along += kind[1] * random.randf_range(0.6, 1.4)
		_scenery.plant(DecorSculpt.model(name), places, false, 95.0)
	var schools := 0
	var next := 6.0
	while next < samples.size() * RibbonBuilder.STEP:
		var sample: Transform3D = samples[int(next / RibbonBuilder.STEP)]
		var depth := WATER - sample.origin.y
		next += random.randf_range(7.0, 14.0)
		if depth < 4.2:
			continue
		var side := 1.0 if schools % 2 == 0 else -1.0
		var turtle := schools % 5 == 2 and depth > 5.0
		var at := sample * Vector3(side * (half + 1.5), 0, 0) + Vector3.UP * random.randf_range(2.9, maxf(depth - 1.7, 3.0))
		var place := Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.8, 1.25)), at)
		_scenery.plant(DecorSculpt.model("tortue") if turtle else DecorSculpt.model("banc", FISH[schools % FISH.size()]), [place] as Array[Transform3D], false, 120.0, true)
		schools += 1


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
## Rend le milieu de l'ouvrage au sol, X le long du tablier, et ses mesures : (demi-longueur, hauteur, profondeur).
func aqueduct(section: String, place: float, color: Color = STONE) -> Array:
	const TOP := 15.0
	const DEPTH := 4.6
	const PIER := 3.4
	const FINE := 0.5
	var sample := _builder.at(section, place)
	var frame := Transform3D(Basis.looking_at(-Vector3(sample.basis.z.x, 0, sample.basis.z.z).normalized()), Vector3(sample.origin.x, 0, sample.origin.z))
	var main := _builder.segment_named(section).style.width / 2.0 + _builder.segment_named(section).style.shoulder + 1.6
	# Arches : centre, demi-ouverture, hauteur de la clé.
	var arches: Array[Vector3] = [Vector3(0, main, 12.8)]
	for side: float in [-1.0, 1.0]:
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
	return [frame, Vector3(half, TOP, DEPTH)]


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


## Altitude du fond dans le bassin profond : pente douce depuis ses rives, bosses de sable, et raccord avec la route qui y descend.
func basin_floor(at: Vector2) -> float:
	const DEEP := -12.6
	const SLOPE := 32.0
	var hole := _builder.basin
	var others := 0.0 # Un autre lac le borde : là, pas de rive.
	for lake: Rect2 in _builder.lakes:
		if lake != hole and lake.has_point(at):
			others = maxf(others, minf(minf(at.x - lake.position.x, lake.end.x - at.x), minf(at.y - lake.position.y, lake.end.y - at.y)))
	var shore := minf(minf(at.x - hole.position.x, hole.end.x - at.x), minf(at.y - hole.position.y, hole.end.y - at.y))
	var height := minf(lerpf(GROUND, BED, smoothstep(0.0, BANK, others)), lerpf(GROUND, DEEP, smoothstep(0.0, SLOPE, shore)))
	height += (0.8 * sin(at.x * 0.11 + 1.0) * cos(at.y * 0.13) + 0.35 * sin(at.x * 0.31 + at.y * 0.23)) * smoothstep(8.0, 24.0, shore)
	if _bed_road.is_empty():
		for sample: Transform3D in _builder.samples:
			if hole.grow(25.0).has_point(Vector2(sample.origin.x, sample.origin.z)) and sample.origin.y < 1.0:
				_bed_road.append(sample.origin)
	var near := Vector3.ZERO
	var best := INF
	for point: Vector3 in _bed_road:
		var gap := Vector2(point.x, point.z).distance_squared_to(at)
		if gap < best:
			best = gap
			near = point
	return lerpf(near.y - 0.4, height, smoothstep(10.5, 23.0, sqrt(best)))


## Fond du bassin profond (RibbonBuilder.basin), avec rayons de soleil et bulles le long des sections qui y passent.
func basin(sections: Array[String], sand: Color) -> void:
	const MESH := 2.4
	var hole := _builder.basin
	var wide := ceili(hole.size.x / MESH)
	var long := ceili(hole.size.y / MESH)
	var step := hole.size / Vector2(wide, long)
	var tool := _begin()
	for j: int in long + 1:
		for i: int in wide + 1:
			var at := hole.position + step * Vector2(i, j)
			tool.add_vertex(Vector3(at.x, basin_floor(at), at.y))
	for j: int in long:
		for i: int in wide:
			var a := j * (wide + 1) + i
			for index: int in [a, a + 1, a + wide + 1, a + wide + 1, a + 1, a + wide + 2]:
				tool.add_index(index)
	tool.generate_normals()
	var material := _bed_material(sand)
	_builder.blend_shore(material, GROUND - 0.25)
	material.set_shader_parameter("wet_below", WATER)
	_place(tool, material, false)
	for section: String in sections:
		var samples := _builder.buried(section)
		var half := _builder.segment_named(section).style.width / 2.0 + RibbonBuilder.WALL_DEPTH
		_sun_shafts(samples, half + 14.0)
		_bubbles(samples, half, half + 9.0)


## Grille calée sur les bords du lac, de ses berges et des tranchées qui le traversent.
func _lake_bed(lake: Rect2) -> void:
	var columns := _cuts(lake.position.x, lake.end.x, 0)
	var rows := _cuts(lake.position.y, lake.end.y, 1)
	var tool := _begin()
	for i: int in columns.size() - 1:
		for j: int in rows.size() - 1:
			var cell := Rect2(columns[i], rows[j], columns[i + 1] - columns[i], rows[j + 1] - rows[j])
			if (_builder.trenches + [_builder.basin]).any(func(hole: Rect2) -> bool: return hole.has_point(cell.get_center())):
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
	for hole: Rect2 in _builder.trenches + ([_builder.basin] if _builder.basin.has_area() else []):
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
	material.set_shader_parameter("water_level", _builder.look.water_level)
	material.set_shader_parameter("base_color", color)
	if carved:
		material.set_shader_parameter("carved", masonry)
		for map: String in ["couleur", "relief", "matiere"]:
			material.set_shader_parameter(map, load("res://assets/decor/pierre_%s.png" % map))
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
