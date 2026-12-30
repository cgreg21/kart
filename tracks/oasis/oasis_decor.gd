class_name OasisDecor
extends RefCounted
## Décor de l'Oasis solaire, d'après la fiche AG02 : grand cadran, bassin aux mirages, palais des jardins, balance de pierre, rempart et souk.
## Pièces sculptées par tools/blender/oasis.py, posées sur le relief d'OasisRelief.

const GRES := Color(0.76, 0.49, 0.29)
const OR := Color(0.95, 0.66, 0.24)
const TOILES: Array[Color] = [Color(0.86, 0.28, 0.13), Color(0.05, 0.45, 0.5), Color(0.93, 0.62, 0.16), Color(0.42, 0.16, 0.42), Color(0.12, 0.25, 0.6)]
const ROBES: Array[Color] = [Color(0.93, 0.88, 0.76), Color(0.1, 0.22, 0.5), Color(0.75, 0.3, 0.14), Color(0.05, 0.45, 0.45), Color(0.5, 0.18, 0.3), Color(0.9, 0.66, 0.25)]
## Dessus du disque du cadran (m).
const DIAL_TOP := 101.4
const WATER := Landmarks.WATER

var _parent: Node3D
var _scenery: Scenery
var _track: RibbonBuilder
var _luck := RandomNumberGenerator.new()
## Places prises par le décor : x, z, rayon.
var _taken: Array[Vector3] = []
## Modèle -> places, posées d'un coup par `_settle`.
var _waiting: Dictionary[Mesh, Array] = {}


func _init(parent: Node3D, scenery: Scenery, track: RibbonBuilder) -> void:
	_parent = parent
	_scenery = scenery
	_track = track
	_luck.seed = 23


func build() -> void:
	_scenery.relief = OasisRelief.height
	OasisRelief.build(_parent)
	_scenery.hazard(OasisModels.rolling_stone(), "Jardins suspendus", 0.4, 0.0, TrackHazard.Motion.ROLL, 5.5, 6.4, [AABB(Vector3.ONE * -2.4, Vector3.ONE * 4.8)], 0.0, 2.4)
	_scenery.casing(GRES, OR, Vector2(1.5, 2.2))
	_dial()
	_ramparts()
	_gorge()
	_souk()
	_landmarks()
	_basin()
	_gardens()
	_roadside()
	_town()
	_wild()
	_people()
	_sky()
	_settle()
	_scenery.around(OasisModels.mesa(OasisModels.SANDSTONE, 90.0, 85.0), 10, 330.0, 0.0, Vector2(0.8, 1.6))
	_scenery.around(OasisModels.mesa(Color(0.7, 0.42, 0.36), 150.0, 140.0, 2.0), 9, 700.0, 0.0, Vector2(0.8, 1.6))


# --- Outils
static func model(name: String, tint: Color = Color.WHITE, size: float = 1.0) -> Mesh:
	return DecorSculpt.model(name, tint, size)


func _free(at: Vector2, radius: float) -> bool:
	return not _taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(at) < other.z + radius)


## Prépare un exemplaire posé sur le relief ; faux si la pente dépasse `steep` mètres sous son pied, si une route passe ou si la place est prise.
func _put(mesh: Mesh, at: Vector2, yaw: float, size: float = 1.0, steep: float = 1.5, room: float = -1.0, margin: float = 1.2) -> bool:
	var box := mesh.get_aabb()
	var radius := room if room >= 0.0 else minf(box.size.x, box.size.z) * 0.45 * size
	if not _free(at, radius) or _track.lakes.any(func(lake: Rect2) -> bool: return lake.has_point(at) and _scenery.ground(at) < 30.0): # Rien au fond de la gorge.
		return false
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)
	var low := INF
	var high := -INF
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var foot := basis * Vector3(corner.x * radius * 0.7, 0, corner.y * radius * 0.7)
		var ground := _scenery.ground(at + Vector2(foot.x, foot.z) / size)
		low = minf(low, ground)
		high = maxf(high, ground)
	var place := Transform3D(basis, Vector3(at.x, low, at.y))
	if high - low > steep or not _scenery.fits(mesh, place, margin):
		return false
	_taken.append(Vector3(at.x, at.y, radius))
	_waiting.get_or_add(mesh, []).append(place)
	return true


## Rangée de modèles variés le long d'une section, tournés vers la route. null laisse un vide.
func _row(meshes: Array[Mesh], section: String, side: float, spacing: float, from: float = 0.0, to: float = 1.0, turn: float = 0.12, sizes: Vector2 = Vector2(0.88, 1.15), drift: float = 1.5, steep: float = 2.0) -> void:
	var ribbon := _track.ribbon_of(section)
	var length := absf(ribbon.distances[ribbon.index_at(section, to)] - ribbon.distances[ribbon.index_at(section, from)])
	var count := maxi(floori(length / spacing), 1)
	var before := -1
	for i: int in count:
		var pick := _luck.randi_range(0, meshes.size() - 1)
		if pick == before:
			pick = (pick + 1) % meshes.size()
		before = pick
		var sample := _track.at(section, lerpf(from, to, (i + 0.5 + _luck.randf_range(-0.15, 0.15)) / count))
		var right := Vector2(sample.basis.x.x, sample.basis.x.z).normalized()
		var at := Vector2(sample.origin.x, sample.origin.z) + right * (side + signf(side) * _luck.randf() * drift)
		var yaw := atan2(right.x * signf(side), right.y * signf(side)) + _luck.randf_range(-turn, turn)
		if meshes[pick]:
			_put(meshes[pick], at, yaw, _luck.randf_range(sizes.x, sizes.y), steep)


## Semis au hasard dans une zone, là où `where` (altitude) l'accepte.
func _sow(meshes: Array[Mesh], count: int, area: Rect2, sizes: Vector2, steep: float, heights: Vector2 = Vector2(-1.0, 200.0), room: float = -1.0) -> void:
	for i: int in count:
		var at := area.position + area.size * Vector2(_luck.randf(), _luck.randf())
		var ground := _scenery.ground(at)
		if ground >= heights.x and ground <= heights.y:
			_put(meshes[i % meshes.size()], at, _luck.randf() * TAU, _luck.randf_range(sizes.x, sizes.y), steep, room)


## Grande pièce seule, posée sur le relief au bord d'une section et tournée vers les karts qui arrivent.
func _watch(name: String, section: String, place: float, side: float, size: float = 1.0, turn: float = 0.0, sink: float = 0.0) -> void:
	var sample := _track.at(section, place)
	var right := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
	var at := sample.origin + right * side
	var ahead := Vector3(sample.basis.z.x, 0, sample.basis.z.z).normalized()
	at.y = _scenery.ground(Vector2(at.x, at.z)) - sink
	var mesh := model(name)
	_scenery.set_piece(mesh, Transform3D(Basis.looking_at(ahead).rotated(Vector3.UP, turn).scaled(Vector3.ONE * size), at))
	_taken.append(Vector3(at.x, at.z, mesh.get_aabb().size.x * 0.55 * size))


func _settle() -> void:
	for mesh: Mesh in _waiting:
		var places: Array[Transform3D] = []
		places.assign(_waiting[mesh])
		var high := mesh.get_aabb().size.y
		_scenery.plant(mesh, places, high > 3.0, 0.0 if high > 9.0 else clampf(high * 75.0, 130.0, 420.0))
	_waiting.clear()


# --- Grandes pièces
## Le cadran, sa tour et les bras qui portent la route pendue à son bord.
func _dial() -> void:
	var center := Vector3(OasisRelief.DIAL.x, DIAL_TOP, OasisRelief.DIAL.y)
	_scenery.set_piece(model("cadran"), Transform3D(Basis(Vector3.UP, 0.85), center))
	_scenery.set_piece(model("fut_cadran"), Transform3D(Basis.IDENTITY, center - Vector3.UP * 43.0))
	_taken.append(Vector3(center.x, center.z, 36.0))
	var parts := ThemeModels.begin(0.1)
	var ribbon := _track.ribbon_of("Cadran solaire")
	for i: int in range(ribbon.index_at("Paroi du cadran", 0.86), ribbon.index_at("Descente du cadran", 0.1), 9):
		var sample := ribbon.samples[i]
		if sample.basis.y.y > -0.8:
			continue
		var from := sample * Vector3(0, -1.5, 0)
		var out := Vector3(from.x - center.x, 0, from.z - center.z).normalized()
		ThemeModels.beam(parts, center + out * 29.5 + Vector3.DOWN * 1.6, from, 1.3, GRES.lightened(0.1))
		parts.finish = PartMesh.Finish.METAL
		parts.sphere(1.1, 2.2, from + Vector3.UP * 1.6, OR, 10)
		parts.finish = PartMesh.Finish.MATTE
	_scenery.plant(parts.commit(), [Transform3D.IDENTITY] as Array[Transform3D], true, 0.0, true)
	# Anneaux que la route traverse, avant et après le plafond, sur la paroi des jardins et sur le rempart.
	for ring: Array in [["Paroi du cadran", 0.5], ["Descente du cadran", 0.3], ["Paroi des jardins", 0.42], ["Rempart du couchant", 0.36], ["Rempart du couchant", 0.72]]:
		var sample := _track.at(ring[0], ring[1])
		_scenery.set_piece(model("anneau"), sample.translated_local(Vector3(0, 3.4, 0)))


## Muraille derrière les routes verticales, en pans de dix mètres, minarets et drapeaux.
func _ramparts() -> void:
	const HIGH := 36.0
	const ABOVE := 13.0
	var wall := model("rempart")
	var walls: Array[Transform3D] = []
	var flags: Array[Transform3D] = []
	for section: String in ["Paroi du cadran", "Paroi des jardins", "Rempart du couchant"]:
		var ribbon := _track.ribbon_of(section)
		var segment := ribbon.segment_named(section)
		var next := ribbon.distances[segment.first]
		var count := 0
		for i: int in range(segment.first, segment.last + 1):
			var sample := ribbon.samples[i]
			var lean := sample.basis.y.y
			if ribbon.distances[i] < next or lean > 0.5 or lean < -0.2:
				continue
			next = ribbon.distances[i] + 9.5
			count += 1
			var out := -Vector3(sample.basis.y.x, 0, sample.basis.y.z).normalized()
			var at := sample.origin + out * (5.0 + 7.6 * maxf(lean, 0.0))
			at.y = sample.origin.y + ABOVE - HIGH
			walls.append(Transform3D(Basis.looking_at(-out), at))
			_taken.append(Vector3(at.x, at.z, 6.0))
			if count % 3 == 1:
				flags.append(Transform3D(Basis.looking_at(-out) * Basis.from_scale(Vector3.ONE * 1.5), at + Vector3.UP * (HIGH - 0.4)))
			if count % 7 == 4 and section == "Rempart du couchant":
				var foot := at + out * 9.0
				foot.y = _scenery.ground(Vector2(foot.x, foot.z)) - 0.5
				_scenery.set_piece(model("minaret"), Transform3D(Basis.looking_at(-out) * Basis.from_scale(Vector3.ONE * (1.35 + 0.12 * sin(count * 2.0))), foot))
				_taken.append(Vector3(foot.x, foot.z, 6.0))
	_scenery.plant(wall, walls, true, 0.0, true)
	_scenery.plant(model("drapeau"), flags, false, 420.0, true)


## Gorge de la balance : lac au fond, cascades sur les deux falaises, et la balance sur sa tour au milieu de l'eau.
func _gorge() -> void:
	Landmarks.new(_parent, _track, _scenery).water(Color(0.05, 0.52, 0.56), null, false)
	var sheet := ShaderMaterial.new()
	sheet.shader = preload("res://tracks/oasis/falls.gdshader")
	sheet.set_shader_parameter("grain", preload("res://tracks/grain.tres"))
	sheet.set_shader_parameter("noise", preload("res://tracks/noise.tres"))
	var foam: Array[Transform3D] = []
	for fall: Array in [[1.0, 74.0, 13.0], [1.0, 146.0, 15.0], [1.0, 170.0, 8.0], [-1.0, 92.0, 10.0], [-1.0, 158.0, 14.0]]:
		_fall(fall[0], fall[1], fall[2], sheet, foam)
	var mist := MultiMesh.new()
	mist.transform_format = MultiMesh.TRANSFORM_3D
	var puff := SurfaceTool.new()
	puff.create_from(QuadMesh.new(), 0)
	mist.mesh = puff.commit()
	mist.instance_count = foam.size()
	for i: int in foam.size():
		mist.set_instance_transform(i, foam[i])
	var cloud := MultiMeshInstance3D.new()
	cloud.multimesh = mist
	cloud.set_meta(&"places", foam)
	cloud.set_meta(&"rail", true)
	cloud.material_override = ShaderMaterial.new()
	(cloud.material_override as ShaderMaterial).shader = preload("res://tracks/oasis/mist.gdshader")
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.extra_cull_margin = 15.0
	_parent.add_child(cloud)

	var foot := Vector3(352.0, -9.0, 164.0)
	_scenery.set_piece(model("fut_cadran"), Transform3D(Basis.from_scale(Vector3(0.6, 1.32, 0.6)), foot))
	var stand := Transform3D(Basis(Vector3.UP, PI / 2.0), foot + Vector3.UP * 52.8)
	_scenery.set_piece(model("balance"), stand)
	for side: float in [-1.0, 1.0]: # Attaches : voir tools/blender/oasis.py.
		_scenery.sculpt().swaying("balance_plateau", stand.translated_local(Vector3(side * 25.09, 15.0 + side * 3.97, 0)), 5.0, 5.5 + side)


## Nappe d'eau qui suit la falaise de la gorge, vers l'est (`way` 1) ou l'ouest, et tombe dans le lac.
func _fall(way: float, z: float, wide: float, material: Material, foam: Array[Transform3D]) -> void:
	var middle := OasisRelief.GORGE.x
	var front := func(height: float) -> float: # Distance au milieu de la gorge où la falaise atteint cette altitude.
		for step: int in range(8, 160):
			for off: float in [-0.5, 0.0, 0.5]:
				if _scenery.ground(Vector2(middle + way * step * 0.5, z + off * wide)) > height:
					return step * 0.5
		return 80.0
	var top := 0.0
	for step: int in range(8, 100):
		top = maxf(top, _scenery.ground(Vector2(middle + way * step * 0.5, z)))
	top -= 3.0
	var line: Array[Vector2] = [] # (distance au milieu, altitude).
	var lip: float = front.call(top)
	line.append_array([Vector2(lip + 7.0, top + 0.9), Vector2(lip + 1.0, top + 0.8)])
	var near := lip
	for i: int in 13:
		var height := lerpf(top, WATER - 0.2, i / 12.0)
		near = minf(near, (front.call(height) as float)) - 0.35
		line.append(Vector2(near - 0.8, height))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	const COLUMNS := 6
	var run := 0.0
	var before: Array[Vector3] = []
	for i: int in line.size():
		var row: Array[Vector3] = []
		for k: int in COLUMNS + 1:
			var across := float(k) / COLUMNS - 0.5
			row.append(Vector3(middle + way * (line[i].x + 1.2 * cos(across * 9.0 + z) - 1.2), line[i].y, z + across * wide * (1.0 + 0.25 * i / line.size())))
		if i > 0:
			var step := line[i].distance_to(line[i - 1])
			for k: int in COLUMNS + 1:
				for part: Array in [[before[k], run, i - 1], [row[k], run + step, i]]:
					tool.set_normal(Vector3(-way, 0.25, 0).normalized())
					tool.set_uv(Vector2(float(k) / COLUMNS, part[1]))
					tool.set_uv2(Vector2(0, float(part[2]) / (line.size() - 1)))
					tool.add_vertex(part[0])
				if k == COLUMNS and i < line.size() - 1: # Bande suivante : deux sommets répétés cassent le ruban.
					tool.add_vertex(row[k])
					tool.add_vertex(row[0])
			run += step
		before = row
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = material.duplicate()
	(instance.material_override as ShaderMaterial).set_shader_parameter("wide", wide)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(instance)
	for i: int in 9:
		foam.append(Transform3D(Basis.from_scale(Vector3.ONE * (5.5 + 2.0 * sin(i * 2.3))), Vector3(middle + way * (line[-1].x - 2.0 - (i % 3) * 1.6), WATER + 0.8, z + (i / 8.0 - 0.5) * wide)))


## Souk couvert entre deux portes à coupoles.
func _souk() -> void:
	var m := OasisModels
	var room := Interiors.Room.new("Souk", 0.08, 0.94)
	room.aisle = 5.2
	room.wall_height = 11.0
	room.rise = 2.6
	room.roof = Interiors.Roof.FLAT
	room.skylight = true
	room.wall = GRES.lightened(0.18)
	room.ceiling = m.PALE.lightened(0.1)
	room.cover = GRES.lightened(0.1)
	room.floor = m.SANDSTONE.lightened(0.15)
	room.trim = OR
	room.window = Vector2(3.4, 8.2)
	room.door = 12.0
	room.sharp = 0.5
	room.open_ends = true
	room.energy = 3.0
	room.light = Color(1.0, 0.7, 0.4)
	Interiors.measure(_scenery, room)
	room.frame = Interiors.stone_frame(room, m.PALE.lightened(0.12), m.TEAL, 0.5)
	room.hanging = m.souk_cloth(room.half, room.wall_height + 1.0)
	room.front = model("porte")
	room.stock = [model("tente", TOILES[0]), m.carpet_stall(), model("tente", TOILES[1]), m.spice_stall(), m.lantern_stall(), model("tente", TOILES[2])]
	Interiors.build(_scenery, _track, room)
	for place: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var at := _track.at("Souk", place).origin
		_taken.append(Vector3(at.x, at.z, 24.0))


## Pièces isolées qui annoncent chaque partie du tour.
func _landmarks() -> void:
	_watch("obelisque", "Crêtes de sable", 0.62, 21.0, 1.25)
	_watch("obelisque", "Départ", 0.9, -24.0, 0.8)
	for side: float in [-1.0, 1.0]:
		_watch("colosse", "Jardins suspendus", 0.86, side * 21.0, 1.0, side * 0.25, 1.0)
		_watch("colosse", "Descente des dunes", 0.2, side * 24.0, 0.8, side * 0.3, 1.0)
		_watch("obelisque", "Avenue des palmiers", 0.97, side * 19.0, 0.62)
	_scenery.gate("Descente des dunes", 0.72, func(half: float) -> Mesh: return model("arche_gres", Color.WHITE, (half + 1.6) / 10.0))
	_scenery.gate("Ligne d'arrivée", 0.35, func(half: float) -> Mesh: return model("arche_gres", Color.WHITE, (half + 1.6) / 10.0))


# --- Bassin, jardins, bord de route
## Lotus et papyrus, colonnade en ruine, palmiers sur la rive.
func _basin() -> void:
	var center := OasisRelief.BASIN
	var pool := OasisRelief.POOL
	var pads: Array[Transform3D] = []
	var lotus := model("lotus")
	for cluster: int in 34:
		var heart := center + Vector2.from_angle(_luck.randf() * TAU) * 80.0 * sqrt(_luck.randf())
		for i: int in 6:
			var at := heart + Vector2.from_angle(_luck.randf() * TAU) * 5.5 * sqrt(_luck.randf())
			var size := _luck.randf_range(1.1, 2.3)
			var place := Transform3D(Basis(Vector3.UP, _luck.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, pool + 0.02, at.y))
			if _scenery.ground(at) < pool - 0.25 and _scenery.fits(lotus, place, 1.5):
				pads.append(place)
	_scenery.plant(lotus, pads, false, 240.0)
	for i: int in 14: # Colonnade ronde.
		var angle := TAU * i / 14.0
		var at := center + Vector2(4.0, 6.0) + Vector2.from_angle(angle) * 24.0
		var name := "colonne_brisee" if i % 4 == 1 or i == 6 else "colonne"
		var place := Transform3D(Basis(Vector3.UP, -angle).scaled(Vector3.ONE * 1.15), Vector3(at.x, pool - 0.7, at.y))
		if _scenery.fits(model(name), place, 1.0):
			_waiting.get_or_add(model(name), []).append(place)
			_taken.append(Vector3(at.x, at.y, 3.0))
	var palms: Array[Mesh] = [model("palmier"), model("palmier_courbe"), model("palmier"), model("palmier_nain")]
	for i: int in 260:
		var at := center + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(68.0, 118.0)
		var ground := _scenery.ground(at)
		if ground > pool + 0.1 and ground < pool + 6.0:
			_put(palms[i % 4], at, _luck.randf() * TAU, _luck.randf_range(0.8, 1.45), 2.6, 1.6)
		elif ground > pool - 0.7 and ground <= pool + 0.1:
			_put(model("roseaux"), at, _luck.randf() * TAU, _luck.randf_range(0.9, 1.6), 1.6, 0.5, 0.6)


## Palais, minarets et palmeraies suspendus au-dessus de la gorge.
func _gardens() -> void:
	var city: Array[Mesh] = [model("palais"), model("minaret"), model("palais", Color.WHITE, 0.72), model("minaret", Color.WHITE, 0.8)]
	for side: float in [-1.0, 1.0]:
		_row(city, "Jardins suspendus", side * 27.0, 25.0, 0.02, 0.72, 0.15, Vector2(0.85, 1.1), 5.0, 4.0)
		_row([model("palmier"), model("palmier_courbe"), model("palmier_nain"), model("palmier")], "Jardins suspendus", side * 12.5, 8.0, 0.0, 0.8, PI, Vector2(0.75, 1.25), 3.0, 3.0)
		_row([model("lanterne")], "Jardins suspendus", side * 10.4, 17.0, 0.0, 0.95, 0.1, Vector2(1.1, 1.25), 0.2, 3.0)
	_sow(city, 60, Rect2(390, 30, 230, 150), Vector2(0.6, 1.0), 5.0, Vector2(55, 100))
	_sow([model("palmier"), model("palmier_nain"), model("palmier_courbe")], 120, Rect2(390, 30, 230, 150), Vector2(0.8, 1.3), 3.0, Vector2(55, 100), 1.6)


## Rives de la route au ras du sol : étals, lanternes, palmiers, drapeaux, chameaux.
func _roadside() -> void:
	var stalls: Array[Mesh] = [model("tente", TOILES[0]), model("tente", TOILES[1]), model("tente", TOILES[2]), model("tente", TOILES[3]), null, model("tente", TOILES[4])]
	var palms: Array[Mesh] = [model("palmier"), model("palmier_courbe"), model("palmier"), model("palmier_nain")]
	for place: float in [0.2, 0.42, 0.64]:
		var sample := _track.at("Ligne d'arrivée", place)
		var right := Vector2(sample.basis.x.x, sample.basis.x.z).normalized()
		_stand(Vector2(sample.origin.x, sample.origin.z) - right * 20.0, atan2(-right.x, -right.y))
	for street: Array in [["Départ", 19.0], ["Départ", -19.0], ["Ligne d'arrivée", 19.0], ["Avenue des palmiers", 27.0], ["Avenue des palmiers", -27.0], ["Descente des dunes", -20.0]]:
		_row(stalls, street[0], street[1], 9.0, 0.0, 0.94, 0.14, Vector2(1.0, 1.25), 2.0)
	for lane: Array in [["Avenue des palmiers", 17.2, 8.0], ["Avenue des palmiers", -17.2, 8.0], ["Départ", 27.0, 11.0], ["Départ", -27.0, 11.0], ["Ligne d'arrivée", 28.0, 11.0], ["Ligne d'arrivée", -30.0, 10.0], ["Descente des dunes", 16.0, 12.0], ["Réception", 14.0, 13.0], ["Réception", -14.0, 13.0]]:
		_row(palms, lane[0], lane[1], lane[2], 0.0, 1.0, PI, Vector2(0.85, 1.35), 2.5, 3.0)
	for lit: Array in [["Départ", 14.4], ["Ligne d'arrivée", 14.4], ["Ligne d'arrivée", -14.4], ["Avenue des palmiers", 13.8], ["Avenue des palmiers", -13.8], ["Descente des dunes", 14.4], ["Descente des dunes", -14.4]]:
		_row([model("lanterne")], lit[0], lit[1], 16.0, 0.0, 1.0, 0.1, Vector2(1.1, 1.3), 0.2, 2.5)
	# Fanions du côté abrité des crêtes : ils disent où la route plonge.
	_row([model("drapeau", TOILES[0]), model("drapeau", TOILES[2]), model("drapeau", TOILES[1])], "Crêtes de sable", 11.5, 9.0, 0.1, 0.95, 0.2, Vector2(1.0, 1.3), 0.6, 6.0)
	_row([model("drapeau", TOILES[2]), model("drapeau", TOILES[4])], "Départ", -14.6, 12.0, 0.1, 0.9, 0.2, Vector2(1.0, 1.2), 0.3, 3.0)
	_row([model("drapeau", TOILES[0]), model("drapeau", TOILES[4])], "Réception", 11.5, 14.0, 0.0, 1.0, 0.2, Vector2(1.0, 1.3), 0.5, 5.0)


## Tribune et son public.
func _stand(at: Vector2, yaw: float) -> void:
	var stand := model("tribune")
	if not _put(stand, at, yaw, 1.0, 2.0):
		return
	var place: Transform3D = _waiting[stand][-1]
	for row: int in 5:
		for k: int in 3:
			if (k + row * 2 + _taken.size()) % 7 != 6:
				_waiting.get_or_add(model("rangee"), []).append(place * Transform3D(Basis(Vector3.UP, 0.12 * sin(row * 5.0 + k * 3.0)), Vector3((k - 1) * 7.5 + 0.4 * sin(row * 9.0 + k), 0.9 * (row + 1), row * 1.6)))


## Ville basse entre le rempart et le souk, et campements dans la plaine.
func _town() -> void:
	var houses: Array[Mesh] = [model("palais", Color.WHITE, 0.5), model("palais", Color.WHITE, 0.72), model("minaret"), model("palais", Color.WHITE, 0.6), model("palais"), model("minaret", Color.WHITE, 0.72)]
	_sow(houses, 130, Rect2(140, 335, 260, 270), Vector2(0.8, 1.2), 3.0, Vector2(-1, 14))
	_sow(houses, 40, Rect2(470, 330, 130, 150), Vector2(0.8, 1.2), 3.0, Vector2(-1, 14))
	_sow([model("tente", TOILES[0]), model("tente", TOILES[1]), model("tente", TOILES[2]), model("palmier"), model("palmier_courbe")], 220, Rect2(130, 320, 480, 290), Vector2(0.9, 1.3), 1.5, Vector2(-1, 12), 3.5)


## Le désert : palmeraies dans les creux, aloès, rochers, ruines.
func _wild() -> void:
	var all := OasisRelief.AREA.grow(-20.0)
	var palms: Array[Mesh] = [model("palmier"), model("palmier_courbe"), model("palmier_nain")]
	for grove: int in 46:
		var heart := all.position + all.size * Vector2(_luck.randf(), _luck.randf())
		for i: int in 7:
			var at := heart + Vector2.from_angle(_luck.randf() * TAU) * 16.0 * sqrt(_luck.randf())
			if _scenery.ground(at) < 9.0:
				_put(palms[i % 3], at, _luck.randf() * TAU, _luck.randf_range(0.7, 1.5), 1.6, 1.6)
	_sow([model("colonne"), model("colonne_brisee"), model("colonne_brisee")], 70, all, Vector2(0.7, 1.2), 1.2, Vector2(-1, 30))
	_sow([OasisModels.boulder()], 260, all, Vector2(0.5, 1.9), 2.5, Vector2(-1, 95))
	var near: Array[Mesh] = [OasisModels.agave(), model("palmier_nain", Color.WHITE, 0.6), OasisModels.boulder(), OasisModels.agave()]
	for i: int in range(0, _track.samples.size(), 5):
		for side: float in [-1.0, 1.0]:
			var sample := _track.samples[i]
			var right := Vector2(sample.basis.x.x, sample.basis.x.z).normalized()
			if absf(sample.basis.y.y) > 0.6:
				_put(near[_luck.randi_range(0, 3)], Vector2(sample.origin.x, sample.origin.z) + right * side * _luck.randf_range(10.5, 24.0), _luck.randf() * TAU, _luck.randf_range(0.5, 1.2), 2.5, 0.8, 0.8)


## Passants du souk et de l'avenue, caravanes, curieux à la barrière.
func _people() -> void:
	for i: int in 46:
		var lane: Array = [["Avenue des palmiers", 22.5], ["Avenue des palmiers", -22.5], ["Départ", 16.6], ["Départ", -16.6], ["Ligne d'arrivée", 16.6], ["Ligne d'arrivée", -16.4], ["Descente des dunes", 17.5]][i % 7]
		var walks := i % 3 == 0
		var person := model(("passante" if i % 2 else "passant") + ("" if walks else "#arret"), ROBES[i % ROBES.size()])
		var sample := _track.at(lane[0], _luck.randf_range(0.03, 0.92))
		var right := Vector2(sample.basis.x.x, sample.basis.x.z).normalized() * signf(lane[1])
		var at := Vector2(sample.origin.x, sample.origin.z) + right * (absf(lane[1]) + _luck.randf_range(-0.6, 1.0))
		_put(person, at, atan2(right.x, right.y) + (PI / 2.0 if walks else _luck.randf_range(-0.5, 0.5)), _luck.randf_range(1.0, 1.15), 1.0, 0.7, 0.3)
	for caravan: Vector3 in [Vector3(250, 520, 0.4), Vector3(330, 420, 1.2), Vector3(200, 380, 2.0), Vector3(560, 420, 0.9), Vector3(430, 250, 1.7), Vector3(520, 230, 0.2), Vector3(400, 560, 1.5), Vector3(20, 300, 0.1)]:
		var along := Vector2(sin(caravan.z), cos(caravan.z))
		for i: int in 5:
			_put(model("chameau"), Vector2(caravan.x, caravan.y) + along * i * 5.5 + along.orthogonal() * sin(i * 2.0), caravan.z, _luck.randf_range(0.95, 1.2), 1.2, 2.0, 4.0)
	_row([model("chameau#arret"), null, null], "Avenue des palmiers", 35.0, 7.0, 0.0, 1.0, PI, Vector2(0.95, 1.2), 5.0)
	_row([model("chameau#arret"), null, null], "Départ", 24.0, 7.0, 0.0, 1.0, PI, Vector2(0.95, 1.2), 3.0)


## Montgolfières et rapaces.
func _sky() -> void:
	for at: Array in [[Vector3(560, 96, 300), 1.3], [Vector3(300, 88, 250), 1.1], [Vector3(470, 72, 420), 1.0], [Vector3(180, 110, 60), 1.4], [Vector3(640, 128, 620), 1.5], [Vector3(880, 150, 320), 1.7], [Vector3(20, 92, 480), 1.2], [Vector3(300, 60, 680), 1.0]]:
		_scenery.hover(model("ballon"), Transform3D(Basis(Vector3.UP, (at[0] as Vector3).x).scaled(Vector3.ONE * (at[1] as float)), at[0]), 5.0, 14.0 + 5.0 * (at[1] as float))
	var birds: Array[Transform3D] = []
	for sky: Vector3 in [Vector3(772, 104, 150), Vector3(352, 82, 110), Vector3(480, 118, 100), Vector3(620, 88, 470), Vector3(120, 62, 380), Vector3(320, 45, 440)]:
		for i: int in 6:
			birds.append(Transform3D(Basis.from_scale(Vector3.ONE * (1.6 + 0.4 * sin(i * 3.0))), sky + Vector3(sin(i * 2.4) * 12.0, i * 2.1, cos(i * 2.4) * 12.0)))
	_scenery.plant(model("mouette", Color(0.75, 0.6, 0.5)), birds, false, 420.0)
