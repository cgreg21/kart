class_name RivieraHeights
extends RefCounted
## Hauts de Riviera, avec les décors sculptés de assets/decor : viaducs de la place du casino et de la corniche, campanile traversé par l'autre
## route, aqueduc des citronniers sous lequel la route passe à l'envers, phare et sa rampe sur piles, rochers.

## Sections portées par des arches sculptées ; la montée, plus longue, est un pont de pierre (Landmarks.stone_bridge).
const VIADUCTS: Array[String] = ["Virage de l'opéra", "Place du casino", "Descente des jardins", "La bosse", "Belvédère", "Mirabelle", "Parvis du campanile", "Corniche", "Saut de la marina",
		"Dernier virage", "Avant la boucle", "Après la boucle", "Envol"]
const SEA := -3.0
## Travée de l'arche et hauteur d'un tronçon de pile (m).
const BAY := 20.0
const BLOCK := 8.0
const ARCH := 11.0

var _track: RibbonBuilder
var _sculpt: DecorSculpt
var _scenery: Scenery
var _arches: Array[Transform3D] = []
var _piles: Array[Transform3D] = []
var _garlands: Array[Transform3D] = []
var _rocks: Array[Transform3D] = []


static func build(scenery: Scenery, track: RibbonBuilder) -> void:
	var heights := RivieraHeights.new()
	heights._track = track
	heights._scenery = scenery
	heights._sculpt = DecorSculpt.new(scenery)
	heights._lighthouse()
	heights._aqueduct()
	heights._bell_tower()
	heights._casino()
	for section: String in VIADUCTS:
		heights._viaduct(section)
	heights._cliffs()
	heights._sculpt.plant("arche", heights._arches)
	heights._sculpt.plant("pile", heights._piles)
	heights._sculpt.plant("guirlande", heights._garlands, 170.0, false, 0.12)
	heights._sculpt.plant("rocher", heights._rocks)


## Centre de la spirale, au niveau de la mer.
static func beacon(track: RibbonBuilder) -> Vector3:
	var segment := track.segment_named("Épingle du phare")
	var low := Vector3.INF
	var high := -Vector3.INF
	for i: int in range(segment.first, segment.first + (segment.last - segment.first) / 2):
		low = low.min(track.samples[i].origin)
		high = high.max(track.samples[i].origin)
	return Vector3((low.x + high.x) / 2.0, 0.0, (low.z + high.z) / 2.0)


## Pile de `foot` à `top`, faite de tronçons entiers à peine étirés.
func _pile(foot: Vector3, top: float, size: Vector2 = Vector2.ONE, yaw: float = 0.0) -> void:
	var count := maxi(roundi((top - foot.y) / BLOCK), 1)
	var stretch := (top - foot.y) / (count * BLOCK)
	for i: int in count:
		_piles.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(size.x, stretch, size.y)), Vector3(foot.x, foot.y + i * BLOCK * stretch, foot.z)))


## Poutre de pierre de `from` à `to`.
func _beam(from: Vector3, to: Vector3, thick: float) -> void:
	if _crosses_road(from, to, 0.6): # L'extrémité, elle, touche le dessous de la route portée.
		return
	var along := to - from
	var up := along.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	_piles.append(Transform3D(Basis(side * thick, along / BLOCK, side.cross(up) * thick), from))


## Travée entre deux points de sa base ; en pente, elle est cisaillée : ses piédroits restent d'aplomb.
## `lean` : pente en travers (m par mètre), pour suivre un virage relevé.
func _bay(from: Vector3, to: Vector3, depth: float, height: float = 1.0, lean: float = 0.0) -> void:
	var along := (to - from) / BAY
	var across := Vector3(along.x, 0, along.z).normalized().cross(Vector3.UP) + Vector3.UP * lean
	_arches.append(Transform3D(Basis(along, Vector3.UP * height, across * depth), (from + to) / 2.0))


## Un montant de `from` à `to` passe-t-il au-dessus de la chaussée, là où roulent les karts ? La route peut être inclinée.
func _crosses_road(from: Vector3, to: Vector3, pad: float) -> bool:
	var steps := ceili(from.distance_to(to) * 0.95 / 1.2)
	for sample: Transform3D in _track.samples:
		if Geometry3D.get_closest_point_to_segment(sample.origin, from, to).distance_squared_to(sample.origin) > 150.0:
			continue
		var inverse := sample.affine_inverse()
		for i: int in steps + 1:
			var local := inverse * from.lerp(to, 0.95 * i / steps)
			if absf(local.z) < 1.5 + pad and absf(local.x) < 7.2 + pad and local.y > 0.1 and local.y < 4.2 + pad:
				return true
	return false


func _is_clear(at: Vector3, top: float, margin: float) -> bool:
	return not _track.ribbons().any(func(ribbon: RibbonBuilder) -> bool: return ribbon.passes_near(at, top, margin))


## Phare au milieu de la spirale. La rampe est portée par des consoles et une couronne de piles, reliées par des arcs à chaque tour.
func _lighthouse() -> void:
	const PIERS := 12
	const OUT := 35.6
	var center := beacon(_track)
	_sculpt.single("phare", Transform3D(Basis(Vector3.UP, 0.4), center + Vector3.DOWN * 0.8))
	_beams_of_light(center + Vector3.UP * 66.2)
	var segment := _track.segment_named("Épingle du phare")
	var outside := signf((_track.samples[segment.first].affine_inverse() * center).x) * -6.4 # Bord extérieur de la rampe.
	# Passages de la rampe devant chaque pile, du plus haut au plus bas.
	var passes: Array[Array] = []
	for k: int in PIERS:
		var out := Vector3(sin(TAU * k / PIERS), 0, cos(TAU * k / PIERS))
		var here: Array[Transform3D] = []
		for i: int in range(segment.first, segment.last + 1):
			var facing := Vector3(_track.samples[i].origin.x - center.x, 0, _track.samples[i].origin.z - center.z).normalized().dot(out)
			if facing > 0.998 and (here.is_empty() or here[-1].origin.y - _track.samples[i].origin.y > 9.0):
				here.append(_track.samples[i])
		passes.append(here)
	for k: int in PIERS:
		var out := Vector3(sin(TAU * k / PIERS), 0, cos(TAU * k / PIERS))
		var foot := center + out * OUT + Vector3.UP * SEA
		if passes[k].is_empty():
			continue
		var top: float = (passes[k][0] as Transform3D).origin.y + 4.0
		if not _is_clear(foot, top, 1.0) or _crosses_road(foot, Vector3(foot.x, top, foot.z), 1.9):
			passes[k] = []
			continue
		_pile(foot, top, Vector2(0.95, 0.95), TAU * k / PIERS)
		for sample: Transform3D in passes[k]:
			_beam(Vector3(foot.x, sample.origin.y - 5.5, foot.z), sample * Vector3(0, -0.7, 0), 0.5)
			_beam(Vector3(foot.x, sample.origin.y + 2.5, foot.z), sample * Vector3(outside, -0.9, 0), 0.4)
	for k: int in PIERS:
		var next := (k + 1) % PIERS
		var a := center + Vector3(sin(TAU * k / PIERS), 0, cos(TAU * k / PIERS)) * OUT
		var b := center + Vector3(sin(TAU * next / PIERS), 0, cos(TAU * next / PIERS)) * OUT
		for sample: Transform3D in passes[k]:
			for other: Transform3D in passes[next]:
				if absf(sample.origin.y - other.origin.y) < 5.0: # Même tour. Le sommet de l'arc affleure sous le bord de la rampe.
					var drop := Vector3.UP * (sample.origin.y - 9.0)
					var drop_next := Vector3.UP * (other.origin.y - 9.0)
					var crown := Vector3.UP * 10.0 # Là où la corniche quitte la rampe, l'arc lui barrerait la route.
					if _is_clear((a + b) / 2.0 + drop, sample.origin.y + 3.0, 0.5) and not _crosses_road(a + drop + crown, b + drop_next + crown, 1.0):
						_bay(a + drop, b + drop_next, 0.6)


## Deux faisceaux qui balaient la côte.
func _beams_of_light(at: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 16
	const REACH := 150.0
	for way: float in [-1.0, 1.0]:
		for j: int in SIDES:
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
				var angle := TAU * (j + corner.x) / SIDES
				var wide := lerpf(1.4, 13.0, corner.y)
				tool.set_color(Color(1, 1, 1, 1.0 - corner.y))
				tool.set_normal(Vector3(cos(angle), sin(angle), 0))
				tool.add_vertex(Vector3(cos(angle) * wide, sin(angle) * wide * 0.55, way * lerpf(4.0, REACH, corner.y)))
	var material := ShaderMaterial.new()
	material.shader = preload("res://tracks/beam.gdshader")
	var light := MeshInstance3D.new()
	light.mesh = tool.commit()
	light.material_override = material
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position = at
	_scenery.parent().add_child(light)
	light.create_tween().set_loops().tween_property(light, "rotation:y", TAU, 14.0).from(0.0)


## La route est pendue sous le tablier, tête en bas : deux rangs d'arches au-dessus d'elle, des piles de part et d'autre, des citrons le long du bord.
func _aqueduct() -> void:
	const SIDE := 10.2
	var first := _track.samples[_track.index_at("Aqueduc des citronniers", 0.0)]
	var last := _track.samples[_track.index_at("Aqueduc des citronniers", 1.0)]
	var ahead := (last.origin - first.origin).normalized()
	var right := ahead.cross(Vector3.UP)
	var bays := roundi(first.origin.distance_to(last.origin) / BAY)
	var step := (last.origin - first.origin) / bays
	var deck := Vector3.UP * 1.5
	for i: int in bays:
		for side: float in [-1.0, 1.0]:
			_bay(first.origin + step * i + deck + right * side * 5.6, first.origin + step * (i + 1) + deck + right * side * 5.6, 1.0)
	var yaw := atan2(ahead.x, ahead.z)
	for i: int in bays + 1:
		var at := first.origin + step * i
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(at.x, SEA, at.z) + right * side * SIDE
			if _is_clear(foot, at.y + 1.6, 1.2):
				_pile(foot, at.y + 1.6, Vector2(0.95, 0.9), yaw)
		_beam(at + right * SIDE + Vector3.UP * 0.9, at - right * SIDE + Vector3.UP * 0.9, 0.38)
	for k: int in floori(first.origin.distance_to(last.origin) / 2.5):
		for side: float in [-1.0, 1.0]:
			var size := 0.8 + 0.35 * fposmod(k * 0.618 + side * 0.25, 1.0)
			_garlands.append(Transform3D(Basis(Vector3.UP, k * 2.4 + side).scaled(Vector3.ONE * size), first.origin + ahead * (1.2 + k * 2.5) + right * side * 8.1 + Vector3.UP * 0.9))


## Campanile à cheval sur l'autre route, cloches en branle au-dessus.
func _bell_tower() -> void:
	var fork := _track.ribbon_of("Clocher")
	var middle := 0
	for i: int in fork.samples.size(): # Là où la route est le plus sur la paroi.
		if fork.samples[i].basis.y.y < fork.samples[middle].basis.y.y:
			middle = i
	var here := fork.samples[middle]
	var ahead := Vector3(-here.basis.z.x, 0, -here.basis.z.z).normalized()
	var right := ahead.cross(Vector3.UP)
	var foot := Vector3(here.origin.x, here.origin.y - 52.0, here.origin.z) + right * 1.7
	var stand := Transform3D(Basis(right, Vector3.UP, -ahead), foot)
	_sculpt.single("campanile", stand)
	for bell: Array in [[Vector3(0, 75.6, 0), 1.25, 3.4], [Vector3(-3.6, 75.2, 1.5), 0.62, 2.4], [Vector3(3.6, 75.2, -1.5), 0.55, 2.2]]:
		_sculpt.swaying("cloche", (stand * Transform3D(Basis.IDENTITY, bell[0])).scaled_local(Vector3.ONE * (bell[1] as float)), 24.0, bell[2])


## Casino sur sa terrasse, au milieu du virage qui en fait le tour ; façade vers le milieu du virage.
func _casino() -> void:
	const RADIUS := 42.0
	var from := _track.at("Place du casino", 0.0)
	var middle := _track.at("Place du casino", 0.5)
	var center := from.origin + Vector3(from.basis.z.z, 0, -from.basis.z.x).normalized() * RADIUS
	var ahead := Vector3(middle.origin.x - center.x, 0, middle.origin.z - center.z).normalized()
	var stand := Transform3D(Basis.looking_at(ahead), center + Vector3.DOWN * 0.2)
	_sculpt.single("casino", stand)
	var palms: Array[Transform3D] = []
	for lawn: Vector2 in [Vector2(-13.5, -15.5), Vector2(13.5, -15.5), Vector2(-15, 15), Vector2(15, 15), Vector2(-22, -4), Vector2(22, -4)]:
		palms.append(stand * Transform3D(Basis(Vector3.UP, lawn.x * 1.7).scaled(Vector3.ONE * (0.8 + 0.12 * sin(lawn.x + lawn.y))), Vector3(lawn.x, 0, lawn.y)))
	_sculpt.plant("palmier", palms)


## Viaduc sous une route en hauteur : une travée tous les 20 m environ, sur deux files de piles.
func _viaduct(section: String) -> void:
	var from := _track.index_at(section, 0.0)
	var to := _track.index_at(section, 1.0)
	# Travées courtes là où la route tourne ou descend : leur sommet droit reste sous la chaussée.
	var bent := absf(_track.samples[from].origin.y - _track.samples[to].origin.y) > 4.0 or _track.samples[from].basis.z.dot(_track.samples[to].basis.z) < 0.9
	var bays := maxi(roundi((to - from) * RibbonBuilder.STEP / (BAY * (0.5 if bent else 1.0))), 1)
	var deck := Vector3.UP * ((-1.1 if bent else -0.5) - ARCH)
	for i: int in bays + 1:
		var a := _track.samples[from + (to - from) * i / bays]
		var flat := Vector3(a.basis.z.x, 0, a.basis.z.z).normalized()
		var right := Vector3.UP.cross(flat)
		if a.basis.y.y < 0.97: # Encore couchée sur le flanc : la rampe du phare la porte.
			continue
		if i < bays:
			var b := _track.samples[from + (to - from) * (i + 1) / bays]
			_bay(a.origin + deck, b.origin + deck, 4.3, 1.0, (a.basis.x.y + b.basis.x.y) / 2.0)
		var top := a.origin.y + deck.y
		if top < 1.0 or (bent and i % 2 == 1):
			continue
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(a.origin.x, SEA, a.origin.z) + right * side * 4.6
			if _is_clear(foot, top - 1.0, 1.0):
				_pile(foot, top, Vector2(1.45, 1.3), atan2(flat.x, flat.z))


## Rochers au pied du phare, des piles et le long de la côte.
func _cliffs() -> void:
	var center := beacon(_track)
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var spots: Array[Vector3] = [] # x, z, taille.
	for k: int in 7:
		var angle := TAU * (k + 0.3) / 7.0
		spots.append(Vector3(center.x + sin(angle) * 15.0, center.z + cos(angle) * 15.0, 0.55))
	for k: int in 11:
		var angle := TAU * (k + 0.5) / 11.0
		spots.append(Vector3(center.x + sin(angle) * luck.randf_range(44, 60), center.z + cos(angle) * luck.randf_range(44, 60), luck.randf_range(0.6, 1.25)))
	for section: String in ["Place du casino", "Belvédère", "Mirabelle", "Aqueduc des citronniers", "Sortie de l'aqueduc", "Corniche"]:
		for along: float in [0.15, 0.5, 0.85]:
			var sample := _track.at(section, along)
			var right := Vector3(sample.basis.z.z, 0, -sample.basis.z.x).normalized()
			for side: float in [-1.0, 1.0]:
				var at := sample.origin + right * side * luck.randf_range(17, 30)
				spots.append(Vector3(at.x, at.z, luck.randf_range(0.7, 1.6)))
	for spot: Vector3 in spots:
		var place := Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3(1, luck.randf_range(0.8, 1.35), 1) * spot.z), Vector3(spot.x, -1.6, spot.y))
		var clear := true
		for k: int in 8:
			for ring: float in [0.5, 1.0]:
				clear = clear and _is_clear(Vector3(spot.x, SEA, spot.y) + Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0)) * 12.5 * spot.z * ring, 13.5 * spot.z, 1.0)
		if clear:
			_rocks.append(place)
