class_name RivieraDepths
extends RefCounted
## Fond du port de Riviera : la route y descend par la cale à bateaux et traverse une cité engloutie. Portiques au-dessus de la voie antique,
## temple dont le fronton affleure, triton, épaves, herbiers, méduses et sous-marin, posés sur le relief de Landmarks.basin_floor().

const FISH: Array[Color] = [Color(1.0, 0.72, 0.1), Color(0.15, 0.5, 1.0), Color(1.0, 0.35, 0.25), Color(0.55, 0.3, 0.95)]
## Modèle, bouquets, nombre par bouquet, écart (m), tailles, écart à la barrière (m) mini et maxi.
const SOWN: Array[Array] = [["algue", 20, 3, 1.4, Vector2(0.8, 1.5), Vector2(1.5, 14.0)], ["posidonie", 34, 5, 1.6, Vector2(0.9, 1.7), Vector2(0.8, 14.0)],
		["algue_rouge", 18, 3, 1.1, Vector2(0.9, 1.6), Vector2(0.8, 10.0)], ["coquillages", 14, 2, 1.4, Vector2(1.0, 1.8), Vector2(0.6, 4.0)],
		["etoile_mer", 16, 2, 1.6, Vector2(0.9, 1.6), Vector2(0.6, 4.0)], ["benitier", 9, 1, 0.0, Vector2(1.2, 1.9), Vector2(1.2, 7.0)], ["crabe", 9, 1, 0.0, Vector2(1.2, 1.8), Vector2(1.6, 6.0)]]
const DEEP: Array[String] = ["Cale du port", "Esses", "Esses, sortie", "Cité engloutie", "Remontée"]

var _scenery: Scenery
var _track: RibbonBuilder
var _landmarks: Landmarks
var _luck := RandomNumberGenerator.new()


static func build(scenery: Scenery, track: RibbonBuilder, landmarks: Landmarks) -> void:
	var depths := RivieraDepths.new()
	depths._scenery = scenery
	depths._track = track
	depths._landmarks = landmarks
	depths._luck.seed = 17
	depths._city()
	depths._wrecks()
	depths._garden()
	depths._life()


static func _model(name: String, tint: Color = Color.WHITE, size: float = 1.0) -> Mesh:
	return RivieraModels.model(name, tint, size)


## Repère posé sur le fond, à `side` mètres de l'axe (négatif à gauche), façade vers la route puis tournée de `yaw`.
func _bed(section: String, along: float, side: float, yaw: float = 0.0, sink: float = 0.15) -> Transform3D:
	var sample := _track.at(section, along)
	var right := Vector3(sample.basis.x.x, 0, sample.basis.x.z).normalized()
	var at := sample.origin + right * side
	at.y = _landmarks.basin_floor(Vector2(at.x, at.z)) - sink
	return Transform3D(Basis.looking_at(-right * signf(side)) * Basis(Vector3.UP, yaw), at)


func _put(name: String, place: Transform3D, size: float = 1.0, tint: Color = Color.WHITE) -> void:
	var mesh := _model(name, tint, size)
	if _scenery.fits(mesh, place, 0.4):
		_scenery.single(mesh, place)


func _city() -> void:
	for gate: Array in [["Esses, sortie", 0.35], ["Cité engloutie", 0.08], ["Cité engloutie", 0.5], ["Cité engloutie", 0.92]]:
		_scenery.gate(gate[0], gate[1], func(_half: float) -> Mesh: return _model("portique"))
	_put("temple", _bed("Cité engloutie", 0.5, 26.0, 0.0, 0.6))
	_put("temple", _bed("Remontée", 0.42, -25.0, 0.35, 1.2), 0.72)
	_put("triton", _bed("Cité engloutie", 0.3, -21.5, -0.3, 0.8))
	var whole: Array[Transform3D] = []
	var broken: Array[Transform3D] = []
	for row: Array in [["Esses", 0.55, 14.5], ["Esses", 0.95, 14.5], ["Esses, sortie", 0.75, 14.5], ["Cité engloutie", 0.0, 15.0], ["Cité engloutie", 0.98, 15.5], ["Remontée", 0.22, 15.5],
			["Esses", 0.75, -14.5], ["Esses, sortie", 0.2, -14.5], ["Esses, sortie", 0.7, -15.0], ["Cité engloutie", 0.78, -15.0], ["Remontée", 0.1, -15.0], ["Remontée", 0.25, 24.0], ["Esses", 0.9, 24.0]]:
		var place := _bed(row[0], row[1], row[2], _luck.randf() * TAU).scaled_local(Vector3.ONE * _luck.randf_range(0.62, 0.8))
		if _luck.randf() < 0.45:
			whole.append(place)
		else:
			broken.append(place)
	_scenery.plant(_model("colonne"), whole.filter(func(place: Transform3D) -> bool: return _scenery.fits(_model("colonne"), place, 0.3)))
	_scenery.plant(_model("colonne_brisee"), broken.filter(func(place: Transform3D) -> bool: return _scenery.fits(_model("colonne_brisee"), place, 0.3)))


## Voilier couché, barques, ancre, amphores et coffres. « #fond » : le modèle sans son mouvement de flottaison.
func _wrecks() -> void:
	var ship := _bed("Esses", 0.35, -19.0, 0.9, 0.5)
	_put("voilier#fond", ship * Transform3D(Basis(Vector3.BACK, 1.05), Vector3(0, 0.9, 0)), 1.25, Color(0.86, 0.22, 0.17))
	_put("canot#fond", _bed("Remontée", 0.05, 19.0, 0.7, 0.3) * Transform3D(Basis(Vector3.BACK, 0.5), Vector3.ZERO), 1.3, Color(0.15, 0.55, 0.48))
	_put("ancre", _bed("Esses", 0.1, 14.0, 0.4), 1.1)
	_put("ancre", _bed("Remontée", 0.36, 15.0, -0.6), 0.9)
	for cargo: Array in [["Esses", 0.6, -12.6], ["Cité engloutie", 0.3, 13.0], ["Cité engloutie", 0.74, 13.4], ["Remontée", 0.16, -12.8]]:
		_put("amphores", _bed(cargo[0], cargo[1], cargo[2], _luck.randf() * TAU))
	for chest: Array in [["Esses, sortie", 0.95, -12.2], ["Cité engloutie", 0.62, -12.2], ["Remontée", 0.3, 12.2]]:
		_put("coffre", _bed(chest[0], chest[1], chest[2], _luck.randf_range(-0.4, 0.4), 0.05), 1.15)


## Herbiers, coquillages, bêtes posées et coraux, au bord de la route et dans la pente. Chaque plante garde la pointe sous l'eau.
func _garden() -> void:
	for kind: Array in SOWN:
		var name: String = kind[0]
		var high := DecorSculpt.bounds(name).end.y
		var places: Array[Transform3D] = []
		for bunch: int in kind[1]:
			var middle := _bed(DEEP[_luck.randi_range(0, 4)], _luck.randf(), (-1.0 if bunch % 2 else 1.0) * (9.6 + _luck.randf_range(kind[5].x, kind[5].y)))
			for i: int in kind[2]:
				var at := middle * Vector3(_luck.randf_range(-kind[3], kind[3]), 0, _luck.randf_range(-kind[3], kind[3]))
				if not _track.basin.grow(-2.0).has_point(Vector2(at.x, at.z)):
					continue
				at.y = _landmarks.basin_floor(Vector2(at.x, at.z)) - 0.08
				var size := minf(_luck.randf_range(kind[4].x, kind[4].y), (Landmarks.WATER - at.y - 0.6) / high)
				var place := Transform3D(Basis(Vector3.UP, _luck.randf() * TAU).scaled(Vector3.ONE * size), at)
				if size > 0.45 and _scenery.fits(_model(name), place, 0.15):
					places.append(place)
		_scenery.plant(_model(name), places, false, 110.0)
	var rocks: Array[Transform3D] = []
	for i: int in 16:
		var place := _bed(DEEP[_luck.randi_range(0, 4)], _luck.randf(), (-1.0 if i % 2 else 1.0) * _luck.randf_range(17.0, 30.0), _luck.randf() * TAU, 0.5).scaled_local(Vector3.ONE * _luck.randf_range(0.16, 0.42))
		if _track.basin.grow(-6.0).has_point(Vector2(place.origin.x, place.origin.z)) and _scenery.fits(_model("rocher"), place, 0.5):
			rocks.append(place)
	_scenery.plant(_model("rocher"), rocks, false)
	for color: Color in [Color(0.98, 0.42, 0.42), Color(0.98, 0.72, 0.25), Color(0.72, 0.4, 0.9)]:
		var coral := SceneryModels.coral(color)
		var places: Array[Transform3D] = []
		for i: int in 13:
			var place := _bed(DEEP[_luck.randi_range(1, 4)], _luck.randf(), (-1.0 if i % 2 else 1.0) * (11.0 + 9.0 * _luck.randf() ** 2.0), _luck.randf() * TAU).scaled_local(Vector3.ONE * _luck.randf_range(0.8, 1.9))
			if place.origin.y < Landmarks.WATER - 3.5 and _scenery.fits(coral, place, 0.2):
				places.append(place)
		_scenery.plant(coral, places, false, 150.0)


## Bancs de poissons, tortues, méduses, et le sous-marin des touristes qui fait le tour de la cité.
func _life() -> void:
	var jellies: Array[Transform3D] = []
	for i: int in 26:
		var sample := _track.at(DEEP[1 + i % 4], _luck.randf())
		var side := (-1.0 if i % 2 else 1.0) * _luck.randf_range(4.0, 17.0)
		var at := sample * Vector3(side, 0, 0)
		var depth := Landmarks.WATER - at.y
		if depth < 6.5:
			continue
		var floor_height := at.y
		at.y += _luck.randf_range(5.6, maxf(depth - 1.2, 5.7)) # Plus haut qu'un kart, sous les vagues.
		var turned := Basis(Vector3.UP, _luck.randf() * TAU)
		if i % 13 < 7:
			var size := minf(_luck.randf_range(0.8, 1.7), (at.y - floor_height - 4.4) / 2.5) if absf(side) < 11.0 else _luck.randf_range(0.8, 1.7) # Filaments au-dessus des karts.
			if size > 0.5:
				jellies.append(Transform3D(turned.scaled(Vector3.ONE * size), at))
		elif i % 13 < 11:
			_scenery.plant(_model("banc", FISH[i % 4]), [Transform3D(turned.scaled(Vector3.ONE * _luck.randf_range(1.0, 1.6)), at)] as Array[Transform3D], false, 130.0, true)
		else:
			_scenery.plant(_model("tortue"), [Transform3D(turned.scaled(Vector3.ONE * 1.4), at)] as Array[Transform3D], false, 130.0, true)
	_scenery.plant(_model("meduse"), jellies, false, 130.0, true)
	var middle := _track.at("Cité engloutie", 0.5).origin
	var lap: Array[Vector3] = []
	for point: Vector2 in [Vector2(-2, -32), Vector2(11, -20), Vector2(12.5, 0), Vector2(11, 20), Vector2(0, 31), Vector2(-13, 20), Vector2(-15, 0), Vector2(-13, -20)]:
		lap.append(Vector3(middle.x + point.x, Landmarks.WATER - 3.6, middle.z + point.y))
	_scenery.travel(_model("sous_marin"), lap, 46.0)
